package.path = "./?.lua;./?/init.lua;" .. package.path

local Random = require("core.random")
local Isometric = require("world.isometric")
local Forest = require("world.forest_generator")

local function near(a, b, epsilon)
    return math.abs(a - b) <= (epsilon or 0.000001)
end

local a, b = Random.new(12345), Random.new(12345)
for i = 1, 100 do
    assert(a:next_int() == b:next_int(), "генератор не воспроизводит последовательность")
end

local rng = Random.new(7)
for i = 1, 1000 do
    local value = rng:integer(3, 9)
    assert(value >= 3 and value <= 9 and value % 1 == 0, "целое число вне диапазона")
end

for x = -20, 20 do
    for y = -20, 20 do
        local sx, sy = Isometric.to_screen(x, y, 64, 32)
        local wx, wy = Isometric.to_world(sx, sy, 64, 32)
        assert(near(x, wx) and near(y, wy), "изометрическое преобразование не обратимо")
    end
end

local forest_a = Forest.generate(73421, 15, 15)
local forest_b = Forest.generate(73421, 15, 15)
assert(#forest_a.tiles == 225, "лес должен содержать 225 клеток")
assert(#forest_a.props > 20, "лес должен содержать заметное количество декораций")
assert(#forest_a.tiles == #forest_b.tiles and #forest_a.props == #forest_b.props,
    "генерация леса должна быть детерминированной")
for i = 1, #forest_a.props do
    local p, q = forest_a.props[i], forest_b.props[i]
    assert(p.x == q.x and p.y == q.y and p.animation == q.animation and p.kind == q.kind,
        "одинаковый seed должен давать одинаковые объекты")
end

print(string.format("OK: 100 проверок seed, 1000 диапазонов, 1681 изометрических преобразований, лес %d клеток / %d объектов",
    #forest_a.tiles, #forest_a.props))
