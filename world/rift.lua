-- Детерминированные ранги, ограниченный журнал текущего похода и мастерство.
local RNG=require("core.random")
local Items=require("loot.generator")
local Boss=require("combat.dungeon_boss")
local WorldBoss=require("combat.world_boss")
local Dungeon=require("world.dungeon")
local M={MAX_RANK=1000000,UNLOCK_LEVEL=15}
M.modifiers={
 {id="iron",name="Железный заслон",hp=1.25,damage=1,reward=1.20,tempo=1},
 {id="wrath",name="Гнев бездны",hp=1,damage=1.25,reward=1.20,tempo=1},
 {id="storm",name="Буря времени",hp=1.05,damage=1.08,reward=1.25,tempo=.80},
 {id="abyss",name="Голод пустоты",hp=1.15,damage=1.15,reward=1.30,tempo=.92}
}
local function int(v,lo,hi)
 local n=tonumber(v)
 if not n or n~=n or n==math.huge or n==-math.huge then n=lo end
 return math.max(lo,math.min(hi,math.floor(n)))
end
function M.profile(rank)
 rank=int(rank,1,M.MAX_RANK)
 local seed=100000000+rank*1999
 local mod=M.modifiers[RNG.new(seed):integer(1,#M.modifiers)]
 local mythic=rank%5==0
 return {rank=rank,seed=seed,depth=8+math.min(12,math.floor((rank-1)/5)),curse=1,modifier=mod,mythic=mythic,
 hp=(1+.085*(rank-1))*mod.hp*(mythic and 1.20 or 1),
 damage=(1+.045*(rank-1))*mod.damage*(mythic and 1.12 or 1),reward=mod.reward,tempo=mod.tempo*(mythic and .90 or 1)}
end
function M.normalize(v)
 v=type(v)=="table" and v or {}
 local best=int(v.best,0,M.MAX_RANK)
 local rank=int(v.rank,0,math.min(M.MAX_RANK,best+1))
 if rank~=0 and rank~=best and rank~=best+1 then rank=0 end
 local out={best=best,rank=rank,mode=v.mode==true and rank>0,claims={}}
 if rank>0 and type(v.claims)=="table" then
  local p=M.profile(rank);local prefix=p.seed..":"..p.depth..":"
  for k,b in pairs(v.claims) do
   if type(k)=="string" and b==true and k:sub(1,#prefix)==prefix then
    local room,suffix=k:sub(#prefix+1):match("^(%d+)(.*)$")
    if room and tonumber(room)>=1 and tonumber(room)<=40 and (suffix=="" or suffix==":combat" or suffix==":relic") then out.claims[prefix..tonumber(room)..suffix]=true end
   end
  end
 end
 return out
end
function M.next_rank(state) if state.best<M.MAX_RANK then return state.best+1 end end
function M.start(state,level)
 local v=M.normalize(state);local rank=M.next_rank(v)
 if not rank or level<M.UNLOCK_LEVEL then return nil end
 if v.rank~=rank then v.rank=rank;v.claims={} end
 v.mode=true;return v,M.profile(rank)
end
function M.mastery(state)
 local n=math.floor(math.sqrt(state and state.best or 0))
 return {attack=n,defense=math.floor(n/2),max_hp=n*3}
end
function M.reward(rank)
 local p=M.profile(rank)
 local item=Items.generate(p.seed+17,math.min(100000,12+math.floor(rank/2)),p.mythic and "mythic" or "legendary",true)
 item.id="rift_"..rank.."_"..item.id
 item.name=(p.mythic and "Венец бездны: " or "Трофей разлома: ")..item.name
 item.unique_effects[#item.unique_effects]={id="rift_conqueror",name="Покоритель разломов"}
 item.unique_effect=item.unique_effects[1].id;item.unique_name=item.unique_effects[1].name
 return {item=item,gold=120+math.min(10000,12*rank),essence=15+math.min(1000,math.floor(rank/2)),cores=1+math.min(4,math.floor(rank/10))}
end
function M.finish(state,rank,count,capacity)
 if not state.mode or state.rank~=rank or rank~=state.best+1 or count>=capacity then return nil end
 local p=M.profile(rank);local boss=Dungeon.generate(p.seed,p.depth).boss
 if not state.claims or not state.claims[p.seed..":"..p.depth..":"..boss..":combat"] then return nil end
 local out=M.normalize(state);out.best=rank;return out,M.reward(rank)
end
function M.attack(boss,depth,dx,dy,p)
 local a=WorldBoss.attack(boss,depth,dx,dy)
 if a then a.cooldown=math.max(1.2,a.cooldown*p.tempo) end
 return a
end
function M.simulate(graph,seed,hero)
 local boss=Boss.new(graph.depth,graph.biome.attack)
 boss.max_hp=math.floor(boss.max_hp*graph.biome.hp*graph.curse.hp);boss.hp=boss.max_hp
 local rng=RNG.new(seed);local hp,seconds,attacks=hero.hp,0,0
 while hp>0 and boss.hp>0 and attacks<200 do
  local a=M.attack(boss,graph.depth,100,0,graph.rift)
  local dt=a.warning+a.cooldown
  local damage=hero.dps*dt*(.8+.4*rng:next_float())
  Boss.observe(boss,hero.element or "arcane",damage);Boss.damage(boss,damage,hero.element or "arcane")
  if boss.hp>0 and rng:next_float()>=hero.dodge then hp=hp-math.max(1,math.floor(a.damage*graph.biome.damage*graph.curse.damage)-hero.defense) end
  seconds=seconds+dt;attacks=attacks+1
 end
 return {won=boss.hp<=0 and hp>0,seconds=seconds,hp=math.max(0,hp),attacks=attacks}
end
return M
