local NPCFunctions = {}
local Pathfinding = require 'functions.pathfinding'

function NPCFunctions.setNPCTarget(npc, targetX, targetY)
    npc.targetX = targetX
    npc.targetY = targetY

    local startColumn, startRow = Pathfinding.getGridPosition(npc.x, npc.y)

    local goalColumn, goalRow = Pathfinding.getGridPosition(targetX, targetY)

    npc.path =  Pathfinding.findPath(grid, startColumn, startRow, goalColumn, goalRow)

    if npc.path then
        npc.pathIndex = 2
        npc:faceTarget()
        npc.state = "moving"
    else
        NPCFunctions.stopNPC(npc)
    end
end

function NPCFunctions.stopNPC(npc)
    npc.state = "paused"
    npc.anim:gotoFrame(2)
    npc.path = nil
    npc.pathIndex = 1
    npc.clearPathCount = 0
end

function NPCFunctions.moveNPCto(npc, dt)
    if npc.state ~= "moving" then
        return
    end

    if npc.pathIndex > #npc.path then
        NPCFunctions.stopNPC(npc)
        return
    end

    local node = npc.path[npc.pathIndex]

    local waypointX
    local waypointY

    if npc.pathIndex == #npc.path then
        waypointX = npc.targetX
        waypointY = npc.targetY
    else
        waypointX = (node.column - 0.5) * Pathfinding.cellSize
        waypointY = (node.row - 0.5) * Pathfinding.cellSize
    end

    local dx = waypointX - npc.x
    local dy = waypointY - npc.y

    local distance = math.sqrt(dx * dx + dy * dy)

    if distance < 5 then
        npc.x = waypointX
        npc.y = waypointY
        npc.pathIndex = npc.pathIndex + 1
        return
    end

    local vx = dx / distance
    local vy = dy / distance

    local speed = npc.speed or 120

    if math.abs(dx) > math.abs(dy) then
        if dx > 0 then 
            npc.anim = npc.animations.right
        else
            npc.anim = npc.animations.left
        end
    else
        if dy > 0 then
            npc.anim = npc.animations.down
        else
            npc.anim = npc.animations.up
        end
    end

    local moveDistance = math.min(speed * dt, distance)

    npc.x = npc.x + vx * moveDistance
    npc.y = npc.y + vy * moveDistance

    npc.anim:update(dt)
end

return NPCFunctions