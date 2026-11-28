-- Общая пауза игровых скриптов в едином Lua-контексте.
local M={paused=true, sensitivity=1}
function M.set_paused(value) M.paused=value==true end
function M.set_sensitivity(value) M.sensitivity=math.max(0.75,math.min(1.25,tonumber(value) or 1)) end
return M
