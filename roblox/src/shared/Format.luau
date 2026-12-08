local Format = {}

function Format.short(n)
	n = tonumber(n) or 0
	local neg = n < 0
	n = math.abs(n)
	local suffix = ""
	if n >= 1e12 then
		n /= 1e12
		suffix = "T"
	elseif n >= 1e9 then
		n /= 1e9
		suffix = "B"
	elseif n >= 1e6 then
		n /= 1e6
		suffix = "M"
	elseif n >= 1e3 then
		n /= 1e3
		suffix = "K"
	else
		return (neg and "-" or "") .. tostring(math.floor(n + 0.5))
	end
	local text = string.format("%.2f", n)
	text = text:gsub("%.?0+$", "")
	return (neg and "-" or "") .. text .. suffix
end

function Format.oneIn(total, weight)
	if not weight or weight <= 0 then
		return "1 in --"
	end
	local n = math.max(1, math.floor(total / weight + 0.5))
	return "1 in " .. Format.short(n)
end

return Format
