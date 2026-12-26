-- Warna, huruf, dan format angka.
local Theme = {}

local hex = Color3.fromHex
Theme.C = {
	red = hex("D8183F"),
	deep = hex("A60F2D"),
	ray = hex("C41236"),
	rose = hex("EC5B77"),
	paper = hex("F5F0F1"),
	white = hex("FFFFFF"),
	ink = hex("151519"),
	gold = hex("FFD21F"),
	skin = hex("FBE3D3"),
	blush = hex("F2B7A4"),
	grey = hex("8D8A93"),
	mid = hex("2B2A33"),
	coal = hex("3A3845"),
	teal = hex("2FC4B2"),
	orange = hex("FF8A1F"),
}
Theme.RARITY = { Theme.C.paper, Theme.C.rose, Theme.C.red, Theme.C.gold }

-- Judul memakai huruf tebal bulat, isi memakai huruf rapat yang mudah dibaca.
Theme.TITLE = Font.fromEnum(Enum.Font.LuckiestGuy)
Theme.BODY = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Medium)
Theme.BOLD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
Theme.SERIF = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)

function Theme.dots(n)
	local s = tostring(math.floor(math.abs(n) + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then
		out = out:sub(2)
	end
	return (if n < 0 then "-" else "") .. out
end
function Theme.rp(n)
	n = math.floor(n + 0.5)
	if n < 10000 then
		return "Rp" .. Theme.dots(n)
	end
	local s
	if n < 1e6 then
		s = string.format(if n < 1e5 then "%.1f" else "%.0f", n / 1000):gsub("%.", ","):gsub(",0$", "") .. " rb"
	else
		s = string.format("%.2f", n / 1e6):gsub("%.", ",") .. " jt"
	end
	return "Rp" .. s
end
function Theme.clock(sec)
	sec = math.max(0, math.ceil(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end

return Theme
