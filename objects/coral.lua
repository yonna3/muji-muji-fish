local Coral = {}

-- Creates breakable coral objects and their collision boundaries
function Coral.new(world, gameMap)
    local self = {}
    self.objects = {}
    self.gameMap = gameMap
    self.tileLayer = gameMap.layers["BreakableCoral"]

    local shapes = gameMap.layers["BreakingShapes"].objects
    -- Creates static colliders for each breakable shape in the "BreakingShapes" layer of the map
    for i, shape in ipairs(shapes) do 
        local coral = {}
        coral.active = true
        coral.x = shape.x
        coral.y = shape.y
        coral.width = shape.width
        coral.height = shape.height

        if coral.width > 0 and coral.height > 0 then
            coral.collider = world:newRectangleCollider(
                coral.x,
                coral.y,
                coral.width,
                coral.height
            )

            coral.collider:setType("static")
            coral.collider:setCollisionClass("Wall")

            table.insert(self.objects, coral)
        else
            print("Invalid coral shape:", i, coral.x, coral.y, coral.width, coral.height)
        end
    end

    -- Removes the coral's visual tiles from the map once it is broken. 
    function self:removeTiles(coral)
        local buffer = 32

        local startColumn = math.floor((coral.x - buffer) / 32) + 1
        local startRow = math.floor((coral.y - buffer) / 32) + 1

        local endColumn = math.floor((coral.x + coral.width + buffer) / 32) + 1
        local endRow = math.floor((coral.y + coral.height + buffer) / 32) + 1

        for row = startRow, endRow do
            for column = startColumn, endColumn do
                self.tileLayer.data[row][column] = nil
            end
        end

        -- Rebuild the visual tile layer
        self.gameMap:setSpriteBatches(self.tileLayer)
    end

    -- Checks if the player is close enough to break any coral objects
    function self:breakNearby(playerX, playerY)
        for _, coral in ipairs(self.objects) do 
            if coral.active then
                local closestX = math.max(coral.x, math.min(playerX, coral.x + coral.width))
                local closestY = math.max(coral.y, math.min(playerY, coral.y + coral.height))

                local distance = math.sqrt(
                    (playerX - closestX)^2 +
                    (playerY - closestY)^2
                )

                if distance < 60 then
                    coral.collider:destroy()
                    coral.active = false
                    self:removeTiles(coral)
                    return true
                end
            end
        end
        return false
    end
    return self
end

return Coral