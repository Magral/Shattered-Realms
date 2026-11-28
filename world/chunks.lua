-- Детерминированные чанки в глобальных координатах, без зависимости от порядка загрузки.
local Iso=require("world.isometric")
local Random=require("core.random")
local M={SIZE=12}
function M.locate(x,y)
    local gx,gy=Iso.to_world(x,y,64,32)
    return math.floor((gx+.5)/M.SIZE),math.floor((gy+.5)/M.SIZE)
end
function M.key(cx,cy) return cx..":"..cy end
function M.generate(seed,cx,cy)
    local result={tiles={},props={}}
    for ly=0,M.SIZE-1 do
        for lx=0,M.SIZE-1 do
            local gx,gy=cx*M.SIZE+lx,cy*M.SIZE+ly
            local rng=Random.new((seed+gx*73856093+gy*19349663)%2147483646+1)
            local x,y=Iso.to_screen(gx,gy,64,32)
            local path=math.abs(gx-math.sin(gy*.18)*4)<1.1
            local clear=gx*gx+gy*gy<16 or (x-224)^2+y*y<1600
            local roll=rng:next_float()
            result.tiles[#result.tiles+1]={x=x,y=y,gx=gx,gy=gy,animation=path and not clear and "forest_path" or roll<.3 and "forest_moss" or roll<.65 and "forest_grass_b" or "forest_grass_a"}
            if not clear and not path then
                local r=rng:next_float()
                local animation,offset
                if r<.12 then animation,offset="forest_pine",28
                elseif r<.20 then animation,offset="forest_oak",28
                elseif r<.28 then animation,offset="forest_rock",7
                elseif r<.38 then animation,offset="forest_flower",5 end
                if animation then result.props[#result.props+1]={x=x,y=y+offset,z=-.8+(y+offset)*.001,animation=animation} end
            end
        end
    end
    return result
end
function M.visible(cx,cy,radius)
    local result={}
    for y=cy-radius,cy+radius do for x=cx-radius,cx+radius do
        result[M.key(x,y)]={x=x,y=y}
    end end
    return result
end
return M
