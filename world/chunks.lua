-- Детерминированные чанки в глобальных координатах, без зависимости от порядка загрузки.
local Iso=require("world.isometric")
local Random=require("core.random")
local M={SIZE=12}
function M.locate(x,y)
    local gx,gy=Iso.to_world(x,y,64,32)
    return math.floor((gx+.5)/M.SIZE),math.floor((gy+.5)/M.SIZE)
end
function M.key(cx,cy) return cx..":"..cy end
function M.biome(seed,gx,gy)
    local n=math.sin(gx*.035+seed%31)*math.cos(gy*.041-seed%17)
    if gx*gx+gy*gy<100 then return "forest" end
    return n>.32 and "grove" or n<-.32 and "moor" or "forest"
end
function M.cell(seed,gx,gy)
    local rng=Random.new((seed+gx*73856093+gy*19349663)%2147483646+1)
    local x,y=Iso.to_screen(gx,gy,64,32)
    local path=math.abs(gx-math.sin(gy*.18)*4)<1.1
    local clear=gx*gx+gy*gy<16 or (x-224)^2+y*y<1600
    local biome=M.biome(seed,gx,gy)
    local roll=rng:next_float()
    local r=rng:next_float()
    local blocked=not clear and not path and r<(biome=="grove" and .32 or .20)
    return biome,roll,r,blocked,path,clear
end
function M.walkable(seed,x,y)
    local gx,gy=Iso.to_world(x,y,64,32)
    local _,_,_,blocked=M.cell(seed,math.floor(gx+.5),math.floor(gy+.5))
    return not blocked
end
function M.move(seed,x,y,dx,dy)
    local steps=math.max(1,math.ceil(math.max(math.abs(dx),math.abs(dy))/6))
    for i=1,steps do
        local nx,ny=x+dx/steps,y+dy/steps
        if M.walkable(seed,nx,ny) then x,y=nx,ny
        elseif M.walkable(seed,nx,y) then x=nx
        elseif M.walkable(seed,x,ny) then y=ny end
    end
    return x,y
end
function M.generate(seed,cx,cy)
    local result={tiles={},props={}}
    for ly=0,M.SIZE-1 do
        for lx=0,M.SIZE-1 do
            local gx,gy=cx*M.SIZE+lx,cy*M.SIZE+ly
            local x,y=Iso.to_screen(gx,gy,64,32)
            local biome,roll,r,blocked,path,clear=M.cell(seed,gx,gy)
            result.tiles[#result.tiles+1]={x=x,y=y,gx=gx,gy=gy,biome=biome,animation=path and not clear and "forest_path" or biome=="moor" and "forest_moss" or roll<.3 and "forest_moss" or roll<.65 and "forest_grass_b" or "forest_grass_a"}
            if not clear and not path then
                local animation,offset
                if blocked and r<.12 then animation,offset="forest_pine",28
                elseif blocked then animation,offset="forest_oak",28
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
