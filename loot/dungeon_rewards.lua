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
function R.altar(seed,depth,choice)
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
    return reward
end
function R.treasure(seed,depth)
    return {gold=15+5*depth,essence=2+depth,item=Generator.generate(seed,depth+1)}
end
return R
