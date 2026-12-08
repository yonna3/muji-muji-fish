local Mail = require 'objects.mail'
local Pathfinding = require 'functions.pathfinding'
local NPCFunctions = require 'functions.npc'
local MailFunctions = require 'functions.mail'
local Cutscene = require 'objects.cutscene'
local wf = require 'libraries/windfield'
local camera = require 'libraries/camera'
local anim8 = require 'libraries/anim8'
local sti = require 'libraries/sti'
local NPC = require 'libraries/npc'
local narrator = require 'libraries/narrator'
local UpdateFunctions = require 'functions.update'
local Coral = require 'objects.coral'
local Menu = require 'functions.menu'
local HelperNPC = require 'libraries.helperNPC'

-- =========================================
-- Game Variables
-- =========================================

-- Game state
local gameState = "menu"
local introState = "waiting"

-- Rival movement
local rivalTargetX = 970
local rivalSpeed = 100

-- Ending cutscene images
local endingImages = {}

-- Intro flop animation settings
local flopDuration = 0.35
local flopHeight = 20
local flopDistance = 25

-- Flop animation timers
local playerFlopTimer = 0
local rivalFlopTimer = 0
local rivalFlopStartTimer = 0
local rivalFlopDelay = 0.4

-- Starting positions at the dock
local playerDockStartX = 980
local playerDockStartY = 442
local rivalDockStartX = 965
local rivalDockStartY = 442

-- Current flop positions
local playerFlopX = playerDockStartX
local playerFlopY = playerDockStartY
local rivalFlopX = rivalDockStartX
local rivalFlopY = rivalDockStartY

-- Flop animation stages
local playerFlopStage = "down"
local rivalFlopStage = "waiting"

-- Intro jump destinations
local playerTargetX = 796
local playerTargetY = 631
local rivalJumpTargetX = 1080
local rivalJumpTargetY = 631
local jumpSpeed = 180

-- =========================================
-- Intro Sequence : flopMovement(), moveCharactersIntoPosition(), startJumpSequence()
-- =========================================

function flopMovement(dt, timer, currentX, currentY, targetX, targetY)

    local dx = targetX - currentX
    local dy = targetY - currentY

    local distance = math.sqrt(dx * dx + dy * dy)

    -- Already at the target
    if distance <= 1 then
        return targetX, targetY, true, 0, targetX, targetY
    end

    -- Calculate where this flop will land
    local step = math.min(flopDistance, distance)

    local landingX = currentX + (dx / distance) * step
    local landingY = currentY + (dy / distance) * step

    -- Animate the flop
    timer = math.min(timer + dt, flopDuration)

    local progress = timer / flopDuration

    local newX = currentX + (landingX - currentX) * progress
    local newY = currentY + (landingY - currentY) * progress

    -- Lift fish during the flop
    local jumpY = math.sin(progress * math.pi) * flopHeight
    newY = newY - jumpY

    local finished = progress >= 1

    return newX, newY, finished, timer, landingX, landingY
end

