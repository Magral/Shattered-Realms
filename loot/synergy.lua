-- Редкие эффекты экипировки и синергии с ветвями навыков.
local Synergy = {}
function Synergy.stats(equipment, ranks)
    equipment, ranks = equipment or {}, ranks or {}
    local out = { attack = 0, defense = 0, max_hp = 0, haste = 0, damage_multiplier = 1, effects = {} }
    local count = 0
    for _, item in pairs(equipment) do
        if item then
            count = count + 1
            if item.unique_effect == "forest_echo" then out.damage_multiplier = out.damage_multiplier * 1.08; out.effects[#out.effects + 1] = "Эхо чащи: +8% урона" end
            if item.unique_effect == "spore_heart" then out.max_hp = out.max_hp + 12; out.effects[#out.effects + 1] = "Сердце спор: +12 здоровья" end
            if item.unique_effect == "starfall" then out.haste = out.haste + 5; out.effects[#out.effects + 1] = "Звездопад: +5% скорости атаки" end
        end
    end
    if count >= 2 and (ranks.arcane_focus or 0) > 0 then
        out.damage_multiplier = out.damage_multiplier * 1.10
        out.effects[#out.effects + 1] = "Арканический комплект: +10% урона"
    end
    if equipment.weapon and equipment.accessory and (ranks.relic_bond or 0) > 0 then
        out.haste = out.haste + 4
        out.effects[#out.effects + 1] = "Связь реликвий: +4% скорости атаки"
    end
    return out
end
return Synergy
