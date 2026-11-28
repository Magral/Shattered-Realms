-- Улучшение, разбор и перековка экипировки; операции возвращают новое состояние.
local Random = require("core.random")
local Data = require("loot.item_data")
local Crafting = {}
local function clone(item)
    local out = {}
    for k, v in pairs(item) do
        if type(v) == "table" then
            out[k] = {}
            for i, entry in ipairs(v) do
                if type(entry) == "table" then
                    local copy = {}
                    for a, b in pairs(entry) do copy[a] = b end
                    out[k][i] = copy
                else out[k][i] = entry end
            end
        else out[k] = v end
    end
    return out
end
function Crafting.preview(item)
    if not item then return nil end
    local cost_gold, cost_essence = 20 * item.level, math.max(1, math.ceil(item.level / 2))
    local updated = clone(item)
    updated.level = updated.level + 1
    updated.attack = updated.attack + (updated.attack > 0 and 1 or 0)
    updated.defense = updated.defense + (updated.defense > 0 and 1 or 0)
    updated.max_hp = updated.max_hp + (updated.max_hp > 0 and 2 or 0)
    return { item = updated, gold = cost_gold, essence = cost_essence }
end
function Crafting.upgrade(item, gold, essence)
    if not item then return nil, gold, essence, false, "missing" end
    local cost_gold, cost_essence = 20 * item.level, math.max(1, math.ceil(item.level / 2))
    if (gold or 0) < cost_gold or (essence or 0) < cost_essence then return item, gold, essence, false, "resources" end
    local updated = clone(item)
    updated.level = updated.level + 1
    updated.attack = updated.attack + (updated.attack > 0 and 1 or 0)
    updated.defense = updated.defense + (updated.defense > 0 and 1 or 0)
    updated.max_hp = updated.max_hp + (updated.max_hp > 0 and 2 or 0)
    return updated, gold - cost_gold, essence - cost_essence, true
end
function Crafting.salvage(item)
    if not item then return nil, false end
    -- Вставки и пробуждение не возвращают затраченные ресурсы при разборе.
    local rarity_yield = ({ common = 1, uncommon = 2, rare = 3, epic = 5, legendary = 8, mythic = 12 })[item.rarity] or 1
    local essence = rarity_yield + math.max(0, (item.level or 1) - 1)
    local gold = math.max(1, math.floor((item.attack + item.defense + item.max_hp / 2) * 0.5))
    return { gold = gold, essence = essence }, true
end
function Crafting.reforge(item, seed, essence)
    if not item then return nil, essence, false, "missing" end
    local cost = ({ common = 1, uncommon = 2, rare = 3, epic = 5, legendary = 8, mythic = 12 })[item.rarity] or 1
    if (essence or 0) < cost then return item, essence, false, "resources" end
    local updated = clone(item)
    local rng = Random.new(seed)
    local pool = {}
    for _, affix in ipairs(Data.affixes) do pool[#pool + 1] = affix end
    local count = ({ common = 0, uncommon = 1, rare = 1, epic = 2, legendary = 2, mythic = 3 })[item.rarity] or 0
    updated.attack, updated.defense, updated.max_hp, updated.haste =
        math.max(0, item.attack), math.max(0, item.defense), math.max(0, item.max_hp), math.max(0, item.haste)
    for _, old in ipairs(item.affixes or {}) do
        if old.stat then updated[old.stat] = math.max(0, updated[old.stat] - old.value) end
    end
    updated.affixes = {}
    for i = 1, count do
        if #pool == 0 then break end
        local affix = table.remove(pool, rng:integer(1, #pool))
        local value = rng:integer(affix.min, affix.max)
        updated[affix.stat] = updated[affix.stat] + value
        updated.affixes[#updated.affixes + 1] = { id = affix.id, name = affix.name, stat = affix.stat, value = value }
    end
    return updated, essence - cost, true
end
return Crafting
