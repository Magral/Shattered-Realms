-- Каталог гарантированных легендарных реликвий с детерминированными параметрами.
local R={}
R.catalog={
 {id="heart_of_ember",name="Сердце углей",slot="accessory",effect="phoenix",description="После смертельного удара оставляет 1 здоровье; перезарядка 180 секунд.",power=0.12},
 {id="eye_of_the_rift",name="Око разлома",slot="accessory",effect="rift_sight",description="Увеличивает количество золота и эссенции, но усиливает получаемый урон.",power=0.10},
 {id="rootbound_crown",name="Корона древнего корня",slot="accessory",effect="living_ward",description="Периодически создаёт защитный барьер.",power=0.14},
 {id="hourglass_of_ashes",name="Песочные часы пепла",slot="accessory",effect="time_fracture",description="Критические попадания замедляют поражённую цель.",power=0.08},
 {id="devourer_fang",name="Клык пожирателя",slot="weapon",effect="devour",description="Убийство элитного врага восстанавливает часть здоровья.",power=0.06},
 {id="starfall_seal",name="Печать звездопада",slot="accessory",effect="starfall",description="Каждое четвёртое активное заклинание наносит усиленный урон.",power=0.16}
}
function R.generate(seed,depth)
 seed=math.floor(math.abs(tonumber(seed) or 1))
 depth=math.max(1,math.min(20,math.floor(tonumber(depth) or 1)))
 local index=(seed*17+depth*31+math.floor(seed/7))%#R.catalog+1
 local base=R.catalog[index]
 local roll=((seed%10000)*5245+depth*2345)%10000
 local power=base.power*(0.9+(roll%201)/1000)*(1+depth*0.008)
 return {id="relic_"..base.id.."_"..seed,name=base.name,slot=base.slot,rarity="legendary",
  base_id=base.id,icon=base.slot=="weapon" and "item_wand" or "item_ring",affixes={},
  rarity_name="Легендарный",level=depth+2,attack=base.slot=="weapon" and 8+depth*2 or 0,
  defense=(base.effect=="living_ward" or base.effect=="phoenix" or base.effect=="time_fracture") and 3+math.floor(depth/4) or 0,
  max_hp=base.effect=="phoenix" and 12+depth*2 or 0,
  haste=base.effect=="rift_sight" and 2+math.floor(depth/4) or 0,
  unique_effect=base.effect,unique_name=base.name,unique_effects={{id=base.effect,name=base.name,power=power}},
  relic_description=base.description,relic_power=power}
end
return R
