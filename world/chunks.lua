-- Детерминированные чанки в глобальных координатах, без зависимости от порядка загрузки.
local Iso=require("world.isometric")
local Biomes=require("world.biomes")
local Camps=require("world.camps")
local WorldBoss=require("combat.world_boss")
-- Нелинейный хеш с точными целочисленными операциями в Lua 5.1 и 5.4.
local function noise(seed,x,y,salt)
    local m=65521
    local a=(x% m*251+y% m*911+seed% m+salt*3571)%m
    local b=(y% m*577+x% m*103+seed% m*13+salt*1877)%m
    for i=1,4 do a,b=b,(a+b*b+137*i)%m end
    return b/m
end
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
function M.landmark(seed,cx,cy)
    if cx==0 and cy==0 then return nil end
    if noise(seed,cx,cy,81)>.32 then
        -- Только прежде пустые чанки: все старые лагеря, логова и открытия сохраняются.
        local gx,gy=cx*M.SIZE+6,cy*M.SIZE+6
        local x,y=Iso.to_screen(gx,gy,64,32)
        if gx*gx+gy*gy>=625 and x*x+y*y>=700^2 and noise(seed,cx,cy,88)<.065 then
            local biome=M.biome(seed,gx,gy)
            return {gx=gx,gy=gy,x=x,y=y,kind="world_boss",animation="dungeon_altar",biome=biome,cx=cx,cy=cy,
                site_id="world-boss:"..cx..":"..cy,site_seed=math.floor(noise(seed,cx,cy,89)*2147483646)+1,
                title=WorldBoss.get(biome).name}
        end
        return nil
    end
    local gx=cx*M.SIZE+3+math.floor(noise(seed,cx,cy,82)*6)
    local gy=cy*M.SIZE+3+math.floor(noise(seed,cx,cy,83)*6)
    local x,y=Iso.to_screen(gx,gy,64,32)
    if gx*gx+gy*gy<100 or (x-224)^2+y*y<6400 then return nil end
    local k=math.floor(noise(seed,cx,cy,84)*3)+1
    local biome=M.biome(seed,gx,gy)
    local kind,animation=({"ruin","shrine","grove"})[k],({"forest_ruin","dungeon_altar","forest_oak"})[k]
    local event,visual=Biomes.event(biome,kind,noise(seed,cx,cy,85))
    local p={gx=gx,gy=gy,x=x,y=y,kind=event or kind,animation=visual or animation,biome=biome}
    -- Существующие события остаются неизменными; часть обычных точек становится боевой.
    if not event and (kind=="ruin" or kind=="grove") and gx*gx+gy*gy>=225 and noise(seed,cx,cy,86)<.28 then
        p.kind=kind=="ruin" and "camp" or "lair"
        p.animation=p.kind=="camp" and "world_camp" or "world_lair"
        p.site_id=Camps.id(cx,cy);p.cx=cx;p.cy=cy
        p.site_seed=math.floor(noise(seed,cx,cy,87)*2147483646)+1
    end
    return p
end
function M.cell(seed,gx,gy)
    local x,y=Iso.to_screen(gx,gy,64,32)
    local path=math.abs(gx-math.sin(gy*.18)*4)<1.1
    local clear=gx*gx+gy*gy<16 or (x-224)^2+y*y<1600
    local poi=M.landmark(seed,math.floor(gx/M.SIZE),math.floor(gy/M.SIZE))
    if poi and math.abs(gx-poi.gx)<=1 and math.abs(gy-poi.gy)<=1 then clear=true end
    local biome=M.biome(seed,gx,gy)
    local roll=noise(seed,gx,gy,1)
    local r=noise(seed,gx,gy,2)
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
            local ground=path and not clear and "forest_path" or biome~="forest" and (biome.."_ground_"..(roll<.5 and "a" or "b")) or roll<.3 and "forest_moss" or roll<.65 and "forest_grass_b" or "forest_grass_a"
            result.tiles[#result.tiles+1]={x=x,y=y,gx=gx,gy=gy,biome=biome,animation=ground}
            if not clear and not path then
                local animation,offset
                if blocked and seed==73421 and gx==2 and gy==7 then animation,offset="forest_ruin",10
                elseif blocked and seed==73421 and gx==5 and gy==1 then animation,offset="forest_spring",0
                elseif blocked and biome~="forest" then animation,offset=biome.."_tree",24
                elseif blocked and r<.12 then animation,offset="forest_pine",28
                elseif blocked then animation,offset="forest_oak",28
                elseif r<.28 then animation,offset="forest_rock",7
                elseif r<.38 then animation,offset="forest_flower",5
                elseif biome=="forest" and r<.58 then animation,offset="forest_bush",5 end
                if animation then
                    local tree=animation=="forest_pine" or animation=="forest_oak"
                    result.props[#result.props+1]={x=x,y=y+offset,z=-.8+(y+offset)*.001,
                        animation=animation,shadow_y=tree and y or nil}
                end
            end
        end
    end
    local poi=M.landmark(seed,cx,cy)
    if poi then
        result.landmark=poi
        result.props[#result.props+1]={x=poi.x,y=poi.y+19,z=-.8+poi.y*.001,animation=poi.animation}
    end
    return result
end
function M.encounters(seed,cx,cy)
    local result,occupied={},{}
    local poi=M.landmark(seed,cx,cy)
    for _,enemy in ipairs(Camps.encounters(poi)) do
        occupied[M.key(enemy.gx,enemy.gy)]=true
        result[#result+1]=enemy
    end
    for i=1,6 do
        local gx=cx*M.SIZE+math.floor(noise(seed,cx,cy,10+i)*M.SIZE)
        local gy=cy*M.SIZE+math.floor(noise(seed,cx,cy,20+i)*M.SIZE)
        local x,y=Iso.to_screen(gx,gy,64,32)
        local key=M.key(gx,gy)
        if not occupied[key] and gx*gx+gy*gy>25 and (x-224)^2+y*y>2500 and M.walkable(seed,x,y) then
            occupied[key]=true
            local biome=M.biome(seed,gx,gy)
            result[#result+1]={x=x,y=y,biome=biome,kind=Biomes.enemy(biome,noise(seed,gx,gy,30)),seed=math.floor(noise(seed,gx,gy,31)*2147483646)+1,
                elite=x*x+y*y>=520^2 and noise(seed,gx,gy,32)<.045}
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
