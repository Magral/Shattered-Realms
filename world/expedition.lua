-- Детерминированная модель экспедиции; не зависит от Defold.
local D=require("world.dungeon")
local Random=require("core.random")
local Rift=require("world.rift")
local E={}
E.biomes={
 {id="crypt",name="Затопленная крипта",boss="warden",hp=1.15,damage=1.0,attack="spore_ring"},
 {id="forge",name="Пепельная кузня",boss="colossus",hp=1.25,damage=1.1,attack="slam"},
 {id="rift",name="Разлом пустоты",boss="oracle",hp=0.95,damage=1.2,attack="void_burst"}
}
E.curses={
 {id="none",hp=1,damage=1,reward=1},
 {id="fury",hp=1,damage=1.25,reward=1.3},
 {id="fortified",hp=1.35,damage=1,reward=1.3},
 {id="doom",hp=1.2,damage=1.2,reward=1.5}
}
function E.generate(seed,depth,curse_index,rift_rank)
 local rift=rift_rank and rift_rank>0 and Rift.profile(rift_rank) or nil
 if rift then seed,depth,curse_index=rift.seed,rift.depth,rift.curse end
 local rng=Random.new(seed)
 local g=D.generate(seed,depth)
 local biome=E.biomes[rng:integer(1,#E.biomes)]
 local curse=E.curses[rng:integer(1,#E.curses)]
 g.biome=biome; g.curse=E.curses[curse_index] or curse
 if rift then g.rift=rift;g.biome=rift.biome;g.curse={id=rift.modifier.id,hp=rift.hp,damage=rift.damage,reward=rift.reward} end
 for _,room in ipairs(g.rooms) do
    if room.kind=="treasure" then room.secret=true
    elseif room.kind=="trap" then room.event="altar" end
 end
 return g
end
function E.boss_stats(g)
 return {hp=math.floor((180+45*g.depth)*g.biome.hp*g.curse.hp),
 damage=g.biome.damage*g.curse.damage,attack=g.biome.attack}
end
function E.event(choice)
 if choice=="offer" then return {hp_cost=15,reward=3} end
 if choice=="leave" then return {hp_cost=0,reward=0} end
end
function E.scale_reward(reward,g)
 reward.gold=math.floor(reward.gold*g.curse.reward)
 reward.essence=math.floor(reward.essence*g.curse.reward)
 return reward
end
return E
