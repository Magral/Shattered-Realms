-- Сокеты, руны, самоцветы и пробуждение. Бонусы вычисляются отдельно,
-- не прибавляются повторно при загрузке, перековке или улучшении.
local Materials=require("loot.materials")
local M={}
local capacity={rare=1,epic=2,legendary=3,mythic=3}
M.catalog={
 {id="ruby",name="Рубин",kind="gem",stat="attack",value=3,gold=45,essence=4},
 {id="sapphire",name="Сапфир",kind="gem",stat="defense",value=3,gold=45,essence=4},
 {id="emerald",name="Изумруд",kind="gem",stat="max_hp",value=10,gold=45,essence=4},
 {id="rune_flame",name="Руна пламени",kind="rune",stat="attack",value=4,gold=65,essence=6},
 {id="rune_stone",name="Руна камня",kind="rune",stat="defense",value=4,gold=65,essence=6},
 {id="rune_wind",name="Руна ветра",kind="rune",stat="haste",value=4,gold=65,essence=6},
 {id="rune_echo",name="Руна эха",kind="rune",stat="attack",value=5,extra_stat="haste",extra_value=3,rare=true,gold=999,essence=999},
 {id="rune_aegis",name="Руна эгиды",kind="rune",stat="defense",value=5,extra_stat="max_hp",extra_value=8,rare=true,gold=999,essence=999},
 {id="rune_nexus",name="Руна узла",kind="rune",stat="attack",value=9,extra_stat="haste",extra_value=4,rare=true,mythic=true},
 {id="rune_eternity",name="Руна вечности",kind="rune",stat="defense",value=8,extra_stat="max_hp",extra_value=16,rare=true,mythic=true}
}
local by_id={}
for _,e in ipairs(M.catalog) do by_id[e.id]=e end
function M.capacity(item) return item and (capacity[item.rarity] or 0) or 0 end
function M.sockets(item)
 local out={}
 if not item or type(item.sockets)~="table" then return out end
 for i=1,M.capacity(item) do
  local id=item.sockets[i]
  if type(id)=="string" and by_id[id] and (not by_id[id].rare or item.rarity=="mythic" or (item.rarity=="legendary" and not by_id[id].mythic)) then out[#out+1]=id end
 end
 return out
end
function M.awakened(item) return item and item.awakened==true and (tonumber(item.level) or 0)>=5 and M.capacity(item)>=2 or false end
function M.stage(item)
 if not M.awakened(item) then return 0 end
 local n=tonumber(item.evolution) or 1
 if n~=n then n=1 end
 return math.max(1,math.min(math.floor(n),(item.level>=12 and 3 or item.level>=8 and 2 or 1)))
end
local function copy(item)
 local out={}
 for k,v in pairs(item) do out[k]=v end
 out.sockets=M.sockets(item)
 return out
end
function M.insert(item,id,gold,essence)
 local e=by_id[id]
 if not item or not e or e.rare then return item,gold,essence,false,"Нет предмета или вставки" end
 local slots=M.sockets(item)
 if #slots>=M.capacity(item) then return item,gold,essence,false,"Нет свободного сокета" end
 if gold<e.gold or essence<e.essence then return item,gold,essence,false,"Недостаточно ресурсов" end
 local out=copy(item);out.sockets[#out.sockets+1]=id
 return out,gold-e.gold,essence-e.essence,true,"Вставлено: "..e.name
end
function M.awaken(item,gold,essence)
 if not item or M.capacity(item)<2 or (item.level or 0)<5 then return item,gold,essence,false,"Нужен эпический+ предмет ур.5" end
 if M.awakened(item) then return item,gold,essence,false,"Уже пробуждён" end
 if #M.sockets(item)<2 then return item,gold,essence,false,"Нужны две вставки" end
 if gold<180 or essence<18 then return item,gold,essence,false,"Нужно 180 золота и 18 эссенции" end
 local out=copy(item);out.awakened=true
 return out,gold-180,essence-18,true,"Предмет пробуждён"
end
-- Новая экономика: вставка расходует предмет из отдельного запаса.
function M.insert_owned(item,id,stock,gold,essence)
 if not item or not by_id[id] then return item,stock,gold,essence,false,"Нет предмета или вставки" end
 if by_id[id].mythic and item.rarity~="mythic" then return item,stock,gold,essence,false,"Нужен мифический предмет" end
 if by_id[id].rare and item.rarity~="legendary" and item.rarity~="mythic" then return item,stock,gold,essence,false,"Нужен легендарный+ предмет" end
 if #M.sockets(item)>=M.capacity(item) then return item,stock,gold,essence,false,"Нет свободного сокета" end
 if gold<10 then return item,stock,gold,essence,false,"Нужно 10 золота" end
 local out,ok=Materials.spend(stock,{[id]=1})
 if not ok then return item,stock,gold,essence,false,"Нет вставки в запасе" end
 local next_item=copy(item);next_item.sockets[#next_item.sockets+1]=id
 return next_item,out,gold-10,essence,true,"Вставлено: "..by_id[id].name
end
function M.extract(item,stock,gold,essence,index)
 local slots=M.sockets(item)
 index=index or #slots
 if type(index)~="number" or index%1~=0 or index<1 or index>#slots then return item,stock,gold,essence,false,"Пустой сокет" end
 local id=slots[index]
 if not id then return item,stock,gold,essence,false,"Нет вставок" end
 if Materials.count(stock,id)>=Materials.CAP then return item,stock,gold,essence,false,"Запас заполнен" end
 if gold<15 or essence<1 then return item,stock,gold,essence,false,"Нужно 15 зол. / 1 эсс." end
 local next_item=copy(item);table.remove(next_item.sockets,index)
 return next_item,Materials.add(stock,id,1),gold-15,essence-1,true,"Извлечено: "..by_id[id].name
end
local stages={
 [1]={name="Пробуждение",level=5,gold=180,essence=18,cores=0},
 [2]={name="Закалка",level=8,gold=260,essence=26,cores=2},
 [3]={name="Вознесение",level=12,gold=420,essence=42,cores=4}
}
function M.next_stage(item) return stages[M.stage(item)+1] end
function M.evolve(item,stock,gold,essence)
 local stage=M.stage(item)
 local p=stages[stage+1]
 if not item or not p or M.capacity(item)<2 then return item,stock,gold,essence,false,"Эволюция недоступна" end
 if item.level<p.level or #M.sockets(item)<2 then return item,stock,gold,essence,false,"Нужны ур."..p.level.." и 2 вставки" end
 if gold<p.gold or essence<p.essence then return item,stock,gold,essence,false,"Недостаточно валюты" end
 local next_stock=stock
 if p.cores>0 then
  local ok
  next_stock,ok=Materials.spend(stock,{core=p.cores})
  if not ok then return item,stock,gold,essence,false,"Недостаточно ядер" end
 end
 local out=copy(item);out.awakened=true;out.evolution=stage+1
 return out,next_stock,gold-p.gold,essence-p.essence,true,p.name.." завершено"
end
function M.bonuses(item)
 local out={attack=0,defense=0,max_hp=0,haste=0}
 if not item then return out end
 for _,id in ipairs(M.sockets(item)) do local e=by_id[id];out[e.stat]=out[e.stat]+e.value;if e.extra_stat then out[e.extra_stat]=out[e.extra_stat]+e.extra_value end end
 local stage=M.stage(item)
 if stage>0 then
  if item.slot=="weapon" then out.attack=out.attack+5+(stage-1)*3
  elseif item.slot=="armor" then out.defense=out.defense+4+(stage-1)*2;out.max_hp=out.max_hp+10+(stage-1)*6
  elseif item.slot=="accessory" then out.haste=out.haste+4+(stage-1)*2;out.max_hp=out.max_hp+8+(stage-1)*5 end
 end
 return out
end
function M.effective(item)
 local b=M.bonuses(item)
 for k,v in pairs(b) do b[k]=v+(item and item[k] or 0) end
 return b
end
function M.describe(item)
 if not item then return "" end
 local slots=M.sockets(item);local names={}
 for _,id in ipairs(slots) do names[#names+1]=by_id[id].name end
 return string.format("Сокеты %d/%d%s%s",#slots,M.capacity(item),#names>0 and " · "..table.concat(names,", ") or "",M.stage(item)>0 and ("\nЭволюция "..M.stage(item).."/3") or "")
end
return M
