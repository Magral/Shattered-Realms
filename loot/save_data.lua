-- Версионированное сохранение экипировки и развития персонажа.
local Inventory = require("loot.inventory")
local Equipment = require("loot.equipment")
local SkillTree = require("progression.skill_tree")
local Specializations = require("progression.specializations")
local Synergy = require("loot.synergy")
local Save = {}
Save.VERSION = 3
local function copy_item(item)
    if type(item) ~= "table" or type(item.id) ~= "string" or not Equipment.valid_slot(item.slot) then return nil end
    local affixes = {}
    if type(item.affixes) == "table" then
        for i, affix in ipairs(item.affixes) do
            if type(affix) == "table" then
                affixes[i] = { id = affix.id, name = affix.name, stat = affix.stat, value = math.max(0, math.floor(tonumber(affix.value) or 0)) }
            end
        end
    end
    return {
        id = item.id, base_id = item.base_id, name = item.name, slot = item.slot,
        icon = item.icon, rarity = item.rarity, rarity_name = item.rarity_name,
        level = math.max(1, math.floor(tonumber(item.level) or 1)),
        attack = math.max(0, math.floor(tonumber(item.attack) or 0)),
        defense = math.max(0, math.floor(tonumber(item.defense) or 0)),
        max_hp = math.max(0, math.floor(tonumber(item.max_hp) or 0)),
        haste = math.max(0, math.floor(tonumber(item.haste) or 0)),
        affixes = affixes, set_id = item.set_id, unique_effect = item.unique_effect, unique_name = item.unique_name,
        unique_effects = (function()
            local effects = {}
            for i, effect in ipairs(item.unique_effects or {}) do
                if type(effect) == "table" and type(effect.id) == "string" then
                    effects[#effects + 1] = { id = effect.id, name = effect.name or effect.id }
                end
            end
            if #effects == 0 and item.unique_effect then effects[1] = { id = item.unique_effect, name = item.unique_name or item.unique_effect } end
            return effects
        end)()
    }
end
function Save.pack(state)
    local data = {
        version = Save.VERSION, level = math.max(1, math.floor(state.level or 1)),
        xp = math.max(0, math.floor(state.xp or 0)), gold = math.max(0, math.floor(state.gold or 0)),
        essence = math.max(0, math.floor(state.essence or 0)), hp = math.max(1, math.floor(state.hp or 100)),
        skill_points = math.max(0, math.floor(state.skill_points or 0)),
        skills = SkillTree.validate(state.skills or {}) and (state.skills or {}) or {},
        specializations = Specializations.validate(state.specializations or {}) and (state.specializations or {}) or {},
        active_skill = state.active_skill or "mana_surge",
        inventory = {}, equipment = {}, dungeon_claims = {}
    }
    if type(state.dungeon_claims)=="table" then
        for k,v in pairs(state.dungeon_claims) do
            if type(k)=="string" and v==true then data.dungeon_claims[k]=true end
        end
    end
    for i = 1, math.min(#(state.inventory or {}), Inventory.CAPACITY) do
        local item = copy_item(state.inventory[i])
        if item then data.inventory[#data.inventory + 1] = item end
    end
    for slot in pairs({ weapon = true, armor = true, accessory = true }) do
        local item = copy_item((state.equipment or {})[slot])
        if item and item.slot == slot then data.equipment[slot] = item end
    end
    return data
end
function Save.unpack(data)
    if type(data) ~= "table" or (data.version ~= 1 and data.version ~= 2 and data.version ~= Save.VERSION) then return nil end
    local state = Save.pack(data)
    local active = data.active_skill
    if active and SkillTree.nodes[active] and SkillTree.nodes[active].kind == "active" and (state.skills[active] or 0) > 0 then state.active_skill = active end
    local skill_stats = SkillTree.stats(state.skills)
    local spec_stats = Specializations.stats(state.specializations)
    local synergy = Synergy.stats(state.equipment, state.skills)
    state.hp = math.min(state.hp, 100 + Equipment.stats(state.equipment,
        skill_stats.gear_multiplier * spec_stats.gear_multiplier).max_hp + spec_stats.max_hp + synergy.max_hp)
    return state
end
return Save
