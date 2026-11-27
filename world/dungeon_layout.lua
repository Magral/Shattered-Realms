local Iso=require("world.isometric")
local L={}
function L.build(graph)
    local cells,rooms,doors={},{},{}
    local function put(x,y,owner)
        local key=x..":"..y
        if not cells[key] then cells[key]={x=x,y=y,owner=owner} end
    end
    local function room(id,x,y)
        rooms[id]={x=x,y=y,kind=graph.rooms[id].kind}
        for dx=-2,2 do for dy=-2,2 do put(x+dx,y+dy,id) end end
        local children={}
        for _,child in ipairs(graph.rooms[id].exits) do if child>id then children[#children+1]=child end end
        for i,child in ipairs(children) do
            local nx,ny=x+8,y
            if i>1 then nx,ny=x,y+8 end
            for k=3,5 do
                local cx,cy=x,y
                if i==1 then cx=x+k else cy=y+k end
                put(cx,cy)
                if k==5 then doors[child]={x=cx,y=cy,parent=id} end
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
function L.walkable(layout,x,y) return L.cell(layout,x,y)~=nil end
return L
