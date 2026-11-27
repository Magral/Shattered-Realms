-- Независимая от Defold математика перемещения в экранной плоскости.
local Movement = {}

function Movement.displacement(x, y, speed, dt)
    assert(speed >= 0 and dt >= 0, "скорость и время не могут быть отрицательными")
    local length = math.sqrt(x * x + y * y)
    if length == 0 then return 0, 0 end
    if length > 1 then
        x, y = x / length, y / length
    end
    return x * speed * dt, y * speed * dt
end

return Movement
