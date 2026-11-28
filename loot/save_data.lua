-- Версионированное сохранение экипировки и развития персонажа.
local Inventory = require("loot.inventory")
local Equipment = require("loot.equipment")
local SkillTree = require("progression.skill_tree")
local Specializations = require("progression.specializations")
local Synergy = require("loot.synergy")
local Enchant=require("loot.enchanting")
local Filter=require("loot.filter")
local Materials=require("loot.materials")
local Rift=require("world.rift")
local Save = {}
Save.VERSION = 3
local function integer(value,default,minimum,maximum)
    local n=tonumber(value)
    if not n or n~=n or n==math.huge or n==-math.huge then n=default end
    return math.max(minimum,math.min(maximum,math.floor(n)))
end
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
        sockets=Enchant.sockets(item), awakened=Enchant.awakened(item), evolution=Enchant.stage(item),
        affixes = affixes, set_id = item.set_id, unique_effect = item.unique_effect, unique_name = item.unique_name,
        relic_power = math.max(0, math.min(1, tonumber(item.relic_power) or 0)), relic_description = type(item.relic_description)=="string" and item.relic_description or nil,
        unique_effects = (function()
            local effects = {}
            for i, effect in ipairs(type(item.unique_effects)=="table" and item.unique_effects or {}) do
                if type(effect) == "table" and type(effect.id) == "string" then
                    effects[#effects + 1] = { id = effect.id, name = effect.name or effect.id, power = math.max(0, math.min(1, tonumber(effect.power) or 0)) }
                end
            end
            if #effects == 0 and item.unique_effect then effects[1] = { id = item.unique_effect, name = item.unique_name or item.unique_effect } end
            return effects
        end)()
    }
end
local function copy_ritual(effect)
    if type(effect)~="table" then return nil end
    local id=effect.id
    if id~="blessing_arcane" and id~="blessing_survival" and id~="blessing_relic" and id~="blessing_summoner" and id~="cursed_pact" then return nil end
    local out={id=id,label=type(effect.label)=="string" and effect.label or "Ритуал",
        affinity=effect.affinity,rooms_left=math.max(0,math.min(3,math.floor(tonumber(effect.rooms_left) or 0))),
        damage_multiplier=math.max(1,math.min(1.2,tonumber(effect.damage_multiplier) or 1)),
        defense_bonus=math.max(0,math.min(8,math.floor(tonumber(effect.defense_bonus) or 0))),
        loot_multiplier=math.max(1,math.min(1.3,tonumber(effect.loot_multiplier) or 1)),
        summon_multiplier=math.max(1,math.min(1.4,tonumber(effect.summon_multiplier) or 1))}
    if type(effect.boss_curse)=="table" and effect.boss_curse.id=="blood_oath" then
        out.boss_curse={id="blood_oath",hp_multiplier=1.12,damage_multiplier=1.18,reward_multiplier=1.35}
    end
    return out
end
local function copy_ritual_chain(chain)
    local out={}
    for _,effect in ipairs(type(chain)=="table" and chain or {}) do
        local copy=copy_ritual(effect)
        if copy and #out<2 then out[#out+1]=copy end
    end
    return out
end
local function copy_boss_curse(curse)
    if type(curse)~="table" or curse.id~="blood_oath" then return nil end
    return {id="blood_oath",hp_multiplier=1.12,damage_multiplier=1.18,reward_multiplier=1.35}
end
local function copy_room_flags(flags)
    local out={}
    for key,value in pairs(type(flags)=="table" and flags or {}) do
        local id=tonumber(key)
        if value==true and id and id>=1 and id<=10000 and id==math.floor(id) then out[tostring(id)]=true end
    end
    return out
