local MailFunctions = {}
local Pathfinding = require 'functions.pathfinding'

function MailFunctions.collectMail(mail, collector)
    if not mail.collected then
        mail:collect()

        if collector == "player" then
            playerMail = playerMail + 1
        elseif collector == "npc" then
            npcMail = npcMail + 1
        end
    end
end

function MailFunctions.findNearestMail(npc)
    local nearestMail = nil
    local shortestPath = nil
    local minPathLen = math.huge

    local startCol, startRow = Pathfinding.getGridPosition(npc.x, npc.y)

    for _, mail in ipairs(mails) do
        if not mail.collected then
            local goalCol, goalRow = Pathfinding.getGridPosition(mail.x, mail.y)
            local path = Pathfinding.findPath(grid, startCol, startRow, goalCol, goalRow)

            if path ~= nil and #path < minPathLen then
                minPathLen = #path
                nearestMail = mail
                shortestPath = path
            end
        end
    end

    if nearestMail ~= nil then
        npc.targetX = nearestMail.x
        npc.targetY = nearestMail.y
        npc.path = shortestPath
        npc.pathIndex = 1
        npc:faceTarget()
        npc.state = "moving"
    else
        npc.path = nil
        npc.pathIndex = 1
        npc.state = "idle"
    end
end

return MailFunctions