function moveCharactersIntoPosition(dt)

    player.collider:setCollisionClass('IntroPlayer')
    player.collider:setLinearVelocity(0, 0)

    -- PLAYER MOVEMENT
    if playerFlopStage ~= "done" then

        local targetX = playerDockStartX
        local targetY = playerTargetY

        if playerFlopStage == "right" then
            targetX = playerTargetX
        end

        local px, py, finished, newTimer, landX, landY =
            flopMovement(
                dt,
                playerFlopTimer,
                playerFlopX,
                playerFlopY,
                targetX,
                targetY
            )

        playerFlopTimer = newTimer
        player.collider:setPosition(px, py)

        if finished then
            playerFlopX = landX
            playerFlopY = landY
            playerFlopTimer = 0

            -- Only change stages when the target is reached
            if math.abs(playerFlopX - targetX) < 1
            and math.abs(playerFlopY - targetY) < 1 then

                if playerFlopStage == "down" then
                    playerFlopStage = "right"
                else
                    playerFlopStage = "done"
                end
            end
        end
    end

    -- RIVAL DELAY
    if rivalFlopStage == "waiting" then
        rivalFlopStartTimer = rivalFlopStartTimer + dt

        if rivalFlopStartTimer >= rivalFlopDelay then
            rivalFlopStage = "down"
        end
    end

    -- RIVAL MOVEMENT
    if rivalFlopStage ~= "waiting" and rivalFlopStage ~= "done" then


        local targetX = rivalDockStartX
        local targetY = rivalJumpTargetY

        if rivalFlopStage == "right" then
            targetX = rivalJumpTargetX
        end

        local rx, ry, finished, newTimer, landX, landY =
            flopMovement(
                dt,
                rivalFlopTimer,
                rivalFlopX,
                rivalFlopY,
                targetX,
                targetY
            )

        rivalFlopTimer = newTimer
        rivalNPC.x = rx
        rivalNPC.y = ry

        if finished then
            rivalFlopX = landX
            rivalFlopY = landY
            rivalFlopTimer = 0

            -- Only change stages when the target is reached
            if math.abs(rivalFlopX - targetX) < 1
            and math.abs(rivalFlopY - targetY) < 1 then

                if rivalFlopStage == "down" then
                    rivalFlopStage = "right"
                else
                    rivalFlopStage = "done"
                end
            end
        end
    end

    -- BOTH FISH FINISHED
    if playerFlopStage == "done"
    and rivalFlopStage == "done" then
        return "jumping"
    end

    return "positioning"
end

function startJumpSequence(dt)
    if not player.isJumping then 
        player.collider:setCollisionClass('IntroPlayer')
        player.isJumping = true

        player.anim = player.animations.down
        player.anim:gotoFrame(1)

        rivalNPC.anim = rivalNPC.animations.down
        rivalNPC.anim:gotoFrame(1)
    end

    player.collider:setLinearVelocity(0, 0)

    -- Update both animations
    player.animations.down:update(dt)
    rivalNPC.anim:update(dt)

    -- Get current positions
    local px = player.collider:getX()
    local py = player.collider:getY()

    -- Move both characters downward
    local newPlayerY = py + jumpSpeed * dt
    local newRivalY = rivalNPC.y + jumpSpeed * dt

    player.collider:setPosition(px, newPlayerY)
    rivalNPC.y = newRivalY

    -- Check if both reached the water
    if newPlayerY >= playerTargetY + 700
    and newRivalY >= rivalJumpTargetY + 600 then

        player.collider:setCollisionClass('Player')
        player.isJumping = false

        MailFunctions.findNearestMail(rivalNPC)

        return "racing"
    end

    return "jumping"
end

-- =========================================
-- Initialization: love.load(), resetGame(), createWorld(), loadMap()
-- =========================================

function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    
    createWorld()
    loadMap()
    createPlayer()
    createWalls()
    coral = Coral.new(world, gameMap)
    createMail()
    createNPCs()
    createDialogue()
    createCutscenes()
    Menu.load()
    grid = Pathfinding.createGrid(coral)

    interactionMessage = ""
    messageTimer = 0
    interactRange = 80
    nearbyNPC = nil
end

function resetGame()
    -- Reset game state
    gameState = "menu"
    introState = "waiting"

    -- Reset rival entrance
    rivalTargetX = 970

    -- Reset flop stages
    playerFlopStage = "down"
    rivalFlopStage = "waiting"

    -- Reset flop timers
    playerFlopTimer = 0
    rivalFlopTimer = 0
    rivalFlopStartTimer = 0

    -- Reset flop positions
    playerFlopX = playerDockStartX
    playerFlopY = playerDockStartY

    rivalFlopX = rivalDockStartX
    rivalFlopY = rivalDockStartY

    -- Recreate game objects
    createWorld()
    loadMap()
    createPlayer()
    player.isJumping = false

    createWalls()
    coral = Coral.new(world, gameMap)
    createMail()
    createNPCs()
    createDialogue()
    createCutscenes()

    -- Recreate pathfinding grid
    grid = Pathfinding.createGrid(coral)

    -- Reset interaction messages
    messageTimer = 0
    interactionMessage = ""
    nearbyNPC = nil
end

