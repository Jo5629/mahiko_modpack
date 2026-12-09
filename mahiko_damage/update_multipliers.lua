local INTERVAL = 0.25
local HOTBAR_SIZE = 8
local MULTIPLIERS = {
    [3] = 1.5,
    [4] = 2,
    [5] = 3,
}
local MAX_SLOT = 5
local MIN_MULT = 1
local MAX_MULT = MULTIPLIERS[MAX_SLOT]

local function countSpells(player)
    local inv = player:get_inventory()
    local list = inv:get_list("main")

    local spellCounts = {}
    for i = 1, HOTBAR_SIZE do
        local item = list[i]
        if item:is_empty() then
            goto continue
        end

        local groupID = core.get_item_group(item:get_name(), "mahiko_element")
        if groupID > 0 then
            if not spellCounts[groupID] then
                spellCounts[groupID] = 0
            end
            spellCounts[groupID] = spellCounts[groupID] + 1
        end
        ::continue::
    end

    local biggestI = 0
    local biggest = 0
    for i, count in pairs(spellCounts) do
        if count > biggest then
            biggestI = i
            biggest = count
        end
    end

    local mult = MIN_MULT
    if MULTIPLIERS[biggest] then
        mult = MULTIPLIERS[biggest]
    elseif biggest > MAX_SLOT then
        mult = MAX_MULT
    end

    mahiko_damage.setMultiplier(player:get_player_name(), {
        element = biggestI,
        mult = mult,
    })
end

local timer = 0
core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < INTERVAL then
        return
    end
    timer = 0

    for _, player in pairs(core.get_connected_players()) do
        countSpells(player)
    end
end)