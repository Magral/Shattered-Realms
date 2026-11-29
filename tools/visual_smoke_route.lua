local Expedition = require("world.expedition")
local Layout = require("world.dungeon_layout")
local Iso = require("world.isometric")

local graph = Expedition.generate(73421, 1, 1)
local layout = Layout.build(graph)
local boss
for id, room in ipairs(graph.rooms) do
    if room.kind == "boss" then boss = id; break end
end
assert(boss, "В экспедиции не найден босс")

local encounters = {}
while boss ~= 1 do
    local kind = graph.rooms[boss].kind
    if kind == "combat" or kind == "elite" or kind == "boss" then
        table.insert(encounters, 1, boss)
    end
    for _, parent in ipairs(graph.rooms[boss].exits) do
        if parent < boss then boss = parent; break end
    end
end

local function route(from, to)
    local start = layout.rooms[from]
    local goal = layout.rooms[to]
    local first = {x=start.x,y=start.y}
    local queue = {first}
    local visited = {[start.x .. ":" .. start.y]=true}
    local head = 1
    while queue[head] do
        local point = queue[head]
        head = head + 1
        if point.x == goal.x and point.y == goal.y then
            local path = {}
            while point.previous do
                table.insert(path, 1, point)
                point = point.previous
            end
            return path
        end
        for _, direction in ipairs({{1,0},{0,1},{-1,0},{0,-1}}) do
            local x,y = point.x+direction[1],point.y+direction[2]
            local key = x .. ":" .. y
            local cell = layout.cells[key]
            if cell and not visited[key] and (not cell.owner or cell.owner == from or cell.owner == to) then
                local sx,sy = Iso.to_screen(x,y,64,32)
                if Layout.walkable(layout,sx,sy) then
                    queue[#queue+1] = {x=x,y=y,previous=point}
                    visited[key] = true
                end
            end
        end
    end
    error(string.format("Между комнатами %d и %d нет прохода",from,to))
end

local previous = 1
for _, room in ipairs(encounters) do
    local path = route(previous,room)
    for index, point in ipairs(path) do
        local next_point = path[index+1]
        local prior = point.previous
        if not next_point or next_point.x-point.x ~= point.x-prior.x or next_point.y-point.y ~= point.y-prior.y then
            local x,y = Iso.to_screen(point.x,point.y,64,32)
            print(string.format("%d %d %d %s",2000+x,y,room,next_point and "turn" or layout.rooms[room].kind))
        end
    end
    previous = room
end
