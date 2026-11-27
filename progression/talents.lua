-- Производные таланты специализаций; без отдельной валюты и скрытых случайных бонусов.
local Specializations = require("progression.specializations")
local Talents = {}
function Talents.calculate(ranks)
    local s = Specializations.stats(ranks)
    return {
        spell_power = s.damage_multiplier - 1,
        vitality = s.max_hp,
        armor = s.defense,
        relic_power = s.gear_multiplier - 1,
        familiar_power = s.summon_damage,
        familiar_interval = s.summon_interval
    }
end
return Talents
