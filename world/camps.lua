-- Однократная зачистка боевых точек. Ключи с префиксом world-site
-- хранятся вместе с наградой в существующем сохранении v3.
local Iso=require("world.isometric")
local Biomes=require("world.biomes")
local Items=require("loot.generator")
local WorldBoss=require("combat.world_boss")
local M={}
function M.is_site(p) return p and (p.kind=="camp" or p.kind=="lair" or p.kind=="world_boss") end
function M.total(p) return p and p.kind=="world_boss" and 1 or 3 end
function M.id(cx,cy) return "world-site:"..cx..":"..cy end
function M.kill_key(id,index) return id..":enemy:"..index end
function M.reward_key(id) return id..":reward" end
function M.encounters(p)
 if not M.is_site(p) then return {} end
 if p.kind=="world_boss" then
  local b=WorldBoss.get(p.biome)
  return {{x=p.x,y=p.y,gx=p.gx,gy=p.gy,kind="forest_slime",biome=p.biome,seed=p.site_seed,
    boss=true,world_boss=true,depth=b.depth,preferred=b.preferred,hp_scale=b.hp,damage_scale=b.damage,
    site_id=p.site_id,site_index=1,site_cx=p.cx,site_cy=p.cy}}
 end
 local out={}
 local offsets={{-1,0},{1,0},{0,1}}
 for i,o in ipairs(offsets) do
  local gx,gy=p.gx+o[1],p.gy+o[2]
  local x,y=Iso.to_screen(gx,gy,64,32)
  local seed=(p.site_seed+i*7919)%2147483646+1
  local kind=i==3 and (p.kind=="camp" and "spore_shaman" or "thorn_wolf") or Biomes.enemy(p.biome,(seed%100)/100)
  out[i]={x=x,y=y,gx=gx,gy=gy,kind=kind,biome=p.biome,seed=seed,elite=i==3,site_id=p.site_id,site_index=i,site_cx=p.cx,site_cy=p.cy}
 end
 return out
end
function M.count(claims,p)
 local n=0
 if M.is_site(p) then for i=1,M.total(p) do if claims[M.kill_key(p.site_id,i)] then n=n+1 end end end
 return n
end
function M.defeat(claims,p,index)
 if not M.is_site(p) or type(index)~="number" or index%1~=0 or index<1 or index>M.total(p) then return false end
 local key=M.kill_key(p.site_id,index)
 if claims[key] then return false end
 claims[key]=true
 return true
end
function M.claim(claims,p,x,y,inventory_count,capacity)
 if not M.is_site(p) or claims[M.reward_key(p.site_id)] or M.count(claims,p)~=M.total(p) or
  (p.x-x)^2+(p.y-y)^2>48^2 or inventory_count>=capacity then return nil end
 if p.kind=="world_boss" then
  local reward=WorldBoss.reward(p)
  claims[M.reward_key(p.site_id)]=true
  return reward
 end
 local item=Items.generate(p.site_seed,2,p.kind=="lair" and "epic" or "rare",nil,Biomes.get(p.biome).pool)
 local reward={item=item,gold=p.kind=="lair" and 80 or 60,essence=p.kind=="lair" and 20 or 14,xp=p.kind=="lair" and 50 or 40}
 claims[M.reward_key(p.site_id)]=true
 return reward
end
return M
