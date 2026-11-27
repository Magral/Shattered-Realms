-- Детерминированный граф экспедиции; комнаты пока логические.
local Random = require("core.random")
local D = {}
function D.generate(seed, depth)
    local rng = Random.new(seed)
    depth = math.max(1, math.min(20, math.floor(depth or 1)))
    local rooms = {}
    local function add(kind, parent)
        local id = #rooms + 1
        rooms[id] = {id=id, kind=kind, seed=rng:next_int(), exits={}}
        if parent then
            table.insert(rooms[parent].exits,id)
            table.insert(rooms[id].exits,parent)
        end
        return id
    end
    local current = add("entrance")
    for i=1, 4+math.min(depth,4) do
        current = add(i%3==0 and "elite" or "combat",current)
        if i==2 then add("treasure",current)
        elseif i==3 then add("trap",current)
        elseif rng:next_float()<0.5 then add("combat",current) end
    end
    local boss = add("boss",current)
    return {seed=seed, depth=depth, rooms=rooms, entrance=1, boss=boss}
end
function D.trap_damage(depth, defense)
    return math.max(1,math.floor(12+3*depth-math.max(0,defense or 0)))
end
return D
