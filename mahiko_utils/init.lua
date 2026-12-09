mahiko_utils = {}

local WIDTH = 3
local HEIGHT = 3

local function GET_OFFSETS(w, h)
    w = w or WIDTH
    h = h or HEIGHT
    local offset = (w - 1) / 2
    return {
        x = {
            {x = offset, y = 0, z = 0},
            {x = offset, y = h - 1, z = 0},
        },
        z = {
            {x = 0, y = 0, z = offset},
            {x = 0, y = h - 1, z = offset},
        },
    }
end

function mahiko_utils.getNodes(player, pos, w, h, offsetFunc)
    local wallOffsets = GET_OFFSETS(w, h)
    if type(offsetFunc) == "function" then
        wallOffsets = offsetFunc(w, h)
    end

    local offsets = {}
    local cdir = mahiko_utils.getCardinalDirection(player)
    if cdir == "N" or cdir == "S" then
        offsets = wallOffsets.x
    elseif cdir == "E" or cdir == "W" then
        offsets = wallOffsets.z
    end

    local positions = {}
    local pos1 = vector.subtract(pos, offsets[1])
    local pos2 = vector.add(pos, offsets[2])
    for x = pos1.x, pos2.x do
    for y = pos1.y, pos2.y do
    for z = pos1.z, pos2.z do
        local npos = vector.new(x, y, z)
        table.insert(positions, npos)
    end
    end
    end

    return positions
end

function mahiko_utils.inWater(pos)
    pos = {
        x = math.ceil(pos.x),
        y = math.ceil(pos.y),
        z = math.ceil(pos.z),
    }
    local name = core.get_node(pos).name
    return name:match("water")
end

function mahiko_utils.raycastOnContact(user, func)
    local pos = user:get_pos()
    local props = user:get_properties()
    local dir = user:get_look_dir()
    local yaw = user:get_look_horizontal()
    pos.y = pos.y + props.eye_height*0.9
    pos.x = pos.x + math.cos(yaw)/4
    pos.z = pos.z + math.sin(yaw)/4

    local range, density = 25, 5
    for i=1, range * density do
        core.add_particle({
            pos = {x = pos.x + dir.x * i/density, y = pos.y + dir.y * i/density, z = pos.z + dir.z * i/density},
            expirationtime = 0.35+i/5000,
            size = 0.8,
            vertical = false,
            texture = "mahiko_spells_particle_microburst.png",
            glow = 14,
            jitter = {min = {x = -2, y = -2, z = -2}, max = {x = 2, y = 2, z = 2}}
        })
    end

    local rayend = vector.add(pos, vector.multiply(dir, range))
    local ray = Raycast(pos, rayend, true, false)
    func(ray)
end

local pcg = PcgRandom(bit.bxor(math.random() * 0xFFFFFF, os.time()))
function mahiko_utils.random(min, max)
    if type(min) == "number" and not max then
        max, min = min, 1
    end
    if min and max then
        return pcg:next(min, max)
    end
    return pcg:next()
end

function mahiko_utils.offset(spread, precision)
    precision = precision or 10000
    local vals = {}
    for i = 1, 3 do
        local num = mahiko_utils.random(-precision, precision) / precision
        table.insert(vals, num * spread)
    end
    local vec = vector.new(vals[1], vals[2], vals[3])
    return vec
end

function mahiko_utils.multTable(t, n)
    local o = {}
    for i, base in pairs(t) do
        if type(base) == "number" then
            o[i] = base * n
        else
            o[i] = base
        end
    end
    return o
end

function mahiko_utils.canPunch(receiver, puncher)
    if not receiver or not puncher then
        return false
    end
    local rluaentity = receiver:get_luaentity()
    local pluaentity = puncher:get_luaentity()
    if rluaentity and pluaentity then
        return rluaentity.name ~= pluaentity.name
    end
    if puncher:is_player() then
        if receiver:is_player() then
            return receiver ~= puncher
        end
        return true
    end
    return false
end

local EARTH_GROUPS = {"mahiko_earth", "sand", "soil", "stone"} --"gravel"}

function mahiko_utils.getCardinalDirection(player)
    local radians = player:get_look_horizontal()
    local degrees = math.deg(radians)
    local direction
    if degrees <= 45 or degrees >= 315 then
        direction = "N"
    elseif degrees >= 45 and degrees <= 135 then
        direction = "W"
    elseif degrees >= 135 and degrees <= 225 then
        direction = "S"
    elseif degrees >= 225 and degrees <= 315 then
        direction = "E"
    end
    return direction
end

function mahiko_utils.placeNode(pos, node, placer)
    local oldnode = core.get_node_or_nil(pos)
    local oldnodeDef = oldnode and core.registered_nodes[oldnode.name]
    if not oldnode or not oldnodeDef.buildable_to then
        return false
    end
    if placer and core.is_protected(pos, placer:get_player_name()) then
        return false
    end
    core.set_node(pos, node)
    return true
end

function mahiko_utils.firstExistingNode(t)
    for _, name in ipairs(t) do
        if core.registered_nodes[name] then
            return name
        end
    end
    return nil
end

function mahiko_utils.getGameID()
    local worldpath = core.get_worldpath()
    local worldMT = Settings(worldpath .. "/world.mt")
    return worldMT:get("gameid")
end

local function isInGroup(name, group)
    return core.get_item_group(name, group) > 0
end

local cache = {}
function mahiko_utils.isEarthNode(pos)
    local node = core.get_node_or_nil(pos)
    if not node then
        return false
    end

    local name = node.name
    local cid = core.get_content_id(name)
    if name == "air" or name == "ignore" then
        return false
    elseif cache[cid] then
        return cache[cid]
    end

    local isEarthNode = false
    if not (isInGroup(name, "immortal") or isInGroup(name, "not_in_mahiko_earth")) then
        for _, group in pairs(EARTH_GROUPS) do
            if isInGroup(name, group) then
                isEarthNode = true
                break
            end
        end
    end

    cache[cid] = isEarthNode
    return isEarthNode
end

core.register_on_mods_loaded(function()
    for _, def in pairs(core.registered_biomes) do
        local nodes = {
            def.node_dust, def.node_top, def.node_filler,
            def.node_stone, def.node_water_top, def.node_riverbed,
        }
        for _, name in pairs(nodes) do
            local cid = core.get_content_id(name)
            local isEarthNode = core.get_item_group(name, "not_in_mahiko_earth") == 0
                and core.get_item_group(name, "immortal") == 0
            if name ~= "air" and not cache[cid] and isEarthNode then
                cache[cid] = true
            end
        end
    end
end)