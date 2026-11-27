package.path = "./?.lua;./?/init.lua;" .. package.path

local Random = require("core.random")
local Isometric = require("world.isometric")
local Forest = require("world.forest_generator")
local Movement = require("world.movement")
local CameraSmoothing = require("world.camera_smoothing")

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
assert(#forest_a.props == 101, "контрольный seed должен давать 101 объект окружения")
local kinds = {}
for i = 1, #forest_a.props do
    local p, q = forest_a.props[i], forest_b.props[i]
    assert(p.x == q.x and p.y == q.y and p.animation == q.animation and p.kind == q.kind,
        "одинаковый seed должен давать одинаковые объекты")
    kinds[p.kind] = (kinds[p.kind] or 0) + 1
end
assert(kinds.tree and kinds.tree >= 10, "лес должен содержать деревья")
assert(kinds.rock and kinds.rock > 0, "лес должен содержать камни")
assert(kinds.flower and kinds.flower > 0, "лес должен содержать декорации")

local dx, dy = Movement.displacement(1, 0, 142, 0.5)
assert(near(dx, 71) and near(dy, 0), "движение по оси должно соответствовать скорости")
dx, dy = Movement.displacement(1, 1, 142, 1)
assert(near(math.sqrt(dx * dx + dy * dy), 142), "диагональное движение не должно быть быстрее")
dx, dy = Movement.displacement(0, 0, 142, 1)
assert(dx == 0 and dy == 0, "нулевой ввод должен останавливать персонажа")

local cx, cy = CameraSmoothing.step(0, 0, 100, 50, 0.1, 6.8)
assert(cx > 0 and cx < 100 and cy > 0 and cy < 50, "камера должна плавно приближаться к цели")
local nx, ny = CameraSmoothing.step(cx, cy, 100, 50, 1, 6.8)
assert(nx > cx and nx < 100 and ny > cy and ny < 50, "камера должна продолжать плавное следование")

print(string.format("OK: seed RNG, 1000 диапазонов, 1681 изометрических преобразований, лес %d клеток / %d объектов, движение и камера",
    #forest_a.tiles, #forest_a.props))
