-- Четыре специализации и сбалансированные пассивные таланты.
local Spec = {}
Spec.nodes = {
    arcane_path = { name = "Путь магии", branch = "arcane", cost = 2, max_rank = 3, description = "+4% урона заклинаний за ранг" },
    survival_path = { name = "Путь выживания", branch = "survival", cost = 2, max_rank = 3, description = "+10 здоровья и +1 защиты за ранг" },
    relic_path = { name = "Путь реликвий", branch = "relic", cost = 2, max_rank = 3, description = "+5% эффективности экипировки за ранг" },
    summoner_path = { name = "Путь призыва", branch = "summoner", cost = 2, max_rank = 3, description = "+15% урона фамильяра за ранг" },
    arcane_mastery = { name = "Мастерство чар", branch = "arcane", cost = 3, max_rank = 2, requires = "arcane_path", description = "+3% урона заклинаний за ранг" },
    survival_instinct = { name = "Инстинкт выживания", branch = "survival", cost = 3, max_rank = 2, requires = "survival_path", description = "+5 здоровья и +1 защиты за ранг" },
    relic_resonance = { name = "Резонанс реликвий", branch = "relic", cost = 3, max_rank = 2, requires = "relic_path", description = "+4% эффективности экипировки за ранг" },
    familiar_pack = { name = "Стая духов", branch = "summoner", cost = 3, max_rank = 2, requires = "summoner_path", description = "+10% урона фамильяра и ускорение призыва" }
}
local function copy(t)
    local out = {}
    for k,v in pairs(t or {}) do out[k] = v end
    return out
end
function Spec.points_spent(ranks)
    local total = 0
    for id, rank in pairs(ranks or {}) do
        local node = Spec.nodes[id]
        if node then total = total + math.max(0, math.min(node.max_rank, math.floor(rank))) * node.cost end
    end
    return total
end
function Spec.unlock(ranks, points, id)
    local node = Spec.nodes[id]
    if not node then return copy(ranks), points or 0, false, "unknown" end
    local rank = (ranks or {})[id] or 0
    if rank >= node.max_rank then return copy(ranks), points, false, "max_rank" end
    if node.requires and ((ranks or {})[node.requires] or 0) < 1 then return copy(ranks), points, false, "prerequisite" end
    if (points or 0) < node.cost then return copy(ranks), points, false, "points" end
    local updated = copy(ranks)
    updated[id] = rank + 1
    return updated, points - node.cost, true
end
function Spec.stats(ranks)
    ranks = ranks or {}
    local a,s,r,m = ranks.arcane_path or 0, ranks.survival_path or 0,
        ranks.relic_path or 0, ranks.summoner_path or 0
    local am,si,rr,fp = ranks.arcane_mastery or 0, ranks.survival_instinct or 0,
        ranks.relic_resonance or 0, ranks.familiar_pack or 0
    return {
        damage_multiplier = 1 + a * 0.04 + am * 0.03,
        max_hp = s * 10 + si * 5, defense = s + si,
        gear_multiplier = 1 + r * 0.05 + rr * 0.04,
        summon_damage = m * 0.15 + fp * 0.10, summon_rank = m, familiar_pack_rank = fp,
        summon_interval = m > 0 and math.max(2.2, 4.5 - m * 0.35 - fp * 0.25) or 0
    }
end
function Spec.validate(ranks)
    for id, rank in pairs(ranks or {}) do
        local node = Spec.nodes[id]
        if not node or type(rank) ~= "number" or rank < 0 or rank > node.max_rank or rank % 1 ~= 0 then return false end
        if rank > 0 and node.requires and ((ranks or {})[node.requires] or 0) < 1 then return false end
    end
    return true
end
function Spec.respec_cost(level)
    return 100 + math.max(1, math.floor(level or 1)) * 25
end
return Spec
