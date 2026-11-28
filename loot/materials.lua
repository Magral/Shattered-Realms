-- Счётный инвентарь материалов. Транзакции возвращают новый снимок.
local RNG=require("core.random")
local M={CAP=999,ids={"wood","ore","spore","core","ruby","sapphire","emerald","rune_flame","rune_stone","rune_wind","rune_echo","rune_aegis","rift_shard","mythic_ember","rune_nexus","rune_eternity"}}
M.names={wood="Кора",ore="Руда",spore="Споры",core="Ядро",ruby="Рубин",sapphire="Сапфир",emerald="Изумруд",rune_flame="Руна пламени",rune_stone="Руна камня",rune_wind="Руна ветра",rune_echo="Руна эха",rune_aegis="Руна эгиды",rift_shard="Осколок разлома",mythic_ember="Мифическая искра",rune_nexus="Руна узла",rune_eternity="Руна вечности"}
M.recipes={
 ruby={gold=18,essence=2,ingredients={ore=2,wood=1}},
 sapphire={gold=18,essence=2,ingredients={ore=2,spore=1}},
 emerald={gold=18,essence=2,ingredients={wood=2,spore=1}},
 rune_flame={gold=28,essence=3,ingredients={ruby=1,core=1}},
 rune_stone={gold=28,essence=3,ingredients={sapphire=1,core=1}},
 rune_wind={gold=28,essence=3,ingredients={emerald=1,core=1}},
 rune_echo={gold=120,essence=12,ingredients={rune_flame=1,rune_wind=1,core=2}},
 rune_aegis={gold=120,essence=12,ingredients={rune_stone=1,emerald=1,core=2}},
 rune_nexus={gold=300,essence=30,ingredients={rune_echo=1,rift_shard=5,mythic_ember=1}},
 rune_eternity={gold=300,essence=30,ingredients={rune_aegis=1,rift_shard=5,mythic_ember=1}}
}
function M.normalize(stock)
 local out={}
 if type(stock)~="table" then return out end
 for _,id in ipairs(M.ids) do
  local v=tonumber(stock[id])
  if v and v==v and v>0 then out[id]=math.min(M.CAP,math.floor(v)) end
 end
 return out
end
function M.count(stock,id) return (stock or {})[id] or 0 end
function M.add(stock,id,n)
 local out=M.normalize(stock)
 if M.names[id] and type(n)=="number" and n==n and n>0 then
  out[id]=math.min(M.CAP,M.count(out,id)+math.floor(n))
 end
 return out
end
function M.spend(stock,ingredients)
 local out=M.normalize(stock)
 for id,n in pairs(ingredients) do
  if not M.names[id] or type(n)~="number" or n<1 or n%1~=0 or M.count(out,id)<n then return stock,false end
 end
 for id,n in pairs(ingredients) do out[id]=out[id]-n end
 return out,true
end
function M.craft(stock,id,gold,essence)
 local r=M.recipes[id]
 if not r then return stock,gold,essence,false,"Нет рецепта" end
 if M.count(stock,id)>=M.CAP then return stock,gold,essence,false,"Запас заполнен" end
 if gold<r.gold or essence<r.essence then return stock,gold,essence,false,"Недостаточно валюты" end
 local out,ok=M.spend(stock,r.ingredients)
 if not ok then return stock,gold,essence,false,"Недостаточно материалов" end
 return M.add(out,id,1),gold-r.gold,essence-r.essence,true,"Создано: "..M.names[id]
end
local pools={
 forest={"wood","wood","ore","spore"},
 grove={"wood","wood","spore","ore"},
 moor={"spore","spore","ore","wood"},
 dungeon={"ore","ore","spore","wood"}
}
local gems={"ruby","sapphire","emerald"}
local runes={"rune_flame","rune_stone","rune_wind"}
-- Сохраняемый номер полученного трофея разбивает одинаковые seed возрождающихся врагов.
function M.roll(seed,biome,elite,serial)
 local mixed=((math.floor(math.abs(tonumber(seed) or 1))%2147483646)+((tonumber(serial) or 0)%2147483646)*104729+177013)%2147483646+1
 local rng=RNG.new(mixed)
 local r=rng:next_float()
 local pool=pools[biome] or pools.forest
 if elite then
  if r<.12 then return runes[rng:integer(1,3)],1 end
  if r<.36 then return gems[rng:integer(1,3)],1 end
  if r<.76 then return "core",1 end
  return pool[rng:integer(1,#pool)],2
 end
 if r<.025 then return runes[rng:integer(1,3)],1 end
 if r<.10 then return gems[rng:integer(1,3)],1 end
 if r<.15 then return "core",1 end
 if r<.60 then return pool[rng:integer(1,#pool)],1 end
 return nil,0
end
function M.reward(stock,seed,biome,elite,serial)
 local id,n=M.roll(seed,biome,elite,serial)
 return M.add(stock,id,n),id,n
end
function M.recipe_text(id,stock)
 local r=M.recipes[id]
 if not r then return "" end
 local parts={}
 for _,k in ipairs(M.ids) do if r.ingredients[k] then
  parts[#parts+1]=M.names[k].." "..M.count(stock,k).."/"..r.ingredients[k]
 end end
 return table.concat(parts," + ").."\n"..r.gold.." зол. / "..r.essence.." эсс."
end
function M.summary(stock)
 local lines={}
 for _,id in ipairs(M.ids) do lines[#lines+1]=M.names[id]..": "..M.count(stock,id) end
 return table.concat({lines[1].." · "..lines[2].." · "..lines[3].." · "..lines[4],lines[5].." · "..lines[6].." · "..lines[7],lines[8].." · "..lines[9].." · "..lines[10],lines[11].." · "..lines[12],lines[13].." · "..lines[14],lines[15].." · "..lines[16]},"\n")
end
return M
