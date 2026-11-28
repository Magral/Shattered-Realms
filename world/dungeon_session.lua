local R=require("loot.dungeon_rewards")
local S={}
function S.claim(claims,seed,depth,room,kind,inventory,capacity,choice,specializations)
 if kind~="boss" and kind~="treasure" and kind~="altar" and kind~="relic" then return nil end
 local key=kind=="relic" and (seed..":"..depth..":"..room..":relic") or (seed..":"..depth..":"..room)
 if claims[key] or #inventory>=capacity then return nil end
 local reward_fn=R[kind]
 if type(reward_fn)~="function" then return nil end
 local reward
 if kind=="altar" then reward=reward_fn(seed+room*104729,depth,choice,specializations)
 else reward=reward_fn(seed+room*104729,depth) end
 if not reward or not reward.item then return nil end
 claims[key]=true
 return reward
end
return S
