local M={}
M.DELAY=25
function M.dead(now) return now+M.DELAY end
function M.store(cache,key,ready,now)
    if ready>now then cache[key]=ready else cache[key]=nil end
end
function M.restore(cache,key,now)
    local ready=cache[key] or 0
    if ready<=now then cache[key]=nil;return 0 end
    return ready
end
function M.prune(cache,now)
    for key in pairs(cache) do M.restore(cache,key,now) end
end
return M
