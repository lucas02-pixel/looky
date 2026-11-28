function love.conf(t)
    t.identity = "Looky"

    t.window.title = "Looky!"
    t.window.width = 1280
    t.window.height = 800
    t.window.minwidth = 900
    t.window.minheight = 600

    t.window.resizable = true
    t.window.vsync = 1
    t.window.msaa = 4
end