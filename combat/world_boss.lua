-- Три региональных босса используют проверенную модель фаз и телеграфов.
local Boss=require("combat.dungeon_boss")
local RNG=require("core.random")
local M={}
local profiles={
 forest={name="Страж расколотого леса",depth=2,preferred="slam",hp=1.15,damage=1.05,relic="forest_guard",relic_name="Печать расколотого леса",slot="armor",effects={{id="living_ward",name="Защитная кора",power=.18},{id="phoenix",name="Последний росток",power=.10}},defense=7,max_hp=16,attack=0,haste=0},
 grove={name="Король древней рощи",depth=3,preferred="spore_ring",hp=1.22,damage=1.10,relic="grove_king",relic_name="Клинок короля рощи",slot="weapon",effects={{id="devour",name="Пожирание",power=.12},{id="time_fracture",name="Корни времени",power=.16}},defense=0,max_hp=5,attack=13,haste=2},
 moor={name="Оракул туманных топей",depth=4,preferred="void_burst",hp=1.18,damage=1.16,relic="moor_oracle",relic_name="Око болотного оракула",slot="accessory",effects={{id="starfall",name="Болотное затмение",power=.24},{id="rift_sight",name="Дар разлома",power=.12}},defense=3,max_hp=8,attack=3,haste=3}
}
function M.get(id) return profiles[id] or profiles.forest end
function M.new(id)
 local p=M.get(id)
 local state=Boss.new(p.depth,p.preferred)
 state.max_hp=math.floor(state.max_hp*p.hp);state.hp=state.max_hp
 return state
end
function M.reward(site)
 local p=M.get(site.biome)
 local effects={}
 for i,e in ipairs(p.effects) do effects[i]={id=e.id,name=e.name,power=e.power} end
 local item={id=p.relic..":"..site.site_id,base_id=p.relic,name=p.relic_name,slot=p.slot,
  rarity="legendary",rarity_name="Легендарный",icon=p.slot=="weapon" and "item_wand" or p.slot=="armor" and "item_armor" or "item_ring",
  level=p.depth+2,attack=p.attack,defense=p.defense,max_hp=p.max_hp,haste=p.haste,affixes={},
  unique_effect=effects[1].id,unique_name=effects[1].name,unique_effects=effects,relic_power=effects[1].power}
 return {item=item,gold=140+p.depth*20,essence=35+p.depth*5,xp=100+p.depth*20}
end
-- Босс не должен бесконечно атаковать зону, недостижимую для стоящего вдали игрока.
function M.attack(state,depth,dx,dy)
 local a=Boss.attack(state,depth)
 if not a then return nil end
 if a.kind~="void_burst" and a.kind~="arcane_pulse" and not Boss.hit(a.kind,dx,dy) then
  a.kind="void_burst"
  a.warning=math.max(1,a.warning)
 end
 return a
end
-- Расчётная модель одиночного боя: DPS/защита/вероятность ухода из зоны.
-- Реальное перемещение, FPS, группы врагов и сенсорный ввод здесь не моделируются.
function M.simulate(id,seed,hero)
 local p=M.get(id)
 local boss=M.new(id)
 local rng=RNG.new(seed)
 local hp=hero.hp
 local seconds,attacks=0,0
 local phases={[1]=true}
 while hp>0 and boss.hp>0 and attacks<100 do
  local attack=M.attack(boss,p.depth,hero.distance or 100,0)
  local duration=attack.warning+attack.cooldown
  local damage=hero.dps*duration*(.8+.4*rng:next_float())
  Boss.observe(boss,hero.element or "arcane",damage)
  Boss.damage(boss,damage,hero.element or "arcane")
  phases[boss.phase]=true
  seconds=seconds+duration;attacks=attacks+1
  if boss.hp>0 and rng:next_float()>=hero.dodge then
   local x=attack.kind=="spore_ring" and 100 or 0
   if Boss.hit(attack.kind,x,0) then hp=hp-math.max(1,math.floor(attack.damage*p.damage)-hero.defense) end
  end
 end
 return {won=boss.hp<=0 and hp>0,seconds=seconds,attacks=attacks,hp=math.max(0,hp),phases=phases}
end
return M
