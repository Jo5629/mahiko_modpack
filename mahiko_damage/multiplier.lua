local api = {}
local Builder = {}

function api.init(element)
    local o = Builder:new()
    o.element = element
    return o
end

function Builder:new()
    local o = {}

    setmetatable(o, self)
    self.__index = self
    return o
end

function Builder:punch(receiver, puncher, time_from_last_punch, tool_capabilities, dir)
    if not receiver or not puncher or not puncher:is_player() then
        return
    end

    local def = mahiko_damage.getMultiplier(puncher:get_player_name())
    if def then
        local element = def.element
        local mult = def.mult or 1
        if self.element == element then
            local damageGroups = tool_capabilities.damage_groups
            for gname, num in pairs(damageGroups) do
                local new = num * mult
                tool_capabilities.damage_groups[gname] = new
            end
            core.chat_send_all("MULTIPLIER USED! " .. tostring(mult))
        end
    end

    mahiko_damage.punch(receiver, puncher, time_from_last_punch, tool_capabilities, dir)
end

return api