function createWorld()
    world = wf.newWorld(0, 0)

    world:addCollisionClass('Button')
    world:addCollisionClass('Player')
    world:addCollisionClass('Mail')
    world:addCollisionClass('Wall')

    -- Add IntroPlayer after Wall exists
    world:addCollisionClass('IntroPlayer', {
        ignores = {'Wall'}
    })
end

function loadMap()
    cam = camera()
    gameMap = sti('map/underwaterMap1.lua')
end

-- =========================================
-- Object Creation: createPlayer(), createWalls(), createMail(),
--                  createNPCs(), createDialogue(), createCutscenes()
-- =========================================

function createPlayer()
    player = {}
    player.dir = "down"
    player.jumpOffset = 0
    player.x = 260
    player.y = 224
    player.offsetX = 50
    player.offsetY = 30
    player.normalSpeed = 300
    player.boostSpeed = 500
    player.boostDuration = 0.4
    player.boostTimer = 0
    player.boostCooldown = 1.5
    player.cooldownTimer = 0
    player.speed = player.normalSpeed
    player.collider = world:newCircleCollider(player.x + player.offsetX, player.y + player.offsetY, 20)
    player.collider:setCollisionClass('Player')
    player.collider:setFixedRotation(true)

    player.spriteSheet = love.graphics.newImage("sprites/fish_player_sheet.png")
    player.grid = anim8.newGrid(32,40,player.spriteSheet:getWidth(), player.spriteSheet:getHeight())

    player.animations = {}
    player.animations.down = anim8.newAnimation(player.grid('1-7', 1), 0.2)
    player.animations.left = anim8.newAnimation(player.grid('1-7', 7), 0.2)
    player.animations.right = anim8.newAnimation(player.grid('1-7', 3), 0.2)
    player.animations.up = anim8.newAnimation(player.grid('1-7', 5), 0.2)

    player.anim = player.animations.left
end

function createWalls()
    local wallList = {}

    for i, obj in pairs(gameMap.layers["Walls"].objects) do

        if obj.width > 0 and obj.height > 0 then

            local wall = world:newRectangleCollider(
                obj.x, obj.y, obj.width, obj.height
            )

            wall:setType('static')
            wall:setCollisionClass('Wall')

            table.insert(wallList, wall)

        end
    end

    walls = wallList
end

function createMail()
    mailImage = love.graphics.newImage("sprites/mail.png")

    mails = {}
    playerMail = 0
    npcMail = 0
    winnerMessage = ""
    gameOver = false

    table.insert(mails, Mail.new(world, 110, 1071))
    table.insert(mails, Mail.new(world, 362, 1599))
    table.insert(mails, Mail.new(world, 1365, 2228))
    table.insert(mails, Mail.new(world, 895, 2744))
    table.insert(mails, Mail.new(world, 1737, 1531))
end

function createNPCs()
    myNPC = HelperNPC.new('sprites/player-sheet.png', 958, 353, 80, 0)
    rivalNPC = NPC.new('sprites/fish_rival_sheet.png',love.graphics.getWidth() + 400, 367, 0, 80)
    rivalNPC.normalSpeed = 100
    rivalNPC.speed = rivalNPC.normalSpeed
    rivalNPC.state = "introWaiting"
end

function createDialogue()
    narrator:init()

    narrator.onComplete = function(npc)
        if npc == myNPC then
            introState = "helperDone"

        elseif npc == rivalNPC then

            rivalFlopStartTimer = 0

            playerFlopStage = "down"
            rivalFlopStage = "waiting"

            -- Reset flop timers
            playerFlopTimer = 0
            rivalFlopTimer = 0

            -- Reset landing positions
            playerFlopX = playerDockStartX
            playerFlopY = playerDockStartY

            rivalFlopX = rivalDockStartX
            rivalFlopY = rivalDockStartY

            -- Place both fish at the dock entrance
            player.collider:setPosition(
                playerDockStartX,
                playerDockStartY
            )

            rivalNPC.x = rivalDockStartX
            rivalNPC.y = rivalDockStartY

            introState = "positioning"
        end
    end

    characterHelper = narrator:newCharacter("Helper", "sprites/helperNpc.png")
    narrator:bindNPC(myNPC, characterHelper, "HelperIntro")

    characterRival = narrator:newCharacter("Rival", "sprites/rivalFishIcon.png")
    narrator:bindNPC(rivalNPC, characterRival, "RivalIntro")
