-- Уникальные способности, эволюции и редкие мутации фамильяров.
local E={}
E.abilities={
 wisp={id="arcane_echo",name="Арканическое эхо",cooldown=8,trigger="critical",effect="chain",power=0.35},
 guardian={id="root_ward",name="Корневая защита",cooldown=12,trigger="low_health",effect="shield",power=0.12},
 relic={id="shard_hunt",name="Охота за осколками",cooldown=15,trigger="elite_kill",effect="bonus_loot",power=0.18}
}
E.evolutions={
 wisp={id="star_phoenix",name="Звёздный феникс",ability="arcane_echo",rank=4,bonus=0.18},
 guardian={id="world_root",name="Корень миров",ability="root_ward",rank=4,bonus=0.20},
 relic={id="void_sentinel",name="Страж пустоты",ability="shard_hunt",rank=4,bonus=0.22}
}
E.mutations={
 ember={id="ember",name="Пламенное сердце",weight=3,damage=0.12,resistance="fire"},
 glacial={id="glacial",name="Ледяная кровь",weight=3,damage=0.06,resistance="ice",slow=0.08},
 void={id="void",name="Пустотная ткань",weight=2,damage=0.10,loot=0.05},
 verdant={id="verdant",name="Живая кора",weight=2,damage=0.04,defense=2}
}
local function clamp_rank(rank) return math.max(1,math.min(5,math.floor(tonumber(rank) or 1))) end
function E.roll_mutation(seed,depth)
 local n=math.abs(math.floor(tonumber(seed) or 1)*48271+math.floor(tonumber(depth) or 1)*69621)%1000
 if n>=100 then return nil end
 local roll=n%10
 if roll<3 then return E.mutations.ember end
 if roll<6 then return E.mutations.glacial end
 if roll<8 then return E.mutations.void end
 return E.mutations.verdant
end
function E.resolve(kind,rank,mutation)
 local ability=E.abilities[kind] or E.abilities.wisp
 local evolution=E.evolutions[kind] or E.evolutions.wisp
 local grade=clamp_rank(rank)
 local mut=type(mutation)=="string" and E.mutations[mutation] or (type(mutation)=="table" and E.mutations[mutation.id])
 return {
  ability={id=ability.id,name=ability.name,cooldown=ability.cooldown,trigger=ability.trigger,effect=ability.effect,power=ability.power},
  evolution=grade>=evolution.rank and {id=evolution.id,name=evolution.name,bonus=evolution.bonus} or nil,
  mutation=mut and {id=mut.id,name=mut.name,damage=mut.damage or 0,defense=mut.defense or 0,loot=mut.loot or 0,resistance=mut.resistance,slow=mut.slow or 0} or nil
 }
end
return E
