function mahiko_entities.register(name, def)
    def.static_save = false
    def.lifetime = def.lifetime or 3

    if def.timer then
        def.elapsed = 0
        def.onTimer = def.onTimer or function(...) end
    end

    def.activate = def.activate or function(...) end
    def.deactivate = def.deactivate or function(...) end
    def.onCollide = def.onCollide or function(...) end
    def.on_step = function(self, dtime, moveresult)
        self.lifetime = self.lifetime - dtime
        if self.lifetime <= 0 then
            if not self:deactivate() then
                self.object:remove()
            end
            return
        end
        if self.step and self:step(dtime, moveresult) then
            return
        end
        if self.timer then
            self.elapsed = self.elapsed + dtime
            if self.elapsed >= self.timer then
                self:onTimer(self.elapsed, moveresult)
                self.elapsed = 0
            end
        end
        if moveresult then
            for _, collision in pairs(moveresult.collisions) do
                if self:onCollide(collision) then
                    return
                end
            end
        end
    end

    core.register_entity(":" .. name, def)
end

function mahiko_entities.registerProjectile(name, def)
    def.velocity = def.velocity or 8
    def.maintainVelocity = def.maintainVelocity or false
    def.rotate = def.rotate or false

    local newdef = table.copy(def)
    newdef.activate = function(self, dir, ...)
        local object = self.object
        local velocity = vector.multiply(dir, self.velocity)

        object:set_velocity(velocity)
        if self.rotate then
            local rotated = vector.rotate_around_axis(dir, vector.new(0, 1, 0), math.rad(-90))
            local rotation = vector.dir_to_rotation(rotated)
            rotation.x, rotation.z = 0, 0
            object:set_rotation(rotation)
        end

        if def.activate then
            def.activate(self, dir, ...)
        end

        if self.maintainVelocity then
            self._velocity = velocity
            local oldStep = self.step or function(...) end
            self.step = function(self, ...)
                self.object:set_velocity(self._velocity)
                return oldStep(self, ...)
            end
        end
    end

    mahiko_entities.register(name, newdef)
end