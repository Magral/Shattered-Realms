-- Расчёт характеристик экипировки и безопасная замена предметов по слотам.
local Enchant=require("loot.enchanting")
local Equipment = {}
local SLOTS = { weapon = true, armor = true, accessory = true }

function Equipment.stats(equipment, multiplier)
    local result = { attack = 0, defense = 0, max_hp = 0, haste = 0 }
    for slot, item in pairs(equipment or {}) do
        assert(SLOTS[slot], "неизвестный слот экипировки: " .. tostring(slot))
        if item then
            local effective=Enchant.effective(item)
            for stat in pairs(result) do result[stat] = result[stat] + effective[stat] end
        end
    end
    multiplier = multiplier or 1
    for stat, value in pairs(result) do result[stat] = math.floor(value * multiplier) end
    result.haste = math.min(30, result.haste)
    return result
end

function Equipment.equip(equipment, item)
    assert(item and SLOTS[item.slot], "предмет нельзя надеть в неизвестный слот")
    local updated = {}
    for slot, value in pairs(equipment or {}) do updated[slot] = value end
    local previous = updated[item.slot]
    updated[item.slot] = item
    return updated, previous
end

function Equipment.valid_slot(slot)
    return SLOTS[slot] == true
end

return Equipment
