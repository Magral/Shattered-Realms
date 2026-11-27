-- Версионированная и проверяемая структура постоянного сохранения.
local Inventory = require("loot.inventory")
local Equipment = require("loot.equipment")
local Save = {}
Save.VERSION = 1

local function copy_item(item)
    if type(item) ~= "table" or type(item.id) ~= "string" or not Equipment.valid_slot(item.slot) then return nil end
    local affixes = {}
    if type(item.affixes) == "table" or type(item.affixes) == "string" then affixes = item.affixes end
    return {
        id = item.id, base_id = item.base_id, name = item.name, slot = item.slot,
        icon = item.icon, rarity = item.rarity, rarity_name = item.rarity_name,
        level = math.max(1, math.floor(tonumber(item.level) or 1)),
        attack = math.max(0, math.floor(tonumber(item.attack) or 0)),
        defense = math.max(0, math.floor(tonumber(item.defense) or 0)),
        max_hp = math.max(0, math.floor(tonumber(item.max_hp) or 0)),
        haste = math.max(0, math.floor(tonumber(item.haste) or 0)),
        affixes = affixes
    }
end

function Save.pack(state)
    local data = {
        version = Save.VERSION,
        level = math.max(1, math.floor(state.level or 1)),
        xp = math.max(0, math.floor(state.xp or 0)),
        gold = math.max(0, math.floor(state.gold or 0)),
        essence = math.max(0, math.floor(state.essence or 0)),
        hp = math.max(1, math.floor(state.hp or 100)),
        inventory = {}, equipment = {}
    }
    for i = 1, math.min(#(state.inventory or {}), Inventory.CAPACITY) do
        local item = copy_item(state.inventory[i])
        if item then data.inventory[#data.inventory + 1] = item end
    end
    for slot in pairs({ weapon = true, armor = true, accessory = true }) do
        local item = copy_item((state.equipment or {})[slot])
        if item and item.slot == slot then data.equipment[slot] = item end
    end
    return data
end

function Save.unpack(data)
    if type(data) ~= "table" or data.version ~= Save.VERSION then return nil end
    local state = Save.pack(data)
    state.hp = math.min(state.hp, 100 + Equipment.stats(state.equipment).max_hp)
    return state
end

return Save
