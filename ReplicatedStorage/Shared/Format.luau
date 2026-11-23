-- Number and time formatting shared by client and server.

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd" }

local function trimZeros(s: string): string
	if string.find(s, "%.") then
		s = string.gsub(s, "0+$", "")
		s = string.gsub(s, "%.$", "")
	end
	return s
end

-- 950 -> "950", 1234 -> "1.23K", 15_300_000 -> "15.3M". Truncates so it never shows more than you have.
function Format.number(n: number): string
	if n ~= n or n == nil then
		return "0"
	end
	local sign = ""
	if n < 0 then
		sign = "-"
		n = -n
	end
	if n < 1000 then
		if n < 100 and n % 1 ~= 0 then
			return sign .. trimZeros(string.format("%.1f", math.floor(n * 10) / 10))
		end
		return sign .. tostring(math.floor(n))
	end
	local tier = math.floor(math.log10(n) / 3)
	if tier > #SUFFIXES - 1 then
		return sign .. string.format("%.2e", n)
	end
	local scaled = n / (10 ^ (tier * 3))
	if scaled >= 1000 then -- floating point edge (e.g. 999999.9999)
		scaled = 999.99
	end
	local text
	if scaled >= 100 then
		text = tostring(math.floor(scaled))
	elseif scaled >= 10 then
		text = trimZeros(string.format("%.1f", math.floor(scaled * 10) / 10))
	else
		text = trimZeros(string.format("%.2f", math.floor(scaled * 100) / 100))
	end
	return sign .. text .. SUFFIXES[tier + 1]
end

-- 1234567 -> "1,234,567"
function Format.comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s
	while true do
		local replaced
		out, replaced = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1,%2")
		if replaced == 0 then
			break
		end
	end
	return out
end

-- 1.5 -> "x1.5", 2 -> "x2"
function Format.mult(x: number): string
	if x >= 1000 then
		return "x" .. Format.number(x)
	end
	return "x" .. trimZeros(string.format("%.2f", x))
end

function Format.percent(x: number): string
	return trimZeros(string.format("%.1f", x * 100)) .. "%"
end

-- 75 -> "1:15", 3700 -> "1h 1m"
function Format.duration(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 3600 then
		return string.format("%dh %dm", seconds // 3600, (seconds % 3600) // 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return Format
