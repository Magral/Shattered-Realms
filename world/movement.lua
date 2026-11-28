-- Независимая от Defold математика перемещения в экранной плоскости.
local Movement = {}
local Isometric = require("world.isometric")

function Movement.displacement(x, y, speed, dt)
    assert(speed >= 0 and dt >= 0, "скорость и время не могут быть отрицательными")
    local length = math.sqrt(x * x + y * y)
    if length == 0 then return 0, 0 end
    if length > 1 then
        x, y = x / length, y / length
    end
    return x * speed * dt, y * speed * dt
end

function Movement.clamp_isometric(x, y, min_grid, max_grid, tile_width, tile_height)
    tile_width, tile_height = tile_width or 64, tile_height or 32
    min_grid, max_grid = min_grid or -6, max_grid or 6
    local gx, gy = Isometric.to_world(x, y, tile_width, tile_height)
    gx = math.max(min_grid, math.min(max_grid, gx))
    gy = math.max(min_grid, math.min(max_grid, gy))
    return Isometric.to_screen(gx, gy, tile_width, tile_height)
end

return Movement
