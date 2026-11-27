-- Временные эффекты ритуалов и проклятие хранителя.
local R={}
local branches={"arcane","survival","relic","summoner"}
function R.affinity(ranks)
 ranks=ranks or {}
 local best,rank="arcane",0
 for _,branch in ipairs(branches) do
  local value=math.max(0,math.floor(tonumber(ranks[branch.."_path"]) or 0))
  if value>rank then best,rank=branch,value end
 end
 return best,rank
end
function R.create(choice,affinity,depth)
 affinity=affinity or "arcane"
 depth=math.max(1,math.min(20,math.floor(tonumber(depth) or 1)))
 if choice=="cursed" then
  return {id="cursed_pact",label="Клятва хранителя",affinity=affinity,rooms_left=0,
   damage_multiplier=1.08,defense_bonus=0,loot_multiplier=1,summon_multiplier=1,
   boss_curse={id="blood_oath",hp_multiplier=1.12,damage_multiplier=1.18,reward_multiplier=1.35}}
 end
 local e={id="blessing_"..affinity,label="Благословение",affinity=affinity,rooms_left=3,
  damage_multiplier=1,defense_bonus=0,loot_multiplier=1,summon_multiplier=1}
 if affinity=="arcane" then e.label="Арканный резонанс";e.damage_multiplier=1.15
 elseif affinity=="survival" then e.label="Защита древних";e.defense_bonus=4
 elseif affinity=="relic" then e.label="Алхимия реликвий";e.loot_multiplier=1.20
 elseif affinity=="summoner" then e.label="Духовная связь";e.summon_multiplier=1.25 end
 return e
end
function R.advance(effect,room_kind)
 if type(effect)~="table" then return nil end
 if effect.id=="cursed_pact" then
  if room_kind=="boss" then return nil end
  return effect
 end
 local left=math.max(0,math.floor(tonumber(effect.rooms_left) or 0)-1)
 if left<=0 then return nil end
 local next_effect={}
 for k,v in pairs(effect) do next_effect[k]=v end
 next_effect.rooms_left=left
 return next_effect
end
function R.attack_multiplier(effect) return effect and effect.damage_multiplier or 1 end
function R.defense_bonus(effect) return math.max(0,math.floor(effect and effect.defense_bonus or 0)) end
function R.loot_multiplier(effect) return effect and effect.loot_multiplier or 1 end
function R.summon_multiplier(effect) return effect and effect.summon_multiplier or 1 end
function R.apply_reward(reward,effect)
 if not reward or not effect then return reward end
 local m=R.loot_multiplier(effect)
 reward.gold=math.floor((reward.gold or 0)*m)
 reward.essence=math.floor((reward.essence or 0)*m)
 return reward
end
function R.boss_curse(effect)
 if not effect or not effect.boss_curse then return nil end
 local c={}
 for k,v in pairs(effect.boss_curse) do c[k]=v end
 return c
end
function R.apply_boss_curse(reward,curse)
 if not reward or not curse then return reward end
 local m=curse.reward_multiplier or 1
 reward.gold=math.floor((reward.gold or 0)*m)
 reward.essence=math.floor((reward.essence or 0)*m)
 return reward
end
function R.label(effect)
 if not effect then return "" end
 if effect.rooms_left and effect.rooms_left>0 then return effect.label.." · "..effect.rooms_left.." комн." end
 return effect.label or ""
end
return R
