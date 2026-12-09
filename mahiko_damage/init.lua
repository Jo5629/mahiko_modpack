mahiko_damage = {}

local MP = core.get_modpath(core.get_current_modname())
dofile(MP .. "/api.lua")
--dofile(MP .. "/update_multipliers.lua")

mahiko_damage.multipliers = dofile(MP .. "/multiplier.lua")