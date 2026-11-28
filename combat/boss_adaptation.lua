-- Адаптация босса к повторяющимся действиям игрока.
local A={}
A.counters={
 arcane={id="rune_guard",name="Рунный щит",resist="arcane",factor=0.16,attack="arcane_pulse"},
 fire={id="cinder_guard",name="Пепельный панцирь",resist="fire",factor=0.18,attack="ember_wave"},
 ice={id="frost_guard",name="Морозная броня",resist="ice",factor=0.18,attack="frost_nova"},
 physical={id="iron_guard",name="Железная стойка",resist="physical",factor=0.15,attack="quake"}
}
function A.new()
 return {observed={arcane=0,fire=0,ice=0,physical=0},total=0,dominant=nil,adaptation=0}
end
function A.observe(state,kind,amount)
 if not state or not A.counters[kind] then return false end
 local value=math.max(0,tonumber(amount) or 0)
 if value==0 then return false end
 state.observed=state.observed or {arcane=0,fire=0,ice=0,physical=0}
 state.observed[kind]=(state.observed[kind] or 0)+value
 state.total=(state.total or 0)+value
 local best,best_value=nil,0
 for id,n in pairs(state.observed) do if n>best_value then best,best_value=id,n end end
 if state.total>=120 and best_value/state.total>=0.55 then
  state.dominant=best
  state.adaptation=math.min(3,math.floor(best_value/state.total*4))
 else
  state.dominant=nil
  state.adaptation=0
 end
 return true
end
function A.profile(state)
 if not state or not state.dominant then return nil end
 local c=A.counters[state.dominant]
 return {id=c.id,name=c.name,resist=c.resist,resistance=math.min(0.30,c.factor*(state.adaptation or 1)),attack=c.attack}
end
function A.damage(state,kind,amount)
 amount=math.max(0,tonumber(amount) or 0)
 if amount==0 then return 0 end
 local p=A.profile(state)
 if p and p.resist==kind then return math.max(1,math.floor(amount*(1-p.resistance))) end
 return math.max(0,math.floor(amount or 0))
end
return A
