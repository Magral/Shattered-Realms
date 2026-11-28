-- Фильтр применяется только к подбираемым обычным трофеям.
-- Уникальные свойства, вставки и гарантированные награды не разбираются автоматически.
local M={}
local labels={"Все предметы","Разбор обычных","Разбор обычных и необычных"}
function M.normalize(v)
 return type(v)=="number" and v%1==0 and v>=1 and v<=#labels and v or 1
end
function M.next(v) return M.normalize(v)%#labels+1 end
function M.label(v) return labels[M.normalize(v)] end
function M.salvage(item,mode)
 mode=M.normalize(mode)
 if not item or mode==1 or item.unique_effect or #(item.unique_effects or {})>0 or item.awakened or #(item.sockets or {})>0 then return false end
 return item.rarity=="common" or (mode==3 and item.rarity=="uncommon")
end
return M
