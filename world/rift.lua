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
M.biomes={
 {id="crystal",name="Кристальная бездна",boss_name="Страж кристаллов",hp=1.12,damage=1,attack="spore_ring",mechanic="barrier"},
 {id="cinder",name="Пепельные глубины",boss_name="Пепельный титан",hp=1.18,damage=1.05,attack="slam",mechanic="eruption"},
 {id="void",name="Звёздная пустошь",boss_name="Оракул пустоты",hp=1,damage=1.08,attack="void_burst",mechanic="collapse"}
}
M.paths={{id="balanced",name="Равновесие"},{id="fury",name="Ярость"},{id="guard",name="Стойкость"},{id="vitality",name="Жизнь"}}
function M.path(id)
 for _,v in ipairs(M.paths) do if v.id==id then return v end end
 return M.paths[1]
end
function M.effective_rank(rank) return rank<=300 and rank or 300+200*(math.sqrt(1+(rank-300)/100)-1) end
function M.item_level(rank) return math.min(100000,12+math.floor(M.effective_rank(rank)/2)) end
local function int(v,lo,hi)
 local n=tonumber(v)
 if not n or n~=n or n==math.huge or n==-math.huge then n=lo end
 return math.max(lo,math.min(hi,math.floor(n)))
end
function M.profile(rank)
 rank=int(rank,1,M.MAX_RANK)
 local seed=100000000+rank*1999
 local rng=RNG.new(seed)
 local index=rng:integer(1,#M.modifiers)
 local mod=M.modifiers[index]
 local second=rank>=10 and M.modifiers[(index+rng:integer(1,#M.modifiers-1)-1)%#M.modifiers+1] or nil
 local biome=M.biomes[rng:integer(1,#M.biomes)]
 local mythic=rank%5==0
 local scale=M.effective_rank(rank)-1
 local function mix(key) return mod[key]*(second and (1+(second[key]-1)*.35) or 1) end
 return {rank=rank,seed=seed,depth=8+math.min(12,math.floor((rank-1)/5)),curse=1,modifier=mod,secondary=second,biome=biome,mythic=mythic,
 hp=(1+.085*scale)*mix("hp")*(mythic and 1.20 or 1),
 damage=(1+.0075*scale)*mix("damage")*(mythic and 1.12 or 1),reward=math.min(1.5,mix("reward")),tempo=mix("tempo")*(mythic and .90 or 1)}
end
function M.normalize(v)
 v=type(v)=="table" and v or {}
 local best=int(v.best,0,M.MAX_RANK)
 local rank=int(v.rank,0,math.min(M.MAX_RANK,best+1))
 if rank~=0 and rank~=best and rank~=best+1 then rank=0 end
 local out={best=best,rank=rank,mode=v.mode==true and rank>0,claims={},path=best>=10 and M.path(v.path).id or "balanced"}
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
 local path=M.path(state and state.path).id
 if path=="fury" then return {attack=math.floor(n*1.65),defense=math.floor(n*.25),max_hp=n*2} end
 if path=="guard" then return {attack=math.floor(n*.7),defense=n,max_hp=n*3} end
 if path=="vitality" then return {attack=math.floor(n*.85),defense=math.floor(n*.4),max_hp=n*6} end
 return {attack=n,defense=math.floor(n/2),max_hp=n*3}
end
function M.choose_path(state)
 local out=M.normalize(state)
 if out.best<10 then return out,false end
 for i,v in ipairs(M.paths) do if v.id==out.path then out.path=M.paths[i%#M.paths+1].id;return out,true end end
 return out,false
end
function M.reward(rank)
 local p=M.profile(rank)
 local item=Items.generate(p.seed+17,M.item_level(rank),p.mythic and "mythic" or "legendary",true)
 item.id="rift_"..rank.."_"..item.id
 item.name=(p.mythic and "Венец бездны: " or "Трофей разлома: ")..item.name
 item.unique_effects[#item.unique_effects]={id="rift_conqueror",name="Покоритель разломов"}
 item.unique_effect=item.unique_effects[1].id;item.unique_name=item.unique_effects[1].name
 return {item=item,gold=120+math.min(10000,12*rank),essence=15+math.min(1000,math.floor(rank/2)),cores=1+math.min(4,math.floor(rank/10)),shards=1+math.min(3,math.floor(rank/25)),embers=p.mythic and 1 or 0}
end
function M.finish(state,rank,count,capacity)
 if not state.mode or state.rank~=rank or rank~=state.best+1 or count>=capacity then return nil end
 local p=M.profile(rank);local boss=Dungeon.generate(p.seed,p.depth).boss
 if not state.claims or not state.claims[p.seed..":"..p.depth..":"..boss..":combat"] then return nil end
 local out=M.normalize(state);out.best=rank;return out,M.reward(rank)
end
function M.attack(boss,depth,dx,dy,p)
 local a=WorldBoss.attack(boss,depth,dx,dy)
 if not a then return nil end
 a.cooldown=math.max(1.2,a.cooldown*p.tempo)
 if p.mythic and boss.attack_index%3==0 then
  local mech=p.biome.mechanic;a.special=mech
  if mech=="barrier" then a.kind="spore_ring";a.warning=1.35;a.targeted=true;a.guard=.25
  elseif mech=="eruption" then a.kind="void_burst";a.warning=1.35;a.targeted=true;a.damage=math.floor(a.damage*1.12)
  else a.kind="slam";a.warning=1.1;a.targeted=true;a.cooldown=math.max(1.2,a.cooldown*.78) end
 end
 return a
end
function M.guard_damage(attack,damage) return math.max(0,math.floor(damage*(1-(attack and attack.guard or 0)))) end
function M.simulate(graph,seed,hero)
 local boss=Boss.new(graph.depth,graph.biome.attack)
 boss.max_hp=math.floor(boss.max_hp*graph.biome.hp*graph.curse.hp);boss.hp=boss.max_hp
 local rng=RNG.new(seed);local hp,seconds,attacks=hero.hp,0,0
 while hp>0 and boss.hp>0 and attacks<200 do
  local a=M.attack(boss,graph.depth,100,0,graph.rift)
  local dt=a.warning+a.cooldown
  local damage=hero.dps*(a.cooldown+a.warning*(1-(a.guard or 0)))*(.8+.4*rng:next_float())
  Boss.observe(boss,hero.element or "arcane",damage);Boss.damage(boss,damage,hero.element or "arcane")
  if boss.hp>0 and rng:next_float()>=hero.dodge then hp=hp-math.max(1,math.floor(a.damage*graph.biome.damage*graph.curse.damage)-hero.defense) end
  seconds=seconds+dt;attacks=attacks+1
 end
 return {won=boss.hp<=0 and hp>0,seconds=seconds,hp=math.max(0,hp),attacks=attacks}
end
return M
