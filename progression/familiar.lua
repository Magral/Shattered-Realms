-- Три архетипа фамильяров, их боевые роли и ступени эволюции.
local Evolution=require("progression.familiar_evolution")
local F={}
F.types={
 wisp={id="wisp",name="Искра",role="дальний урон",sprite="familiar_wisp",visual="magic_bolt",
  tint={0.52,0.91,1,1},damage=1.0,interval=1.0,shots=1,speed=440,defense=0,loot=1.0,
  follow_x=-25,follow_y=22,follow_speed=4.8},
 guardian={id="guardian",name="Корень",role="защита",sprite="familiar_guardian",visual="spore_bolt",
  tint={0.55,0.91,0.48,1},damage=1.45,interval=1.35,shots=1,speed=340,defense=2,loot=1.0,
  follow_x=-34,follow_y=-8,follow_speed=5.2},
 relic={id="relic",name="Осколок",role="добыча",sprite="familiar_relic",visual="loot_orb",
  tint={1,0.78,0.30,1},damage=0.48,interval=1.55,shots=2,speed=400,defense=0,loot=1.15,
  follow_x=24,follow_y=18,follow_speed=4.2}
}
F.order={"wisp","guardian","relic"}
F.grades={
 {name="Младший",multiplier=1.00,scale=0.88},
 {name="Пробуждённый",multiplier=1.06,scale=0.94},
 {name="Древний",multiplier=1.12,scale=1.00},
 {name="Элитный",multiplier=1.18,scale=1.08},
 {name="Вознесённый",multiplier=1.24,scale=1.16}
}
function F.roll_mutation(seed,depth) return Evolution.roll_mutation(seed,depth) end
function F.valid_mutation(id) return id==nil or Evolution.mutations[id]~=nil end
function F.valid_type(id) return F.types[id]~=nil end
function F.next_type(id)
 for i,current in ipairs(F.order) do if current==id then return F.order[i%#F.order+1] end end
 return F.order[1]
end
function F.grade(spec)
 local path=math.max(0,math.floor(tonumber(spec and spec.summon_rank) or 0))
 local pack=math.max(0,math.floor(tonumber(spec and spec.familiar_pack_rank) or 0))
 if path<=0 then return nil end
 local rank=math.min(5,path+math.min(2,pack))
 return rank,F.grades[rank]
end
function F.stats(spec,ritual_multiplier,selected_type)
 spec=spec or {}
 local base_interval=tonumber(spec.summon_interval) or 0
 if base_interval<=0 then return nil end
 local kind=F.types[selected_type] or F.types.wisp
 local rank,grade=F.grade(spec)
 if not grade then return nil end
 local evolution=Evolution.resolve(kind.id,rank,spec.familiar_mutation)
 local mutation=evolution.mutation
 local evolved=evolution.evolution
 local damage=(0.35+(tonumber(spec.summon_damage) or 0))*(ritual_multiplier or 1)
 damage=damage*grade.multiplier*kind.damage*(1+(mutation and mutation.damage or 0)+(evolved and evolved.bonus or 0))
 local mutation_tints={ember={1,0.48,0.20,1},glacial={0.48,0.84,1,1},void={0.72,0.48,1,1},verdant={0.48,0.90,0.42,1}}
 local tint=mutation and mutation_tints[mutation.id] or kind.tint
 return {
  type=kind.id,name=kind.name,role=kind.role,grade=grade.name,grade_rank=rank,
  interval=math.max(2.2,base_interval*kind.interval),damage_multiplier=damage,
  shots=kind.shots,projectile_visual=kind.visual,projectile_speed=kind.speed,
  animation=kind.sprite,tint=tint,damage_type=mutation and mutation.resistance=="fire" and "fire" or (mutation and mutation.resistance=="ice" and "ice" or "arcane"),mutation_slow=mutation and mutation.slow or 0,ability=evolution.ability,evolution=evolved,mutation=mutation,defense_bonus=kind.defense+(mutation and mutation.defense or 0),
  loot_multiplier=kind.loot*(1+(mutation and mutation.loot or 0)),
  scale=grade.scale,follow_x=kind.follow_x,follow_y=kind.follow_y,follow_speed=kind.follow_speed,
  ability=evolution.ability,evolution=evolved,mutation=mutation
 }
end
function F.label(selected_type,spec)
 local s=F.stats(spec,1,selected_type)
 if not s then return "Фамильяр не пробуждён" end
 return s.name.." · "..s.grade..(s.evolution and " · "..s.evolution.name or "")..(s.mutation and " · "..s.mutation.name or "")
end
function F.defense_bonus(spec,selected_type)
 local s=F.stats(spec,1,selected_type)
 return s and s.defense_bonus or 0
end
function F.apply_reward(reward,spec,selected_type)
 if not reward then return reward end
 local s=F.stats(spec,1,selected_type)
 if s and s.loot_multiplier>1 then
  reward.gold=math.floor((reward.gold or 0)*s.loot_multiplier+0.000001)
  reward.essence=math.floor((reward.essence or 0)*s.loot_multiplier+0.000001)
 end
 return reward
end
return F
