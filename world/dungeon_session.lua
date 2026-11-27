local R=require("loot.dungeon_rewards")
local S={}
function S.claim(claims,seed,depth,room,kind,inventory,capacity,choice,specializations)
 if kind~="boss" and kind~="treasure" and kind~="altar" then return nil end
 local key=seed..":"..depth..":"..room
 if claims[key] or #inventory>=capacity then return nil end
 local reward_fn=R[kind]
 if type(reward_fn)~="function" then return nil end
 local reward=kind=="altar" and reward_fn(seed+room*104729,depth,choice,specializations) or reward_fn(seed+room*104729,depth)
 claims[key]=true
 return reward
end
return S
