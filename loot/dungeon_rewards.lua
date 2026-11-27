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
function R.altar(seed,depth)
    local item=Generator.generate(seed+7919,depth+1,"rare")
    item.name="Дар алтаря: "..item.name
    return {gold=25+8*depth,essence=5+2*depth,item=item}
end
function R.treasure(seed,depth)
    return {gold=15+5*depth,essence=2+depth,item=Generator.generate(seed,depth+1)}
end
return R
