-- Преобразования координат для ортогональной 2D-изометрии.
local Isometric = {}

function Isometric.to_screen(x, y, tile_width, tile_height)
    assert(tile_width > 0 and tile_height > 0, "размер клетки должен быть положительным")
    return (x - y) * tile_width * 0.5, (x + y) * tile_height * 0.5
end

function Isometric.to_world(screen_x, screen_y, tile_width, tile_height)
    assert(tile_width > 0 and tile_height > 0, "размер клетки должен быть положительным")
    local normalized_x = screen_x / (tile_width * 0.5)
    local normalized_y = screen_y / (tile_height * 0.5)
    return (normalized_x + normalized_y) * 0.5,
           (normalized_y - normalized_x) * 0.5
end

return Isometric
