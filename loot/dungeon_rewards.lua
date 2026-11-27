-- Гарантированная легендарная награда босса, совместимая с обычной экипировкой.
local Generator=require("loot.generator")
local R={}
function R.boss(seed,depth)
    local item=Generator.generate(seed,depth+2,"legendary",true)
    item.id="boss_"..item.id
    item.name="Реликвия хранителя: "..item.name
    if item.slot=="weapon" or item.slot=="armor" then item.set_id="starweave" end
    return {gold=60+15*depth,essence=8+2*depth,item=item}
end
function R.altar(seed,depth,choice,specializations)
    local roll=math.abs(seed*1103515245+12345)%100
    if choice=="blessing" then roll=70 elseif choice=="resonant" then roll=35 elseif choice=="cursed" then roll=10 end
    local item=Generator.generate(seed+7919,depth+1,roll<18 and "epic" or "rare")
    local reward={gold=25+8*depth,essence=5+2*depth,item=item,variant="blessing"}
    if roll<18 then
        reward.variant="cursed"
        reward.hp_cost=math.min(12+depth,25)
        reward.essence=reward.essence+8+depth
        item.name="Проклятый дар: "..item.name
    elseif roll<48 then
        reward.variant="resonant"
        reward.essence=reward.essence+4+math.floor(depth/2)
        item.name="Резонансный дар: "..item.name
    else
        item.name="Благословение алтаря: "..item.name
    end
    local ranks=specializations or {}
    local affinity,rank="arcane",0
    for _,branch in ipairs({"arcane","survival","relic","summoner"}) do
        local value=ranks[branch.."_path"] or 0
        if value>rank then affinity,rank=branch,value end
    end
    reward.affinity=affinity
    if affinity=="arcane" then
        reward.essence=reward.essence+math.floor(reward.essence*rank*0.05)
    elseif affinity=="survival" and reward.hp_cost then
        reward.hp_cost=math.max(1,math.floor(reward.hp_cost*(1-rank*0.10)))
    elseif affinity=="relic" then
        reward.gold=math.floor(reward.gold*(1+rank*0.05))
    elseif affinity=="summoner" then
        reward.essence=reward.essence+rank*2
        reward.item.summon_affinity=true
    end
    return reward
end
function R.treasure(seed,depth)
    return {gold=15+5*depth,essence=2+depth,item=Generator.generate(seed,depth+1)}
end
return R
