-- Параметры первых лесных противников. Все значения — единицы игрового мира.
local Data = {
    forest_slime = {
        title = "Лесной слизень", hp = 32, speed = 34, damage = 5,
        attack_range = 28, attack_cooldown = 1.35, xp = 8,
        gold_min = 1, gold_max = 3, aggro_range = 280, behavior = "pursue"
    },
    thorn_wolf = {
        title = "Шипастый волк", hp = 48, speed = 68, dash_speed = 148,
        damage = 8, attack_range = 31, attack_cooldown = 1.55,
        dash_cooldown = 3.2, dash_duration = 0.38, xp = 12,
        gold_min = 2, gold_max = 4, aggro_range = 310, behavior = "dash"
    },
    spore_shaman = {
        title = "Споровый шаман", hp = 40, speed = 31, damage = 6,
        attack_range = 205, attack_cooldown = 2.5, projectile_speed = 155,
        preferred_range = 158, xp = 10, gold_min = 2, gold_max = 4,
        aggro_range = 300, behavior = "keep_distance"
    }
}

function Data.get(kind)
    return assert(Data[kind], "неизвестный тип лесного противника: " .. tostring(kind))
end

function Data.all()
    return { "forest_slime", "thorn_wolf", "spore_shaman" }
end

return Data
