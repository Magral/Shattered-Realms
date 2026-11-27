-- Детерминированная стартовая встреча: по одному представителю каждого вида.
local Random = require("core.random")
local Isometric = require("world.isometric")
local Encounter = {}

function Encounter.generate(seed)
    local rng = Random.new(seed)
    local kinds = { "forest_slime", "thorn_wolf", "spore_shaman" }
    for i = #kinds, 2, -1 do
        local j = rng:integer(1, i)
        kinds[i], kinds[j] = kinds[j], kinds[i]
    end
    local anchors = {
        { -5, -2 }, { 5, -3 }, { -2, 6 }
    }
    local result = {}
    for i, anchor in ipairs(anchors) do
        local sx, sy = Isometric.to_screen(anchor[1], anchor[2], 64, 32)
        result[i] = {
            kind = kinds[i],
            x = sx + rng:range(-8, 8),
            y = sy + rng:range(-8, 8),
            seed = rng:next_int()
        }
    end
    return result
end

return Encounter
