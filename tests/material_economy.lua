local M=require("loot.materials")
local E=require("loot.enchanting")
local G=require("loot.generator")
local S=require("loot.save_data")
local C=require("loot.crafting")
local Gear=require("loot.equipment")
local counts={}
for _,biome in ipairs({"forest","grove","moor","dungeon"}) do
 local drops,elites=0,0
 local gems,runes,cores=0,0,0
 for i=1,10000 do
  local id,n=M.roll(73421,biome,false,i)
  local other,num=M.roll(73421,biome,false,i)
  assert(id==other and n==num)
  if id then
   drops=drops+1;counts[id]=(counts[id] or 0)+1
   if id:match("^rune_") then runes=runes+1 elseif id=="core" then cores=cores+1 elseif id=="ruby" or id=="sapphire" or id=="emerald" then gems=gems+1 end
  end
  local e,en=M.roll(73421,biome,true,i)
  assert(M.names[e] and en>=1);elites=elites+1
 end
 assert(drops>5500 and drops<6500 and gems>600 and gems<900 and runes>180 and runes<350 and cores>400 and cores<650)
 print(string.format("MATERIAL DROP %s: %d/10000, gems %d, runes %d, cores %d; elites %d/10000",biome,drops,gems,runes,cores,elites))
end
for i=1,10 do assert(counts[M.ids[i]],M.ids[i]) end -- две продвинутые руны только из рецептов
for i=1,3000 do
 local stock={wood=3,ore=2,spore=2,core=8}
 local gold,essence=1200,120
 local a,b,c,ok=M.craft(stock,"ruby",gold,essence)
 assert(ok and b==1182 and c==118 and a.ruby==1 and M.count(a,"ore")==0 and stock.ore==2)
 stock,gold,essence=a,b,c
 stock,gold,essence,ok=M.craft(stock,"rune_flame",gold,essence)
 assert(ok and stock.rune_flame==1 and M.count(stock,"ruby")==0 and stock.core==7)
 stock,gold,essence,ok=M.craft(stock,"emerald",gold,essence)
 assert(ok and stock.emerald==1)
 local item=G.generate(i*7919,12,"epic")
 local original=E.effective(item)
 item,stock,gold,essence,ok=E.insert_owned(item,"rune_flame",stock,gold,essence);assert(ok and M.count(stock,"rune_flame")==0)
 item,stock,gold,essence,ok=E.insert_owned(item,"emerald",stock,gold,essence);assert(ok and M.count(stock,"emerald")==0)
 for stage=1,3 do
  local before=E.effective(item)
  item,stock,gold,essence,ok=E.evolve(item,stock,gold,essence)
  assert(ok and E.stage(item)==stage and gold>=0 and essence>=0)
  local after=E.effective(item)
  assert(after.attack+after.defense+after.max_hp+after.haste>before.attack+before.defense+before.max_hp+before.haste)
  local saved=S.unpack(S.pack({inventory={item},materials=stock,material_serial=i}))
  item,stock=saved.inventory[1],saved.materials
  assert(saved.material_serial==i and E.stage(item)==stage and #item.sockets==2)
 end
 assert(stock.core==1 and gold==256 and essence==27)
 assert(not select(5,E.evolve(item,stock,gold,essence)))
 local before=E.effective(item)
 item,stock,gold,essence,ok=E.extract(item,stock,gold,essence)
 assert(ok and stock.emerald==1 and #item.sockets==1 and E.stage(item)==3)
 assert(E.effective(item).max_hp==before.max_hp-10)
 item,stock,gold,essence,ok=E.insert_owned(item,"emerald",stock,gold,essence)
 assert(ok and M.count(stock,"emerald")==0 and E.effective(item).max_hp==before.max_hp)
 assert(not select(5,E.insert_owned(item,"emerald",stock,gold,essence)))
 local forged,_,success=C.reforge(item,i,essence)
 assert(success and E.stage(forged)==3 and #forged.sockets==2)
 local stats=Gear.stats({[item.slot]=item})
 assert(stats.haste<=30 and stats.attack>=original.attack)
end
local old=S.unpack({version=3,inventory={{id="old",slot="weapon",rarity="epic",level=5,awakened=true,attack=9,sockets={"ruby"}}}})
assert(old.material_serial==0 and next(old.materials)==nil and E.stage(old.inventory[1])==1 and E.effective(old.inventory[1]).attack==17)
local bad=S.unpack({version=3,materials={ore=1e99,wood=-2,core=0/0,unknown=8},inventory={{id="bad",slot="weapon",rarity="epic",level=5,awakened=true,evolution=999}}})
assert(bad.materials.ore==999 and not bad.materials.wood and not bad.materials.core and not bad.materials.unknown and E.stage(bad.inventory[1])==1)
local stock={emerald=999}
local item=G.generate(12345,12,"epic");item.sockets={"emerald"}
assert(not select(5,E.extract(item,stock,100,10)))
assert(not select(4,M.craft({ore=0},"ruby",100,10)))
print("OK: 40000 ordinary + 40000 elite material rolls, 3000 craft/evolution/extraction cycles, v3 migration")
