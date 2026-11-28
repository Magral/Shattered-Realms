local Chunks=require("world.chunks")
local M={}
M.names={ruin="Древние руины",shrine="Святилище",grove="Особое дерево",portal="Вход в подземелье"}
function M.points(seed,x,y)
 local cx,cy=Chunks.locate(x,y)
 local points={{id="portal",kind="portal",x=224,y=0}}
 for dy=-2,2 do for dx=-2,2 do
  local p=Chunks.landmark(seed,cx+dx,cy+dy)
  if p then p.id=Chunks.key(cx+dx,cy+dy);points[#points+1]=p end
 end end
 table.sort(points,function(a,b)
  local da=(a.x-x)^2+(a.y-y)^2
  local db=(b.x-x)^2+(b.y-y)^2
  if da==db then return a.id<b.id end
  return da<db
 end)
 return points
end
function M.claim(visited,p,x,y)
 if not p or p.kind=="portal" or visited[p.id] or (p.x-x)^2+(p.y-y)^2>48^2 then return nil end
 visited[p.id]=true
 if p.kind=="ruin" then return {gold=25,essence=4} end
 if p.kind=="shrine" then return {heal=.35,essence=8} end
 return {gold=10,essence=5}
end
return M
