package.path = "./?.lua;./?/init.lua;" .. package.path

local Random = require("core.random")
local Isometric = require("world.isometric")
local Forest = require("world.forest_generator")
local Movement = require("world.movement")
local CameraSmoothing = require("world.camera_smoothing")
local EnemyData = require("combat.enemy_data")
local EnemyAI = require("combat.enemy_ai")
local Combat = require("combat.combat")
local Progression = require("combat.progression")
local Rewards = require("combat.rewards")
local Encounter = require("world.encounter_generator")

local function near(a, b, epsilon)
    return math.abs(a - b) <= (epsilon or 0.000001)
end

local a, b = Random.new(12345), Random.new(12345)
for i = 1, 100 do
    assert(a:next_int() == b:next_int(), "генератор не воспроизводит последовательность")
end

local rng = Random.new(7)
for i = 1, 1000 do
    local value = rng:integer(3, 9)
    assert(value >= 3 and value <= 9 and value % 1 == 0, "целое число вне диапазона")
end

for x = -20, 20 do
    for y = -20, 20 do
        local sx, sy = Isometric.to_screen(x, y, 64, 32)
        local wx, wy = Isometric.to_world(sx, sy, 64, 32)
        assert(near(x, wx) and near(y, wy), "изометрическое преобразование не обратимо")
    end
end

