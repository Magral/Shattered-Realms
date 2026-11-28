-- Массовая модель открытого мира и регрессии региональных боссов.
do
 local C=require("world.chunks")
 local E=require("combat.world_elite")
 local B=require("combat.world_boss")
 local Boss=require("combat.dungeon_boss")
 local Camps=require("world.camps")
 local Save=require("loot.save_data")
 local Relic=require("loot.relic_effects")
 local R=require("combat.rewards")
 local Data=require("combat.enemy_data")
 local seen,roaming,sites={},{},{}
 local elite_n,total_n=0,0
 for cy=-25,25 do for cx=-25,25 do
  local p=C.landmark(73421,cx,cy)
  if p and p.kind=="world_boss" then
   sites[p.biome]=(sites[p.biome] or 0)+1
   local e=Camps.encounters(p)[1]
   assert(e.world_boss and e.boss and e.site_id==p.site_id and C.walkable(73421,e.x,e.y))
   assert(Camps.total(p)==1 and p.site_id:match("^world%-boss:"))
   local same=C.landmark(73421,cx,cy)
   assert(same.site_id==p.site_id and same.site_seed==p.site_seed)
   local claims={}
   assert(not Camps.claim(claims,p,p.x,p.y,0,40))
   assert(Camps.defeat(claims,p,1) and not Camps.defeat(claims,p,1) and not Camps.defeat(claims,p,2))
   claims=Save.unpack(Save.pack({dungeon_claims=claims})).dungeon_claims
   assert(not Camps.claim(claims,p,p.x,p.y,40,40))
   local reward=Camps.claim(claims,p,p.x,p.y,0,40)
   assert(reward and reward.item.rarity=="legendary" and #reward.item.unique_effects==2)
   local saved=Save.unpack(Save.pack({dungeon_claims=claims,equipment={[reward.item.slot]=reward.item}}))
   assert(not Camps.claim(saved.dungeon_claims,p,p.x,p.y,0,40))
   local stats=Relic.stats(saved.equipment)
   for _,effect in ipairs(reward.item.unique_effects) do assert(stats[effect.id]==effect.power) end
  end
  for _,e in ipairs(C.encounters(73421,cx,cy)) do
   if not e.site_id then
    total_n=total_n+1
    if e.elite then
     elite_n=elite_n+1;assert(e.x^2+e.y^2>=520^2)
     roaming[E.roll(e.seed).id]=true
    end
   end
  end
 end end
 for _,id in ipairs({"forest","grove","moor"}) do assert((sites[id] or 0)>0,"missing world boss "..id) end
 assert(elite_n/total_n>.025 and elite_n/total_n<.07)
 for i=1,10000 do
  local seed=i*7919
  local p=E.roll(seed);seen[p.id]=true
  assert(E.roll(seed).id==p.id and E.incoming(p,0)==0 and E.incoming(p,1)==1)
  local d={};for k,v in pairs(Data.get("thorn_wolf")) do d[k]=v end
  E.apply(d,p);assert(d.hp>=60 and d.hp<=90 and d.damage>=8 and d.damage<=12 and d.speed>0)
  local r=R.roll("thorn_wolf",seed,1,"grove",p)
  assert(r.item and r.item.rarity~="common" and r.item.rarity~="uncommon" and r.xp>=20 and r.essence>=2)
 end
 for _,id in ipairs({"armored","swift","furious","ancient"}) do assert(seen[id] and roaming[id]) end
 local heroes={{hp=90,dps=5,defense=0,dodge=.12},{hp=150,dps=15,defense=5,dodge=.55}}
 for _,id in ipairs({"forest","grove","moor"}) do
  local b=B.new(id)
  local a=B.attack(b,B.get(id).depth,240,0)
  assert(a.kind=="void_burst" or a.kind=="arcane_pulse")
  b=B.new(id)
  local max=b.hp
  Boss.damage(b,max*.36);assert(b.phase==2)
  Boss.damage(b,max*.34);assert(b.phase==3)
  local wins={0,0};local seconds={0,0}
  for h,hero in ipairs(heroes) do
   for seed=1,1000 do
    local result=B.simulate(id,seed*7919,hero)
    assert(result.attacks<=100 and result.seconds>0)
    if result.won then wins[h]=wins[h]+1 end
    seconds[h]=seconds[h]+result.seconds
    if seed<=10 then local same=B.simulate(id,seed*7919,hero);assert(same.won==result.won and same.seconds==result.seconds) end
   end
  end
  print(string.format("WORLD BOSS %s: novice %d/1000, equipped %d/1000; average %.1fs / %.1fs; sites %d",id,wins[1],wins[2],seconds[1]/1000,seconds[2]/1000,sites[id]))
  assert(wins[2]>wins[1] and wins[2]>=800,"equipped win-rate below target: "..id)
 end
 print(string.format("OK: 2601 world chunks, %d/%d roaming elites, 10000 elite rewards, 6000 model boss fights and v3",elite_n,total_n))
end
