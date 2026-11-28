-- Редкие эффекты экипировки и синергии с ветвями навыков.
local Synergy = {}
function Synergy.stats(equipment, ranks)
    equipment, ranks = equipment or {}, ranks or {}
    local out = { attack = 0, defense = 0, max_hp = 0, haste = 0, damage_multiplier = 1, effects = {} }
    local count, sets = 0, {}
    for _, item in pairs(equipment) do
        if item then
            count = count + 1
            if item.set_id then sets[item.set_id] = (sets[item.set_id] or 0) + 1 end
            local effects = item.unique_effects or (item.unique_effect and {{id=item.unique_effect,name=item.unique_name}} or {})
            for _, unique in ipairs(effects) do
                if unique.id == "forest_echo" then out.damage_multiplier = out.damage_multiplier * 1.08; out.effects[#out.effects + 1] = "Эхо чащи: +8% урона" end
                if unique.id == "spore_heart" then out.max_hp = out.max_hp + 12; out.effects[#out.effects + 1] = "Сердце спор: +12 здоровья" end
                if unique.id == "starfall" then out.haste = out.haste + 5; out.effects[#out.effects + 1] = "Звездопад: +5% скорости атаки" end
                if unique.id == "ember_soul" then out.damage_multiplier = out.damage_multiplier * 1.06; out.effects[#out.effects + 1] = "Пылающая душа: +6% урона" end
                if unique.id == "void_tether" then out.attack = out.attack + 4; out.effects[#out.effects + 1] = "Узы пустоты: +4 атаки" end
                if unique.id == "ancient_bark" then out.defense = out.defense + 4; out.max_hp = out.max_hp + 8; out.effects[#out.effects + 1] = "Древняя кора: +4 защиты и +8 здоровья" end
                if unique.id=="blood_oath" then out.damage_multiplier=out.damage_multiplier*1.08;out.attack=out.attack+2;out.effects[#out.effects+1]="Клятва крови: +8% урона, +2 атаки" end
                if unique.id=="aegis_memory" then out.defense=out.defense+4;out.max_hp=out.max_hp+8;out.effects[#out.effects+1]="Память эгиды: +4 защиты, +8 ЗДР" end
                if unique.id=="rift_conqueror" then out.damage_multiplier=out.damage_multiplier*1.06;out.max_hp=out.max_hp+6;out.effects[#out.effects+1]="Покоритель разломов: +6% урона, +6 ЗДР" end
                if unique.id=="tempest" then out.haste=out.haste+5;out.attack=out.attack+2;out.effects[#out.effects+1]="Сердце бури: +5% скорости, +2 атаки" end
            end
        end
    end
    if (sets.forest_warden or 0) >= 2 then out.defense = out.defense + 4; out.effects[#out.effects + 1] = "Страж чащи (2): +4 защиты" end
    if (sets.spore_coven or 0) >= 2 then out.max_hp = out.max_hp + 15; out.effects[#out.effects + 1] = "Ковен спор (2): +15 здоровья" end
    if (sets.starweave or 0) >= 2 then out.haste = out.haste + 4; out.effects[#out.effects + 1] = "Звёздное плетение (2): +4% скорости атаки" end
    if (sets.emberforged or 0)>=2 then out.attack=out.attack+4;out.effects[#out.effects+1]="Угольное пламя (2): +4 атаки" end
    if (sets.emberforged or 0)>=3 then out.damage_multiplier=out.damage_multiplier*1.12;out.effects[#out.effects+1]="Угольное пламя (3): +12% урона" end
    if (sets.mistguard or 0)>=2 then out.defense=out.defense+3;out.effects[#out.effects+1]="Туманная стража (2): +3 защиты" end
    if (sets.mistguard or 0)>=3 then out.max_hp=out.max_hp+18;out.haste=out.haste+4;out.effects[#out.effects+1]="Туманная стража (3): +18 ЗДР, +4% скорости" end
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
