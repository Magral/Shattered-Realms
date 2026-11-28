-- Воспроизводимые базовые награды и процедурный шанс экипировки.
local Random = require("core.random")
local Data = require("combat.enemy_data")
local Items = require("loot.generator")
local Biomes=require("world.biomes")
local Rewards = {}

function Rewards.roll(kind, seed, level, biome, elite)
    local data = Data.get(kind)
    local rng = Random.new(seed)
    local p=Biomes.get(biome)
    local reward = {
        xp = math.floor(data.xp*p.xp),
        gold = math.floor(rng:integer(data.gold_min, data.gold_max)*p.gold+.5),
        essence = rng:next_float() < p.essence and 1 or 0,
        item = Items.roll_drop(seed + 65537, level or 1, p.drop, p.pool)
    }
    if elite then
        reward.xp=math.floor(reward.xp*2.2)
        reward.gold=reward.gold*3
        reward.essence=reward.essence+2
        if not reward.item or reward.item.rarity=="common" or reward.item.rarity=="uncommon" then
            reward.item=Items.generate(rng:next_int(),math.max(2,level or 1),"rare",nil,p.pool)
        end
    end
    return reward
end

return Rewards
