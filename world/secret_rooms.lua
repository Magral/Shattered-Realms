-- Обнаружение скрытых помещений через подсказки и исследование.
local S={}
S.hints={"старые руны","треснувшая кладка","сквозняк из стены","следы пепла"}
function S.hint(seed)
 local n=math.abs(math.floor(tonumber(seed) or 1))
 return S.hints[n%#S.hints+1]
end
function S.discover(room,clue)
 if type(room)~="table" or room.kind~="secret" then return false end
 if clue~=room.discovery_hint then return false end
 room.hidden=false
 room.discovered=true
 return true
end
function S.is_discovered(room)
 return type(room)=="table" and room.kind=="secret" and room.discovered==true and room.hidden~=true
end
function S.reward_key(seed,depth,room_id)
 return table.concat({"secret",math.floor(tonumber(seed) or 0),math.floor(tonumber(depth) or 1),math.floor(tonumber(room_id) or 0)},":")
end
return S
