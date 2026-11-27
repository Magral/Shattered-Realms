-- Чистые функции боевой математики, доступные модульным тестам.
local Combat = {}

function Combat.apply_damage(current_hp, damage)
    assert(current_hp >= 0 and damage >= 0, "здоровье и урон не могут быть отрицательными")
    local dealt = math.min(current_hp, damage)
    local remaining = current_hp - dealt
    return remaining, dealt, remaining <= 0
end

function Combat.nearest_target(enemies, x, y, max_range)
    local best, best_distance
    local max_distance_sq = max_range * max_range
    for url, enemy in pairs(enemies) do
        if enemy.hp > 0 then
            local dx, dy = enemy.x - x, enemy.y - y
            local distance_sq = dx * dx + dy * dy
            if distance_sq <= max_distance_sq and (not best_distance or distance_sq < best_distance) then
                best, best_distance = { url = url, data = enemy }, distance_sq
            end
        end
    end
    if not best then return nil end
    best.distance = math.sqrt(best_distance)
    return best
end

return Combat
