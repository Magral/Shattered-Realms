-- Детерминированная генерация экипировки, редкости и совместимых аффиксов.
local Random = require("core.random")
local Data = require("loot.item_data")
local Generator = {}
local BASE_IDS = { "apprentice_wand", "thornwood_staff", "forest_leather", "mossweave_robe", "emerald_ring", "spore_amulet" }

local function choose_weighted(rng, entries)
    local total = 0
    for _, entry in ipairs(entries) do total = total + entry.weight end
    local roll = rng:integer(1, total)
    for _, entry in ipairs(entries) do
        roll = roll - entry.weight
        if roll <= 0 then return entry end
    end
    return entries[#entries]
end

local function scaled(value, multiplier, level)
    if value == 0 then return 0 end
    return math.max(1, math.floor(value * multiplier + (level - 1) * 0.35))
end

function Generator.generate(seed, level)
    assert(type(seed) == "number" and level >= 1, "нужны seed и уровень предмета >= 1")
    local rng = Random.new(seed)
    local base_id = BASE_IDS[rng:integer(1, #BASE_IDS)]
    local base = Data.bases[base_id]
    local rarity = choose_weighted(rng, Data.rarities)
    local item = {
        id = string.format("loot_%d_%s", math.floor(math.abs(seed)), base_id),
        base_id = base_id, name = base.name .. " [" .. rarity.name .. "]",
        slot = base.slot, icon = base.icon, rarity = rarity.id,
        rarity_name = rarity.name, level = level,
        attack = scaled(rng:integer(base.attack[1], base.attack[2]), rarity.multiplier, level),
        defense = scaled(rng:integer(base.defense[1], base.defense[2]), rarity.multiplier, level),
        max_hp = scaled(rng:integer(base.max_hp[1], base.max_hp[2]), rarity.multiplier, level),
        haste = scaled(rng:integer(base.haste[1], base.haste[2]), rarity.multiplier, level),
        affixes = {}
    }
    local pool = {}
    for _, affix in ipairs(Data.affixes) do pool[#pool + 1] = affix end
    for i = 1, rarity.affixes do
        if #pool == 0 then break end
        local index = rng:integer(1, #pool)
        local affix = table.remove(pool, index)
        local amount = rng:integer(affix.min, affix.max)
        item[affix.stat] = item[affix.stat] + amount
        item.affixes[#item.affixes + 1] = { id = affix.id, name = affix.name, stat = affix.stat, value = amount }
    end
    if rarity.id == "epic" or rarity.id == "legendary" or rarity.id == "mythic" then
        local chance = rarity.id == "epic" and 0.12 or (rarity.id == "legendary" and 0.35 or 0.70)
        if rng:next_float() < chance then
            local eligible = {}
            for _, effect in ipairs(Data.unique_effects) do
                if (effect.min_rarity == "epic" and rarity.id ~= "common")
                    or (effect.min_rarity == "legendary" and (rarity.id == "legendary" or rarity.id == "mythic"))
                    or (effect.min_rarity == "mythic" and rarity.id == "mythic") then
                    eligible[#eligible + 1] = effect
                end
            end
            if #eligible > 0 then
                local total = 0
                for _, effect in ipairs(eligible) do total = total + effect.weight end
                local roll = rng:integer(1, total)
                for _, effect in ipairs(eligible) do
                    roll = roll - effect.weight
                    if roll <= 0 then item.unique_effect = effect.id; item.unique_name = effect.name; break end
                end
            end
        end
    end
    return item
end

function Generator.roll_drop(seed, level, chance)
    chance = chance or 0.38
    assert(chance >= 0 and chance <= 1, "шанс выпадения должен быть от 0 до 1")
    local rng = Random.new(seed)
    if rng:next_float() >= chance then return nil end
    return Generator.generate(seed + 104729, level or 1)
end

function Generator.rarity_data()
    return Data.rarities
end

return Generator
