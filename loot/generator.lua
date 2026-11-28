-- Детерминированная генерация экипировки, редкости и совместимых аффиксов.
local Random = require("core.random")
local Data = require("loot.item_data")
local Generator = {}
local BASE_IDS = { "apprentice_wand", "thornwood_staff", "forest_leather", "mossweave_robe", "emerald_ring", "spore_amulet" }

local ADVANCED_IDS={}
for _,id in ipairs(BASE_IDS) do ADVANCED_IDS[#ADVANCED_IDS+1]=id end
for _,id in ipairs({"ember_rod","ember_mail","ember_seal","mist_staff","mist_veil","mist_locket"}) do ADVANCED_IDS[#ADVANCED_IDS+1]=id end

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

function Generator.generate(seed, level, forced_rarity, guaranteed_effects, base_pool)
    assert(type(seed) == "number" and level >= 1, "нужны seed и уровень предмета >= 1")
    local rng = Random.new(seed)
    local pool_ids = base_pool or (level>=3 and ADVANCED_IDS or BASE_IDS)
    local base_id = pool_ids[rng:integer(1, #pool_ids)]
    local base = Data.bases[base_id]
    local rarity = choose_weighted(rng, Data.rarities)
    if forced_rarity then
        for _, entry in ipairs(Data.rarities) do if entry.id == forced_rarity then rarity = entry; break end end
    end
    local item = {
        id = string.format("loot_%d_%s", math.floor(math.abs(seed)), base_id),
        base_id = base_id, name = base.name .. " [" .. rarity.name .. "]",
        slot = base.slot, icon = base.icon, set_id = base.set_id, rarity = rarity.id,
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
        local chance = rarity.id == "epic" and 0.12 or 1
        if rng:next_float() < chance or guaranteed_effects then
            local rarity_rank = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5, mythic = 6 }
            local eligible = {}
            for _, effect in ipairs(Data.unique_effects) do
                if rarity_rank[rarity.id] >= rarity_rank[effect.min_rarity] then eligible[#eligible + 1] = effect end
            end
            item.unique_effects = {}
            local effect_count = rarity.id == "epic" and 1 or (rarity.id == "legendary" and 2 or 3)
            for pick = 1, effect_count do
                if #eligible == 0 then break end
                local total = 0
                for _, effect in ipairs(eligible) do total = total + effect.weight end
                local roll = rng:integer(1, total)
                for index, effect in ipairs(eligible) do
                    roll = roll - effect.weight
                    if roll <= 0 then
                        local power
                        if effect.power then
                            -- Отдельный бросок силы не изменяет выбор следующего эффекта.
                            local prng=Random.new((math.floor(math.abs(seed))%2147483646+pick*65537)%2147483646+1)
                            power=effect.power*(.85+prng:next_float()*.30)*(1+math.min(20,level)*.008)
                        end
                        item.unique_effects[#item.unique_effects + 1] = { id = effect.id, name = effect.name, power=power }
                        table.remove(eligible, index)
                        break
                    end
                end
            end
            if item.unique_effects[1] then
                item.unique_effect = item.unique_effects[1].id
                item.unique_name = item.unique_effects[1].name
            end
        end
    end
    return item
end

function Generator.roll_drop(seed, level, chance, base_pool)
    chance = chance or 0.38
    assert(chance >= 0 and chance <= 1, "шанс выпадения должен быть от 0 до 1")
    local rng = Random.new(seed)
    if rng:next_float() >= chance then return nil end
    -- Для региональной таблицы используем следующее состояние PRNG, иначе
    -- условие выпадения коррелирует с выбором базы и исключает часть предметов.
    local item_seed = base_pool and rng:next_int() or seed + 104729
    return Generator.generate(item_seed, level or 1, nil, nil, base_pool)
end

function Generator.rarity_data()
    return Data.rarities
end

return Generator
