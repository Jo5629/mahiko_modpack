# Mahiko Modpack API

## `mahiko_cooldowns`

To create a cooldown object, call `mahiko_cooldowns.init()`.

For the sake of brevity, the object returned will be called `CooldownHandler`.

Methods:

- `CooldownHandler:start(name, num, params)`
  - `name`: string that specifies the timer's name
  - `num`: float that specifies how long the timer will last
  - `params`: table. Custom parameters are allowed, but some names can be used for special functions
    - `cancel = function(name, params)`
    - `step = function(name, dtime, params)`
    - `finish = function(name, params)`
- `CooldownHandler:stop(name)`
  - If `finish` was specified when starting the timer, that function will trigger
- `CooldownHandler:cancel(name)`
  - If `cancel` was specified when starting the timer, that function will trigger
- `CooldownHandler:set(name, num)`
  - Sets a timer with `name` to `num` seconds before finishing
  - If timer does not exist, may cause unwanted functionality
- `CooldownHandler:get(name)`
  - Attempts to return how long a timer with `name` has left
  - May return `nil`
- `CooldownHandler:exists(name)`
  - Checks if a timer with `name` exists
- `CooldownHandler:update(dtime, step)`
- `CooldownHandler:clearCachedTimers()`
  - Clear all timers ready to be removed
  - If `finish` was specified in the parameters, that function will trigger
- `CooldownHandler:iterate(func)`
  - `func = function(name, timeLeft, params)`
- `CooldownHandler:new()`
  - Builder function
  - Not meant to be called directly by a mod

``` lua
local cooldownObj = mahiko_cooldowns.init()
core.register_globalstep(function(dtime)
    cooldownObj:update(dtime, step)
    --cooldownObj:iterate()
    cooldownObj:clearCachedTimers()
end)
```

## `mahiko_crafting`

Only one craft can be registered per spell, and groups of nodes (ex. `group:wood`) are not supported yet.

- `mahiko_crafting.registerCraft(def)`
  - `def`: a table; functions just like the `shapeless` craft if you use `core.register_craft`
- `mahiko_crafting.getRecipe(name)`
  - `name`: an itemname
  - Attempts to get the recipe of `name`
- `mahiko_crafting.hasNeededItems(name, inv, listname)`
  - `name`: an itemname
  - `inv`: an InvRef
  - `listname`: a string pointing to a valid list in `inv`
  - Attempts to check if the `listname` has the items needed to craft `name`

## `mahiko_damage`

- `mahiko_damage.getMultiplier(name)`
  - `name`: a playername
  - May return `nil`
  - Attempts to get the multiplier of player with name `name`
  - Function is not ready for use (yet)
- `mahiko_damage.setMultiplier(name, def)`
  - Function is not ready for use (yet)
- `mahiko_damage.clearMultiplier(name)`
  - Function is not ready for use (yet)
- `mahiko_damage.punch(receiver, puncher, time_from_last_punch, tool_capabilities, dir)`
  - Custom damage function
  - Redefine this if you want custom damage on a per spell basis
  - Inputs function just like `receiver:(puncher, time_from_last_punch, tool_capabilities, dir)`
- `mahiko_damage.explode(pos, def)`

## `mahiko_entities`

- `mahiko_entities.register(name, def)`
- `mahiko_entities.registerProjectile(name, def)`

## `mahiko_spells`

- `mahiko_spells.registerCategory(name)`
- `mahiko_spells.getAllCategories()`
- `mahiko_spells.getSpellsInCategory(i)`
- `mahiko_spells.intFromCategory(name)`
- `mahiko_spells.categoryFromInt(name)`

### Registering Spells

When registering a spell, there are two types: simple and fancy.

- Simple: use the spell, and it goes straight to a cooldown
- Fancy: use the spell, and it activates for a period of time, then has a cooldown

While some of their parameters are identical, there are some key differences you should take note of.

- `mahiko_spells.registerSimpleSpell(name, def)`
- `mahiko_spells.registerFancySpell(name, def)`

``` lua
local COLORS = mahiko_spells.COLORS
local COLORIZE = core.colorize
local ELEMENT_INT = mahiko_spells.intFromCategory("wind")
local DEFAULT_SPELL_ICON = "mahiko_spells_element_wind.png"
local GRAVITY_WEIGHTLESSNESS = 0.2
local PROPULSION_MULT = 15
local PROPULSION_VELOCITY_Y = 5

local function setGravity(name, num)
    local player = core.get_player_by_name(name)
    if player then
        player:set_physics_override({
            gravity = num,
        })
    end
end

mahiko_spells.registerFancySpell("weightlessness", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.WIND, "Weightlessness"),
        "Left-click: zero gravity for 12 seconds.",
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
    _use_duration = 12,
    _cooldown = 20,
    on_use = function(itemstack, user, pointed_thing)
        user:set_velocity({x = 0, y = 0, z = 0})
        user:set_physics_override({
            gravity = GRAVITY_WEIGHTLESSNESS,
        })
        return true
    end,
    _on_finish = function(id, params)
        if params.mode == "down" then
            setGravity(params.pname, 1)
        end
    end,
    _on_cancel = function(id, params)
        setGravity(params.pname, 1)
    end,
})

mahiko_spells.registerSimpleSpell("propulsion", {
    groups = {mahiko_element = ELEMENT_INT},
    description = table.concat({
        COLORIZE(COLORS.WIND, "Propulsion"),
        "Left-click: Dash",
        "Right-click: High Jump",
    }, "\n"),
    inventory_image = DEFAULT_SPELL_ICON,
    _cooldown = 5,
    on_use = function(itemstack, user, pointed_thing)
        local dir = user:get_look_dir()
        local velocity = vector.multiply(dir, PROPULSION_MULT)
        velocity.y = PROPULSION_VELOCITY_Y
        user:add_velocity(velocity)
        return true
    end,
    _on_rightclick = function(stack, user, pointed_thing)
        user:add_velocity({x = 0, y = PROPULSION_MULT, z = 0})
        return true
    end
})
```

### Updating Wear of Spells

- `mahiko_spells.update_wear.findOrAssignID(itemstack)`
- `mahiko_spells.update_wear.startUpdate(pname, stack, time, params)`

## `mahiko_utils`

- `mahiko_utils.getNodes(player, pos, w, h, offsetFunc)`
- `mahiko_utils.inWater(pos)`
- `mahiko_utils.raycastOnContact(user, func)`
  - Will be updated to be able to pass custom `range` and `density` parameters
- `mahiko_utils.random(min, max)`
- `mahiko_utils.offset(spread, precision)`
- `mahiko_utils.multTable(t, n)`
- `mahiko_utils.canPunch(receiver, puncher)`
  - Can be defined by other mods
- `mahiko_utils.getCardinalDirection(player)`
- `mahiko_utils.placeNode(pos, node, placer)`
- `mahiko_utils.firstExistingNode(t)`
- `mahiko_utils.getGameID()`
- `mahiko_utils.isEarthNode(pos)`
