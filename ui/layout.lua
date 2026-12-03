-- Единые адаптивные размеры интерфейса для портретных и альбомных экранов.
local Layout = {}
local function clamp(value, low, high) return math.max(low, math.min(high, value)) end
function Layout.compute(width, height)
    width, height = math.max(1, width or 1), math.max(1, height or 1)
    local short = math.min(width, height)
    local panel_w = math.min(520, math.max(1, width - 20))
    local panel_h = height > width
        and math.min(760, math.max(1, height - 220))
        or math.min(500, math.max(1, height - 20))
    return {
        panel_w = panel_w, panel_h = panel_h,
        panel_x = width * 0.5, panel_y = height * 0.5,
        left = (width - panel_w) * 0.5, top = (height + panel_h) * 0.5,
        joystick_radius = clamp(short * 0.13, 34, 76),
        skill_row_h = clamp((panel_h - 230) / 7, 22, 34),
        compact = width < 520 or height < 420
    }
end
return Layout
