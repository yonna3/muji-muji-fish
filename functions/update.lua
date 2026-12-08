local UpdateFunctions = {}

-- Handles the update logic for the intro sequence, including moving the rival NPC and starting dialogue.
function UpdateFunctions.updateIntro(dt, introState, rivalNPC, rivalSpeed, rivalTargetX, narrator, moveCharactersIntoPosition, startJumpSequence)
    if introState == "helperDone" then
        introState = "rivalEntering"
    end

    if introState == "rivalEntering" then
        rivalNPC.x = rivalNPC.x - rivalSpeed * dt

        rivalNPC.anim = rivalNPC.animations.left
        rivalNPC.anim:update(dt)

        if rivalNPC.x <= rivalTargetX then
            rivalNPC.x = rivalTargetX
            introState = "rivalTalking"
            rivalNPC.state = "introWaiting"
            rivalNPC.anim:gotoFrame(2)
            narrator:startScript(rivalNPC)
        end
    end

    if introState == "positioning" then
        introState = moveCharactersIntoPosition(dt)
    end

    if introState == "jumping" then
        introState = startJumpSequence(dt)
    end

    return introState
end

-- Updates the game state during the race, including moving the rival NPC and checking for mail collection.
function UpdateFunctions.updateRace(dt, introState, rivalNPC, mails, MailFunctions, NPCFunctions)
    if introState == "racing" then

        NPCFunctions.moveNPCto(rivalNPC, dt)

        for _, mail in ipairs(mails) do
            if mail.collected == false then
                local dx = mail.x - rivalNPC.x
                local dy = mail.y - rivalNPC.y

                if (dx * dx + dy * dy) <= (24 * 24) then
                    MailFunctions.collectMail(mail, "npc")
                    MailFunctions.findNearestMail(rivalNPC)
                    break
                end
            end
        end
    end
end

-- Handles player movement, including speed boosts, cooldowns, and animation updates based on input.
function UpdateFunctions.updatePlayer(dt, dialogOpen, introState, player, checkGameOver)
    -- Boost duration
    if player.boostTimer > 0 then
        player.boostTimer = player.boostTimer - dt
        player.speed = player.boostSpeed
    else
        player.boostTimer = 0
        player.speed = player.normalSpeed
    end

    -- Cooldown
    if player.cooldownTimer > 0 then
        player.cooldownTimer = player.cooldownTimer - dt
    else
        player.cooldownTimer = 0
    end

    if not dialogOpen and introState ~= "positioning" and introState ~= "jumping" then

        checkGameOver()

        local isMoving = false
        local vx = 0
        local vy = 0

        if love.keyboard.isDown("d") then
            vx = player.speed
            player.anim = player.animations.right
            isMoving = true
            player.dir = "right"
        end

        if love.keyboard.isDown("a") then
            vx = player.speed * -1
            player.anim = player.animations.left
            isMoving = true
            player.dir = "left"
        end

        if love.keyboard.isDown("s") then
            vy = player.speed
            player.anim = player.animations.down
            isMoving = true
            player.dir = "down"
        end

        if love.keyboard.isDown("w") then
            vy = player.speed * -1
            player.anim = player.animations.up
            isMoving = true
            player.dir = "up"
        end

        -- Normalize diagonal velocity
        if vx ~= 0 and vy ~= 0 then
            local length = math.sqrt(vx * vx + vy * vy)
            vx = (vx / length) * player.speed
            vy = (vy / length) * player.speed
        end

        player.collider:setLinearVelocity(vx, vy)

        if isMoving == false then
            player.anim:gotoFrame(2)
        else
            player.anim:update(dt)
        end

    else
        -- Stop player movement during dialogue or intro
        player.collider:setLinearVelocity(0, 0)
    end
end

-- Updates physics, world objects, and player position.
function UpdateFunctions.updateWorld(dt, world, player)
    world:update(dt)

    player.x = player.collider:getX() - player.offsetX
    player.y = player.collider:getY() - player.offsetY
end

-- Updates camera position to follow the player. 
function UpdateFunctions.updateCamera(cam, player, gameMap)
    cam:lookAt(player.x, player.y)

    local w = love.graphics.getWidth()
    local h = love.graphics.getHeight()

    -- Clamp camera to left and top edges
    if cam.x < w/2 then
        cam.x = w/2
    end

    if cam.y < h/2 then
        cam.y = h/2
    end

    local mapW = gameMap.width * gameMap.tilewidth
    local mapH = gameMap.height * gameMap.tileheight

    -- Clamp camera to right and bottom edges
    if cam.x > (mapW - w/2) then
        cam.x = (mapW - w/2)
    end

    if cam.y > (mapH - h/2) then
        cam.y = (mapH - h/2)
    end
end

-- Updates NPC behavior and interaction prompts.
function UpdateFunctions.updateNPCs(dt, dialogOpen, myNPC, findNearestNPC)
    myNPC:update(dt)

    if dialogOpen then
        return nil
    else
        return findNearestNPC()
    end
end

function UpdateFunctions.updateMessageTimer(dt, messageTimer, interactionMessage)
    if messageTimer > 0 then
        messageTimer = messageTimer - dt

        if messageTimer <= 0 then
            interactionMessage = ""
        end
    end

    return messageTimer, interactionMessage
end

return UpdateFunctions