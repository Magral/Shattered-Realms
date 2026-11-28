-- Сокеты, руны, самоцветы и пробуждение. Бонусы вычисляются отдельно,
-- не прибавляются повторно при загрузке, перековке или улучшении.
local M={}
local capacity={rare=1,epic=2,legendary=3,mythic=3}
M.catalog={
 {id="ruby",name="Рубин",kind="gem",stat="attack",value=3,gold=45,essence=4},
 {id="sapphire",name="Сапфир",kind="gem",stat="defense",value=3,gold=45,essence=4},
 {id="emerald",name="Изумруд",kind="gem",stat="max_hp",value=10,gold=45,essence=4},
 {id="rune_flame",name="Руна пламени",kind="rune",stat="attack",value=4,gold=65,essence=6},
 {id="rune_stone",name="Руна камня",kind="rune",stat="defense",value=4,gold=65,essence=6},
 {id="rune_wind",name="Руна ветра",kind="rune",stat="haste",value=4,gold=65,essence=6}
}
local by_id={}
for _,e in ipairs(M.catalog) do by_id[e.id]=e end
function M.capacity(item) return item and (capacity[item.rarity] or 0) or 0 end
function M.sockets(item)
 local out={}
 if not item or type(item.sockets)~="table" then return out end
 for i=1,M.capacity(item) do
  local id=item.sockets[i]
  if type(id)=="string" and by_id[id] then out[#out+1]=id end
 end
 return out
end
function M.awakened(item) return item and item.awakened==true and (tonumber(item.level) or 0)>=5 and M.capacity(item)>=2 or false end
local function copy(item)
 local out={}
 for k,v in pairs(item) do out[k]=v end
 out.sockets=M.sockets(item)
 return out
end
function M.insert(item,id,gold,essence)
 local e=by_id[id]
 if not item or not e then return item,gold,essence,false,"Нет предмета или вставки" end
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
function M.bonuses(item)
 local out={attack=0,defense=0,max_hp=0,haste=0}
 if not item then return out end
 for _,id in ipairs(M.sockets(item)) do local e=by_id[id];out[e.stat]=out[e.stat]+e.value end
 if M.awakened(item) then
  if item.slot=="weapon" then out.attack=out.attack+5
  elseif item.slot=="armor" then out.defense=out.defense+4;out.max_hp=out.max_hp+10
  elseif item.slot=="accessory" then out.haste=out.haste+4;out.max_hp=out.max_hp+8 end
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
 return string.format("Сокеты %d/%d%s%s",#slots,M.capacity(item),#names>0 and " · "..table.concat(names,", ") or "",M.awakened(item) and "\nПробуждён" or "")
end
return M