end

function createCutscenes()
    local images = {
        {image = love.graphics.newImage("sprites/cutscenes/ending_one.png"), x = 0, y = 0, scale = 1},
        {image = love.graphics.newImage("sprites/cutscenes/Ending_2.png"), x = -25, y = 0, scale = 1.5},
        {image = love.graphics.newImage("sprites/cutscenes/ending_three.png"), x = -25, y = 0, scale = 1.5},
        {image = love.graphics.newImage("sprites/cutscenes/ending_four.png"), x = 0, y = 0, scale = 1},
        {image = love.graphics.newImage("sprites/cutscenes/ending_five_one.png"), x = 0, y = 0, scale = 1},
        {image = love.graphics.newImage("sprites/cutscenes/ending_five_two.png"), x = 0, y = 0, scale = 1}
    }

    endingImages = images
    cutscene = Cutscene.new(images)
end

-- =========================================
-- Game Logic: findNearestNPC(), startEndingCutscene(), checkGameOver()
-- =========================================

function findNearestNPC()
    local closest, closestDist = nil, interactRange

    for _, npc in ipairs(narrator._boundNPCs) do

        -- Only allow interaction with the helper
        if npc ~= rivalNPC then
            local dx = npc.x - player.x
            local dy = npc.y - player.y

            local dist = math.sqrt(dx * dx + dy * dy)

            if dist <= closestDist then
                closest = npc
                closestDist = dist
            end
        end
    end

    return closest
end

function startEndingCutscene()
    local scenes = {
        endingImages[1],
        endingImages[2],
        endingImages[3],
        endingImages[4]
    }
    
    if playerMail > npcMail then
        -- Player wins
        table.insert(scenes, endingImages[5])

    elseif npcMail > playerMail then
        -- Rival wins
        table.insert(scenes, endingImages[6])

    end

    cutscene.images = scenes
    cutscene:start()
end

function checkGameOver()

    local remainingMail = 0

    for _, mail in ipairs(mails) do
        if not mail.collected then
            remainingMail = remainingMail + 1
        end
    end

    if remainingMail == 0 and not gameOver then

        gameOver = true

        if playerMail > npcMail then
            winnerMessage = "You Win!"

        elseif npcMail > playerMail then
            winnerMessage = "Rival Wins!"

        else
            winnerMessage = "It's a Tie!"
        end

        startEndingCutscene()

    end
end

-- =========================================
-- Update: love.update(dt)
-- =========================================

function love.update(dt)

    local dialogOpen = narrator:isOpen()
    narrator:update(dt)

    if gameState == "menu" then
        return
    end
    
    -- Update intro sequence
    introState = UpdateFunctions.updateIntro(dt,introState,rivalNPC,rivalSpeed,rivalTargetX,narrator,moveCharactersIntoPosition,startJumpSequence)
    -- Update rival during race
    UpdateFunctions.updateRace(dt, introState, rivalNPC, mails, MailFunctions, NPCFunctions)
    -- Update player movement
    UpdateFunctions.updatePlayer( dt, dialogOpen,introState,player, checkGameOver)
    -- Update physics and player coordinates
    UpdateFunctions.updateWorld( dt,world, player)
    -- Update camera
    UpdateFunctions.updateCamera( cam, player, gameMap)
    -- Update NPCs and interaction detection
    nearbyNPC = UpdateFunctions.updateNPCs(dt,  dialogOpen,  myNPC, findNearestNPC )
    -- Update interaction message timer
    messageTimer, interactionMessage = UpdateFunctions.updateMessageTimer(  dt,  messageTimer,  interactionMessage)

end
 
-- =========================================
-- Drawing: love.draw(), drawInteractionPrompt(npc)
-- =========================================

function drawInteractionPrompt(npc)
    love.graphics.setColor(1,1,1)
    love.graphics.print("Press E", npc.x - 25, npc.y - 25)
end

