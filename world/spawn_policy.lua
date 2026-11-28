-- Выбирает ближайшую допустимую точку появления независимо от порядка обхода чанков.
local M={}
function M.limits(x,y)
    local starter=x*x+y*y<320^2
    return starter and 6 or 18, starter and 220 or 160, 480, starter and 2 or .7
end
function M.choose(groups,x,y,now,live)
    local limit,near,far,cooldown=M.limits(x,y)
    if live>=limit then return nil end
    local best,best_distance,best_key,best_index
    for key,group in pairs(groups) do
        for index,slot in ipairs(group) do
            if not slot.disabled and not slot.id and now>=slot.ready then
                local d=(slot.data.x-x)^2+(slot.data.y-y)^2
                local min_distance=slot.data.site_id and 32 or near
                if d>min_distance^2 and d<far^2 and (not best or d<best_distance or
                    (d==best_distance and (key<best_key or (key==best_key and index<best_index)))) then
                    best,best_distance,best_key,best_index=slot,d,key,index
                end
            end
        end
    end
    return best,cooldown
end
return M
