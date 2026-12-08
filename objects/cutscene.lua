local Cutscene = {}

-- Creates and manages a sequence of cutscene panels
function Cutscene.new(images)
    local self = {}

    self.images = images
    self.currentPanel = 1
    self.active = false

    function self:start()
        self.currentPanel = 1
        self.active = true
    end

    function self:next()
        if self.currentPanel < #self.images then
            self.currentPanel = self.currentPanel + 1
        else
            self.active = false
        end
    end

    function self:draw()
        if self.active then
            local scene = self.images[self.currentPanel]

            love.graphics.setColor(1, 1, 1)

            love.graphics.draw(
                scene.image,
                scene.x,
                scene.y,
                0,
                scene.scale,
                scene.scale
            )
        end
    end

    return self
end

return Cutscene