-- Инвентарь с ограничением вместимости и сравнением предмета со слотом.
local Equipment = require("loot.equipment")
local Enchant=require("loot.enchanting")
local Inventory = {}
Inventory.CAPACITY = 40

function Inventory.add(items, item)
    if not item then return items, false end
    if #items >= Inventory.CAPACITY then return items, false end
    local updated = {}
    for i, value in ipairs(items) do updated[i] = value end
    updated[#updated + 1] = item
    return updated, true
end

function Inventory.equip(items, equipment, index)
    local item = items[index]
    if not item then return items, equipment, nil, false end
    local updated_equipment, previous = Equipment.equip(equipment, item)
    local updated_items = {}
    for i, value in ipairs(items) do
        if i ~= index then updated_items[#updated_items + 1] = value end
    end
    if previous then updated_items[#updated_items + 1] = previous end
    return updated_items, updated_equipment, previous, true
end

function Inventory.compare(item, equipment)
    if not item then return nil end
    local current = equipment[item.slot]
    local before,after=Enchant.effective(current),Enchant.effective(item)
    local delta={}
    for stat,value in pairs(after) do delta[stat]=value-before[stat] end
    return { current = current, delta = delta, before = before, after = after,
        improves = delta.attack >= 0 and delta.defense >= 0 and delta.max_hp >= 0 and delta.haste >= 0 }
end

return Inventory
