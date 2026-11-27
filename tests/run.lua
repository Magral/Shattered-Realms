package.path = "./?.lua;./?/init.lua;" .. package.path

local Random = require("core.random")
local Isometric = require("world.isometric")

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

print("OK: 100 проверок seed, 1000 проверок диапазона, 1681 проверка координат")
