local Mail = {}
Mail.__index = Mail
-- Creates a new mail object
function Mail.new(world, x, y)
    local self = setmetatable({}, Mail)
    self.x = x
    self.y = y
    self.collected = false

    -- Collision
    self.collider = world:newRectangleCollider(x + 18, y + 25, 53, 38)
    self.collider:setType('static')
    self.collider:setCollisionClass('Mail')
    self.collider:setObject(self)

    return self
end

-- Collecting mail
function Mail:collect()
    self.collected = true
    self.collider:destroy()
end

-- Drawing the mail
function Mail:draw(image)
    if not self.collected then
        love.graphics.draw(image, self.x, self.y, 0, 0.25, 0.25)
    end
end

return Mail