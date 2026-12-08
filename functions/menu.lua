local Menu = {}

function Menu.load()
    Menu.menuBackground = love.graphics.newImage("sprites/menu/menu_background.png")
    Menu.titleScreen = love.graphics.newImage("sprites/menu/title_screen.png")
    Menu.selectionScreen = love.graphics.newImage("sprites/menu/selection_screen.png")
    Menu.howToPlayScreen = love.graphics.newImage("sprites/menu/how_to_play.png")
    Menu.creditsScreen = love.graphics.newImage("sprites/menu/credits.png")

    Menu.state = "title"
end

function Menu.draw()
    love.graphics.draw(Menu.menuBackground, 0, 0)

    if Menu.state == "title" then
        love.graphics.draw(Menu.titleScreen, 0, 0)

    elseif Menu.state == "selection" then
        love.graphics.draw(Menu.selectionScreen, 0, 0)

    elseif Menu.state == "howToPlay" then
        love.graphics.draw(Menu.howToPlayScreen, 0, 0)

    elseif Menu.state == "credits" then
        love.graphics.draw(Menu.creditsScreen, 0, 0)
    end
end

function Menu.keypressed(key)
    if Menu.state == "title" then

        if key == "return" then
            Menu.state = "selection"
        end

    elseif Menu.state == "selection" then

        if key == "return" then
            return "play"

        elseif key == "h" then
            Menu.state = "howToPlay"

        elseif key == "c" then
            Menu.state = "credits"

        elseif key == "escape" then
            love.event.quit()
        end

    elseif Menu.state == "howToPlay" or Menu.state == "credits" then

        if key == "return" then
            Menu.state = "selection"
        end

    end
end

return Menu
