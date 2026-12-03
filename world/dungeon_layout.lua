local Iso=require("world.isometric")
local L={}
function L.build(graph)
 local cells,rooms,doors={},{},{}
 local directions={{1,0},{0,1},{-1,0},{0,-1}}
 local function put(x,y,owner)
  local key=x..":"..y
  if not cells[key] then cells[key]={x=x,y=y,owner=owner} end
 end
 local function clear_room(cx,cy,extent,path_keys)
  for dx=-extent,extent do for dy=-extent,extent do
   local key=(cx+dx)..":"..(cy+dy)
   if cells[key] or (path_keys and path_keys[key]) then return false end
  end end
  return true
 end
 local function find_child(px,py,parent_extent,child_extent,child_id,ordinal,parent_id)
  local queue,previous,points={}, {}, {}
  local function enqueue(x,y,from)
   local key=x..":"..y
   if cells[key] or previous[key]~=nil then return false end
   previous[key]=from or false
   points[key]={x=x,y=y}
   queue[#queue+1]=key
   return true
  end
  for turn=0,#directions-1 do
   local side=directions[(parent_id+ordinal+turn-2)%#directions+1]
   local tangent={-side[2],side[1]}
   for offset=-parent_extent,parent_extent do
    enqueue(px+side[1]*(parent_extent+1)+tangent[1]*offset,
        py+side[2]*(parent_extent+1)+tangent[2]*offset,false)
   end
  end
  local head=1
  while queue[head] and head<=60000 do
   local key=queue[head];head=head+1
   local point=points[key]
   for turn=0,#directions-1 do
    local d=directions[(parent_id+ordinal+turn-2)%#directions+1]
    local cx,cy=point.x+d[1]*(child_extent+1),point.y+d[2]*(child_extent+1)
    if clear_room(cx,cy,child_extent) then
     local route,path_keys={},{}
     local at=key
     while at do
      local p=points[at]
      route[#route+1]=p
      path_keys[at]=true
      at=previous[at] or nil
     end
     local clear=clear_room(cx,cy,child_extent,path_keys)
     if clear then
      for left=1,math.floor(#route/2) do route[left],route[#route-left+1]=route[#route-left+1],route[left] end
      return cx,cy,route
     end
    end
   end
   for turn=0,#directions-1 do
    local d=directions[(parent_id+ordinal+turn-2)%#directions+1]
    local nx,ny=point.x+d[1],point.y+d[2]
    if math.abs(nx-px)<=96 and math.abs(ny-py)<=96 then enqueue(nx,ny,key) end
   end
  end
  error("не удалось разместить комнату "..child_id)
 end
 local function room(id,x,y)
  rooms[id]={x=x,y=y,kind=graph.rooms[id].kind,hidden=graph.rooms[id].hidden==true}
  local extent=graph.rooms[id].kind=="boss" and 4 or 2
  for dx=-extent,extent do for dy=-extent,extent do put(x+dx,y+dy,id) end end
  local children={}
  for _,child in ipairs(graph.rooms[id].exits) do if child>id then children[#children+1]=child end end
  for i,child in ipairs(children) do
   local child_extent=graph.rooms[child].kind=="boss" and 4 or 2
   local nx,ny,path=find_child(x,y,extent,child_extent,child,i,id)
   for step,cell in ipairs(path) do
    put(cell.x,cell.y)
    if step==#path then doors[child]={x=cell.x,y=cell.y,parent=id,hidden=graph.rooms[child].hidden==true} end
   end
   room(child,nx,ny)
  end
 end
 room(1,0,0)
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
