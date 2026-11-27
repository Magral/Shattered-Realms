-- Воспроизводимые базовые награды и процедурный шанс экипировки.
local Random = require("core.random")
local Data = require("combat.enemy_data")
local Items = require("loot.generator")
local Rewards = {}

function Rewards.roll(kind, seed, level)
    local data = Data.get(kind)
    local rng = Random.new(seed)
    return {
        xp = data.xp,
        gold = rng:integer(data.gold_min, data.gold_max),
        essence = rng:next_float() < 0.28 and 1 or 0,
        item = Items.roll_drop(seed + 65537, level or 1, 0.38)
    }
end

return Rewards
