-- Временные эффекты алтарей, цепочки резонанса и проклятие хранителя.
local R={}
local branches={"arcane","survival","relic","summoner"}
local function copy_effect(effect)
 local out={}
 for k,v in pairs(effect or {}) do
  if k=="boss_curse" and type(v)=="table" then
   local c={};for ck,cv in pairs(v) do c[ck]=cv end;out.boss_curse=c
  else out[k]=v end
 end
 return out
end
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
function R.append(chain,effect)
 local out={}
 for _,e in ipairs(chain or {}) do if type(e)=="table" then out[#out+1]=copy_effect(e) end end
 if type(effect)~="table" or #out>=2 then return out,false end
 out[#out+1]=copy_effect(effect)
 return out,true
end
function R.advance(effect,room_kind)
 if type(effect)~="table" then return nil end
 if effect.id=="cursed_pact" then
  if room_kind=="boss" then return nil end
  return copy_effect(effect)
 end
 local left=math.max(0,math.floor(tonumber(effect.rooms_left) or 0)-1)
 if left<=0 then return nil end
 local next_effect=copy_effect(effect)
 next_effect.rooms_left=left
 return next_effect
end
function R.advance_chain(chain,room_kind)
 local out={}
 for _,effect in ipairs(chain or {}) do
  local next_effect=R.advance(effect,room_kind)
  if next_effect then out[#out+1]=next_effect end
 end
 return out
end
function R.combine(chain)
 if type(chain)=="table" and chain.id then chain={chain} end
 if type(chain)~="table" or #chain==0 then return nil end
 local out={id="ritual_chain",label="",affinity=nil,rooms_left=0,
  damage_multiplier=1,defense_bonus=0,loot_multiplier=1,summon_multiplier=1}
 local affinities={}
 local blessing_count,cursed_count=0,0
 local min_rooms=nil
 for _,effect in ipairs(chain) do
  if type(effect)=="table" then
   out.damage_multiplier=out.damage_multiplier*(tonumber(effect.damage_multiplier) or 1)
   out.defense_bonus=out.defense_bonus+math.max(0,math.floor(tonumber(effect.defense_bonus) or 0))
   out.loot_multiplier=out.loot_multiplier*(tonumber(effect.loot_multiplier) or 1)
   out.summon_multiplier=out.summon_multiplier*(tonumber(effect.summon_multiplier) or 1)
   if effect.id=="cursed_pact" then cursed_count=cursed_count+1
   else
    blessing_count=blessing_count+1
    local a=effect.affinity or "arcane";affinities[a]=(affinities[a] or 0)+1
    if effect.rooms_left and effect.rooms_left>0 then min_rooms=not min_rooms and effect.rooms_left or math.min(min_rooms,effect.rooms_left) end
   end
  end
 end
 if blessing_count>=2 then
  local repeated
  for affinity,count in pairs(affinities) do if count>=2 then repeated=affinity end end
  if repeated=="arcane" then out.damage_multiplier=out.damage_multiplier*1.10;out.chain_label="Арканная цепь"
  elseif repeated=="survival" then out.defense_bonus=out.defense_bonus+2;out.chain_label="Стражная цепь"
  elseif repeated=="relic" then out.loot_multiplier=out.loot_multiplier*1.15;out.chain_label="Цепь изобилия"
  elseif repeated=="summoner" then out.summon_multiplier=out.summon_multiplier*1.15;out.chain_label="Эхо призыва"
  else
   out.damage_multiplier=out.damage_multiplier*1.04
   out.loot_multiplier=out.loot_multiplier*1.04
   out.summon_multiplier=out.summon_multiplier*1.04
   out.defense_bonus=out.defense_bonus+1
   out.chain_label="Слияние стихий"
  end
 end
 out.rooms_left=min_rooms or 0
 if cursed_count>0 then
  out.boss_curse={id="blood_oath",
   hp_multiplier=math.min(1.30,1.12^cursed_count),
   damage_multiplier=math.min(1.40,1.18^cursed_count),
   reward_multiplier=math.min(1.80,1.35^cursed_count)}
 end
 if out.chain_label then out.label=out.chain_label
 elseif #chain>1 then out.label="Слияние ритуалов"
 else out.label=chain[1].label or "Ритуал" end
 if min_rooms and min_rooms>0 then out.label=out.label.." · "..min_rooms.." комн." end
 return out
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
function R.boss_curse(effect_or_chain)
 if type(effect_or_chain)=="table" and effect_or_chain.id=="ritual_chain" and effect_or_chain.boss_curse then
  return copy_effect(effect_or_chain.boss_curse)
 end
 local effect=R.combine(effect_or_chain)
 if not effect or not effect.boss_curse then return nil end
 return copy_effect(effect.boss_curse)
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
 return effect.label or ""
end
return R
