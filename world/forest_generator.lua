-- Детерминированная генерация первой лесной поляны.
local Random = require("core.random")
local Isometric = require("world.isometric")
local Forest = {}
local TILE_WIDTH, TILE_HEIGHT = 64, 32

local function is_clear(x, y)
    return x * x + y * y <= 5
end

local function path_center(y, seed)
    return math.sin((y + seed % 17) * 0.42) * 1.65
end

function Forest.generate(seed, width, height)
    width, height = width or 15, height or 15
    assert(width >= 9 and height >= 9, "лесная область должна быть не меньше 9x9")
    local rng = Random.new(seed)
    local map = { seed = seed, width = width, height = height, tiles = {}, props = {} }
    local cx, cy = math.floor(width / 2), math.floor(height / 2)

    for gy = 0, height - 1 do
        for gx = 0, width - 1 do
            local x, y = gx - cx, gy - cy
            local sx, sy = Isometric.to_screen(x, y, TILE_WIDTH, TILE_HEIGHT)
            local clearing = is_clear(x, y)
            local path = math.abs(x - path_center(y, seed)) < 1.05
            local roll = rng:next_float()
            local ground = "forest_grass_a"
            if path and not clearing then
                ground = "forest_path"
            elseif roll < 0.16 then
                ground = "forest_moss"
            elseif roll < 0.52 then
                ground = "forest_grass_b"
            end
            map.tiles[#map.tiles + 1] = { x = sx, y = sy, animation = ground }

            local hill_noise = math.sin(x * 0.73 + seed * 0.001) * math.cos(y * 0.61 - seed * 0.002)
            if not clearing and not path and hill_noise > 0.55 and rng:next_float() < 0.52 then
                map.props[#map.props + 1] = {
                    x = sx, y = sy + 8, z = -9.5, animation = "forest_mound", kind = "mound"
                }
            end

            if clearing or path then
                if rng:next_float() < 0.045 then
                    map.props[#map.props + 1] = {
                        x = sx, y = sy + 5, z = -0.8 + sy * 0.001,
                        animation = "forest_flower", kind = "flower"
                    }
                end
            else
                local object_roll = rng:next_float()
                local prop
                if object_roll > 0.935 then
                    prop = { animation = "forest_oak", kind = "tree", offset = 28 }
                elseif object_roll > 0.885 then
                    prop = { animation = "forest_pine", kind = "tree", offset = 28 }
                elseif object_roll > 0.855 then
                    prop = { animation = "forest_birch", kind = "tree", offset = 27 }
                elseif object_roll > 0.81 then
                    prop = { animation = "forest_rock", kind = "rock", offset = 7 }
                elseif object_roll > 0.755 then
                    prop = { animation = "forest_bush", kind = "bush", offset = 7 }
                elseif object_roll > 0.728 then
                    prop = { animation = "forest_stump", kind = "stump", offset = 7 }
                elseif object_roll > 0.69 then
                    prop = { animation = "forest_ruin", kind = "ruin", offset = 19 }
                elseif object_roll > 0.62 then
                    prop = { animation = "forest_mushroom", kind = "mushroom", offset = 5 }
                elseif object_roll > 0.585 then
                    prop = { animation = "forest_log", kind = "log", offset = 6 }
                elseif object_roll > 0.52 then
                    prop = { animation = "forest_flower", kind = "flower", offset = 5 }
                end
                if prop then
                    map.props[#map.props + 1] = {
                        x = sx, y = sy + prop.offset, z = -0.8 + (sy + prop.offset) * 0.001,
                        animation = prop.animation, kind = prop.kind
                    }
                end
            end
        end
    end
    return map
end

return Forest
