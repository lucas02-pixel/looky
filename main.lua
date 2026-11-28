
local App = require("src.app")

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    App.load()
end

function love.update(dt)
    App.update(dt)
end

function love.draw()
    App.draw()
end

-- Eventos do mouse

function love.mousepressed(x, y, button)
    App.mousepressed(x, y, button)
end

function love.mousemoved(x, y, dx, dy)
    App.mousemoved(x, y, dx, dy)
end

function love.mousereleased(x, y, button)
    App.mousereleased(x, y, button)
end

function love.keypressed(key, scancode, isrepeat)
    App.keypressed(key, scancode, isrepeat)
end

function love.textinput(text)
    App.textinput(text)
end

function love.wheelmoved(x, y)
    App.wheelmoved(x, y)
end

function love.filedropped(file)
    App.filedropped(file)
end
