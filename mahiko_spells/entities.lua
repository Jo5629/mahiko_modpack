local NODE_BOX_DEFAULT = {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}

local function registerNodeEntity(name, def)
    name = "mahiko_spells:" .. name

    def.visual = "node"
    def.node = {name = "air"}
    def.physical = true
    def.pointable = true
    def.static_save = false
    def.collisionbox = def.collisionbox or NODE_BOX_DEFAULT
    def.selectionbox = def.selectionbox or def.collisionbox
    def.visual_size = def.visual_size or {x = 1, y = 1}
    def.setNode = function(self, node)
        local def = core.registered_nodes[node.name]
        self.object:set_properties({
            node = node,
            glow = def.light_source,
        })
    end

    mahiko_entities.registerProjectile(name, def)
end

registerNodeEntity("node", {
    velocity = 30,
    lifetime = 3,
    activate = function(self, _, node)
        self:setNode(node)
    end,
})

registerNodeEntity("node_explosive", {
    velocity = 30,
    lifetime = 3,
    activate = function(self, _, node)
        self:setNode(node)
        self.object:set_acceleration(vector.new(0, -5, 0))
    end,
    onCollide = function(self, collision)
        local ctype = collision.type
        if ctype == "node" or ctype == "object" then
            self:explode(self.object:get_pos())
            return
        end
    end,
    deactivate = function(self)
        self:explode(self.object:get_pos())
    end,
    explode = function(self, pos)
        self.object:remove()
        mahiko_damage.explode(pos, {
            radius = 4,
        })
    end,
})

registerNodeEntity("doragate_node", {
    visual_size = {x = 0.45, y = 0.45},
    collisionbox = mahiko_utils.multTable(NODE_BOX_DEFAULT, 0.45),
    automatic_face_movement_dir = 180,
    velocity = 45,
    lifetime = 2,
    maintainVelocity = true,
    activate = function(self, _, node)
        self:setNode(node)
        self.object:set_acceleration(vector.new(0, -5, 0))
    end,
    onCollide = function(self, collision)
        local object = self.object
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
    end,
})

local ICE_NODE = mahiko_utils.firstExistingNode({"default:ice", "mcl_core:ice"})

registerNodeEntity("nepthear_ice", {
    visual_size = {x = 0.5, y = 0.5},
    collisionbox = mahiko_utils.multTable(NODE_BOX_DEFAULT, 0.5),
    automatic_face_movement_dir = 180,
    velocity = 40,
    lifetime = 1.25,
    maintainVelocity = true,
    activate = function(self)
        self:setNode({name = ICE_NODE})
    end,
    onCollide = function(self, collision)
        local object = self.object
        local ctype = collision.type
        if ctype == "node" then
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
    end,

})

local FIRE_NODE = mahiko_utils.firstExistingNode({"fire:basic_flame", "mcl_fire:fire"})

mahiko_entities.register("mahiko_spells:hot_streak", {
    initial_properties = {
        --physical = true,
        --collide_with_objects = false,
        visual = "sprite",
        textures = {"mahiko_spells_element_fire.png"},
        is_visible = false,
        static_save = false,
        collisionbox = {-0.3, -0.2, -0.3, 0.3, 0, 0.3},
    },
    lifetime = 6,
    timer = 0.1,
    onTimer = function(self)
        local object = self.object
        local attached = self.attached
        if not attached then
            object:remove()
            return
        end

        local player = core.get_player_by_name(attached)
        if not player then
            object:remove()
            return
        end

        local dir = player:get_look_dir()
        local ppos = player:get_pos()

        local offset = vector.multiply(dir, 3)
        offset.x = math.clamp(offset.x, -1, 1)
        offset.y = math.clamp(offset.y, -1, 1)
        offset.z = math.clamp(offset.z, -1, 1)

        local newpos = ppos - offset
        newpos.y = ppos.y + 0.15
        if core.get_node(newpos).name == "air" then
            core.place_node(newpos, {name = FIRE_NODE})
        end
    end,
})

mahiko_entities.registerProjectile("mahiko_spells:fireball", {
    initial_properties = {
        visual = "sprite",
        textures = {"mahiko_spells_fireball.png"},
        physical = true,
        pointable = true,
        static_save = false,
        collisionbox = {-0.2, -0.2, -0.2, 0.2, 0.2, 0.2},
        visual_size = {x = 1, y = 1},
    },
    velocity = 30,
    deactivate = function(self)
        self:explode(self.object:get_pos())
    end,
    onCollide = function(self, collision)
        local ctype = collision.type
        if ctype == "node" or ctype == "object" then
            self:explode(self.object:get_pos())
            return true
        end
    end,
    explode = function(self, pos)
        local sender = self.sender
        self.object:remove()
        mahiko_damage.explode(pos, {
            radius = 3,
            sender = sender or nil,
        })
    end,
})