function love.draw()
    if cutscene.active then
        cutscene:draw()
        return
    end

    if gameState == "menu" then
        Menu.draw()
        return
    end

    cam:attach()
        gameMap:drawLayer(gameMap.layers["Ground"])
        gameMap:drawLayer(gameMap.layers["DecorativeShells"])
        gameMap:drawLayer(gameMap.layers["DecorativeCoral"])
        gameMap:drawLayer(gameMap.layers["RockWalls"])
        gameMap:drawLayer(gameMap.layers["Nature"])
        for _, mail in ipairs(mails) do
            if not mail.collected then
                mail:draw(mailImage)
            end
        end

        if introState ~= "jumping" then
            player.anim:draw(player.spriteSheet, player.x, player.y + player.jumpOffset, nil, 4, nil, 4, 9)
            myNPC:draw()

            if introState ~= "waiting" and introState ~= "helperDone" then
                rivalNPC:draw()
            end
        end
        
        
        gameMap:drawLayer(gameMap.layers["RockWallsAfter"])
        gameMap:drawLayer(gameMap.layers["NatureAfter"])
        gameMap:drawLayer(gameMap.layers["BreakableCoral"])

        if introState == "jumping" then
            player.anim:draw(player.spriteSheet, player.x, player.y + player.jumpOffset, nil, 4, nil, 4, 9)
            rivalNPC:draw()
        end


        if nearbyNPC then
            drawInteractionPrompt(nearbyNPC)
        end
    cam:detach()

    love.graphics.print("Player Mail: " .. playerMail, 10, 60)
    love.graphics.print("NPC Mail: " .. npcMail, 10, 80)

    love.graphics.setColor(1, 1, 1)
    love.graphics.print(interactionMessage, 10, 40)
    
    if gameOver then
        local screenWidth = love.graphics.getWidth()
        local screenHeight = love.graphics.getHeight()
        love.graphics.rectangle("fill", screenWidth / 2 - 150, screenHeight / 2 - 60, 300, 120)
        love.graphics.setColor(0,0,0)
        love.graphics.printf(winnerMessage, screenWidth / 2 - 140, screenHeight / 2 - 15, 280, "center")
        love.graphics.setColor(1, 1, 1)
    end
    narrator:draw()
end

-- =========================================
-- Input: love.keypressed(key)
-- =========================================

function love.keypressed(key)
    if key == "lshift" or key == "rshift" then

        if player.cooldownTimer <= 0 then
            player.boostTimer = player.boostDuration
            player.cooldownTimer = player.boostCooldown
        end

        local broken = coral:breakNearby(
            player.collider:getX(),
            player.collider:getY()
        )

        if broken then
            grid = Pathfinding.createGrid(coral)
        end
    end
    -- Start or advance cutscene
    if cutscene.active then
        if key == "space" or key == "return" then
            cutscene:next()

            if not cutscene.active then
                resetGame()
            end
        end

        return
    end

    if gameState == "menu" then

        local action = Menu.keypressed(key)

        if action == "play" then
            gameState = "playing"
        end

        return
    end

    if key == "escape" then
        love.event.quit()
    end

    if key == "space" then
        local qx, qy = player.collider:getPosition()
        local offset = 24

        if player.dir == "left" then
            qx = qx - offset
        elseif player.dir == "right" then
            qx = qx + offset
        elseif player.dir == "up" then
            qy = qy - offset
        elseif player.dir == "down" then
            qy = qy + offset
        end

        local colliderFoundMail = world:queryCircleArea(qx, qy, 16, {'Mail'})

        if #colliderFoundMail > 0 then
            local hitCollider = colliderFoundMail[1]
            local mail = hitCollider:getObject()

            if mail and not mail.collected then
                MailFunctions.collectMail(mail, "player")

                interactionMessage = "Collected mail!"
                messageTimer = 2
            end
        end
    end

    if narrator:isOpen() then
        if key == "space" or key == "return" then
            narrator:onAction()
        elseif key == "w" then
            narrator:prevOption()
        elseif key == "s" then
            narrator:nextOption()
        end
    else
        if key == "e" and nearbyNPC then
            narrator:startScript(nearbyNPC)
        end
    end
end