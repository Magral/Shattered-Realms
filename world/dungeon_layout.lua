local Iso=require("world.isometric")
local L={}
function L.build(graph)
 local cells,rooms,doors,corridors={},{},{},{}
 local function put(x,y,owner)
  local key=x..":"..y
  if not cells[key] then cells[key]={x=x,y=y,owner=owner} end
 end
 local function room(id,x,y)
  rooms[id]={x=x,y=y,kind=graph.rooms[id].kind,hidden=graph.rooms[id].hidden==true}
  local extent=graph.rooms[id].kind=="boss" and 4 or 2
  for dx=-extent,extent do for dy=-extent,extent do put(x+dx,y+dy,id) end end
  local children={}
  for _,child in ipairs(graph.rooms[id].exits) do if child>id then children[#children+1]=child end end
  for i,child in ipairs(children) do
   local nx,ny=x+8,y
   if i>1 then nx,ny=x,y+8 end
   for k=3,5 do
    local cx,cy=x,y
    if i==1 then cx=x+k else cy=y+k end
    put(cx,cy)
    corridors[#corridors+1]={x=cx,y=cy,anchor_x=x,anchor_y=y,horizontal=i==1}
    if k==5 then doors[child]={x=cx,y=cy,parent=id,hidden=graph.rooms[child].hidden==true} end
   end
   room(child,nx,ny)
  end
 end
 room(1,0,0)
 -- Расширяем свободные коридорные клетки после размещения комнат, чтобы не менять площадь арен.
 for _,corridor in ipairs(corridors) do
  for _,side in ipairs({-1,1}) do
   local x,y
   if corridor.horizontal then x,y=corridor.x,corridor.anchor_y+side
   else x,y=corridor.anchor_x+side,corridor.y end
   local key=x..":"..y
   if not cells[key] then put(x,y) end
  end
 end
 return {cells=cells,rooms=rooms,doors=doors}
end
function L.cell(layout,x,y)
 local a,b=Iso.to_world(x,y,64,32)
 return layout.cells[math.floor(a+0.5)..":"..math.floor(b+0.5)]
end
function L.reveal_secret(layout,room_id)
 local door=layout.doors and layout.doors[room_id]
 if not door or not door.hidden then return false end
 door.hidden=false
 return true
end
function L.door_blocked(layout,x,y)
 local a,b=Iso.to_world(x,y,64,32)
 a,b=math.floor(a+0.5),math.floor(b+0.5)
 for _,door in pairs(layout.doors or {}) do
  if door.hidden and door.x==a and door.y==b then return true end
 end
 return false
end
function L.walkable(layout,x,y)
 return L.cell(layout,x,y)~=nil and not L.door_blocked(layout,x,y)
end
return L
