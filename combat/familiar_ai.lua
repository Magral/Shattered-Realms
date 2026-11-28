-- Небольшая чистая модель поведения фамильяра.
local AI={}
function AI.new()
 return {cooldown=0,elapsed=0}
end
function AI.step(state,dt,has_target,interval)
 state.elapsed=state.elapsed+(dt or 0)
 state.cooldown=math.max(0,(state.cooldown or 0)-(dt or 0))
 if not has_target or state.cooldown>0 then return false end
 state.cooldown=math.max(0,tonumber(interval) or 2.2)
 return true
end
function AI.follow_offset(kind,elapsed)
 elapsed=elapsed or 0
 if kind=="guardian" then
  return -34+math.sin(elapsed*1.7)*4,-8+math.cos(elapsed*1.7)*3
 elseif kind=="relic" then
  return 24+math.cos(elapsed*1.9)*5,18+math.sin(elapsed*1.9)*5
 end
 return -25+math.sin(elapsed*2.1)*3,22+math.cos(elapsed*2.1)*4
end
return AI
