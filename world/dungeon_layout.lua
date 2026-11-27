local Iso=require("world.isometric")
local L={}
function L.build(graph)
    local cells, rooms={},{}
    local function put(x,y) cells[x..":"..y]={x=x,y=y} end
    local function room(id,x,y)
        rooms[id]={x=x,y=y,kind=graph.rooms[id].kind}
        for dx=-2,2 do for dy=-2,2 do put(x+dx,y+dy) end end
        local branch=0
        for _,child in ipairs(graph.rooms[id].exits) do
            if child>id then
                branch=branch+1
                local nx,ny=x+8,y
                if branch>1 then nx,ny=x,y+8 end
                for i=1,8 do
                    if nx~=x then put(x+i,y) else put(x,y+i) end
                end
                room(child,nx,ny)
            end
        end
    end
    room(1,0,0)
    return {cells=cells,rooms=rooms}
end
function L.walkable(layout,x,y)
    local a,b=Iso.to_world(x,y,64,32)
    return layout.cells[math.floor(a+0.5)..":"..math.floor(b+0.5)]~=nil
end
return L
