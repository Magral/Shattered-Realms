-- Модификаторы открытого мира не меняют прежние элиты подземелий.
local M={}
local variants={
 {id="armored",name="Бронированный",hp=1.55,damage=1.10,speed=.90,cooldown=1,mitigation=.22,tint={.72,.83,1}},
 {id="swift",name="Стремительный",hp=1.25,damage=1.10,speed=1.35,cooldown=.82,mitigation=0,tint={.65,1,.8}},
 {id="furious",name="Яростный",hp=1.35,damage=1.42,speed=1.05,cooldown=.92,mitigation=0,tint={1,.55,.45}},
 {id="ancient",name="Древний",hp=1.85,damage=1.18,speed=.88,cooldown=1.10,mitigation=.08,tint={1,.8,.45}}
}
function M.roll(seed) return variants[(math.floor(seed/13)+seed%17)%#variants+1] end
function M.apply(data,p)
 data.hp=math.floor(data.hp*p.hp)
 data.damage=math.floor(data.damage*p.damage)
 data.speed=data.speed*p.speed
 if data.dash_speed then data.dash_speed=data.dash_speed*p.speed end
 data.attack_cooldown=data.attack_cooldown*p.cooldown
 return data
end
function M.incoming(p,amount)
 amount=math.max(0,amount or 0)
 if not p or amount==0 then return amount end
 return math.max(1,math.floor(amount*(1-p.mitigation)))
end
return M
