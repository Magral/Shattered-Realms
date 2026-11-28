local R=require("world.rift")
local X=require("world.expedition")
local S=require("loot.save_data")
local L=require("world.dungeon_layout")
local G=require("loot.generator")
local Gear=require("loot.equipment")
local Syn=require("loot.synergy")
local Room=require("loot.room_rewards")
local state=R.normalize(nil)
assert(not R.start(state,14))
local gold,essence,cores=0,0,0
local mods={}
for rank=1,5000 do
 local next,p=R.start(state,15);assert(next and p.rank==rank);state=next
 local graph=X.generate(1,1,1,rank)
 assert(graph.seed==p.seed and graph.depth==p.depth and graph.rift.rank==rank)
 assert(graph.curse.hp==p.hp and graph.curse.damage==p.damage)
 mods[p.modifier.id]=true
 assert(L.build(graph).rooms[graph.boss])
 local normal=X.generate(p.seed,p.depth,1);assert(not normal.rift and normal.curse.hp==1)
 local id=graph.boss
 assert(not R.finish(state,rank,0,40))
 assert(Room.claim(state.claims,p.seed,p.depth,id,"boss"))
 assert(not Room.claim(state.claims,p.seed,p.depth,id,"boss"))
 local saved=S.unpack(S.pack({rift=state,expedition_seed=p.seed,expedition_depth=p.depth}))
 assert(saved.rift.rank==rank and saved.rift.mode)
 assert(not Room.claim(saved.rift.claims,p.seed,p.depth,id,"boss"))
 assert(not R.finish(saved.rift,rank,40,40))
 local completed,reward=R.finish(saved.rift,rank,0,40)
 assert(completed.best==rank and reward.item.rarity==(rank%5==0 and "mythic" or "legendary"))
 assert(reward.item.unique_effects[#reward.item.unique_effects].id=="rift_conqueror")
 assert(not R.finish(completed,rank,0,40))
 assert(R.reward(rank).item.id==reward.item.id)
 assert(reward.gold<=10120 and reward.essence<=1015 and reward.cores<=5)
 local item=S.unpack(S.pack({inventory={reward.item},rift=completed})).inventory[1]
 assert(item.unique_effects[#item.unique_effects].id=="rift_conqueror" and Syn.stats({[item.slot]=item},{}).damage_multiplier>=1.06)
 gold=gold+reward.gold;essence=essence+reward.essence;cores=cores+reward.cores;state=completed
end
for _,m in ipairs(R.modifiers) do assert(mods[m.id]) end
assert(R.mastery(state).attack==70)
local old=S.unpack({version=3});assert(old.rift.best==0 and not old.rift.mode)
assert(R.profile(R.MAX_RANK).seed<2147483647)
assert(not R.start({best=R.MAX_RANK},100))
print(string.format("RIFT ECONOMY 5000 ranks: gold %d essence %d cores %d; mastery attack %d",gold,essence,cores,R.mastery(state).attack))
local builds={
 {"attack",{"ember_rod","ember_mail","ember_seal"},"rune_echo"},
 {"defense",{"mist_staff","mist_veil","mist_locket"},"rune_aegis"},
 {"mixed",{"ember_rod","mist_veil","mist_locket"},"rune_echo"}
}
local low,high=0,0
for _,b in ipairs(builds) do
 for _,rank in ipairs({1,10,30,100}) do
  local g=X.generate(1,1,1,rank);local wins,seconds=0,0
  for i=1,500 do
   local eq={}
   for j,id in ipairs(b[2]) do local item=G.generate(i*7919+j*65537,20,"mythic",true,{id});item.sockets={b[3]};eq[item.slot]=item end
   local gear,syn=Gear.stats(eq),Syn.stats(eq,{})
   local master=R.mastery({best=rank-1})
   local hero={hp=100+gear.max_hp+syn.max_hp+master.max_hp,defense=gear.defense+syn.defense+master.defense,
    dps=(16+gear.attack+syn.attack+master.attack)*syn.damage_multiplier/(.88*(1-math.min(30,gear.haste+syn.haste)/100)),dodge=.35}
   local result=R.simulate(g,i*104729,hero)
   assert(result.attacks<=200 and result.seconds>0)
   if result.won then wins=wins+1 end;seconds=seconds+result.seconds
  end
  if rank==1 then low=low+wins elseif rank==100 then high=high+wins end
  print(string.format("RIFT BUILD %s rank %d: %d/500, average %.2fs",b[1],rank,wins,seconds/500))
 end
end
assert(low>high and low>0)
print("OK: 5000 rift ranks, 6000 model fights, reward replay/full inventory and v3")

-- Контроль прогрессии с экипировкой уровня награды предыдущих рангов, тремя
-- сокетами, завершённой эволюцией и высокоуровневыми пассивными навыками.
local Skill=require("progression.skill_tree")
local Spec=require("progression.specializations")
local ranks={arcane_focus=5,quick_cast=5,ward=5,relic_bond=3}
local spec_ranks={arcane_path=3,survival_path=3,relic_path=3,arcane_mastery=2,survival_instinct=2,relic_resonance=2}
assert(Skill.validate(ranks) and Spec.validate(spec_ranks))
local sk,sp=Skill.stats(ranks),Spec.stats(spec_ranks)
for _,b in ipairs(builds) do
 for _,rank in ipairs({10,30,100,300}) do
  local g=X.generate(1,1,1,rank)
  local wins,seconds=0,0
  local level=12+math.floor((rank-1)/2)
  for i=1,500 do
   local eq={}
   for j,id in ipairs(b[2]) do
    local item=G.generate(i*7919+j*65537,level,"mythic",true,{id})
    item.sockets={b[3],b[3],"rune_aegis"};item.awakened=true;item.evolution=3
    eq[item.slot]=item
   end
   local gear,syn=Gear.stats(eq,sk.gear_multiplier*sp.gear_multiplier),Syn.stats(eq,ranks)
   local master=R.mastery({best=rank-1})
   local hero={hp=100+gear.max_hp+syn.max_hp+sp.max_hp+master.max_hp,defense=gear.defense+syn.defense+sk.defense+sp.defense+master.defense,
    dps=(16+gear.attack+syn.attack+master.attack)*syn.damage_multiplier*sk.damage_multiplier*sp.damage_multiplier/(.88*(1-math.min(30,gear.haste+syn.haste+sk.haste)/100)),dodge=.35}
   local result=R.simulate(g,i*104729,hero)
   assert(result.attacks<=200 and result.seconds>0)
   if result.won then wins=wins+1 end;seconds=seconds+result.seconds
  end
  print(string.format("RIFT GROWTH %s rank %d gear %d: %d/500, average %.2fs",b[1],rank,level,wins,seconds/500))
 end
end
print("OK: 6000 additional progression-model fights with maxed passive skills and evolved gear")
