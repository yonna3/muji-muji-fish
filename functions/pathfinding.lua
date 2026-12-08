
local Pathfinding = {}

Pathfinding.cellSize = 8

-- Builds a walkability grid using map dimensions and wall obstacles. 
function Pathfinding.createGrid(coral)
    local grid = {}

    local clearance = 30

    local cellSize = Pathfinding.cellSize
    local mapPixelWidth = gameMap.width * gameMap.tilewidth
    local mapPixelHeight = gameMap.height * gameMap.tileheight
    local gridColumns = math.ceil(mapPixelWidth / cellSize)
    local gridRows = math.ceil(mapPixelHeight / cellSize)

    for row = 1, gridRows do
        grid[row] = {}

        for column = 1, gridColumns do
            grid[row][column] = {
                walkable = true,
                g = 0,
                h = 0,
                f = 0,
                parent = nil,
                row = row,
                column = column
            }
        end
    end

    local wallsLayer = gameMap.layers["Walls"]

    if wallsLayer then
        for _, obj in ipairs(wallsLayer.objects) do
            local startColumn = math.floor((obj.x - clearance) / cellSize) + 1
            local startRow = math.floor((obj.y - clearance) / cellSize) + 1

            local endColumn = math.ceil((obj.x + obj.width + clearance) / cellSize)
            local endRow = math.ceil((obj.y + obj.height + clearance) / cellSize)

            for row = startRow, endRow do 
                for column = startColumn, endColumn do 
                    if grid[row] and grid[row][column] then
                        grid[row][column].walkable = false
                    end
                end
            end
        end
    end
    -- Add active coral as obstacles
    if coral then
        for _, obj in ipairs(coral.objects) do
            if obj.active then
                local startColumn = math.floor((obj.x - clearance) / cellSize) + 1
                local startRow = math.floor((obj.y - clearance) / cellSize) + 1

                local endColumn = math.ceil((obj.x + obj.width + clearance) / cellSize)
                local endRow = math.ceil((obj.y + obj.height + clearance) / cellSize)

                for row = startRow, endRow do
                    for column = startColumn, endColumn do
                        if grid[row] and grid[row][column] then
                            grid[row][column].walkable = false
                        end
                    end
                end
            end
        end
    end

    return grid
end

-- Converts pixel coordinates to grid coordinates based on the cell size.
function Pathfinding.getGridPosition(x, y)
    local columnPosition = math.floor(x / Pathfinding.cellSize) + 1
    local rowPosition = math.floor(y / Pathfinding.cellSize) + 1

    return columnPosition, rowPosition
end

-- Finds the nearest walkable grid cell when the target is blocked
function Pathfinding.getNearestWalkable(grid, col, row)
    if grid[row] and grid[row][col] and grid[row][col].walkable then
        return col, row
    end

    for radius = 1, 10 do
        for r = row - radius, row + radius do
            for c = col - radius, col + radius do
                if grid[r] and grid[r][c] and grid[r][c].walkable then
                    return c, r
                end
            end
        end
    end
    return col, row
end

-- Uses A* to find a path between two points on the grid, returning a list of nodes representing the path.
function Pathfinding.findPath(grid, startColumn, startRow, goalColumn, goalRow)
    startColumn, startRow = Pathfinding.getNearestWalkable(grid, startColumn, startRow)
    goalColumn, goalRow = Pathfinding.getNearestWalkable(grid, goalColumn, goalRow)
    if not grid[startRow] or not grid[startRow][startColumn] then
        return nil
    end
    if not grid[goalRow] or not grid[goalRow][goalColumn] then
        return nil
    end
    if not grid[startRow][startColumn].walkable then
        return nil
    end
    if not grid[goalRow][goalColumn].walkable then
        return nil
    end
    
    local openList = {}
    local closedList = {}

    -- Reset node costs and parents
    for row = 1, #grid do
        for column = 1, #grid[row] do
            local node = grid[row][column]

            node.g = math.huge
            node.h = 0
            node.f = math.huge
            node.parent = nil
        end
    end

    local startNode = grid[startRow][startColumn]

    table.insert(openList, startNode)

    startNode.g = 0
    startNode.h = math.abs(goalColumn - startColumn) +
                  math.abs(goalRow - startRow)
    startNode.f = startNode.g + startNode.h

    while #openList > 0 do
        local currentNode = openList[1]
        local currentIndex = 1

        for i, node in ipairs(openList) do
            if node.f < currentNode.f then
                currentNode = node
                currentIndex = i
            end
        end

        if currentNode.row == goalRow and currentNode.column == goalColumn then
            local path = {}
            local current = currentNode

            while current ~= nil do
                table.insert(path, current)
                current = current.parent
            end

            local reversedPath = {}

            for i = #path, 1, -1 do
                table.insert(reversedPath, path[i])
            end

            return reversedPath
        end

        table.remove(openList, currentIndex)
        table.insert(closedList, currentNode)

        local neighbors = {
            {row = 0, column = -1}, -- Left
            {row = 0, column = 1},  -- Right
            {row = -1, column = 0}, -- Up
            {row = 1, column = 0}   -- Down
        }
        
        -- Check each neighbor of the current node to find possible paths. 
        for _, direction in ipairs(neighbors) do
            local neighborRow = currentNode.row + direction.row
            local neighborColumn = currentNode.column + direction.column

            -- Check if neighbor is inside the grid
            if neighborRow >= 1 and neighborRow <= #grid and
            neighborColumn >= 1 and neighborColumn <= #grid[neighborRow] then

                local neighbor = grid[neighborRow][neighborColumn]

                -- Check if neighbor is walkable
                if neighbor.walkable then
                    local inClosedList = false

                    -- Check closed list
                    for _, closedNode in ipairs(closedList) do
                        if closedNode == neighbor then
                            inClosedList = true
                            break
                        end
                    end

                    if not inClosedList then
                        -- Calculate costs
                        local newG = currentNode.g + 1
                        local newH = math.abs(goalColumn - neighborColumn) +
                                     math.abs(goalRow - neighborRow)
                        local newF = newG + newH

                        local inOpenList = false

                        -- Check open list
                        for _, openNode in ipairs(openList) do
                            if openNode == neighbor then
                                inOpenList = true
                                break
                            end
                        end

                        if not inOpenList then
                            -- Add new neighbor
                            table.insert(openList, neighbor)

                            neighbor.g = newG
                            neighbor.h = newH
                            neighbor.f = newF
                            neighbor.parent = currentNode

                        elseif newG < neighbor.g then
                            -- Update existing neighbor if a better route is found
                            neighbor.g = newG
                            neighbor.h = newH
                            neighbor.f = newF
                            neighbor.parent = currentNode
                        end
                    end
                end
            end
        end
    end

    return nil -- No path found
end

return Pathfinding
