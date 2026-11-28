local R=require("world.rift")
local X=require("world.expedition")
local S=require("loot.save_data")
local M=require("loot.materials")
local E=require("loot.enchanting")
local G=require("loot.generator")
local Boss=require("combat.dungeon_boss")
local biomes,pairs_seen,mechanics={},{},{}
for rank=1,10000 do
 local p=R.profile(rank);local q=R.profile(rank)
 assert(p.seed==q.seed and p.biome.id==q.biome.id and p.hp==q.hp)
 local graph=X.generate(1,1,1,rank)
 assert(graph.biome.id==p.biome.id and graph.curse.reward<=1.5)
 biomes[p.biome.id]=true
 if rank>=10 then assert(p.secondary and p.secondary.id~=p.modifier.id);pairs_seen[p.modifier.id..":"..p.secondary.id]=true end
 if p.mythic then local b=Boss.new(graph.depth,p.biome.attack)
  for i=1,6 do local a=R.attack(b,graph.depth,100,0,p)
   assert(Boss.warning(a.kind) and a.warning>=.85 and a.cooldown>=1.2)
   if i%3==0 then assert(a.special==p.biome.mechanic and a.targeted);mechanics[a.special]=true;if a.guard then assert(R.guard_damage(a,100)==75) end end
  end
 end
 local reward=R.reward(rank)
 assert(reward.shards>=1 and reward.shards<=4 and reward.embers==(p.mythic and 1 or 0))
end
local n=0;for _ in pairs(pairs_seen) do n=n+1 end
assert(n==12)
for _,b in ipairs(R.biomes) do assert(biomes[b.id] and mechanics[b.mechanic]) end
assert(not select(2,R.choose_path({best=9})))
local state=R.normalize({best=100,rank=101,mode=true})
for i=1,4 do local next,ok=R.choose_path(state);assert(ok and next.path~=state.path)
 state=S.unpack(S.pack({rift=next})).rift
 assert(state.path==next.path and state.best==100 and state.rank==101)
 local bonus=R.mastery(state);assert(bonus.attack>=7 and bonus.max_hp>=20)
end
assert(state.path=="balanced")
for i=1,3000 do
 local stock={rune_echo=1,rune_aegis=1,rift_shard=10,mythic_ember=2}
 local gold,essence=1000,100
 local ok
 stock,gold,essence,ok=M.craft(stock,"rune_nexus",gold,essence);assert(ok)
 stock,gold,essence,ok=M.craft(stock,"rune_eternity",gold,essence);assert(ok)
 assert(gold==400 and essence==40 and M.count(stock,"rift_shard")==0 and M.count(stock,"mythic_ember")==0)
 local legendary=G.generate(i*7919,20,"legendary")
 assert(not select(5,E.insert_owned(legendary,"rune_nexus",stock,gold,essence)))
 local item=G.generate(i*7919,20,"mythic")
 item,stock,gold,essence,ok=E.insert_owned(item,"rune_nexus",stock,gold,essence);assert(ok)
 item,stock,gold,essence,ok=E.insert_owned(item,"rune_eternity",stock,gold,essence);assert(ok)
 local saved=S.unpack(S.pack({inventory={item},materials=stock,rift=state}))
 assert(#saved.inventory[1].sockets==2 and E.effective(saved.inventory[1]).attack==E.effective(item).attack)
 item,stock,gold,essence,ok=E.extract(item,stock,gold,essence,1);assert(ok and M.count(stock,"rune_nexus")==1)
 assert(not select(4,M.craft(stock,"rune_nexus",gold,essence)))
end
assert(R.item_level(1000)>R.item_level(300) and R.item_level(R.MAX_RANK)<100000)
print("OK: 10000 rift profiles, 12 ordered modifier pairs, 3 mythic mechanics, 3000 exclusive recipe/save cycles and mastery paths")
