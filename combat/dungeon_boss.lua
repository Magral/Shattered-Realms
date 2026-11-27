-- Чистая модель элитных мутаций и фаз босса.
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
    return {hp=hp,max_hp=hp,phase=1,clock=0,attack_index=0,preferred=preferred}
end
function B.damage(state, amount)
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
    return {kind=a.kind,warning=a.warning,damage=a.damage+2*depth,
        cooldown=3.8-state.phase*0.5}
end
function B.hit(kind,dx,dy)
    local d=dx*dx+dy*dy
    if kind=="slam" then return d<85^2 end
    if kind=="spore_ring" then return d>55^2 and d<145^2 end
    return kind=="void_burst" and d<65^2
end
return B
