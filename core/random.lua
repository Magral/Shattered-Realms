-- Детерминированный генератор псевдослучайных чисел.
-- Использует Park–Miller LCG; одинаковый seed даёт одинаковую последовательность.
local Random = {}
Random.__index = Random

local MODULUS = 2147483647
local MULTIPLIER = 16807

function Random.new(seed)
    assert(type(seed) == "number", "seed должен быть числом")
    local normalized = math.floor(math.abs(seed)) % MODULUS
    if normalized == 0 then normalized = 1 end
    return setmetatable({ state = normalized }, Random)
end

function Random:next_int()
    self.state = (self.state * MULTIPLIER) % MODULUS
    return self.state
end

function Random:next_float()
    return (self:next_int() - 1) / (MODULUS - 1)
end

function Random:range(min_value, max_value)
    assert(min_value <= max_value, "неверный диапазон")
    return min_value + (max_value - min_value) * self:next_float()
end

function Random:integer(min_value, max_value)
    assert(min_value <= max_value, "неверный диапазон")
    return min_value + math.floor(self:next_float() * (max_value - min_value + 1))
end

return Random
