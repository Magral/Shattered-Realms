-- База предметов: типы экипировки и диапазоны базовых характеристик.
local Data = {
    bases = {
        ember_rod = { name = "Жезл угольного пламени", slot = "weapon", icon = "item_wand", set_id = "emberforged", attack = {4, 6}, defense = {0, 0}, max_hp = {0, 2}, haste = {0, 1} },
        ember_mail = { name = "Кольчуга угольного пламени", slot = "armor", icon = "item_armor", set_id = "emberforged", attack = {1, 2}, defense = {2, 4}, max_hp = {3, 6}, haste = {0, 0} },
        ember_seal = { name = "Печать угольного пламени", slot = "accessory", icon = "item_ring", set_id = "emberforged", attack = {2, 3}, defense = {0, 1}, max_hp = {1, 4}, haste = {0, 1} },
        mist_staff = { name = "Посох туманной стражи", slot = "weapon", icon = "item_wand", set_id = "mistguard", attack = {3, 4}, defense = {1, 2}, max_hp = {2, 4}, haste = {0, 1} },
        mist_veil = { name = "Мантия туманной стражи", slot = "armor", icon = "item_armor", set_id = "mistguard", attack = {0, 1}, defense = {3, 5}, max_hp = {5, 8}, haste = {0, 0} },
        mist_locket = { name = "Медальон туманной стражи", slot = "accessory", icon = "item_ring", set_id = "mistguard", attack = {0, 1}, defense = {2, 3}, max_hp = {4, 7}, haste = {1, 2} },
        grove_barkcoat = { name = "Панцирь древней коры", slot = "armor", icon = "item_armor", set_id = "forest_warden", attack = {0, 0}, defense = {3, 5}, max_hp = {3, 6}, haste = {0, 0} },
        grove_fang = { name = "Клык древней рощи", slot = "accessory", icon = "item_ring", set_id = "forest_warden", attack = {2, 3}, defense = {0, 0}, max_hp = {1, 3}, haste = {1, 2} },
        moor_scepter = { name = "Скипетр туманных топей", slot = "weapon", icon = "item_wand", set_id = "spore_coven", attack = {3, 5}, defense = {0, 1}, max_hp = {1, 3}, haste = {0, 1} },
        moor_charm = { name = "Талисман болотных огней", slot = "accessory", icon = "item_ring", set_id = "spore_coven", attack = {0, 1}, defense = {1, 2}, max_hp = {5, 9}, haste = {0, 1} },
        apprentice_wand = { name = "Ученический жезл", slot = "weapon", icon = "item_wand", set_id = "forest_warden", attack = {2, 4}, defense = {0, 0}, max_hp = {0, 2}, haste = {0, 1} },
        thornwood_staff = { name = "Посох терновника", slot = "weapon", icon = "item_wand", set_id = "spore_coven", attack = {3, 5}, defense = {0, 0}, max_hp = {0, 0}, haste = {0, 0} },
        forest_leather = { name = "Лесной кожаный доспех", slot = "armor", icon = "item_armor", set_id = "forest_warden", attack = {0, 1}, defense = {1, 3}, max_hp = {2, 5}, haste = {0, 0} },
        mossweave_robe = { name = "Мантия мшистой пряжи", slot = "armor", icon = "item_armor", set_id = "spore_coven", attack = {0, 0}, defense = {2, 4}, max_hp = {4, 7}, haste = {0, 1} },
        emerald_ring = { name = "Кольцо изумрудной чащи", slot = "accessory", icon = "item_ring", set_id = "starweave", attack = {1, 2}, defense = {0, 1}, max_hp = {2, 4}, haste = {0, 1} },
        spore_amulet = { name = "Амулет спорового света", slot = "accessory", icon = "item_ring", set_id = "starweave", attack = {0, 1}, defense = {1, 2}, max_hp = {4, 8}, haste = {0, 0} }
    },
    rarities = {
        { id = "common", name = "Обычный", weight = 55, multiplier = 1.00, affixes = 0 },
        { id = "uncommon", name = "Необычный", weight = 25, multiplier = 1.18, affixes = 1 },
        { id = "rare", name = "Редкий", weight = 12, multiplier = 1.42, affixes = 1 },
        { id = "epic", name = "Эпический", weight = 5, multiplier = 1.78, affixes = 2 },
        { id = "legendary", name = "Легендарный", weight = 2, multiplier = 2.25, affixes = 2 },
        { id = "mythic", name = "Мифический", weight = 1, multiplier = 2.90, affixes = 3 }
    },
    unique_effects = {
        { id = "forest_echo", name = "Эхо чащи", min_rarity = "epic", weight = 45 },
        { id = "spore_heart", name = "Сердце спор", min_rarity = "legendary", weight = 35 },
        { id = "starfall", name = "Звездопад", min_rarity = "mythic", weight = 20, power = .16 },
        { id = "ember_soul", name = "Пылающая душа", min_rarity = "legendary", weight = 25 },
        { id = "void_tether", name = "Узы пустоты", min_rarity = "legendary", weight = 20 },
        { id = "ancient_bark", name = "Древняя кора", min_rarity = "legendary", weight = 20 },
        { id = "phoenix", name = "Возрождение феникса", min_rarity = "mythic", weight = 10, power = .10 },
        { id = "living_ward", name = "Живой барьер", min_rarity = "legendary", weight = 18, power = .14 },
        { id = "time_fracture", name = "Разлом времени", min_rarity = "legendary", weight = 18, power = .10 },
        { id = "devour", name = "Пожиратель", min_rarity = "legendary", weight = 16, power = .08 },
        { id = "rift_sight", name = "Взор разлома", min_rarity = "legendary", weight = 16, power = .10 },
        { id = "blood_oath", name = "Клятва крови", min_rarity = "mythic", weight = 14 },
        { id = "aegis_memory", name = "Память эгиды", min_rarity = "legendary", weight = 18 },
        { id = "tempest", name = "Сердце бури", min_rarity = "mythic", weight = 14 }
    },
    affixes = {
        { id = "focus", name = "Сосредоточения", stat = "attack", min = 1, max = 3 },
        { id = "vitality", name = "Живучести", stat = "max_hp", min = 4, max = 10 },
        { id = "guard", name = "Защиты", stat = "defense", min = 1, max = 3 },
        { id = "haste", name = "Стремительности", stat = "haste", min = 1, max = 4 },
        { id = "fury", name = "Ярости", stat = "attack", min = 2, max = 4 },
        { id = "bulwark", name = "Бастиона", stat = "defense", min = 2, max = 4 },
        { id = "renewal", name = "Возрождения", stat = "max_hp", min = 5, max = 10 },
        { id = "wind", name = "Ветра", stat = "haste", min = 2, max = 4 }
    }
}
return Data