end
function Save.pack(state)
    local data = {
        version = Save.VERSION, level = integer(state.level,1,1,1000000),
        xp = integer(state.xp,0,0,2147483646), gold = integer(state.gold,0,0,2147483646),
        essence = integer(state.essence,0,0,2147483646), hp = integer(state.hp,100,1,2147483646),
        skill_points = integer(state.skill_points,0,0,2147483646),
        relic_phoenix_cooldown = integer(math.ceil(tonumber(state.relic_phoenix_cooldown) or 0),0,0,180),
        skills = type(state.skills)=="table" and SkillTree.validate(state.skills) and (state.skills or {}) or {},
        specializations = type(state.specializations)=="table" and Specializations.validate(state.specializations) and (state.specializations or {}) or {},
        active_skill = type(state.active_skill)=="string" and SkillTree.nodes[state.active_skill] and SkillTree.nodes[state.active_skill].kind=="active" and type(state.skills)=="table" and (tonumber(state.skills[state.active_skill]) or 0)>0 and state.active_skill or "mana_surge",
        ritual_effect = copy_ritual(state.ritual_effect), ritual_effects = copy_ritual_chain(state.ritual_effects),
        familiar_type = (state.familiar_type=="guardian" or state.familiar_type=="relic") and state.familiar_type or "wisp",
        familiar_mutation = ({ember=true,glacial=true,void=true,verdant=true})[state.familiar_mutation] and state.familiar_mutation or nil,
        familiar_mutation_rolled = state.familiar_mutation_rolled == true,
        boss_ritual_curse = copy_boss_curse(state.boss_ritual_curse),
        expedition_seed = math.max(1, math.min(2147483646, math.floor(tonumber(state.expedition_seed) or 73421))),
        expedition_depth = math.max(1, math.min(20, math.floor(tonumber(state.expedition_depth) or 1))),
        expedition_curse_index = math.max(1, math.min(4, math.floor(tonumber(state.expedition_curse_index) or 1))),
        secret_revealed = copy_room_flags(state.secret_revealed), altar_used = copy_room_flags(state.altar_used),
        loot_filter=Filter.normalize(state.loot_filter),
        rift=Rift.normalize(state.rift), materials=Materials.normalize(state.materials), material_serial=integer(state.material_serial,0,0,2147483646),
        inventory = {}, equipment = {}, dungeon_claims = {}
    }
    if type(state.dungeon_claims)=="table" then
        for k,v in pairs(state.dungeon_claims) do
            if type(k)=="string" and v==true then data.dungeon_claims[k]=true end
        end
    end
    local inventory=type(state.inventory)=="table" and state.inventory or {}
    for i = 1, math.min(#inventory, Inventory.CAPACITY) do
        local item = copy_item(inventory[i])
        if item then data.inventory[#data.inventory + 1] = item end
    end
    for slot in pairs({ weapon = true, armor = true, accessory = true }) do
        local item = copy_item((type(state.equipment)=="table" and state.equipment or {})[slot])
        if item and item.slot == slot then data.equipment[slot] = item end
    end
    return data
end
function Save.unpack(data)
    if type(data) ~= "table" or (data.version ~= 1 and data.version ~= 2 and data.version ~= Save.VERSION) then return nil end
    local ok,state = pcall(Save.pack,data)
    if not ok then return nil end
    if #state.ritual_effects==0 and state.ritual_effect then state.ritual_effects={state.ritual_effect} end
    local active = data.active_skill
    if type(active)=="string" and SkillTree.nodes[active] and SkillTree.nodes[active].kind == "active" and (state.skills[active] or 0) > 0 then state.active_skill = active end
    local skill_stats = SkillTree.stats(state.skills)
    local spec_stats = Specializations.stats(state.specializations)
    local synergy = Synergy.stats(state.equipment, state.skills)
    state.hp = math.min(state.hp, 100 + Equipment.stats(state.equipment,
        skill_stats.gear_multiplier * spec_stats.gear_multiplier).max_hp + spec_stats.max_hp + synergy.max_hp + Rift.mastery(state.rift).max_hp)
    return state
end
return Save
