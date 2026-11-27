-- Детерминированный граф экспедиции с секретной ветвью перед хранителем.
local Random=require("core.random")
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
  if i==2 then add("treasure",current) elseif i==3 then add("trap",current) elseif i < 4+math.min(depth,4) and rng:next_float()<0.5 then add("combat",current) end
 end
 -- Секретная ветвь расположена до босса, чтобы ритуал мог изменить бой с хранителем.
 local secret=add("secret",current,true)
 local altar=add("altar",secret)
 local boss=add("boss",current)
 return {seed=seed,depth=depth,rooms=rooms,entrance=1,boss=boss,secret=secret,altar=altar}
end
function D.trap_damage(depth,defense) return math.max(1,math.floor(12+3*depth-math.max(0,defense or 0))) end
return D
