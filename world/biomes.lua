-- Профили открытого мира; исходная поляна сохраняет прежние параметры.
local M={}
local profiles={
 forest={name="Лес",kinds={"forest_slime","thorn_wolf","spore_shaman"},hp=1,damage=1,speed=1,gold=1,xp=1,essence=.28,drop=.38,ground={1,1,1},enemy={1,1,1}},
 grove={name="Древняя роща",kinds={"thorn_wolf","thorn_wolf","forest_slime","spore_shaman"},hp=1.25,damage=1.12,speed=1.12,gold=1.4,xp=1.3,essence=.36,drop=.48,ground={.8,1,.7},enemy={.65,1,.55},pool={"thornwood_staff","forest_leather","emerald_ring","grove_barkcoat","grove_fang","ember_rod","ember_mail","ember_seal"}},
 moor={name="Туманные топи",kinds={"spore_shaman","spore_shaman","forest_slime","thorn_wolf"},hp=1.12,damage=1.25,speed=.92,gold=1.3,xp=1.25,essence=.52,drop=.45,ground={.68,.82,.9},enemy={.65,.8,1},pool={"mossweave_robe","spore_amulet","apprentice_wand","moor_scepter","moor_charm","mist_staff","mist_veil","mist_locket"}}
}
function M.get(id) return profiles[id] or profiles.forest end
function M.enemy(id,roll)
 local p=M.get(id)
 return p.kinds[1+math.min(#p.kinds-1,math.floor(roll*#p.kinds))]
end
-- Событие заменяет только оформление и награду прежней точки: её ID не меняется.
function M.event(id,kind,roll)
 if id=="grove" and roll<.6 then
  if kind=="ruin" then return "cache","dungeon_chest" end
  if kind=="grove" then return "ancient_tree","forest_oak" end
 elseif id=="moor" and roll<.6 then
  if kind=="shrine" then return "spring","dungeon_altar" end
  if kind=="ruin" then return "lost_relic","forest_ruin" end
 end
end
return M
