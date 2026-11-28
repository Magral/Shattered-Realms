-- Чистая модель элитных мутаций, фаз босса и адаптации к стилю игрока.
local Adaptation=require("combat.boss_adaptation")
local B = {}
local mutations = {"armored","swift","volatile"}
function B.elite(seed, depth)
    local kind = mutations[seed%#mutations+1]
    return {kind=kind,hp_multiplier=kind=="armored" and 2.1 or 1.6,
        damage_multiplier=kind=="volatile" and 1.45 or 1.2,
        speed_multiplier=kind=="swift" and 1.35 or 1,
        reward=20+5*depth}
end
function B.new(depth,preferred)
    local hp=180+45*depth
    return {hp=hp,max_hp=hp,phase=1,clock=0,attack_index=0,preferred=preferred,
        adaptation=Adaptation.new()}
end
function B.observe(state,damage_type,amount)
    state.adaptation=state.adaptation or Adaptation.new()
    return Adaptation.observe(state.adaptation,damage_type,amount)
end
function B.damage(state, amount, damage_type)
    if damage_type then amount=Adaptation.damage(state.adaptation,damage_type,amount) end
    state.hp=math.max(0,state.hp-math.max(0,amount))
    state.phase=state.hp<=state.max_hp/3 and 3 or (state.hp<=state.max_hp*2/3 and 2 or 1)
    return state.hp==0
end
local attacks={
    {kind="slam",warning=1.2,damage=14},
    {kind="spore_ring",warning=1.0,damage=18},
    {kind="void_burst",warning=0.85,damage=24}
}
function B.attack(state,depth)
    if state.hp<=0 then return nil end
    state.attack_index=state.attack_index+1
    local a=attacks[(state.attack_index-1)%state.phase+1]
    if state.preferred and state.attack_index%2==1 then
        for _,candidate in ipairs(attacks) do if candidate.kind==state.preferred then a=candidate; break end end
    end
    local profile=Adaptation.profile(state.adaptation)
    if profile and state.attack_index%2==0 then
        return {kind=profile.attack,warning=1.1,damage=math.floor((a.damage+2*depth)*1.08),
            cooldown=3.8-state.phase*0.5,adaptation=profile.id}
    end
    return {kind=a.kind,warning=a.warning,damage=a.damage+2*depth,
        cooldown=3.8-state.phase*0.5,adaptation=profile and profile.id or nil}
end
function B.hit(kind,dx,dy)
    local d=dx*dx+dy*dy
    if kind=="slam" then return d<85^2 end
    if kind=="spore_ring" then return d>55^2 and d<145^2 end
    if kind=="ember_wave" then return math.abs(dy)<42 and math.abs(dx)<180 end
    if kind=="frost_nova" then return d<110^2 end
    if kind=="quake" then return d<95^2 end
    if kind=="arcane_pulse" then return d<120^2 end
    return kind=="void_burst" and d<65^2
end
return B
