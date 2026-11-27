-- Инвентарь с ограничением вместимости и сравнением предмета со слотом.
local Equipment = require("loot.equipment")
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
    local delta = { attack = item.attack or 0, defense = item.defense or 0,
        max_hp = item.max_hp or 0, haste = item.haste or 0 }
    if current then
        for stat, value in pairs(delta) do delta[stat] = value - (current[stat] or 0) end
    end
    local before = { attack = current and current.attack or 0, defense = current and current.defense or 0,
        max_hp = current and current.max_hp or 0, haste = current and current.haste or 0 }
    local after = { attack = item.attack or 0, defense = item.defense or 0,
        max_hp = item.max_hp or 0, haste = item.haste or 0 }
    return { current = current, delta = delta, before = before, after = after,
        improves = delta.attack >= 0 and delta.defense >= 0 and delta.max_hp >= 0 and delta.haste >= 0 }
end

return Inventory
