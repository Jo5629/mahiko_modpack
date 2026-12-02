local COLORS = mahiko_spells.COLORS
local COLORIZE = core.colorize
local ELEMENT_INT = mahiko_spells.intFromCategory("earth")
local DEFAULT_SPELL_ICON = "mahiko_spells_element_earth.png"
local CONTAMINATED_DIRT = "mahiko_spells:contaminated_dirt"
local HURLER_PPOS_OFFSET_Y = 1.15
local HURLER_PPOS_MULT = 1.5
local HURLER_VELOCITY_MULT = 30
local HURLER_NODE_DESPAWN = 3
local MASONRY_WIDTH = 5 -- Must be an odd integer.
local MASONRY_HEIGHT = 4
local MASONRY_OFFSET = function(w, h)
    w = w or MASONRY_WIDTH
    h = h or MASONRY_HEIGHT
    local offset = (w - 1) / 2
    return {
        x = {
            {x = offset, y = h - 1, z = 0},
            {x = offset, y = 0, z = 0}
        },
        z = {
            {x = 0, y = h - 1, z = offset},
            {x = 0, y = 0, z = offset}
        },
    }
end
local EXCAVATOR_HEIGHT = 3
local EXCAVATOR_WIDTH = 5
local CONTAMINATOR_OFFSET = 1
local CONTAMINATOR_TRAP_MIN = 60
local CONTAMINATOR_TRAP_MAX = 100
local CONTAMINATOR_PLACE_MIN = 300
local CONTAMINATOR_PLACE_MAX = 600
local MOLERAT_HORIZ_DIST = 4
local MOLERAT_VERTI_DIST = 4
local MOLERAT_DIRECTIONS = {
    N = vector.new(0, 0, -1),
    S = vector.new(0, 0, 1),
    E = vector.new(-1, 0, 0),
    W = vector.new(1, 0, 0),
}
local DORAGATE_MULT = 75

local posCache = {}
mahiko_spells.registerSimpleSpell("hurler", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.EARTH, "Hurler"),
        "Left-click: throw a fast-moving,",
        "explosive block.",
        "Right-click: select the block to throw."
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
    _cooldown = 5,
    on_use = function(itemstack, user, pointed_thing)
        local name = user:get_player_name()
        local pos = posCache[name]
        if not pos then
            return
        end

        local ppos = user:get_pos()
        local dir = user:get_look_dir()

        local node = core.get_node(pos)
        core.remove_node(pos)

        ppos.y = ppos.y + HURLER_PPOS_OFFSET_Y
        ppos = ppos + vector.multiply(dir, HURLER_PPOS_MULT)

        local entity = core.add_entity(ppos, "mahiko_spells:node_explosive")
        if not entity then
            return
        end
        local luaentity = entity:get_luaentity()
        luaentity:activate(dir, node)

        posCache[name] = nil
        return true
    end,
    _on_rightclick = function(itemstack, user, pointed_thing)
        local name = user:get_player_name()
        if pointed_thing.type ~= "node" then
            return
        end

        local isEarthNode = mahiko_utils.isEarthNode(pointed_thing.under)
        if isEarthNode then
            core.chat_send_player(name, "Selected node to throw.")
            posCache[name] = pointed_thing.under
        else
            core.chat_send_player(name, "Node selected is not a ground node.")
        end
    end,
})

mahiko_spells.registerSimpleSpell("masonry", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.EARTH, "Masonry"),
        "Left-click: build a four-block tall pillar.",
        "Right-click: build a five by four wall."
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
    _cooldown = {3, 6},
    on_use = function(itemstack, user, pointed_thing)
        if pointed_thing.type ~= "node" then
            return
        end

        local top = pointed_thing.under
        local offset = MASONRY_HEIGHT
        for i = 1, MASONRY_HEIGHT do
            local test = vector.new(top.x, top.y + i, top.z)
            if core.get_node(test).name ~= "air" then
                offset = i - 1
                break
            end
        end

        if offset < 2 then
            return
        end

        for i = 0, offset - 1 do
            local old = {x = top.x, y = top.y - i, z = top.z}
            local new = {x = top.x, y = old.y + offset, z = top.z}
            core.place_node(new, core.get_node(old))
            core.remove_node(old)
        end
        return true
    end,
    _on_rightclick = function(itemstack, user, pointed_thing)
        if pointed_thing.type ~= "node" then
            return
        end

        local pointed = pointed_thing.under
        local positions = mahiko_utils.getNodes(user, pointed, MASONRY_WIDTH, MASONRY_HEIGHT, MASONRY_OFFSET)
        table.sort(positions, function(a, b)
            return a.y < b.y
        end)

        for i, oldpos in ipairs(positions) do
            local oldnode = core.get_node(oldpos)
            if not mahiko_utils.isEarthNode(oldpos) then
                goto continue
            end
            core.remove_node(oldpos)
            local pos = vector.new(oldpos.x, oldpos.y + MASONRY_HEIGHT, oldpos.z)
            core.after(0.05 * i, function(pos, node)
                core.set_node(pos, node)
            end, pos, oldnode)
            ::continue::
        end
        return true
    end,
})

mahiko_spells.registerSimpleSpell("excavator", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.EARTH, "Excavator"),
        "Left-click: dig a 5 by 3 hole.",
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
    _cooldown = 12,
    on_use = function(itemstack, user, pointed_thing)
        if pointed_thing.type ~= "node" then
            return
        end

        local middle = pointed_thing.under
        local offset = (EXCAVATOR_WIDTH - 1) / 2
        local pos1 = middle - vector.new(offset, EXCAVATOR_HEIGHT - 1, offset)
        local pos2 = middle + vector.new(offset, 0, offset)
        for z = pos2.z, pos1.z, -1 do
        for y = pos2.y, pos1.y, -1 do
        for x = pos2.x, pos1.x, -1 do
            local pos = vector.new(x, y, z)
            if mahiko_utils.isEarthNode(pos) then
                core.dig_node(pos)
            end
        end
        end
        end
        return true
    end,
})

