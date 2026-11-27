-- Дерево навыков, эволюции заклинаний и расчёт пассивных бонусов.
local Tree = {}
Tree.MAX_POINTS = 30
Tree.nodes = {
    arcane_focus = { name = "Арканический фокус", kind = "passive", cost = 1, max_rank = 5, description = "+4% урона за ранг", position = 1 },
    quick_cast = { name = "Быстрое плетение", kind = "passive", cost = 1, max_rank = 5, requires = "arcane_focus", description = "+3% скорости атаки за ранг", position = 2 },
    ward = { name = "Рунный барьер", kind = "passive", cost = 1, max_rank = 5, description = "+3 защиты за ранг", position = 3 },
    mana_surge = { name = "Всплеск маны", kind = "active", cost = 2, max_rank = 1, requires = "arcane_focus", description = "Усиленный магический импульс", position = 4 },
    frost_nova = { name = "Ледяная звезда", kind = "active", cost = 2, max_rank = 1, requires = "mana_surge", description = "Мощный импульс с ослаблением врага", position = 5 },
    starfire = { name = "Звёздный огонь", kind = "active", cost = 2, max_rank = 1, requires = "mana_surge", description = "Критический всплеск урона", position = 6 },
    ember_lance = { name = "Пылающее копьё", kind = "active", cost = 3, max_rank = 1, requires = "mana_surge", description = "Урон и периодическое горение", position = 8 },
    void_orb = { name = "Сфера пустоты", kind = "active", cost = 3, max_rank = 1, requires = "mana_surge", description = "Тяжёлый удар и ослабление цели", position = 9 },
    relic_bond = { name = "Связь с реликвией", kind = "passive", cost = 2, max_rank = 3, requires = "ward", description = "+5% силы экипировки за ранг", position = 7 }
}
Tree.evolutions = {
    mana_surge = { "frost_nova", "starfire", "ember_lance", "void_orb" }
}
local function copy(source)
    local out = {}
    for k, v in pairs(source or {}) do out[k] = v end
    return out
end
function Tree.points_spent(ranks)
    local total = 0
    for id, rank in pairs(ranks or {}) do
        local node = Tree.nodes[id]
        if node then total = total + math.max(0, math.min(node.max_rank, math.floor(rank))) * node.cost end
    end
    return total
end
function Tree.unlock(ranks, points, id)
    local node = Tree.nodes[id]
    if not node then return copy(ranks), points or 0, false, "unknown" end
    local current = (ranks or {})[id] or 0
    if current >= node.max_rank then return copy(ranks), points, false, "max_rank" end
    if node.requires and ((ranks or {})[node.requires] or 0) < 1 then
        return copy(ranks), points, false, "prerequisite"
    end
    if (points or 0) < node.cost then return copy(ranks), points, false, "points" end
    local updated = copy(ranks)
    updated[id] = current + 1
    return updated, points - node.cost, true
end
function Tree.stats(ranks)
    ranks = ranks or {}
    local focus = ranks.arcane_focus or 0
    local quick = ranks.quick_cast or 0
    local ward = ranks.ward or 0
    local bond = ranks.relic_bond or 0
    return {
        damage_multiplier = 1 + focus * 0.04 + bond * 0.05,
        haste = quick * 3,
        defense = ward * 3,
        gear_multiplier = 1 + bond * 0.05
    }
end
function Tree.cast(ranks, skill_id, base_damage)
    if (ranks or {})[skill_id] == nil or (ranks or {})[skill_id] < 1 then return nil, "locked" end
    local damage = base_damage or 16
    if skill_id == "mana_surge" then return { damage = damage * 2.2, cooldown = 8, effect = "surge" } end
    if skill_id == "frost_nova" then return { damage = damage * 2.8, cooldown = 12, effect = "slow" } end
    if skill_id == "starfire" then return { damage = damage * 3.6, cooldown = 15, effect = "critical" } end
    if skill_id == "ember_lance" then return { damage = damage * 2.7, cooldown = 10, effect = "burn" } end
    if skill_id == "void_orb" then return { damage = damage * 4.0, cooldown = 18, effect = "weaken" } end
    return nil, "not_active"
end
function Tree.can_unlock(ranks, points, id)
    local updated, remaining, ok, reason = Tree.unlock(ranks, points, id)
    return ok, reason, updated, remaining
end
function Tree.validate(ranks)
    for id, rank in pairs(ranks or {}) do
        local node = Tree.nodes[id]
        if not node or type(rank) ~= "number" or rank < 0 or rank > node.max_rank or rank % 1 ~= 0 then return false end
        if rank > 0 and node.requires and ((ranks or {})[node.requires] or 0) < 1 then return false end
    end
    return true
end
return Tree
