-- Уровень повышается за накопленный опыт; остаток переносится на следующий уровень.
local Progression = {}

function Progression.required_xp(level)
    return 30 + (level - 1) * 18
end

function Progression.add_xp(xp, level, amount)
    assert(xp >= 0 and level >= 1 and amount >= 0, "некорректные параметры опыта")
    xp = xp + amount
    local gained = 0
    while xp >= Progression.required_xp(level) do
        xp = xp - Progression.required_xp(level)
        level = level + 1
        gained = gained + 1
    end
    return xp, level, gained
end

return Progression