mahiko_spells.registerSimpleSpell("contaminator", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.EARTH, "Contaminator"),
        "Left-click on an entity: trap the entity in Poisoned Dirt.",
        "Right-click on a node: place a block of Poisoned Dirt."
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
    _cooldown = {8, 12},
    on_use = function(itemstack, user, pointed_thing)
        if pointed_thing.type ~= "object" then
            return
        end

        local ref = pointed_thing.ref
        local pos = ref:get_pos()
        --pos.y = pos.y + 1
        local pos1 = vector.subtract(pos, CONTAMINATOR_OFFSET)
        local pos2 = vector.add(pos, CONTAMINATOR_OFFSET)
        local i = 0
        for y = pos1.y, pos2.y do
        for x = pos1.x, pos2.x do
        for z = pos1.z, pos2.z do
            local npos = vector.new(x, y, z)
            core.after(0.025 * i, function(npos, placer)
                local success = mahiko_utils.placeNode(pos, {name = CONTAMINATED_DIRT}, placer)
                if success then
                    local timer = core.get_node_timer(npos)
                    local timeout = mahiko_utils.random(CONTAMINATOR_TRAP_MIN, CONTAMINATOR_TRAP_MAX) / 10
                    timer:start(timeout)
                end
            end, npos, user)
            i = i + 1
        end
        end
        end
        return true
    end,
    _on_rightclick = function(itemstack, user, pointed_thing)
        if pointed_thing.type ~= "node" then
            return
        end

        local pos = pointed_thing.above
        local success = core.place_node(pos, {name = CONTAMINATED_DIRT})
        if success then
            local timer = core.get_node_timer(pos)
            local timeout = mahiko_utils.random(CONTAMINATOR_PLACE_MIN, CONTAMINATOR_PLACE_MAX) / 10
            timer:start(timeout)
            return true
        end
    end,
})

mahiko_spells.registerSimpleSpell("molerat", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.EARTH, "Mole Rat"),
        "Left-click on an node: dig four blocks forwards.",
        "Right-click on a node: dig four blocks deep."
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
    _cooldown = 10,
    on_use = function(itemstack, user, pointed_thing)
        if pointed_thing.type ~= "node" then
            return
        end

        local start = pointed_thing.under
        local cDir = mahiko_utils.getCardinalDirection(user)
        if not cDir then
            return
        end
        local nodeDir = MOLERAT_DIRECTIONS[cDir]
        for i = 0, MOLERAT_HORIZ_DIST - 1 do
            local pos = start - nodeDir * i
            if mahiko_utils.isEarthNode(pos) then
                core.dig_node(pos)
            else
                break
            end
        end
        return true
    end,
    _on_rightclick = function(itemstack, user, pointed_thing)
        if pointed_thing.type ~= "node" then
            return
        end

        local start = pointed_thing.under
        for i = 0, MOLERAT_VERTI_DIST - 1 do
            local pos = start - vector.new(0, i, 0)
            if mahiko_utils.isEarthNode(pos) then
                core.dig_node(pos)
            else
                break
            end
        end
        return true
    end,
})

--[[
local doragateStep = function(self, dtime, moveresult)
    local object = self.object
    if not moveresult or not self._sender then
        return
    end
    for _, collision in pairs(moveresult.collisions) do
        local ctype = collision.type
        if ctype == "node" then
            local pos = collision.node_pos
            if mahiko_utils.isEarthNode(pos) and mahiko_utils.random(1, 10) == 1 then
                core.dig_node(pos)
            end
            object:remove()
            return
        end
        if ctype == "object" then
            local ref = collision.object
            local puncher = core.get_player_by_name(self._sender)
            if mahiko_utils.canPunch(ref, puncher) then
                mahiko_damage.punch(ref, puncher, 1, {
                    damage_groups = {fleshy = 8, choppy = 10},
                }, nil)
                ref:add_velocity({x = 0, y = 0.25, z = 0})
                object:remove()
                return
            end
        end
    end
    if self._velocity then
        object:set_velocity(self._velocity)
    end
end
]]

local function randomEarthNode(pool)
    pool = pool or {"default:stone", "default:cobble", "default:permafrost", "default:mossycobble", "default:dirt", "default:sand"}
    local index = mahiko_utils.random(#pool)
    return pool[index]
end

mahiko_spells.registerSimpleSpell("doragate", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.EARTH, "Doragate"),
        "Left-click: launch rocks as bullets."
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
    _cooldown = 10,
    on_use = function(itemstack, user, pointed_thing)
        local pos = user:get_pos()
        pos.y = pos.y + user:get_properties().eye_height

        local dir = user:get_look_dir()
        for i = 1, mahiko_utils.random(20, 30) do
            local newpos = vector.copy(pos) + mahiko_utils.offset(1)
            core.after(0.05 * i, function(newpos)
                local entity = core.add_entity(newpos, "mahiko_spells:doragate_node")
                if not entity then
                    return
                end

                local luaentity = entity:get_luaentity()
                luaentity:activate(dir, {name = randomEarthNode()})
                luaentity._sender = user:get_player_name()
            end, newpos)
        end
        return true
    end,
})

--[[ USE THIS IN THE FUTURE?
mahiko_spells.registerSimpleSpell("bargland", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.EARTH, "Bargland"),
        "Left-click: form a large wall from the ground."
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
})
]]