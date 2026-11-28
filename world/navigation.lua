local Chunks=require("world.chunks")
local Camps=require("world.camps")
local M={}
M.names={ruin="Древние руины",shrine="Святилище",grove="Особое дерево",portal="Вход в подземелье",cache="Лесной тайник",ancient_tree="Древнее дерево",spring="Целебный источник",lost_relic="Потерянная реликвия",camp="Вражеский лагерь",lair="Логово зверей",world_boss="Мировой босс"}
function M.points(seed,x,y)
 local cx,cy=Chunks.locate(x,y)
 local points={{id="portal",kind="portal",x=224,y=0}}
 for dy=-2,2 do for dx=-2,2 do
  local p=Chunks.landmark(seed,cx+dx,cy+dy)
  if p then p.id=p.site_id or Chunks.key(cx+dx,cy+dy);points[#points+1]=p end
 end end
 table.sort(points,function(a,b)
  local da=(a.x-x)^2+(a.y-y)^2
  local db=(b.x-x)^2+(b.y-y)^2
  if da==db then return a.id<b.id end
  return da<db
 end)
 return points
end
-- Уже исследованная точка не должна заслонять соседнее доступное событие.
function M.available(p,visited,claims)
 if Camps.is_site(p) then return not (claims or {})[Camps.reward_key(p.site_id)] end
 return p.kind~="portal" and not visited[p.id]
end
function M.target(points,visited,x,y,claims)
 for _,p in ipairs(points) do
  if M.available(p,visited,claims) and (p.x-x)^2+(p.y-y)^2<=48^2 then return p end
 end
 for _,p in ipairs(points) do
  if p.kind=="portal" or M.available(p,visited,claims) then return p end
 end
 return points[1]
end
function M.claim(visited,p,x,y)
 if not p or Camps.is_site(p) or p.kind=="portal" or visited[p.id] or (p.x-x)^2+(p.y-y)^2>48^2 then return nil end
 visited[p.id]=true
 if p.kind=="ruin" then return {gold=25,essence=4} end
 if p.kind=="shrine" then return {heal=.35,essence=8} end
 if p.kind=="cache" then return {gold=45,essence=7} end
 if p.kind=="ancient_tree" then return {heal=.2,gold=15,essence=12} end
 if p.kind=="spring" then return {heal=.65,essence=10} end
 if p.kind=="lost_relic" then return {gold=30,essence=16} end
 return {gold=10,essence=5}
end
return M
