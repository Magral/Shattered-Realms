-- Расчёт характеристик временного фамильяра призывателя.
local F={}
function F.stats(specialization_stats,ritual_multiplier)
 local s=specialization_stats or {}
 local interval=tonumber(s.summon_interval) or 0
 if interval<=0 then return nil end
 return {interval=math.max(2.2,interval),damage_multiplier=(0.35+(tonumber(s.summon_damage) or 0))*(ritual_multiplier or 1)}
end
return F
