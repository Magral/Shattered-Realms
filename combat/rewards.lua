-- Воспроизводимая награда за конкретного противника.
local Random = require("core.random")
local Data = require("combat.enemy_data")
local Rewards = {}

function Rewards.roll(kind, seed)
    local data = Data.get(kind)
    local rng = Random.new(seed)
    return {
        xp = data.xp,
        gold = rng:integer(data.gold_min, data.gold_max),
        essence = rng:next_float() < 0.28 and 1 or 0
    }
end

return Rewards
