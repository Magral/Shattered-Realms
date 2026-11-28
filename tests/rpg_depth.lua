-- Независимый тестовый файл: не увеличиваем число локальных переменных tests/run.lua.
local G=require("loot.generator")
local C=require("loot.crafting")
local E=require("loot.enchanting")
local F=require("loot.filter")
local S=require("loot.save_data")
local Gear=require("loot.equipment")
local Inv=require("loot.inventory")
local Syn=require("loot.synergy")
local B=require("world.biomes")
local bases,affixes={},{}
local max_haste=0
for i=1,12000 do
 local seed=i*7919
 local a=G.generate(seed,5)
 local b=G.generate(seed,5)
 assert(a.id==b.id and a.attack==b.attack and a.rarity==b.rarity)
 bases[a.base_id]=true
 for _,v in ipairs(a.affixes) do affixes[v.id]=true end
 local x,y=G.generate(seed,5,"epic",nil,B.get("grove").pool),G.generate(seed,5,"epic",nil,B.get("moor").pool)
 assert(x.set_id and y.set_id)
 local item,gold,essence,ok=E.insert(x,"ruby",500,50)
 assert(ok and gold==455 and essence==46 and not x.sockets)
 item,gold,essence,ok=E.insert(item,"rune_flame",gold,essence)
 assert(ok and gold==390 and essence==40)
 local same,g,e,allowed=E.insert(item,"emerald",gold,essence)
 assert(not allowed and same==item and g==gold and e==essence)
 local awakened,ag,ae,success=E.awaken(item,gold,essence)
 assert(success and ag==210 and ae==22)
 assert(not select(4,E.awaken(awakened,ag,ae)))
 assert(not select(4,E.insert(x,"ruby",0,0)))
 local before=E.effective(awakened)
 local after=S.unpack(S.pack({inventory={awakened},loot_filter=3}))
 local restored=after.inventory[1]
 assert(after.loot_filter==3 and E.awakened(restored) and #restored.sockets==2)
 assert(E.effective(restored).attack==before.attack)
 local upgraded,ug,ue,uok=C.upgrade(restored,ag,ae)
 assert(uok and ug>=0 and ue>=0 and E.awakened(upgraded) and #upgraded.sockets==2)
 local forged,fe,fok=C.reforge(upgraded,seed,ue)
 assert(fok and fe>=0 and E.awakened(forged) and #forged.sockets==2)
 assert(C.salvage(awakened).gold==C.salvage(x).gold)
 assert(C.salvage(awakened).essence==C.salvage(x).essence)
 assert(C.salvage(upgraded).gold < 500-ug)
 local stats=Gear.stats({[restored.slot]=restored})
 assert(stats.attack==before.attack)
 max_haste=math.max(max_haste,stats.haste)
 assert(stats.haste<=30)
 assert(Inv.compare(restored,{}).delta.attack==before.attack)
end
for _,id in ipairs({"ember_rod","ember_mail","ember_seal","mist_staff","mist_veil","mist_locket"}) do assert(bases[id],id) end
for _,id in ipairs({"fury","bulwark","renewal","wind"}) do assert(affixes[id],id) end
assert(F.salvage({rarity="common"},2) and not F.salvage({rarity="uncommon"},2))
assert(F.salvage({rarity="uncommon"},3) and not F.salvage({rarity="rare"},3))
assert(not F.salvage({rarity="common",unique_effect="x"},3))
assert(not F.salvage({rarity="common",unique_effects={{id="x"}}},3))
assert(not F.salvage({rarity="common",sockets={"ruby"}},3))
local old=S.unpack({version=3,inventory={{id="legacy",slot="weapon",rarity="rare",attack=7}}})
assert(old.loot_filter==1 and #old.inventory[1].sockets==0 and E.effective(old.inventory[1]).attack==7)
local bad=S.unpack({version=3,loot_filter=999,inventory={{id="broken",slot="weapon",rarity="rare",level=1,sockets={"bad","ruby"},awakened=true}}})
assert(bad.loot_filter==1 and #bad.inventory[1].sockets==0 and not bad.inventory[1].awakened)
-- Два комплекта, по 1000 процедурных билдов каждого, с гарантированными слотами.
local report={}
for _,set in ipairs({{"emberforged",{"ember_rod","ember_mail","ember_seal"}},{"mistguard",{"mist_staff","mist_veil","mist_locket"}}}) do
 local sum={attack=0,defense=0,max_hp=0,haste=0}
 for i=1,1000 do
  local equipment={}
  for j,id in ipairs(set[2]) do
   local item=G.generate(i*7919+j*65537,5,"epic",nil,{id})
   equipment[item.slot]=item
  end
  local gear=Gear.stats(equipment)
  local synergy=Syn.stats(equipment,{})
  for k in pairs(sum) do sum[k]=sum[k]+gear[k]+synergy[k] end
  assert(set[1]=="emberforged" and synergy.attack>=4 and synergy.damage_multiplier>=1.12 or set[1]=="mistguard" and synergy.defense>=3 and synergy.max_hp>=18)
 end
 report[set[1]]=sum
 print(string.format("RPG BUILD %s: attack %.2f defense %.2f hp %.2f haste %.2f",set[1],sum.attack/1000,sum.defense/1000,sum.max_hp/1000,sum.haste/1000))
end
assert(report.emberforged.attack>report.mistguard.attack and report.mistguard.defense>report.emberforged.defense)
print("OK: 12000 loot/enchant/economy/save cycles, 2000 builds, filter migration v3")
