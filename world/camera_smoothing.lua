-- Экспоненциальное сглаживание следящей камеры.
local CameraSmoothing = {}

function CameraSmoothing.step(x, y, target_x, target_y, dt, follow_speed)
    assert(dt >= 0 and follow_speed >= 0, "параметры сглаживания не могут быть отрицательными")
    local alpha = 1 - math.exp(-follow_speed * dt)
    return x + (target_x - x) * alpha,
           y + (target_y - y) * alpha
end

return CameraSmoothing