local forest_a = Forest.generate(73421, 15, 15)
local forest_b = Forest.generate(73421, 15, 15)
assert(#forest_a.tiles == 225, "лес должен содержать 225 клеток")
assert(#forest_a.props == 101, "контрольный seed должен давать 101 объект окружения")
local kinds = {}
for i = 1, #forest_a.props do
    local p, q = forest_a.props[i], forest_b.props[i]
    assert(p.x == q.x and p.y == q.y and p.animation == q.animation and p.kind == q.kind,
        "одинаковый seed должен давать одинаковые объекты")
    kinds[p.kind] = (kinds[p.kind] or 0) + 1
end
assert(kinds.tree and kinds.tree >= 10, "лес должен содержать деревья")
assert(kinds.rock and kinds.rock > 0, "лес должен содержать камни")
assert(kinds.flower and kinds.flower > 0, "лес должен содержать декорации")

local dx, dy = Movement.displacement(1, 0, 142, 0.5)
assert(near(dx, 71) and near(dy, 0), "движение по оси должно соответствовать скорости")
dx, dy = Movement.displacement(1, 1, 142, 1)
assert(near(math.sqrt(dx * dx + dy * dy), 142), "диагональное движение не должно быть быстрее")
dx, dy = Movement.displacement(0, 0, 142, 1)
assert(dx == 0 and dy == 0, "нулевой ввод должен останавливать персонажа")

local cx, cy = CameraSmoothing.step(0, 0, 100, 50, 0.1, 6.8)
assert(cx > 0 and cx < 100 and cy > 0 and cy < 50, "камера должна плавно приближаться к цели")
local nx, ny = CameraSmoothing.step(cx, cy, 100, 50, 1, 6.8)
assert(nx > cx and nx < 100 and ny > cy and ny < 50, "камера должна продолжать плавное следование")

-- Три вида противников имеют разные параметры и тактики.
local slime, wolf, shaman = EnemyData.get("forest_slime"), EnemyData.get("thorn_wolf"), EnemyData.get("spore_shaman")
assert(slime.hp < wolf.hp and wolf.speed > slime.speed, "волк должен быть быстрее и выносливее слизня")
assert(shaman.preferred_range > shaman.attack_range - 70, "шаман должен удерживать дистанцию")
local sx, sy, ss = EnemyAI.step("forest_slime", 100, 0, 100, slime, 0)
assert(sx == 1 and sy == 0 and ss == slime.speed, "слизень должен преследовать героя")
local wx, wy, ws = EnemyAI.step("thorn_wolf", 100, 0, 100, wolf, 0.2)
assert(wx == 1 and wy == 0 and ws == wolf.dash_speed, "волк должен выполнять ускоренный рывок")
local rx, ry, rs = EnemyAI.step("spore_shaman", 40, 0, 40, shaman, 0)
assert(rx == -1 and ry == 0 and rs > 0, "шаман должен отступать при сближении")
local hx, hy, hs = EnemyAI.step("spore_shaman", 158, 0, 158, shaman, 0)
assert(hx == 0 and hy == 0 and hs == 0, "шаман должен удерживать дистанцию")

-- Урон не может опустить здоровье ниже нуля.
local hp, dealt, dead = Combat.apply_damage(12, 20)
assert(hp == 0 and dealt == 12 and dead, "смерть противника должна корректно фиксироваться")
hp, dealt, dead = Combat.apply_damage(32, 16)
assert(hp == 16 and dealt == 16 and not dead, "обычное попадание должно снимать заданный урон")

local target = Combat.nearest_target({
    far = { x = 90, y = 0, hp = 20 },
    near = { x = 30, y = 0, hp = 10 },
    dead = { x = 5, y = 0, hp = 0 }
}, 0, 0, 100)
assert(target and target.url == "near" and near(target.distance, 30),
    "автовыбор должен брать ближайшую живую цель")

local xp, level, gained = Progression.add_xp(0, 1, 30)
assert(xp == 0 and level == 2 and gained == 1, "30 опыта должны повышать первый уровень")
xp, level, gained = Progression.add_xp(25, 1, 20)
assert(xp == 15 and level == 2 and gained == 1, "остаток опыта должен переноситься при повышении уровня")
assert(Progression.required_xp(2) == 48, "стоимость следующего уровня должна возрастать")

for _, kind in ipairs(EnemyData.all()) do
    local reward_a = Rewards.roll(kind, 9123)
    local reward_b = Rewards.roll(kind, 9123)
    assert(reward_a.xp == reward_b.xp and reward_a.gold == reward_b.gold
        and reward_a.essence == reward_b.essence, "награды должны быть воспроизводимы")
    assert(reward_a.xp > 0 and reward_a.gold >= 1 and reward_a.gold <= 4
        and (reward_a.essence == 0 or reward_a.essence == 1), "награда вне допустимого баланса")
end

local encounter_a = Encounter.generate(20261127)
local encounter_b = Encounter.generate(20261127)
assert(#encounter_a == 3, "стартовая встреча должна содержать три вида врагов")
local seen = {}
for i, enemy in ipairs(encounter_a) do
    assert(enemy.kind == encounter_b[i].kind and enemy.x == encounter_b[i].x
        and enemy.y == encounter_b[i].y, "стартовая встреча должна быть детерминированной")
    seen[enemy.kind] = true
    assert(math.sqrt(enemy.x * enemy.x + enemy.y * enemy.y) > 90,
        "противник не должен появляться прямо на маге")
end
assert(seen.forest_slime and seen.thorn_wolf and seen.spore_shaman,
    "в стартовой встрече должен присутствовать каждый тип противника")

-- Проверка грубого темпа боя: три противника требуют 2/3/3 попаданий.
local hits = math.ceil(slime.hp / 16) + math.ceil(wolf.hp / 16) + math.ceil(shaman.hp / 16)
local kill_time = hits * 0.88
local incoming_dps = slime.damage / slime.attack_cooldown
    + wolf.damage / wolf.attack_cooldown
    + shaman.damage / shaman.attack_cooldown
assert(hits == 8 and kill_time < 8, "начальный бой должен завершаться за разумное число атак")
assert(incoming_dps < 16, "суммарный теоретический урон трёх врагов не должен превышать 16 DPS")

print(string.format("OK: RNG, 1000 диапазонов, 1681 изометрических преобразований, лес 225/101, движение/камера, 3 ИИ, урон, автовыбор, опыт, награды и баланс (%d попаданий)",
    hits))

-- Процедурная экипировка: воспроизводимость, распределения, инвентарь и сохранения.
local ItemData = require("loot.item_data")
local ItemGenerator = require("loot.generator")
local Equipment = require("loot.equipment")
local Inventory = require("loot.inventory")
local SaveData = require("loot.save_data")

local generated_a = ItemGenerator.generate(481516, 3)
local generated_b = ItemGenerator.generate(481516, 3)
assert(generated_a.id == generated_b.id and generated_a.name == generated_b.name
    and generated_a.rarity == generated_b.rarity and generated_a.attack == generated_b.attack
    and generated_a.defense == generated_b.defense and generated_a.max_hp == generated_b.max_hp
    and generated_a.haste == generated_b.haste, "одинаковый seed должен создавать одинаковый предмет")
assert(#generated_a.affixes == ({ common = 0, uncommon = 1, rare = 1, epic = 2, legendary = 2, mythic = 3 })[generated_a.rarity],
    "число аффиксов не соответствует редкости")

local rarity_counts, base_counts, drop_count = {}, {}, 0
for i = 1, 20000 do
    local item = ItemGenerator.generate(123456789 + i * 104729, 1)
    rarity_counts[item.rarity] = (rarity_counts[item.rarity] or 0) + 1
    base_counts[item.base_id] = (base_counts[item.base_id] or 0) + 1
    assert(item.attack >= 0 and item.defense >= 0 and item.max_hp >= 0 and item.haste >= 0 and item.haste <= 20,
        "характеристики предмета вышли за безопасный диапазон")
    local seen_affixes = {}
    for _, affix in ipairs(item.affixes) do
        assert(not seen_affixes[affix.id], "аффикс не должен повторяться на одном предмете")
        seen_affixes[affix.id] = true
        assert(affix.value >= 1 and affix.value <= 10, "значение аффикса некорректно")
    end
    if ItemGenerator.roll_drop(123456789 + i * 104729, 1, 0.38) then drop_count = drop_count + 1 end
end
assert(#ItemData.rarities == 6, "должно быть шесть уровней редкости")
for _, rarity in ipairs(ItemData.rarities) do
    local actual = rarity_counts[rarity.id] or 0
    local expected = 20000 * rarity.weight / 100
    assert(math.abs(actual - expected) < math.max(35, expected * 0.12),
        "распределение редкости слишком далеко от заданных весов: " .. rarity.id)
end
for _,base_id in ipairs({"apprentice_wand","thornwood_staff","forest_leather","mossweave_robe","emerald_ring","spore_amulet"}) do assert(base_counts[base_id] > 2500, "база предмета не появляется: " .. base_id) end
assert(drop_count > 7000 and drop_count < 8200, "частота выпадения должна быть близка к 38%")

local inventory, equipped = {}, {}
local weapon = ItemGenerator.generate(9001, 1); weapon.slot = "weapon"
local armor = ItemGenerator.generate(9002, 1); armor.slot = "armor"
local accessory = ItemGenerator.generate(9003, 1); accessory.slot = "accessory"
inventory = Inventory.add(inventory, weapon)
inventory = Inventory.add(inventory, armor)
inventory = Inventory.add(inventory, accessory)
assert(#inventory == 3, "инвентарь должен принимать предметы")
local comparison = Inventory.compare(weapon, equipped)
assert(comparison.delta.attack == weapon.attack, "сравнение пустого слота должно показывать полные характеристики")
inventory, equipped, _, ok = Inventory.equip(inventory, equipped, 1)
assert(ok and equipped.weapon.id == weapon.id and #inventory == 2, "экипировка оружия должна удалять его из сумки")
local after = Equipment.stats(equipped)
assert(after.attack == weapon.attack and after.max_hp == weapon.max_hp, "характеристики экипировки должны суммироваться")
local replacement = ItemGenerator.generate(9004, 1); replacement.slot = "weapon"
inventory = Inventory.add(inventory, replacement)
inventory, equipped, previous, ok = Inventory.equip(inventory, equipped, #inventory)
assert(ok and equipped.weapon.id == replacement.id and previous.id == weapon.id,
    "замена предмета должна возвращать старый предмет в сумку")
assert(#inventory == 3, "после замены прежний предмет должен вернуться в сумку")
local compared = Inventory.compare(replacement, equipped)
assert(compared.delta.attack == 0, "сравнение надетого предмета должно давать нулевую разницу")

local saved = SaveData.pack({ level = 4, xp = 17, gold = 23, essence = 5, hp = 91,
    inventory = inventory, equipment = equipped })
local restored = SaveData.unpack(saved)
assert(restored and restored.level == 4 and restored.xp == 17 and restored.gold == 23
    and restored.essence == 5 and #restored.inventory == #inventory
    and restored.equipment.weapon.id == equipped.weapon.id,
    "сохранение должно восстанавливать прогресс, сумку и экипировку")
assert(SaveData.unpack({ version = 999 }) == nil, "неизвестная версия сохранения должна отклоняться")
local full = {}
for i = 1, Inventory.CAPACITY do full[i] = { id = tostring(i), slot = "weapon" } end
local full_after, accepted = Inventory.add(full, weapon)
assert(not accepted and #full_after == Inventory.CAPACITY, "инвентарь не должен превышать вместимость")

print(string.format("OK: предметы 20k, 6 редкостей, 6 архетипов, дроп %.1f%%, инвентарь/сравнение/экипировка/сохранения",
    drop_count / 200))

-- Дерево навыков, эволюции, редкие эффекты и экономика ремесла.
local SkillTree = require("progression.skill_tree")
local Crafting = require("loot.crafting")
local Synergy = require("loot.synergy")

local ranks, points = {}, 10
local _, _, ok, reason = SkillTree.unlock(ranks, points, "quick_cast")
assert(not ok and reason == "prerequisite", "ветка должна требовать предварительное открытие узла")
ranks, points, ok = SkillTree.unlock(ranks, points, "arcane_focus")
assert(ok and ranks.arcane_focus == 1 and points == 9, "первый пассивный навык должен открываться за очко")
ranks, points, ok = SkillTree.unlock(ranks, points, "quick_cast")
assert(ok and ranks.quick_cast == 1 and points == 8, "быстрое плетение должно открываться после фокуса")
ranks, points, ok = SkillTree.unlock(ranks, points, "mana_surge")
assert(ok and ranks.mana_surge == 1 and points == 6, "активный всплеск маны должен требовать два очка")
local cast = SkillTree.cast(ranks, "mana_surge", 20)
assert(cast and cast.damage == 44 and cast.cooldown == 8, "урон и перезарядка базового активного навыка")
assert(SkillTree.cast(ranks, "frost_nova", 20) == nil, "закрытая эволюция не должна применяться")
ranks, points, ok = SkillTree.unlock(ranks, points, "frost_nova")
assert(ok and SkillTree.validate(ranks), "эволюция ледяной звезды должна открываться после всплеска")
local skill_stats = SkillTree.stats(ranks)
assert(near(skill_stats.damage_multiplier, 1.04) and skill_stats.haste == 3, "пассивные бонусы навыков рассчитаны неверно")
assert(not SkillTree.validate({ frost_nova = 1 }), "нельзя загружать навык без родительского узла")

local base_item = ItemGenerator.generate(77701, 2)
local upgraded, gold_left, essence_left, upgraded_ok = Crafting.upgrade(base_item, 1000, 100)
assert(upgraded_ok and upgraded.level == base_item.level + 1 and gold_left < 1000 and essence_left < 100,
    "улучшение должно повышать уровень и расходовать ресурсы")
local _, _, _, rejected_ok = Crafting.upgrade(base_item, 0, 0)
assert(not rejected_ok, "улучшение без ресурсов должно отклоняться")
local salvage, salvaged = Crafting.salvage(base_item)
assert(salvaged and salvage.gold >= 1 and salvage.essence >= 1, "разбор должен возвращать ресурсы")
local reforge_base = ItemGenerator.generate(77702, 5)
local reforged, essence_after, reforged_ok = Crafting.reforge(reforge_base, 771, 100)
assert(reforged_ok and essence_after < 100, "перековка должна расходовать эссенцию")
local reforged_again = Crafting.reforge(reforge_base, 771, 100)
assert(reforged_again.attack == reforged.attack and #reforged_again.affixes == #reforged.affixes,
    "перековка должна воспроизводиться по seed")
local denied, same_essence, denied_ok = Crafting.reforge(reforge_base, 772, 0)
assert(denied == reforge_base and same_essence == 0 and not denied_ok,
    "перековка без эссенции не должна менять предмет")

local unique_item = { id = "unique", slot = "weapon", attack = 4, unique_effect = "forest_echo" }
local gear_effect = Synergy.stats({ weapon = unique_item, armor = { slot = "armor" } }, { arcane_focus = 1 })
assert(gear_effect.damage_multiplier > 1.18 and #gear_effect.effects == 2,
    "уникальный эффект и синергия навыка с комплектом должны суммироваться")

local persisted = SaveData.pack({ level = 3, xp = 5, gold = 20, essence = 9, hp = 80,
    inventory = { reforged }, equipment = { weapon = unique_item }, skill_points = 2, skills = ranks })
local loaded = SaveData.unpack(persisted)
assert(loaded and loaded.skill_points == 2 and loaded.skills.frost_nova == 1
    and loaded.equipment.weapon.unique_effect == "forest_echo",
    "сохранение должно сохранять дерево навыков и уникальные свойства")
assert(SaveData.unpack({ version = 1, level = 2, inventory = {}, equipment = {} }) ~= nil,
    "старое сохранение версии 1 должно мигрировать без потери базового прогресса")
print("OK: дерево навыков, эволюции, активное заклинание, ремесло, уникальные эффекты, синергии и миграция сохранений")

local unique_found = {}
for seed = 50001, 90000 do
    local item = ItemGenerator.generate(seed * 17, 1)
    if item.unique_effect then
        unique_found[item.unique_effect] = true
        assert(item.rarity == "epic" or item.rarity == "legendary" or item.rarity == "mythic",
            "уникальные эффекты не должны появляться на обычных и необычных предметах")
    end
end
assert(unique_found.forest_echo and unique_found.spore_heart and unique_found.starfall,
    "при достаточной выборке должны появляться все три уникальных эффекта")

-- Этап 5: интерактивный выбор узлов, предпросмотр мастерской и адаптивные экраны.
local Layout = require("ui.layout")
local layout_cases = {
    {240, 320}, {320, 240}, {320, 480}, {360, 640}, {393, 873}, {412, 915}, {540, 960}, {800, 600}, {960, 540}, {1280, 400}, {1440, 320}, {1280, 720}, {1920, 1080}, {2560, 1080}
}
for _, size in ipairs(layout_cases) do
    local view = Layout.compute(size[1], size[2])
    assert(view.panel_w <= size[1] - 20 and view.panel_h <= size[2] - 20,
        "панель должна оставаться внутри безопасной области экрана")
    assert(view.panel_x - view.panel_w / 2 >= 10 and view.panel_x + view.panel_w / 2 <= size[1] - 10,
        "панель выходит за горизонтальные границы")
    assert(view.panel_y - view.panel_h / 2 >= 10 and view.panel_y + view.panel_h / 2 <= size[2] - 10,
        "панель выходит за вертикальные границы")
    assert(view.joystick_radius >= 34 and view.joystick_radius <= 76,
        "радиус джойстика не соответствует адаптивному диапазону")
    assert(view.skill_row_h >= 22 and view.skill_row_h <= 34,
        "высота узлов дерева навыков не адаптируется")
end

local preview_base = ItemGenerator.generate(998877, 4)
local preview = Crafting.preview(preview_base)
assert(preview and preview.item.level == preview_base.level + 1
    and preview.gold == preview_base.level * 20
    and preview.essence == math.ceil(preview_base.level / 2),
    "предпросмотр мастерской должен показывать будущий уровень и точную цену")
assert(preview_base.level == 4, "предпросмотр не должен менять предмет до подтверждения")
local preview_result, preview_gold, preview_essence, preview_ok =
    Crafting.upgrade(preview_base, 10000, 100)
assert(preview_ok and preview_result.level == preview.item.level
    and preview_result.attack == preview.item.attack
    and preview_gold == 10000 - preview.gold
    and preview_essence == 100 - preview.essence,
    "подтверждённое улучшение должно совпадать с предпросмотром")

local comparison_item = { slot = "weapon", attack = 8, defense = 2, max_hp = 12, haste = 3 }
local comparison_current = { weapon = { slot = "weapon", attack = 5, defense = 3, max_hp = 8, haste = 1 } }
local detailed = Inventory.compare(comparison_item, comparison_current)
assert(detailed.before.attack == 5 and detailed.after.attack == 8
    and detailed.delta.attack == 3 and detailed.delta.defense == -1
    and detailed.delta.max_hp == 4 and detailed.delta.haste == 2 and not detailed.improves,
    "расширенное сравнение должно учитывать все четыре характеристики и направление изменений")

local selected_ranks, selected_points = { arcane_focus = 1, mana_surge = 1 }, 4
local _, _, can_unlock_frost = SkillTree.unlock(selected_ranks, selected_points, "frost_nova")
local _, _, can_unlock_starfire = SkillTree.unlock(selected_ranks, selected_points, "starfire")
assert(can_unlock_frost and can_unlock_starfire,
    "обе эволюции должны быть доступны как отдельные выбираемые узлы после базового заклинания")
selected_ranks, selected_points = SkillTree.unlock(selected_ranks, selected_points, "frost_nova")
assert(SkillTree.cast(selected_ranks, "frost_nova", 20).effect == "slow",
    "выбранная эволюция должна сохранять свой боевой эффект")
local selected_save = SaveData.pack({ level = 5, xp = 2, gold = 8, essence = 4, hp = 90,
    inventory = {}, equipment = {}, skill_points = 3, skills = selected_ranks, active_skill = "frost_nova" })
local selected_restore = SaveData.unpack(selected_save)
assert(selected_save.version == 3 and selected_restore.active_skill == "frost_nova",
    "версия 3 сохранения должна запоминать выбранную эволюцию")
assert(SaveData.unpack({ version = 2, level = 2, inventory = {}, equipment = {} }) ~= nil,
    "формат сохранения версии 2 должен мигрировать в версию 3")
print("OK: интерактивные узлы и эволюции, предпросмотр мастерской, сравнение, адаптивные экраны и сохранение активного заклинания")

-- Этап 6: специализации, таланты, новые эволюции, комплекты и многосвойственная добыча.
local Specializations = require("progression.specializations")
local Talents = require("progression.talents")
local Synergy = require("loot.synergy")

local branches = { arcane_path = 1, survival_path = 2, relic_path = 1, summoner_path = 2 }
assert(Specializations.validate(branches), "четыре ветви специализации должны принимать корректные ранги")
local branch_stats = Specializations.stats(branches)
assert(near(branch_stats.damage_multiplier, 1.04)
    and branch_stats.max_hp == 20 and branch_stats.defense == 2
    and near(branch_stats.gear_multiplier, 1.05)
    and near(branch_stats.summon_damage, 0.30)
    and near(branch_stats.summon_interval, 3.8),
    "пассивные таланты ветвей должны соответствовать таблице баланса")

local advanced = Specializations.stats({ arcane_path = 1, arcane_mastery = 2,
    survival_path = 1, survival_instinct = 2, relic_path = 1, relic_resonance = 2,
    summoner_path = 1, familiar_pack = 2 })
assert(near(advanced.damage_multiplier, 1.10) and advanced.max_hp == 20
    and advanced.defense == 3 and near(advanced.gear_multiplier, 1.13)
    and near(advanced.summon_damage, 0.35) and near(advanced.summon_interval, 3.65),
    "углублённые таланты должны корректно усиливать каждую специализацию")
assert(not Specializations.validate({ arcane_mastery = 1 }),
    "углублённый талант не должен сохраняться без базовой специализации")

local derived = Talents.calculate(branches)
assert(near(derived.spell_power, 0.04) and derived.vitality == 20
    and derived.armor == 2 and near(derived.relic_power, 0.05)
    and near(derived.familiar_power, 0.30),
    "расчёт производных талантов должен совпадать с бонусами специализаций")
local new_branches, points_left, branch_ok = Specializations.unlock({}, 4, "summoner_path")
assert(branch_ok and new_branches.summoner_path == 1 and points_left == 2,
    "открытие специализации должно списывать ровно два очка")
assert(not select(3, Specializations.unlock(new_branches, 1, "summoner_path")),
    "нельзя повышать специализацию без достаточного количества очков")
assert(Specializations.respec_cost(1) == 125 and Specializations.respec_cost(10) == 350,
    "цена сброса должна масштабироваться с уровнем персонажа")

local evolutions = { arcane_focus = 1, mana_surge = 1, ember_lance = 1, void_orb = 1 }
local ember = SkillTree.cast(evolutions, "ember_lance", 20)
local void = SkillTree.cast(evolutions, "void_orb", 20)
assert(near(ember.damage, 54) and ember.cooldown == 10 and ember.effect == "burn",
    "Пылающее копьё должно наносить 270% урона с периодическим горением")
assert(near(void.damage, 80) and void.cooldown == 18 and void.effect == "weaken",
    "Сфера пустоты должна наносить 400% урона и ослаблять цель")
assert(#SkillTree.evolutions.mana_surge == 4,
    "базовое заклинание должно иметь четыре альтернативные эволюции")

local set_bonus = Synergy.stats({
    weapon = { set_id = "forest_warden" },
    armor = { set_id = "forest_warden" }
}, {})
assert(set_bonus.defense == 4 and #set_bonus.effects == 1,
    "две части комплекта Стража чащи должны давать +4 защиты")
local spore_set = Synergy.stats({
    weapon = { set_id = "spore_coven" },
    armor = { set_id = "spore_coven" }
}, {})
assert(spore_set.max_hp == 15, "две части Ковена спор должны давать +15 здоровья")
local star_set = Synergy.stats({
    weapon = { set_id = "starweave" },
    accessory = { set_id = "starweave" }
}, {})
assert(star_set.haste == 4, "две части Звёздного плетения должны давать +4% скорости атаки")

local legendary_item
for seed = 1, 12000 do
    local candidate = ItemGenerator.generate(seed * 7919, 8)
    if candidate.rarity == "legendary" and #(candidate.unique_effects or {}) == 2 then
        legendary_item = candidate
        break
    end
end
assert(legendary_item, "генератор должен создавать легендарные предметы с двумя уникальными свойствами")
assert(legendary_item.set_id and legendary_item.unique_effect == legendary_item.unique_effects[1].id,
    "легендарный предмет должен сохранять принадлежность комплекту и совместимость со старым полем уникального эффекта")
local unique_seen = {}
for _, effect in ipairs(legendary_item.unique_effects) do
    assert(not unique_seen[effect.id], "уникальные свойства не должны повторяться на одном предмете")
    unique_seen[effect.id] = true
end
local mythic_item
for seed = 1, 20000 do
    local candidate = ItemGenerator.generate(seed * 3571, 10)
    if candidate.rarity == "mythic" and #(candidate.unique_effects or {}) == 3 then mythic_item = candidate; break end
end
assert(mythic_item, "мифические предметы должны уметь получать три уникальных свойства")

local legacy_v3 = SaveData.unpack({ version = 3, level = 3, gold = 40, essence = 2,
    inventory = {}, equipment = {}, skills = {}, skill_points = 0 })
assert(legacy_v3 and legacy_v3.specializations and next(legacy_v3.specializations) == nil,
    "старое сохранение версии 3 без специализаций должно загружаться без потери прогресса")
local expanded_save = SaveData.pack({ level = 8, xp = 5, gold = 900, essence = 12, hp = 110,
    skill_points = 2, skills = evolutions, specializations = branches, active_skill = "ember_lance",
    inventory = { legendary_item }, equipment = { weapon = legendary_item } })
local expanded_restore = SaveData.unpack(expanded_save)
assert(expanded_save.version == 3 and expanded_restore.active_skill == "ember_lance"
    and expanded_restore.specializations.summoner_path == 2,
    "расширенное сохранение должно оставаться версии 3 и восстанавливать выбранную эволюцию и специализации")
local restored_item = expanded_restore.inventory[1]
assert(restored_item.set_id == legendary_item.set_id
    and #restored_item.unique_effects == 2
    and restored_item.unique_effects[2].id == legendary_item.unique_effects[2].id,
    "сохранение должно восстанавливать комплект и все уникальные свойства предмета")
local spent = SkillTree.points_spent(evolutions) + Specializations.points_spent(branches)
assert(spent == 21, "возврат очков при сбросе должен учитывать ранги и стоимость обеих систем")
print("OK: специализации и таланты, четыре эволюции, комплекты, легендарные свойства, сброс и совместимость сохранений v3")

do
    local D=require("world.dungeon")
    local B=require("combat.dungeon_boss")
    local R=require("loot.dungeon_rewards")
    local S=require("progression.specializations")
    local Y=require("loot.synergy")
    local Save=require("loot.save_data")
    for seed=1,1000 do
        local depth=seed%20+1
        local g=D.generate(seed,depth)
        local repeat_g=D.generate(seed,depth)
        local seen={}
        local function visit(id)
            if seen[id] then return end
            seen[id]=true
            for _,n in ipairs(g.rooms[id].exits) do visit(n) end
        end
        visit(1)
        local treasure,trap=0,0
        for i,r in ipairs(g.rooms) do
            assert(seen[i] and r.seed==repeat_g.rooms[i].seed and r.kind==repeat_g.rooms[i].kind)
            if r.kind=="treasure" then treasure=treasure+1 end
            if r.kind=="trap" then trap=trap+1 end
        end
        assert(treasure==1 and trap==1 and g.rooms[g.boss].kind=="boss")
        local b=B.new(depth)
        assert(B.attack(b,depth).kind=="slam")
        B.damage(b,b.max_hp*0.4)
        assert(b.phase==2)
        B.damage(b,b.max_hp*0.3)
        assert(b.phase==3)
        assert(B.damage(b,b.max_hp) and not B.attack(b,depth))
        local reward=R.boss(seed,depth)
        assert(reward.item.rarity=="legendary" and #reward.item.unique_effects==2)
        assert(reward.item.unique_effects[1].id~=reward.item.unique_effects[2].id)
        local restored=Save.unpack(Save.pack({inventory={reward.item}}))
        assert(restored.inventory[1].set_id==reward.item.set_id and #restored.inventory[1].unique_effects==2)
    end
    local s=S.stats({survival_path=3})
    assert(D.trap_damage(3,s.defense)<D.trap_damage(3,0))
    local y=Y.stats({weapon={set_id="starweave"},accessory={set_id="starweave"}},{})
    assert(y.haste==4)
    print("OK: 1000 графов подземелий, фазы, ловушки, легендарные награды и v3")
end

do
 local D=require("world.dungeon")
 local L=require("world.dungeon_layout")
 local I=require("world.isometric")
 local S=require("world.dungeon_session")
 local Save=require("loot.save_data")
 for seed=1,1000 do
    local g=D.generate(seed,seed%20+1)
    local l=L.build(g)
    for _,r in ipairs(l.rooms) do
        local x,y=I.to_screen(r.x,r.y,64,32)
        assert(L.walkable(l,x,y))
    end
 end
 local claims={}
 assert(not S.claim(claims,1,1,2,"treasure",{{}},1))
 assert(S.claim(claims,1,1,2,"treasure",{},40))
 local restored=Save.unpack(Save.pack({dungeon_claims=claims}))
 assert(not S.claim(restored.dungeon_claims,1,1,2,"treasure",{},40))
 print("OK: геометрия 1000 подземелий и защита наград v3")
end

do
 local D=require("world.dungeon")
 local L=require("world.dungeon_layout")
 for seed=1,1000 do
    local g=D.generate(seed,seed%20+1)
    local l=L.build(g)
    local counts={}
    for _,c in pairs(l.cells) do if c.owner then counts[c.owner]=(counts[c.owner] or 0)+1 end end
    for id,r in ipairs(l.rooms) do assert(counts[id]==25,"пересечение комнат") end
    local seen={}
    local queue={l.cells["0:0"]}
    seen["0:0"]=true
    local i=1
    while queue[i] do
        local c=queue[i]; i=i+1
        for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
            local k=(c.x+d[1])..":"..(c.y+d[2])
            if l.cells[k] and not seen[k] then seen[k]=true; queue[#queue+1]=l.cells[k] end
        end
    end
    for k in pairs(l.cells) do assert(seen[k],"разрыв коридора") end
 end
 print("OK: 1000 планировок, непересечение комнат и связность всех клеток")
end

do
 local B=require("combat.dungeon_boss")
 assert(B.hit("slam",84,0) and not B.hit("slam",85,0))
 assert(not B.hit("spore_ring",55,0) and B.hit("spore_ring",56,0) and not B.hit("spore_ring",145,0))
 assert(B.hit("void_burst",0,64) and not B.hit("void_burst",0,65))
 local S=require("progression.specializations")
 local a=S.stats({arcane_path=3,arcane_mastery=2})
 local s=S.stats({survival_path=3,survival_instinct=2})
 local r=S.stats({relic_path=3,relic_resonance=2})
 local m=S.stats({summoner_path=3,familiar_pack=2})
 assert(math.abs(a.damage_multiplier-1.18)<0.001 and s.max_hp==40 and s.defense==5)
 assert(math.abs(r.gear_multiplier-1.23)<0.001 and m.summon_damage>0.6 and m.summon_interval<3)
 print("OK: границы телеграфов и четыре специализации")
end

require("tests.expedition").run()

-- Явный выбор проклятия одинаков для сцены и героя.
local ExpeditionChoice=require("world.expedition")
for seed=1,100 do for curse=1,4 do
 local a=ExpeditionChoice.generate(seed,7,curse)
 local b=ExpeditionChoice.generate(seed,7,curse)
 assert(a.curse.id==ExpeditionChoice.curses[curse].id and a.curse.id==b.curse.id)
 assert(ExpeditionChoice.boss_stats(a).hp==ExpeditionChoice.boss_stats(b).hp)
end end
print("OK: 400 явных вариантов проклятия, согласованность сцены и героя")

-- Секретная ветвь, алтарь и повторное получение после загрузки/смерти.
do
 local D=require("world.dungeon"); local L=require("world.dungeon_layout")
 local S=require("world.dungeon_session"); local Save=require("loot.save_data")
 for seed=1,500 do
  local g=D.generate(seed,seed%20+1)
  assert(g.rooms[g.secret].kind=="secret" and g.rooms[g.secret].hidden)
  assert(g.rooms[g.altar].kind=="altar")
  local layout=L.build(g)
  assert(layout.rooms[g.secret].hidden and layout.doors[g.secret].hidden)
  local sx,sy=Isometric.to_screen(layout.rooms[g.secret].x,layout.rooms[g.secret].y,64,32)
  assert(L.walkable(layout,sx,sy))
  local claims={}
  local reward=S.claim(claims,g.seed,g.depth,g.altar,"altar",{},40)
  assert(reward and reward.gold>0 and reward.essence>0 and reward.item and (reward.item.rarity=="rare" or reward.item.rarity=="epic"))
  assert(not S.claim(claims,g.seed,g.depth,g.altar,"altar",{},40))
  assert(not S.claim({},g.seed,g.depth,g.altar,"altar",{},0))
  local restored=Save.unpack(Save.pack({dungeon_claims=claims}))
  assert(not S.claim(restored.dungeon_claims,g.seed,g.depth,g.altar,"altar",{},40))
  assert(not S.claim(restored.dungeon_claims,g.seed,g.depth,g.altar,"altar",{},40))
 end
 print("OK: 500 секретных ветвей, алтари, повторный вход/смерть и однократные награды v3")
end

-- Неизвестный тип награды не должен падать и не должен занимать claim-ключ.
do
 local S=require("world.dungeon_session"); local claims={}
 assert(S.claim(claims,1,1,99,"unknown",{},10)==nil)
 assert(next(claims)==nil)
 print("OK: неизвестный обработчик награды безопасно отклоняется")
end

-- Алтарь выдаёт награду только по явному действию, повторное действие безопасно.
do
 local S=require("world.dungeon_session");local claims={}
 local reward=S.claim(claims,98231,8,17,"altar",{},40)
 assert(reward and reward.gold==25+8*8 and reward.essence>=5+2*8)
 assert(S.claim(claims,98231,8,17,"altar",{},40)==nil)
 assert(S.claim({},98231,8,17,"altar",{},0)==nil)
 print("OK: интерактивная награда алтаря, повторное действие и полный инвентарь")
end

-- Варианты ритуалов алтаря детерминированы и имеют ограниченную цену.
do
 local R=require("loot.dungeon_rewards");local seen={blessing=0,resonant=0,cursed=0}
 for seed=1,3000 do
  local depth=seed%20+1;local a=R.altar(seed,depth);local b=R.altar(seed,depth)
  assert(a.variant==b.variant and a.gold==b.gold and a.essence==b.essence)
  assert(a.item.id==b.item.id and a.item.name==b.item.name)
  assert(a.gold==25+8*depth and a.essence>=5+2*depth)
  assert(a.variant=="blessing" or a.variant=="resonant" or a.variant=="cursed")
  if a.variant=="cursed" then assert(a.hp_cost>=1 and a.hp_cost<=25 and a.item.rarity=="epic") else assert(a.hp_cost==nil) end
  seen[a.variant]=seen[a.variant]+1
 end
 for _,n in pairs(seen) do assert(n>0) end
 print("OK: 3000 ритуалов алтаря, детерминизм, баланс и цена проклятия")
end

-- Игрок выбирает безопасное благословение или рискованный проклятый дар.
do
 local R=require("loot.dungeon_rewards");local S=require("world.dungeon_session")
 for depth=1,20 do
  local safe=R.altar(12345,depth,"blessing")
  local risk=R.altar(12345,depth,"cursed")
  assert(safe.variant=="blessing" and safe.hp_cost==nil)
  assert(risk.variant=="cursed" and risk.hp_cost>=1 and risk.hp_cost<=25)
  assert(risk.item.rarity=="epic" and risk.essence>safe.essence)
 end
 local claims={}
 local safe=S.claim(claims,88,5,2,"altar",{},40,"blessing")
 assert(safe and safe.variant=="blessing")
 assert(S.claim(claims,88,5,2,"altar",{},40,"cursed")==nil)
 local other=S.claim({},88,5,3,"altar",{},40,"cursed")
 assert(other and other.variant=="cursed")
 print("OK: выбор двух ритуалов, цена риска и уникальность награды")
end

-- Специализации меняют экономику алтаря без нарушения гарантий ритуала.
do
 local R=require("loot.dungeon_rewards")
 local arc=R.altar(4321,10,"blessing",{arcane_path=2})
 local base=R.altar(4321,10,"blessing",{})
 local surv=R.altar(4321,10,"cursed",{survival_path=2})
 local cursed=R.altar(4321,10,"cursed",{})
 local relic=R.altar(4321,10,"blessing",{relic_path=2})
 local summon=R.altar(4321,10,"blessing",{summoner_path=2})
 assert(arc.affinity=="arcane" and arc.essence>base.essence)
 assert(surv.affinity=="survival" and surv.hp_cost<cursed.hp_cost)
 assert(relic.affinity=="relic" and relic.gold>base.gold)
 assert(summon.affinity=="summoner" and summon.item.summon_affinity==true and summon.essence>base.essence)
 for _,r in ipairs({arc,surv,relic,summon}) do assert(r.item and r.gold>0 and r.essence>0) end
 print("OK: четыре специализации влияют на алтарные ритуалы")
end

-- Ритуальные усиления, проклятие хранителя и призванный спутник.
do
 local R=require("progression.altar_rituals")
 local F=require("progression.familiar")
 local S=require("loot.save_data")
 local builds={
  {arcane_path=2,affinity="arcane"},
  {survival_path=2,affinity="survival"},
  {relic_path=2,affinity="relic"},
  {summoner_path=2,affinity="summoner"}
 }
 for _,b in ipairs(builds) do
  local e=R.create("blessing",b.affinity,8)
  assert(e.rooms_left==3 and e.affinity==b.affinity)
  if b.affinity=="arcane" then assert(e.damage_multiplier==1.15)
  elseif b.affinity=="survival" then assert(e.defense_bonus==4)
  elseif b.affinity=="relic" then assert(e.loot_multiplier==1.20)
  else assert(e.summon_multiplier==1.25) end
  local a=R.advance(e,"combat");assert(a.rooms_left==2)
  a=R.advance(a,"elite");assert(a.rooms_left==1)
  assert(R.advance(a,"boss")==nil)
 end
 local pact=R.create("cursed","arcane",10)
 local curse=R.boss_curse(pact)
 assert(curse.id=="blood_oath" and curse.hp_multiplier==1.12 and curse.damage_multiplier==1.18)
 local boss_reward=R.apply_boss_curse({gold=100,essence=20},curse)
 assert(boss_reward.gold==135 and boss_reward.essence==27)
 local summon=F.stats({summon_interval=3.1,summon_damage=0.3,summon_rank=1},1.25)
 assert(summon.interval==3.1 and math.abs(summon.damage_multiplier-0.8125)<0.0001)
 assert(F.stats({summon_interval=0,summon_damage=0},1.25)==nil)
 local saved=S.pack({level=4,hp=80,ritual_effect=pact,boss_ritual_curse=curse})
 local loaded=S.unpack(saved)
 assert(saved.version==3 and loaded.ritual_effect.id=="cursed_pact")
 assert(loaded.boss_ritual_curse.id=="blood_oath")
 assert(S.unpack({version=3,level=1,hp=100}).ritual_effect==nil)
 print("OK: временные ритуалы, 3-комнатная длительность, проклятие босса, фамильяр и сохранения v3")
end

-- Секретная ветвь и алтарь должны быть доступны до боя с хранителем.
do
 local D=require("world.dungeon")
 local L=require("world.dungeon_layout")
 for seed=1,500 do
  local g=D.generate(seed,seed%20+1)
  assert(g.secret<g.altar and g.altar<g.boss)
  local l=L.build(g)
  assert(l.rooms[g.secret] and l.rooms[g.altar] and l.rooms[g.boss])
  assert(l.doors[g.secret] and l.doors[g.secret].hidden)
 end
 print("OK: 500 графов — алтарь предшествует хранителю и скрытая ветвь сохраняет геометрию")
end

-- Последняя комната сохраняет активный бонус до расчёта награды босса.
do
 local R=require("progression.altar_rituals")
 local effect=R.create("blessing","relic",10)
 local reward=R.apply_reward({gold=100,essence=20},effect)
 assert(reward.gold==120 and reward.essence==24)
 local expired=R.advance(effect,"boss")
 assert(expired.rooms_left==2)
 local pact=R.create("cursed","arcane",10)
 assert(R.advance(pact,"boss")==nil and R.boss_curse(pact).reward_multiplier==1.35)
 print("OK: бонус последнего боя применяется до выдачи награды хранителя")
end


-- Три архетипа фамильяров, их боевые роли, эволюции и выбор.
do
 local F=require("progression.familiar")
 local Spec=require("progression.specializations")
 local AI=require("combat.familiar_ai")
 local base=Spec.stats({summoner_path=1})
 local w=F.stats(base,1,"wisp")
 local g=F.stats(Spec.stats({summoner_path=3,familiar_pack=2}),1,"guardian")
 local r=F.stats(base,1,"relic")
 assert(w and w.type=="wisp" and w.shots==1 and w.defense_bonus==0)
 assert(g and g.type=="guardian" and g.grade=="Вознесённый" and g.defense_bonus==2 and g.interval>3.0)
 assert(r and r.type=="relic" and r.shots==2 and r.loot_multiplier==1.15)
 assert(F.next_type("wisp")=="guardian" and F.next_type("guardian")=="relic" and F.next_type("relic")=="wisp")
 assert(F.defense_bonus(base,"guardian")==2)
 local reward=F.apply_reward({gold=100,essence=20},base,"relic")
 assert(reward.gold==115 and reward.essence==23)
 local ai=AI.new()
 assert(AI.step(ai,0.1,true,3.0))
 assert(not AI.step(ai,0.5,true,3.0))
 assert(not AI.step(ai,2.39,true,3.0))
 assert(AI.step(ai,0.12,true,3.0))
 local wx,wy=AI.follow_offset("wisp",1)
 local gx,gy=AI.follow_offset("guardian",1)
 local rx,ry=AI.follow_offset("relic",1)
 assert(wx~=gx and wy~=gy and rx~=wx and ry~=wy)
 assert(F.stats({summon_interval=0,summon_rank=0},1,"wisp")==nil)
 print("OK: три фамильяра, три роли, пять ступеней эволюции, AI и смена спутника")
end

-- Цепочки двух алтарей: синергия одинаковых ветвей, слияние разных и безопасная миграция v3.
do
 local R=require("progression.altar_rituals")
 local Save=require("loot.save_data")
 for _,affinity in ipairs({"arcane","survival","relic","summoner"}) do
  local chain={}
  chain=R.append(chain,R.create("blessing",affinity,8))
  chain=R.append(chain,R.create("blessing",affinity,8))
  assert(#chain==2)
  local combined=R.combine(chain)
  assert(combined.chain_label~=nil and combined.rooms_left==3)
  if affinity=="arcane" then assert(combined.damage_multiplier>1.30)
  elseif affinity=="survival" then assert(combined.defense_bonus==10)
  elseif affinity=="relic" then assert(combined.loot_multiplier>1.65)
  else assert(combined.summon_multiplier>1.55) end
  local next_chain=R.advance_chain(chain,"combat")
  assert(#next_chain==2 and next_chain[1].rooms_left==2)
  local saved=Save.pack({level=3,hp=80,ritual_effect=combined,ritual_effects=chain,familiar_type="guardian"})
  local loaded=Save.unpack(saved)
  assert(#loaded.ritual_effects==2 and loaded.familiar_type=="guardian")
  assert(R.combine(loaded.ritual_effects).chain_label==combined.chain_label)
 end
 local mixed=R.combine({R.create("blessing","arcane",8),R.create("blessing","relic",8)})
 assert(mixed.chain_label=="Слияние стихий" and mixed.defense_bonus==1)
 local pact=R.create("cursed","arcane",8)
 local double=R.boss_curse({pact,R.create("cursed","relic",8)})
 assert(double.hp_multiplier>1.25 and double.damage_multiplier>1.38 and double.reward_multiplier==1.8)
 local after=R.advance_chain({pact,R.create("blessing","arcane",8)},"boss")
 assert(#after==1 and after[1].id=="blessing_arcane" and after[1].rooms_left==2)
 local legacy=Save.unpack({version=3,level=1,hp=100,ritual_effect=pact})
 assert(#legacy.ritual_effects==1 and legacy.ritual_effects[1].id=="cursed_pact")
 print("OK: цепочки ритуалов, четыре синергии, проклятия, срок действия и миграция v3")
end

-- Две секретные алтарные комнаты соединены последовательно и доступны в каждом seed.
do
 local D=require("world.dungeon")
 local L=require("world.dungeon_layout")
 for seed=1,500 do
  local graph=D.generate(seed,seed%20+1)
  assert(graph.rooms[graph.secret].kind=="secret")
  assert(graph.rooms[graph.altar].kind=="altar")
  assert(graph.rooms[graph.echo_altar].kind=="altar")
  assert(graph.secret<graph.altar and graph.altar<graph.echo_altar and graph.echo_altar<graph.boss)
  local layout=L.build(graph)
  assert(layout.rooms[graph.altar] and layout.rooms[graph.echo_altar])
  assert(layout.doors[graph.secret] and layout.doors[graph.secret].hidden)
 end
 print("OK: 500 графов с двумя последовательными алтарями перед комнатой хранителя")
end


-- Новые способности и эволюции фамильяров, редкие мутации и адаптивный хранитель.
do
 local E=require("progression.familiar_evolution")
 local F=require("progression.familiar")
 for _,kind in ipairs({"wisp","guardian","relic"}) do
  local early=E.resolve(kind,1)
  local evolved=E.resolve(kind,5)
  assert(early.ability and early.ability.id and early.evolution==nil)
  assert(evolved.evolution and evolved.evolution.id and evolved.evolution.bonus>0)
 end
 local mutation_counts={}
 for seed=1,1000 do
  local m=E.roll_mutation(seed,7)
  if m then mutation_counts[m.id]=(mutation_counts[m.id] or 0)+1 end
 end
 local total=0
 for _,n in pairs(mutation_counts) do total=total+n end
 assert(total==100,"частота редких мутаций должна составлять 10% на равномерном диапазоне seed")
 local spec={summon_rank=4,summon_interval=3.0,summon_damage=0.3,familiar_mutation="ember"}
 local summon=F.stats(spec,1,"wisp")
 assert(summon and summon.ability.id=="arcane_echo" and summon.evolution.id=="star_phoenix")
 assert(summon.mutation.id=="ember" and summon.damage_multiplier>0.5)
 print("OK: уникальные способности, эволюции и 10% редких мутаций фамильяров")
end

-- Босс запоминает доминирующий тип урона, ограничивает сопротивление и меняет атаки.
do
 local B=require("combat.dungeon_boss")
 local A=require("combat.boss_adaptation")
 local state=B.new(8)
 assert(B.observe(state,"fire",130))
 assert(B.observe(state,"ice",30))
 local profile=A.profile(state.adaptation)
 assert(profile and profile.resist=="fire" and profile.resistance<=0.30)
 local before=state.hp
 B.damage(state,100,"fire")
 assert(state.hp==before-70)
 local attack
 for _=1,4 do attack=B.attack(state,8) end
 assert(attack and attack.adaptation=="cinder_guard")
 assert(B.hit("ember_wave",-20,0) and B.hit("ember_wave",20,0))
 local fresh=B.new(8)
 assert(not B.observe(fresh,"lightning",100))
 assert(A.profile(fresh.adaptation)==nil)
 print("OK: адаптация босса, контр-атака, предел сопротивления и неизвестные типы урона")
end

-- Обнаружение секретных комнат и гарантированные легендарные реликвии.
do
 local D=require("world.dungeon")
 local S=require("world.secret_rooms")
 local R=require("loot.legendary_relics")
 local Rewards=require("loot.dungeon_rewards")
 local Session=require("world.dungeon_session")
 local graph=D.generate(481516,12)
 local room=graph.rooms[graph.secret]
 assert(room.hidden and not S.is_discovered(room) and room.discovery_hint)
 assert(not D.discover_secret(graph,"неверная подсказка"))
 assert(D.discover_secret(graph,room.discovery_hint) and S.is_discovered(room))
 local seen={}
 for seed=1,600 do
  local item=R.generate(seed,seed%20+1)
  assert(item.rarity=="legendary" and (item.slot=="weapon" or item.slot=="accessory"))
  assert(item.unique_effect and item.unique_effects[1] and item.relic_power>0)
  seen[item.unique_effect]=true
 end
 local kinds=0;for _ in pairs(seen) do kinds=kinds+1 end
 assert(kinds>=5,"каталог должен обеспечивать разнообразие реликвий")
 local reward=Rewards.relic(1234,9)
 assert(reward.item.rarity=="legendary" and reward.gold>0 and reward.essence>0)
 local claims={}
 local claimed=Session.claim(claims,1234,9,4,"relic",{},40)
 assert(claimed and claimed.item.rarity=="legendary")
 assert(Session.claim(claims,1234,9,4,"relic",{},40)==nil)
 assert(Session.claim({},1234,9,4,"relic",{{}},1)==nil)
 print("OK: обнаружение секретов, каталог реликвий и однократная выдача")
end


-- Интеграционные контракты новых систем: мутация и реликвии переживают сохранение v3.
do
 local Save=require("loot.save_data")
 local Relics=require("loot.legendary_relics")
 local Effects=require("loot.relic_effects")
 local Equipment=require("loot.equipment")
 local Familiar=require("progression.familiar")
 local relic=Relics.generate(99173,14)
 assert(Equipment.valid_slot(relic.slot) and relic.rarity=="legendary")
 local gear={}
 gear[relic.slot]=relic
 local packed=Save.pack({
  level=9,hp=100,familiar_type="guardian",familiar_mutation="glacial",familiar_mutation_rolled=true,
  inventory={relic},equipment=gear
 })
 local loaded=Save.unpack(packed)
 assert(loaded.familiar_mutation=="glacial" and loaded.familiar_mutation_rolled==true)
 assert(loaded.inventory[1].unique_effects[1].power>0)
 assert(math.abs(loaded.equipment[relic.slot].unique_effects[1].power-relic.unique_effects[1].power)<0.000001)
 local active=Effects.stats(loaded.equipment)
 if relic.unique_effect=="phoenix" then assert(Effects.phoenix(active)>0)
 elseif relic.unique_effect=="living_ward" then assert(Effects.shield(active,100)>0)
 elseif relic.unique_effect=="rift_sight" then assert(Effects.loot_multiplier(active)>1)
 elseif relic.unique_effect=="time_fracture" then assert(active.time_fracture>0)
 elseif relic.unique_effect=="devour" then assert(active.devour>0)
 elseif relic.unique_effect=="starfall" then assert(active.starfall>0) end
 local spec={summon_rank=3,summon_interval=3.2,summon_damage=0.25,familiar_mutation=loaded.familiar_mutation}
 local familiar=Familiar.stats(spec,1,"guardian")
 assert(familiar.mutation and familiar.mutation.id=="glacial" and familiar.damage_type=="ice" and familiar.mutation_slow>0)
 local ember=Familiar.stats({summon_rank=2,summon_interval=3,summon_damage=.2,familiar_mutation="ember"},1,"wisp")
 local void=Familiar.stats({summon_rank=2,summon_interval=3,summon_damage=.2,familiar_mutation="void"},1,"relic")
 local verdant=Familiar.stats({summon_rank=2,summon_interval=3,summon_damage=.2,familiar_mutation="verdant"},1,"guardian")
 assert(ember.damage_type=="fire" and ember.mutation.damage>0)
 assert(void.loot_multiplier>1)
 assert(verdant.defense_bonus==4)
 local seen={}
 for seed=1,200 do
  local item=Relics.generate(seed,1)
  if not seen[item.unique_effect] then
   local equipped={}; equipped[item.slot]=item
   local active_effects=Effects.stats(equipped)
   if item.unique_effect=="phoenix" then assert(Effects.phoenix(active_effects)>0)
   elseif item.unique_effect=="rift_sight" then assert(Effects.loot_multiplier(active_effects)>1 and Effects.incoming_multiplier(active_effects)>1)
   elseif item.unique_effect=="living_ward" then assert(Effects.shield(active_effects,100)>0)
   elseif item.unique_effect=="time_fracture" then assert(active_effects.time_fracture>0)
   elseif item.unique_effect=="devour" then assert(active_effects.devour>0)
   elseif item.unique_effect=="starfall" then assert(active_effects.starfall>0) end
   seen[item.unique_effect]=true
  end
 end
 local relic_count=0;for _ in pairs(seen) do relic_count=relic_count+1 end
 assert(relic_count==6,"все шесть эффектов должны быть доступны через генератор")
 print("OK: экипируемые реликвии, все шесть эффектов, сохранение и четыре мутации фамильяров")
end

-- Скрытая дверь физически блокирует проход до правильной подсказки.
do
 local D=require("world.dungeon")
 local L=require("world.dungeon_layout")
 local Iso=require("world.isometric")
 local graph=D.generate(778899,11)
 local layout=L.build(graph)
 local door=layout.doors[graph.secret]
 assert(door and door.hidden)
 local x,y=Iso.to_screen(door.x,door.y,64,32)
 assert(L.door_blocked(layout,x,y) and not L.walkable(layout,x,y))
 assert(D.discover_secret(graph,graph.rooms[graph.secret].discovery_hint))
 local reentered=L.build(graph)
 assert(not reentered.doors[graph.secret].hidden,"обнаруженная дверь должна сохранять открытое состояние при повторной сборке карты")
 assert(L.reveal_secret(layout,graph.secret))
 assert(not L.door_blocked(layout,x,y) and L.walkable(layout,x,y))
 assert(not L.reveal_secret(layout,graph.secret),"открытие одной двери не должно менять состояние повторно")
 print("OK: секретная дверь блокирует клетку до подсказки и открывается однократно")
end

-- Все типы стихийного урона, используемые игроком и фамильярами, распознаются адаптацией.
do
 local A=require("combat.boss_adaptation")
 for _,kind in ipairs({"arcane","fire","ice","physical"}) do
  local state=A.new()
  assert(A.observe(state,kind,160))
  local profile=A.profile(state)
  assert(profile and profile.resist==kind and profile.resistance>0 and profile.resistance<=0.30)
  assert(A.damage(state,kind,100)<100)
 end
 print("OK: адаптация босса к арканическому, огненному, ледяному и физическому урону")
end


-- Повторный вход и перезапуск восстанавливают seed, обнаруженные тайники и использованные алтари.
do
 local Save=require("loot.save_data")
 local Expedition=require("world.expedition")
 local Layout=require("world.dungeon_layout")
 local seed,depth,curse=145903,13,4
 local graph=Expedition.generate(seed,depth,curse)
 local secret_id,altar_id=graph.secret,graph.altar
 local packed=Save.pack({
  level=7,hp=85,expedition_seed=seed,expedition_depth=depth,expedition_curse_index=curse,
  secret_revealed={[secret_id]=true},altar_used={[altar_id]=true},
  dungeon_claims={["145903:13:5"]=true}
 })
 local loaded=Save.unpack(packed)
 assert(loaded.expedition_seed==seed and loaded.expedition_depth==depth and loaded.expedition_curse_index==curse)
 assert(loaded.secret_revealed[tostring(secret_id)]==true and loaded.altar_used[tostring(altar_id)]==true)
 local restored=Expedition.generate(loaded.expedition_seed,loaded.expedition_depth,loaded.expedition_curse_index)
 for id in pairs(loaded.secret_revealed) do
  local room_id=tonumber(id)
  if room_id and restored.rooms[room_id] and restored.rooms[room_id].kind=="secret" then
   restored.rooms[room_id].hidden=false
   restored.rooms[room_id].discovered=true
  end
 end
 local layout=Layout.build(restored)
 assert(layout.doors[secret_id] and not layout.doors[secret_id].hidden)
 assert(restored.curse.id=="doom")
 assert(loaded.dungeon_claims["145903:13:5"]==true)
 local legacy=Save.unpack({version=3,level=2,hp=70})
 assert(legacy.expedition_seed==73421 and legacy.expedition_depth==1 and legacy.expedition_curse_index==1)
 assert(next(legacy.secret_revealed)==nil and next(legacy.altar_used)==nil)
 print("OK: сохранение экспедиции, открытых секретов, использованных алтарей и миграция старых v3")
end

-- Регрессии баланса и длительная последовательность экспедиций.
do
 local A=require("combat.boss_adaptation")
 local F=require("progression.familiar")
 local E=require("world.expedition")
 local S=require("world.dungeon_session")
 local Save=require("loot.save_data")
 local R=require("loot.relic_effects")
 local a=A.new()
 A.observe(a,"fire",160)
 assert(A.profile(a) and A.damage(a,"fire",0)==0)
 A.observe(a,"ice",160)
 assert(A.profile(a)==nil and A.damage(a,"fire",100)==100)
 A.observe(a,"ice",200)
 assert(A.profile(a).resist=="ice")
 local claims={}
 for i=1,1000 do
  local depth=(i-1)%20+1
  local g=E.generate(i*7919,depth,(i-1)%4+1)
  local reward=S.claim(claims,g.seed,depth,g.secret,"relic",{},40)
  assert(reward and reward.item.rarity=="legendary")
  assert(not S.claim(claims,g.seed,depth,g.secret,"relic",{},40))
  local gear={[reward.item.slot]=reward.item}
  local effects=R.stats(gear)
  assert(R.loot_multiplier(effects)>=1 and R.incoming_multiplier(effects)<=1.2)
  for _,kind in ipairs(F.order) do
   local base={summon_rank=3,familiar_pack_rank=2,summon_interval=3,summon_damage=0.3}
   local normal=F.stats(base,1,kind)
   for _,mutation in ipairs({"ember","glacial","void","verdant"}) do
    base.familiar_mutation=mutation
    local mutated=F.stats(base,1,kind)
    assert(mutated.damage_multiplier>=normal.damage_multiplier and mutated.interval>=2.2)
    assert(mutated.damage_multiplier/normal.damage_multiplier<=1.13)
   end
  end
  if i%25==0 then
   local restored=Save.unpack(Save.pack({level=10,hp=100,dungeon_claims=claims,equipment=gear}))
   claims=restored.dungeon_claims
   assert(not S.claim(claims,g.seed,depth,g.secret,"relic",{},40))
   assert(restored.equipment[reward.item.slot].id==reward.item.id)
  end
 end
 local count=0
 for _ in pairs(claims) do count=count+1 end
 assert(count==1000)
 print("OK: 1000 экспедиций, 12000 сравнений мутаций, 40 циклов сохранения и адаптация")
end

-- Регрессии релизной совместимости и экономики.
do
 local R=require("loot.legendary_relics")
 local C=require("loot.crafting")
 local S=require("loot.save_data")
 for depth=1,20 do
  for i=1,50 do
   local seed=2147483646-i*7919
   local a,b=R.generate(seed,depth),R.generate(seed,depth)
   assert(a.id==b.id and a.relic_power==b.relic_power)
   assert(a.icon and a.base_id and type(a.affixes)=="table")
   local expected=((seed%10000)*5245+depth*2345)%10000
   local base=R.catalog[(seed*17+depth*31+math.floor(seed/7))%#R.catalog+1]
   assert(math.abs(a.relic_power-base.power*(0.9+(expected%201)/1000)*(1+depth*0.008))<0.000001)
   local preview=C.preview(a)
   local upgraded,gold,essence,ok=C.upgrade(a,preview.gold,preview.essence)
   assert(ok and gold==0 and essence==0 and upgraded.level==a.level+1)
   assert(upgraded.relic_power==a.relic_power)
   local _,_,_,failed=C.upgrade(a,preview.gold-1,preview.essence)
   assert(not failed)
   local restored=S.unpack(S.pack({inventory={upgraded}}))
   assert(restored.inventory[1].relic_power==a.relic_power and restored.inventory[1].icon==a.icon)
  end
 end
 local malformed=S.unpack({version=3,level="invalid",gold=-100,hp="invalid",essence="123"})
 assert(malformed and malformed.level==1 and malformed.gold==0 and malformed.essence==123)
 assert(S.unpack({version=999})==nil)
 print("OK: 1000 реликвий, экономика улучшений и восстановление сохранений")
end

-- Перезагрузка не должна обнулять перезарядку спасения от смерти.
do
 local S=require("loot.save_data")
 for _,seconds in ipairs({0,1,59,179,180,999}) do
  local loaded=S.unpack(S.pack({relic_phoenix_cooldown=seconds}))
  assert(loaded.relic_phoenix_cooldown==math.min(180,seconds))
 end
 assert(S.unpack({version=3}).relic_phoenix_cooldown==0)
 assert(S.unpack(S.pack({relic_phoenix_cooldown=0.1})).relic_phoenix_cooldown==1)
 print("OK: перезарядка феникса сохраняется и ограничена 180 секундами")
end

-- Визуальное предупреждение и опасная область используют одну форму.
do
 local B=require("combat.dungeon_boss")
 local kinds={"slam","spore_ring","void_burst","ember_wave","frost_nova","quake","arcane_pulse"}
 for _,kind in ipairs(kinds) do
  local visual=B.warning(kind)
  assert(visual)
  for x=-150,150,5 do
   for y=-150,150,5 do
    assert(B.hit(kind,x,y)==B.hit(visual,x,y),"несовпадение формы предупреждения")
   end
  end
 end
 assert(not B.hit("unknown",0,0) and B.warning("unknown")==nil)
 print("OK: 26047 проверок совпадения формы предупреждений")
end

-- Боевые комнаты выдают валюту и опыт независимо от сумки, строго один раз.
do
 local R=require("loot.room_rewards")
 local S=require("loot.save_data")
 local P=require("combat.progression")
 local claims={}
 local xp,level=0,1
 for depth=1,20 do
  local regular=R.reward(depth,"combat")
  local elite=R.reward(depth,"elite")
  assert(elite.xp>regular.xp and elite.gold>regular.gold and elite.essence>=regular.essence)
  for i=1,50 do
   local seed=depth*100000+i
   for room,kind in ipairs({"combat","elite","boss"}) do
    local reward=R.claim(claims,seed,depth,room,kind)
    assert(reward and reward.xp>0 and reward.gold>=0 and reward.essence>=0)
    xp,level=P.add_xp(xp,level,reward.xp)
    assert(not R.claim(claims,seed,depth,room,kind))
   end
  end
 end
 local restored=S.unpack(S.pack({dungeon_claims=claims,level=level,xp=xp}))
 assert(restored and restored.level==level)
 assert(not R.claim(restored.dungeon_claims,2000050,20,3,"boss"))
 assert(R.reward(1,"treasure")==nil)
 print("OK: 3000 боевых наград, повторная выдача и сохранение")
end

-- Предрелизная проверка некорректных полей сохранения.
do
 local S=require("loot.save_data")
 local state=assert(S.unpack({version=3,inventory=false,equipment=17,skills="bad",specializations=false,active_skill="unknown",gold=42}))
 assert(state.gold==42 and #state.inventory==0 and next(state.equipment)==nil)
 assert(next(state.skills)==nil and next(state.specializations)==nil and state.active_skill=="mana_surge")
 print("OK: восстановление повреждённых необязательных полей")
end
-- Длительная симуляция боёв: фиксированные параметры, не игровой баланс Android.
do
 local B=require("combat.dungeon_boss")
 local A=require("combat.boss_adaptation")
 local types={"arcane","fire","ice","physical"}
 local fights,attacks=0,0
 for depth=1,20 do
  for strategy=1,4 do
   for i=1,100 do
    local boss=B.new(depth,({"slam","spore_ring","void_burst"})[(i-1)%3+1])
    local tick=0
    repeat
     tick=tick+1
     local kind=types[strategy==4 and (tick-1)%4+1 or strategy]
     local damage=16+depth*2+(i%7)
     B.observe(boss,kind,damage)
     local profile=A.profile(boss.adaptation)
     assert(not profile or profile.resistance<=0.30)
     B.damage(boss,damage,kind)
     assert(boss.hp>=0 and boss.hp<=boss.max_hp)
     if boss.hp>0 and tick%4==0 then
      local attack=assert(B.attack(boss,depth))
      attacks=attacks+1
      assert(attack.damage>0 and attack.warning>0 and attack.cooldown>0 and B.warning(attack.kind))
     end
     assert(tick<=200)
    until boss.hp==0
    assert(boss.phase==3 and B.attack(boss,depth)==nil)
    fights=fights+1
   end
  end
 end
 assert(fights==8000 and attacks==36416)
 print("OK: 8000 симуляций боёв, 36416 атак хранителей")
end

-- HUD GUI integration: mocked Defold API, menu tabs and Android touch joystick.
dofile("tests/hud_gui_mock.lua")
-- Ограничение героя границами процедурной изометрической поляны.
for _, point in ipairs({{900,0},{-900,0},{0,900},{0,-900},{900,900},{-900,-900}}) do
    local bx,by=Movement.clamp_isometric(point[1],point[2],-7,7,64,32)
    local gx,gy=Isometric.to_world(bx,by,64,32)
    assert(gx>=-7 and gx<=7 and gy>=-7 and gy<=7,
        "персонаж не должен выходить за пределы карты в чёрную область")
    local cx,cy=Movement.clamp_isometric(bx,by,-7,7,64,32)
    assert(near(bx,cx) and near(by,cy),"ограничение координат должно быть устойчивым")
end
local portal_x,portal_y=Movement.clamp_isometric(224,0,-7,7,64,32)
assert(near(portal_x,224) and near(portal_y,0),"вход в руины должен оставаться доступным")

-- Крайние клетки сетки 15x15 должны быть доступны, а экранный ввод не должен обрезать восточный портал.
for gx=-7,7 do for gy=-7,7 do
 local sx,sy=Isometric.to_screen(gx,gy,64,32)
 local cx,cy=Movement.clamp_isometric(sx,sy,-7,7,64,32)
 assert(near(sx,cx) and near(sy,cy),"валидная клетка карты не должна обрезаться")
end end
print("OK: все 225 клеток леса доступны в пределах изометрической сетки")

-- Проверка стыков и воспроизводимости потокового мира.
local Chunks=require("world.chunks")
local IsoChunk=require("world.isometric")
local seen={}
for cy=-2,2 do for cx=-2,2 do
    local a,b=Chunks.generate(73421,cx,cy),Chunks.generate(73421,cx,cy)
    assert(#a.tiles==144 and #a.props==#b.props)
    for i,t in ipairs(a.tiles) do
        local key=t.gx..":"..t.gy
        assert(not seen[key],"duplicate world tile")
        seen[key]=true
        local x,y=Chunks.locate(t.x,t.y)
        assert(x==cx and y==cy)
        assert(t.animation==b.tiles[i].animation)
    end
end end
local n=0
for _ in pairs(seen) do n=n+1 end
assert(n==3600)
for gy=-24,35 do for gx=-24,35 do assert(seen[gx..":"..gy]) end end
local old,new=Chunks.visible(0,0,2),Chunks.visible(1,0,2)
local added,removed=0,0
for k in pairs(new) do if not old[k] then added=added+1 end end
for k in pairs(old) do if not new[k] then removed=removed+1 end end
assert(added==5 and removed==5)
print("OK: 3600 chunk cells, no gaps/duplicates, deterministic reload, 5 incoming/outgoing chunks")

-- Нагрузочная проверка генерации, перемещения и интересных мест.
do
 local C=require("world.chunks")
 local I=require("world.isometric")
 local seed=73421
 local blocked,free,pois=0,0,0
 for cy=-20,20 do for cx=-20,20 do
  local m=C.generate(seed,cx,cy)
  assert(#m.tiles==144)
  if m.landmark then
   pois=pois+1
   assert(C.walkable(seed,m.landmark.x,m.landmark.y))
  end
  for _,t in ipairs(m.tiles) do
   if C.walkable(seed,t.x,t.y) then free=free+1 else blocked=blocked+1 end
  end
  for _,e in ipairs(C.encounters(seed,cx,cy)) do assert(C.walkable(seed,e.x,e.y)) end
 end end
 assert(blocked>0 and free>0 and pois>0)
 local x,y=0,0
 for i=1,108000 do
  local dx,dy=math.cos(i*.017)*2,math.sin(i*.023)*2
  x,y=C.move(seed,x,y,dx,dy)
  assert(C.walkable(seed,x,y))
 end
 local nx,ny=C.move(seed,x,y,0,0)
 assert(nx==x and ny==y)
 print(string.format("OK: 1681 chunks, %d cells, %d landmarks, 108000 movement steps",free+blocked,pois))
end

do
 local R=require("world.respawn")
 local cache={}
 for i=1,10000 do
  local key="chunk:"..i
  local now=i*30
  local ready=R.dead(now)
  R.store(cache,key,ready,now+2)
  assert(R.restore(cache,key,now+10)==ready)
  assert(R.restore(cache,key,now+24)==ready)
  assert(R.restore(cache,key,now+25)==0)
  assert(cache[key]==nil)
 end
 R.store(cache,"a",25,0); R.prune(cache,24); assert(cache.a==25)
 R.prune(cache,25); assert(next(cache)==nil)
 print("OK: 10000 respawn unload/reload cycles")
end

do
 local N=require("world.navigation")
 local points=N.points(73421,0,0)
 assert(#points>0)
 local v={}
 local p={id="test",kind="ruin",x=100,y=100}
 assert(not N.claim(v,p,0,0))
 assert(N.claim(v,p,100,100).gold==25)
 assert(not N.claim(v,p,100,100))
 print("OK: navigation and one-time landmark rewards")
end

-- Детерминированный выбор точки и защита от совпадения координат.
do
 local C=require("world.chunks")
 local P=require("world.spawn_policy")
 for seed=1,20 do
  for cy=-5,5 do for cx=-5,5 do
   local occupied={}
   for _,e in ipairs(C.encounters(seed,cx,cy)) do
    local k=e.x..":"..e.y
    assert(not occupied[k],"duplicate encounter")
    occupied[k]=true
    assert(C.walkable(seed,e.x,e.y),"blocked encounter")
   end
  end end
 end
 local function slot(x,y,ready,id) return {data={x=x,y=y},ready=ready or 0,id=id} end
 local a,b,c,d=slot(250,0),slot(-250,0),slot(240,0,10),slot(230,0,0,"alive")
 local groups={["b"]={b},["a"]={a,c,d}}
 assert(P.choose(groups,0,0,0,0)==a)
 assert(P.choose({a=groups.a,b=groups.b},0,0,0,0)==a)
 assert(P.choose(groups,0,0,10,0)==c)
 assert(P.choose(groups,0,0,10,6)==nil)
 assert(P.choose({a={slot(220,0),slot(480,0),slot(0,0)}},0,0,0,0)==nil)
 local far=slot(600,0)
 local selected,delay=P.choose({a={far}},400,0,0,17)
 assert(selected==far and delay==.7)
 assert(P.choose({a={far}},400,0,0,18)==nil)
 print("OK: 2420 chunks, unique walkable encounters, deterministic spawn selection and limits")
end

do
 local B=require("world.biomes")
 local C=require("world.chunks")
 local N=require("world.navigation")
 local R=require("combat.rewards")
 local S=require("loot.save_data")
 local seen,biomes={},{}
 local events={cache=true,ancient_tree=true,spring=true,lost_relic=true}
 for cy=-25,25 do for cx=-25,25 do
  local p=C.landmark(73421,cx,cy)
  if p and events[p.kind] then
   seen[p.kind]=true
   p.id=C.key(cx,cy)
   assert(C.walkable(73421,p.x,p.y))
   local visited={}
   assert(N.claim(visited,p,p.x,p.y))
   assert(not N.claim(visited,p,p.x,p.y))
   local a=C.landmark(73421,cx,cy)
   assert(a.kind==p.kind and a.x==p.x and a.y==p.y)
  end
  for _,e in ipairs(C.encounters(73421,cx,cy)) do
   biomes[e.biome]=true
   assert(e.kind== "forest_slime" or e.kind=="thorn_wolf" or e.kind=="spore_shaman")
  end
 end end
 for id in pairs(events) do assert(seen[id],"missing event "..id) end
 for _,id in ipairs({"forest","grove","moor"}) do assert(biomes[id]) end
 local found={}
 for _,id in ipairs({"grove","moor"}) do
  local allowed={}
  for _,v in ipairs(B.get(id).pool) do allowed[v]=true end
  local drops=0
  for seed=1,5000 do
   -- Разнесённые seed, чтобы не зависеть от соседних состояний PRNG.
   local a=R.roll("forest_slime",seed*7919,1,id)
   local b=R.roll("forest_slime",seed*7919,1,id)
   assert(a.xp==b.xp and a.gold==b.gold and a.essence==b.essence)
   assert((a.item==nil)==(b.item==nil))
   if a.item then
    drops=drops+1; found[a.item.base_id]=true
    assert(allowed[a.item.base_id] and a.item.id==b.item.id)
    if drops<=3 then
     local restored=S.unpack(S.pack({inventory={a.item}}))
     assert(restored.inventory[1].base_id==a.item.base_id)
    end
   end
  end
  assert(drops>1500 and drops<3000)
 end
 for _,id in ipairs({"grove_barkcoat","grove_fang","moor_scepter","moor_charm"}) do assert(found[id],"regional base missing: "..id) end
 local old=R.roll("forest_slime",12345)
 local forest=R.roll("forest_slime",12345,1,"forest")
 assert(old.xp==forest.xp and old.gold==forest.gold and old.essence==forest.essence)
 assert((old.item and old.item.id)==(forest.item and forest.item.id))
 local a={id="old",kind="ruin",x=0,y=0}
 local b={id="new",kind="cache",x=20,y=0}
 assert(N.target({a,b},{old=true},0,0)==b)
 print("OK: 2601 regional chunks, four repeat-safe events, 10000 regional loot rolls and save compatibility")
end

do
 local C=require("world.chunks")
 local Camps=require("world.camps")
 local S=require("loot.save_data")
 local N=require("world.navigation")
 local counts={camp=0,lair=0}
 for cy=-30,30 do for cx=-30,30 do
  local p=C.landmark(73421,cx,cy)
  if Camps.is_site(p) and p.kind~="world_boss" then
   counts[p.kind]=counts[p.kind]+1
   local e=Camps.encounters(p)
   assert(#e==3 and e[3].elite and not e[1].elite)
   local unique={}
   for _,v in ipairs(C.encounters(73421,cx,cy)) do
    local key=v.x..":"..v.y
    assert(not unique[key] and C.walkable(73421,v.x,v.y))
    unique[key]=true
   end
   local claims={}
   assert(not Camps.claim(claims,p,p.x,p.y,0,40))
   assert(Camps.defeat(claims,p,1) and not Camps.defeat(claims,p,1))
   claims=S.unpack(S.pack({dungeon_claims=claims})).dungeon_claims
   assert(Camps.count(claims,p)==1)
   assert(Camps.defeat(claims,p,2) and Camps.defeat(claims,p,3))
   assert(not Camps.claim(claims,p,p.x+60,p.y,0,40))
   assert(not Camps.claim(claims,p,p.x,p.y,40,40))
   local reward=Camps.claim(claims,p,p.x,p.y,0,40)
   assert(reward and reward.item.rarity==(p.kind=="lair" and "epic" or "rare"))
   local restored=S.unpack(S.pack({dungeon_claims=claims,inventory={reward.item}}))
   assert(not Camps.claim(restored.dungeon_claims,p,p.x,p.y,0,40))
   assert(not N.available(p,{},restored.dungeon_claims))
   assert(restored.inventory[1].id==reward.item.id)
   local same=C.landmark(73421,cx,cy)
   assert(same.site_id==p.site_id and same.site_seed==p.site_seed)
  end
 end end
 assert(counts.camp>0 and counts.lair>0)
 print(string.format("OK: 3721 chunks, %d camps / %d lairs, elite encounters and v3 one-time rewards",counts.camp,counts.lair))
end

-- Массовая модель открытого мира и регрессии региональных боссов.
do
 local C=require("world.chunks")
 local E=require("combat.world_elite")
 local B=require("combat.world_boss")
 local Boss=require("combat.dungeon_boss")
 local Camps=require("world.camps")
 local Save=require("loot.save_data")
 local Relic=require("loot.relic_effects")
 local R=require("combat.rewards")
 local Data=require("combat.enemy_data")
 local seen,roaming,sites={},{},{}
 local elite_n,total_n=0,0
 for cy=-25,25 do for cx=-25,25 do
  local p=C.landmark(73421,cx,cy)
  if p and p.kind=="world_boss" then
   sites[p.biome]=(sites[p.biome] or 0)+1
   local e=Camps.encounters(p)[1]
   assert(e.world_boss and e.boss and e.site_id==p.site_id and C.walkable(73421,e.x,e.y))
   assert(Camps.total(p)==1 and p.site_id:match("^world%-boss:"))
   local same=C.landmark(73421,cx,cy)
   assert(same.site_id==p.site_id and same.site_seed==p.site_seed)
   local claims={}
   assert(not Camps.claim(claims,p,p.x,p.y,0,40))
   assert(Camps.defeat(claims,p,1) and not Camps.defeat(claims,p,1) and not Camps.defeat(claims,p,2))
   claims=Save.unpack(Save.pack({dungeon_claims=claims})).dungeon_claims
   assert(not Camps.claim(claims,p,p.x,p.y,40,40))
   local reward=Camps.claim(claims,p,p.x,p.y,0,40)
   assert(reward and reward.item.rarity=="legendary" and #reward.item.unique_effects==2)
   local saved=Save.unpack(Save.pack({dungeon_claims=claims,equipment={[reward.item.slot]=reward.item}}))
   assert(not Camps.claim(saved.dungeon_claims,p,p.x,p.y,0,40))
   local stats=Relic.stats(saved.equipment)
   for _,effect in ipairs(reward.item.unique_effects) do assert(stats[effect.id]==effect.power) end
  end
  for _,e in ipairs(C.encounters(73421,cx,cy)) do
   if not e.site_id then
    total_n=total_n+1
    if e.elite then
     elite_n=elite_n+1;assert(e.x^2+e.y^2>=520^2)
     roaming[E.roll(e.seed).id]=true
    end
   end
  end
 end end
 for _,id in ipairs({"forest","grove","moor"}) do assert((sites[id] or 0)>0,"missing world boss "..id) end
 assert(elite_n/total_n>.025 and elite_n/total_n<.07)
 for i=1,10000 do
  local seed=i*7919
  local p=E.roll(seed);seen[p.id]=true
  assert(E.roll(seed).id==p.id and E.incoming(p,0)==0 and E.incoming(p,1)==1)
  local d={};for k,v in pairs(Data.get("thorn_wolf")) do d[k]=v end
  E.apply(d,p);assert(d.hp>=60 and d.hp<=90 and d.damage>=8 and d.damage<=12 and d.speed>0)
  local r=R.roll("thorn_wolf",seed,1,"grove",p)
  assert(r.item and r.item.rarity~="common" and r.item.rarity~="uncommon" and r.xp>=20 and r.essence>=2)
 end
 for _,id in ipairs({"armored","swift","furious","ancient"}) do assert(seen[id] and roaming[id]) end
 local heroes={{hp=90,dps=5,defense=0,dodge=.12},{hp=150,dps=15,defense=5,dodge=.55}}
 for _,id in ipairs({"forest","grove","moor"}) do
  local b=B.new(id)
  local a=B.attack(b,B.get(id).depth,240,0)
  assert(a.kind=="void_burst" or a.kind=="arcane_pulse")
  b=B.new(id)
  local max=b.hp
  Boss.damage(b,max*.36);assert(b.phase==2)
  Boss.damage(b,max*.34);assert(b.phase==3)
  local wins={0,0};local seconds={0,0}
  for h,hero in ipairs(heroes) do
   for seed=1,1000 do
    local result=B.simulate(id,seed*7919,hero)
    assert(result.attacks<=100 and result.seconds>0)
    if result.won then wins[h]=wins[h]+1 end
    seconds[h]=seconds[h]+result.seconds
    if seed<=10 then local same=B.simulate(id,seed*7919,hero);assert(same.won==result.won and same.seconds==result.seconds) end
   end
  end
  assert(wins[2]>wins[1] and wins[2]>=800)
  print(string.format("WORLD BOSS %s: novice %d/1000, equipped %d/1000; average %.1fs / %.1fs; sites %d",id,wins[1],wins[2],seconds[1]/1000,seconds[2]/1000,sites[id]))
 end
 print(string.format("OK: 2601 world chunks, %d/%d roaming elites, 10000 elite rewards, 6000 model boss fights and v3",elite_n,total_n))
end
