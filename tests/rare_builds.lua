local G=require("loot.generator")
local M=require("loot.materials")
local E=require("loot.enchanting")
local S=require("loot.save_data")
local Gear=require("loot.equipment")
local Syn=require("loot.synergy")
local R=require("loot.relic_effects")
local Boss=require("combat.world_boss")
local seen={}
for i=1,10000 do
 local rarity=i%2==0 and "legendary" or "mythic"
 local item=G.generate(i*7919,12,rarity)
 local again=G.generate(i*7919,12,rarity)
 assert(#item.unique_effects==(rarity=="legendary" and 2 or 3))
 local ids={}
 for j,e in ipairs(item.unique_effects) do
  assert(not ids[e.id] and e.id==again.unique_effects[j].id and e.power==again.unique_effects[j].power)
  ids[e.id]=true;seen[e.id]=true
  if e.power then assert(e.power>.05 and e.power<.25) end
 end
 local restored=S.unpack(S.pack({inventory={item}})).inventory[1]
 local r=R.stats({[item.slot]=item});local s=R.stats({[item.slot]=restored})
 for id,value in pairs(r) do assert(math.abs(value-s[id])<.000001) end
 local stock={rune_flame=1,rune_wind=1,rune_stone=1,emerald=1,core=4}
 local gold,essence=500,50
 local ok
 stock,gold,essence,ok=M.craft(stock,"rune_echo",gold,essence);assert(ok)
 stock,gold,essence,ok=M.craft(stock,"rune_aegis",gold,essence);assert(ok)
 assert(gold==260 and essence==26 and M.count(stock,"core")==0)
 item,stock,gold,essence,ok=E.insert_owned(item,"rune_echo",stock,gold,essence);assert(ok)
 item,stock,gold,essence,ok=E.insert_owned(item,"rune_aegis",stock,gold,essence);assert(ok)
 local before=E.effective(item)
 item,stock,gold,essence,ok=E.extract(item,stock,gold,essence,1);assert(ok and item.sockets[1]=="rune_aegis" and M.count(stock,"rune_echo")==1)
 local after=E.effective(item);assert(after.attack==before.attack-5 and after.haste==before.haste-3)
 assert(not select(5,E.extract(item,stock,gold,essence,2)))
 assert(not select(5,E.insert_owned(G.generate(i,12,"epic"),"rune_echo",stock,gold,essence)))
 item,stock,gold,essence,ok=E.insert_owned(item,"rune_echo",stock,gold,essence);assert(ok and gold==215 and essence==25)
 local saved=S.unpack(S.pack({inventory={item},materials=stock}));assert(saved.inventory[1].sockets[1]=="rune_aegis" and saved.inventory[1].sockets[2]=="rune_echo")
end
for _,id in ipairs({"phoenix","living_ward","time_fracture","devour","rift_sight","starfall","blood_oath","aegis_memory","tempest"}) do assert(seen[id],id) end
-- Модель боёв с одинаковыми seed и ограниченной конверсией характеристик, не runtime.
local builds={
 {"attack",{"ember_rod","ember_mail","ember_seal"},"rune_echo"},
 {"defense",{"mist_staff","mist_veil","mist_locket"},"rune_aegis"},
 {"mixed",{"ember_rod","mist_veil","mist_locket"},"rune_echo"}
}
for _,build in ipairs(builds) do
 local wins,seconds=0,0
 for i=1,2000 do
  local gear={}
  for j,id in ipairs(build[2]) do
   local item=G.generate(i*7919+j*65537,8,"legendary",nil,{id})
   item.sockets={build[3]};gear[item.slot]=item
  end
  local g=Gear.stats(gear);local s=Syn.stats(gear,{})
  local a=R.stats(gear)
  local hero={hp=100+(g.max_hp+s.max_hp)*.55,defense=math.floor((g.defense+s.defense)*.40),dps=(8+(g.attack+s.attack)*.20)*s.damage_multiplier*(1+math.min(30,g.haste+s.haste)/100),dodge=.35,element="arcane"}
  -- Учёт экономического риска Взора в модели через эффективную защиту.
  hero.defense=math.max(0,hero.defense-math.floor(a.rift_sight*20))
  local result=Boss.simulate("moor",i*7919,hero)
  assert(result.attacks<=100 and hero.dps>0 and hero.hp>0)
  if result.won then wins=wins+1 end;seconds=seconds+result.seconds
 end
 assert(wins>0 and wins<=2000)
 print(string.format("RARE BUILD %s: %d/2000, average %.2fs",build[1],wins,seconds/2000))
end
print("OK: 10000 legendary/mythic items, rare recipes/extraction/v3, 6000 model fights")
