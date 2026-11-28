-- Активные эффекты экипированных легендарных реликвий.
local R={}
local ids={phoenix=true,rift_sight=true,living_ward=true,time_fracture=true,devour=true,starfall=true}
function R.stats(equipment)
 local out={phoenix=0,rift_sight=0,living_ward=0,time_fracture=0,devour=0,starfall=0}
 for _,item in pairs(equipment or {}) do
  if type(item)=="table" then
   local effects=item.unique_effects or {}
   if #effects==0 and item.unique_effect then effects={{id=item.unique_effect,power=item.relic_power}} end
   for _,effect in ipairs(effects) do
    if ids[effect.id] then out[effect.id]=math.max(out[effect.id],math.max(0,math.min(1,tonumber(effect.power) or tonumber(item.relic_power) or 0.1))) end
   end
  end
 end
 return out
end
function R.loot_multiplier(stats)
 return 1+math.max(0,stats and stats.rift_sight or 0)
end
function R.incoming_multiplier(stats)
 return 1+math.max(0,stats and stats.rift_sight or 0)
end
function R.shield(stats,max_hp)
 return math.floor((stats and stats.living_ward or 0)*max_hp)
end
function R.phoenix(stats) return stats and stats.phoenix or 0 end
return R
