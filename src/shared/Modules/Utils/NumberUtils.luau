--!strict
-- // Module Definition
local NumberUtils = {}

local suffixes = {"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"}

-- // Methods
function NumberUtils.FormatCommas(number: number): string
    local formatted = tostring(math.floor(number))
    local k
    while true do
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
        if k == 0 then break end
    end
    return formatted
end

function NumberUtils.Abbreviate(number: number): string
    if number < 1000 then
        return tostring(math.floor(number))
    end

    local exp = math.floor(math.log10(number) / 3)
    local suffix = suffixes[exp + 1]

    if not suffix then
        return NumberUtils.FormatCommas(number)
    end

    local value = number / (10 ^ (exp * 3))
    local formatted = string.format("%.1f", value)

    formatted = string.gsub(formatted, "%.0$", "")

    return formatted .. suffix
end

return NumberUtils