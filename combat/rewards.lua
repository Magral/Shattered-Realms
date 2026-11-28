-- Воспроизводимые базовые награды и процедурный шанс экипировки.
local Random = require("core.random")
local Data = require("combat.enemy_data")
local Items = require("loot.generator")
local Biomes=require("world.biomes")
local Rewards = {}

function Rewards.roll(kind, seed, level, biome)
    local data = Data.get(kind)
    local rng = Random.new(seed)
    local p=Biomes.get(biome)
    return {
        xp = math.floor(data.xp*p.xp),
        gold = math.floor(rng:integer(data.gold_min, data.gold_max)*p.gold+.5),
        essence = rng:next_float() < p.essence and 1 or 0,
        item = Items.roll_drop(seed + 65537, level or 1, p.drop, p.pool)
    }
end

return Rewards
