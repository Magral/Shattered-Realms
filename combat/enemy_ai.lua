-- Различающиеся решения ИИ, без зависимости от API движка.
local AI = {}

function AI.step(kind, dx, dy, distance, data, dash_remaining)
    local nx, ny = 0, 0
    if distance > 0 then nx, ny = dx / distance, dy / distance end
    if kind == "forest_slime" then
        if distance > data.attack_range then return nx, ny, data.speed, false end
        return 0, 0, 0, true
    elseif kind == "thorn_wolf" then
        if dash_remaining > 0 then return nx, ny, data.dash_speed, false end
        if distance > data.attack_range then return nx, ny, data.speed, false end
        return 0, 0, 0, true
    elseif kind == "spore_shaman" then
        local preferred = data.preferred_range
        if distance > preferred + 22 then return nx, ny, data.speed, false end
        if distance < preferred - 42 then return -nx, -ny, data.speed * 0.8, false end
        return 0, 0, 0, false
    end
    error("неизвестный тип ИИ: " .. tostring(kind))
end

return AI
