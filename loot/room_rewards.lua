-- Награда за победу не зависит от места в сумке.
local M={}
function M.reward(depth,kind)
 depth=math.max(1,math.min(20,math.floor(tonumber(depth) or 1)))
 if kind=="combat" then return {xp=8+3*depth,gold=5+2*depth,essence=1+math.floor(depth/5)} end
 if kind=="elite" then return {xp=16+5*depth,gold=12+4*depth,essence=2+math.floor(depth/3)} end
 if kind=="boss" then return {xp=30+8*depth,gold=0,essence=0} end
end
function M.claim(claims,seed,depth,room,kind)
 local reward=M.reward(depth,kind)
 if not reward then return nil end
 local key=seed..":"..depth..":"..room..":combat"
 if claims[key] then return nil end
 claims[key]=true
 return reward
end
return M
