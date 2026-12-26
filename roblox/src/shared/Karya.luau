-- 12 karya seni sebagai relief kertas, bidang gambar 100 x 120.
local Paper = require(script.Parent.Paper)
local Theme = require(script.Parent.Theme)
local Data = require(script.Parent.Data)
local C = Theme.C
local hex = Color3.fromHex

local Karya = {}
Karya.SCALE = 1 / 20 -- 100 x 120 menjadi 5 x 6 stud
Karya.HEIGHT = 4.4 -- tinggi pusat lukisan di atas lantai

local L1, L2, L3, L4 = 0.24, 0.3, 0.36, 0.42
local BG = { C.rose, C.paper, C.red, C.ink, C.ink, C.gold, C.paper, C.red, C.gold, C.ink, C.red, C.paper }

local DRAW = {
	function(p) -- Kucing Miring
		local q = p:at(50, 70, -0.28)
		q:poly({ -26, 40, -30, -6, -34, -44, -12, -26, 12, -26, 34, -44, 30, -6, 26, 40 }, C.ink, L1)
		q:line({ 26, 34, 44, 22, 46, 2, 58, -6 }, 7, C.ink, L1)
		q:mirror(function(m)
			m:ellipse(13, -8, 8, 9, C.gold, L2)
			m:rect(13, -8, 4, 15, C.ink, L3, 0.05)
		end)
		q:poly({ -4, 4, 4, 4, 0, 9 }, C.rose, L2)
	end,
	function(p) -- Kopi Tumpah
		p:poly({ 46, 58, 72, 66, 90, 88, 84, 108, 54, 116, 24, 108, 20, 86, 32, 68 }, hex("5B2A1E"), L1)
		local q = p:at(40, 44, 0.6)
		q:line({ 20, -10, 36, -6, 34, 10, 18, 12 }, 6, C.ink, L2)
		q:poly({ -24, -20, 24, -20, 18, 22, -18, 22 }, C.red, L3)
		q:ellipse(0, -20, 25, 7, C.ink, L3 + 0.04)
		q:ellipse(0, -20, 20, 4, hex("5B2A1E"), L4 + 0.04)
	end,
	function(p) -- Pisang Serius
		p:poly({ 28, 18, 40, 14, 44, 28, 44, 52, 56, 76, 84, 92, 54, 106, 28, 90, 18, 60, 22, 40 }, C.gold, L1)
		p:rect(35, 18, 12, 9, C.ink, L2, 0.06, -0.3)
		p:line({ 32, 51, 45, 47 }, 5, C.ink, L2)
		p:line({ 51, 65, 62, 58 }, 5, C.ink, L2)
		p:line({ 40, 80, 49, 76, 57, 82 }, 4, C.ink, L2)
		p:circle(41, 58, 3.5, C.ink, L2)
		p:circle(57, 71, 3.5, C.ink, L2)
	end,
	function(p) -- Ikan Kaget
		p:poly({ 66, 60, 94, 36, 88, 62, 94, 88 }, C.rose, L1)
		p:poly({ 10, 62, 22, 44, 44, 38, 64, 46, 76, 60, 60, 80, 38, 86, 20, 78 }, C.paper, L2)
		p:circle(32, 55, 12, C.ink, L3)
		p:circle(32, 55, 9.5, C.white, L3 + 0.03)
		p:circle(32, 55, 4, C.ink, L4)
		p:ellipse(14, 68, 5, 7, C.red, L3)
		for _, b in ipairs({ { 18, 30, 5 }, { 32, 16, 7 }, { 12, 12, 3 } }) do
			p:circle(b[1], b[2], b[3], C.paper, L1)
			p:circle(b[1], b[2], b[3] * 0.55, C.ink, L1 + 0.03)
		end
	end,
	function(p) -- Bulan Digunting
		p:circle(54, 52, 36, C.paper, L1)
		p:circle(66, 40, 6, C.grey, L1 + 0.02)
		p:circle(74, 60, 4, C.grey, L1 + 0.02)
		p:circle(60, 72, 5, C.grey, L1 + 0.02)
		p:poly({ 2, 78, 60, 40, 66, 50, 8, 90 }, C.ink, L2)
		p:line({ 22, 94, 62, 34 }, 5, C.red, L3)
		p:line({ 30, 98, 74, 52 }, 5, C.red, L3)
		for _, b in ipairs({ { 14, 100 }, { 36, 106 } }) do
			p:circle(b[1], b[2], 12, C.red, L3)
			p:circle(b[1], b[2], 6.5, C.ink, L3 + 0.03)
		end
	end,
	function(p) -- Topeng Tertawa
		p:poly({ 16, 22, 50, 14, 84, 22, 82, 68, 68, 96, 50, 108, 32, 96, 18, 68 }, C.paper, L1)
		p:poly({ 50, 14, 84, 22, 82, 68, 68, 96, 50, 108 }, C.red, L2, 0.04)
		p:line({ 26, 47, 36, 39, 46, 47 }, 6, C.ink, L3)
		p:line({ 56, 47, 66, 39, 76, 47 }, 6, C.ink, L3)
		p:poly({ 24, 62, 76, 62, 66, 84, 34, 84 }, C.ink, L3)
		p:poly({ 33, 65, 67, 65, 62, 73, 38, 73 }, C.white, L4, 0.04)
	end,
	function(p) -- Tangan Keempat
		for i, h in ipairs({ { C.red, -0.7 }, { C.rose, -0.25 }, { C.ink, 0.25 }, { C.gold, 0.7 } }) do
			local q, z = p:at(50, 118, h[2]), L1 + i * 0.03
			q:poly({ -9, 0, -11, -58, 12, -58, 9, 0 }, h[1], z)
			q:line({ -9, -56, -13, -78 }, 6, h[1], z)
			q:line({ -3, -56, -4, -92 }, 6, h[1], z)
			q:line({ 4, -56, 6, -90 }, 6, h[1], z)
			q:line({ 9, -54, 15, -74 }, 6, h[1], z)
		end
	end,
	function(p) -- Naga Lipat
		p:poly({ 8, 98, 34, 62, 52, 52, 58, 92 }, hex("D9CBD0"), L1)
		p:poly({ 34, 62, 24, 40, 52, 52 }, C.paper, L2)
		p:poly({ 52, 52, 72, 40, 78, 70, 58, 92 }, C.gold, L2)
		p:poly({ 50, 24, 74, 18, 94, 34, 72, 40, 52, 52 }, C.paper, L3)
		p:poly({ 58, 20, 48, 4, 68, 16 }, C.gold, L3)
		p:circle(74, 29, 3, C.red, L4)
	end,
	function(p) -- Kota Terbalik
		for i, b in ipairs({ { 4, 60, 18 }, { 22, 84, 16 }, { 38, 50, 20 }, { 58, 96, 18 }, { 76, 68, 20 } }) do
			local x, h, w = b[1], b[2], b[3]
			p:rect(x + w / 2, h / 2, w, h, if i % 2 == 0 then C.ink else C.mid, L1 + (i % 2) * 0.03)
			if i % 2 == 0 then
				p:poly({ x, h, x + w, h, x + w / 2, h + 11 }, C.ink, L1)
			end
			for j = 0, 1 do
				p:rect(x + w / 2, 14 + j * 22 + i * 2, w * 0.55, 6, if (i + j) % 3 == 0 then C.red else C.gold, L2 + 0.03)
			end
		end
		p:ellipse(50, 122, 24, 14, C.red, L1, 0.2)
	end,
	function(p) -- Seribu Mata
		for i, e in ipairs({ { 50, 58, 30 }, { 18, 22, 13 }, { 80, 20, 15 }, { 16, 96, 14 }, { 82, 98, 13 }, { 50, 14, 9 }, { 50, 106, 10 } }) do
			local x, y, r = e[1], e[2], e[3]
			p:ellipse(x, y, r, r * 0.62, C.paper, L1, 0.14)
			p:circle(x, y, r * 0.44, if i % 2 == 0 then C.gold else C.red, L2 + 0.02)
			p:circle(x, y, r * 0.2, C.ink, L3 + 0.02)
		end
	end,
	function(p) -- Ratu Kertas
		p:star(50, 58, 8, 22, 62, C.deep, L1, 0.05, 0.2)
		p:poly({ 14, 119, 30, 88, 50, 100, 70, 88, 86, 119 }, C.ink, L2)
		p:poly({ 26, 36, 74, 36, 76, 60, 66, 84, 50, 94, 34, 84, 24, 60 }, C.paper, L2 + 0.03)
		p:poly({ 50, 36, 74, 36, 76, 60, 66, 84, 50, 94 }, hex("D9CBD0"), L3, 0.04)
		p:poly({ 22, 38, 18, 8, 36, 24, 50, 2, 64, 24, 82, 8, 78, 38 }, C.gold, L3 + 0.02)
		p:line({ 32, 55, 46, 60 }, 5, C.ink, L4)
		p:line({ 68, 55, 54, 60 }, 5, C.ink, L4)
		p:rect(50, 77, 9, 9, C.red, L4, 0.05, math.pi / 4)
		p:circle(50, 108, 5, C.gold, L3)
	end,
	function(p) -- Matahari Hitam
		p:star(50, 60, 10, 24, 56, C.red, L1, 0.05, 0.1)
		p:star(50, 60, 10, 24, 42, C.gold, L2, 0.05, 0.41)
		p:circle(50, 60, 27, C.ink, L3)
		p:line({ 36, 56, 42, 51, 48, 56 }, 4, C.gold, L4 - 0.01)
		p:line({ 54, 56, 60, 51, 66, 56 }, 4, C.gold, L4 - 0.01)
		p:line({ 38, 67, 46, 73, 56, 73, 64, 67 }, 4, C.gold, L4 - 0.01)
	end,
}

