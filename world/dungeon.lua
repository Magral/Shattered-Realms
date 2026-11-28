-- Детерминированный граф экспедиции с секретной ветвью и двумя алтарями до хранителя.
local Random=require("core.random")
local SecretRooms=require("world.secret_rooms")
local D={}
function D.generate(seed,depth)
 local rng=Random.new(seed); depth=math.max(1,math.min(20,math.floor(depth or 1)))
 local rooms={}
 local function add(kind,parent,hidden)
  local id=#rooms+1; rooms[id]={id=id,kind=kind,seed=rng:next_int(),exits={},hidden=hidden==true}
  if parent then table.insert(rooms[parent].exits,id); table.insert(rooms[id].exits,parent) end
  return id
 end
 local current=add("entrance")
 for i=1,4+math.min(depth,4) do
  current=add(i%3==0 and "elite" or "combat",current)
  if i==2 then add("treasure",current) elseif i==3 then add("trap",current) elseif i<4+math.min(depth,4) and rng:next_float()<0.5 then add("combat",current) end
 end
 local secret=add("secret",current,true)
 rooms[secret].discovery_hint=SecretRooms.hint(rooms[secret].seed)
 local altar=add("altar",secret)
 local echo_altar=add("altar",altar)
 local boss=add("boss",current)
 return {seed=seed,depth=depth,rooms=rooms,entrance=1,boss=boss,secret=secret,altar=altar,echo_altar=echo_altar}
end
function D.discover_secret(graph,clue)
 if not graph or not graph.rooms or not graph.secret then return false end
 local room=graph.rooms[graph.secret]
 return SecretRooms.discover(room,clue)
end
function D.trap_damage(depth,defense) return math.max(1,math.floor(12+3*depth-math.max(0,defense or 0))) end
return D