local cache = {}
-- Lukisan berbingkai tanpa tiang. PrimaryPart di tengah, gambar menghadap -Z.
function Karya.build(k)
	if not cache[k] then
		local r = Data.ART[k].r
		local m = Instance.new("Model")
		m.Name = Data.ART[k].n
		local s = Karya.SCALE
		local back = Paper.block(m, Vector3.new(6.3, 7.3, 0.3), CFrame.new(0, 0, 0), C.ink)
		back.Name = "Bingkai"
		m.PrimaryPart = back
		Paper.block(m, Vector3.new(6, 7, 0.36), CFrame.new(0, 0, 0), Theme.RARITY[r])
		if r >= 3 then
			Paper.block(m, Vector3.new(5.5, 6.5, 0.4), CFrame.new(0, 0, 0), if r == 3 then C.gold else C.red)
		end
		Paper.block(m, Vector3.new(5.2, 6.2, 0.42), CFrame.new(0, 0, 0), C.ink)
		Paper.block(m, Vector3.new(5, 6, 0.44), CFrame.new(0, 0, 0), BG[k])
		DRAW[k](Paper.pen(m, CFrame.new(50 * s, 60 * s, 0), s))
		cache[k] = m
	end
	return cache[k]:Clone()
end

-- Lukisan di atas tiang pajang, untuk galeri dan balai lelang. Titik asalnya di lantai.
function Karya.stand(k)
	local m = Karya.build(k)
	local base = Paper.block(m, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, -Karya.HEIGHT + 0.2, 0.4), C.ink)
	base.Name = "Kaki"
	for _, x in ipairs({ -1.6, 1.6 }) do
		Paper.block(m, Vector3.new(0.3, 4.6, 0.3), CFrame.new(x, -Karya.HEIGHT + 2.3, 0.45) * CFrame.Angles(-0.1, 0, 0), C.ink)
	end
	Paper.block(m, Vector3.new(4.6, 0.35, 1.2), CFrame.new(0, -Karya.HEIGHT + 0.17, 0.3), C.ink)
	return m
end

return Karya
