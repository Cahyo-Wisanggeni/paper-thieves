-- 20 kepala kertas. Koordinatnya mengikuti public/js/draw.js: pusat wajah (0,0), lebar wajah sekitar 150.
local Paper = require(script.Parent.Paper)
local Theme = require(script.Parent.Theme)
local C = Theme.C
local hex = Color3.fromHex

local Kepala = {}
Kepala.SCALE = 1 / 76

-- hair rambut, hi kilau, mask topeng, sh sisi gelap, eye mata, coat jubah, trim tepi, scarf syal
Kepala.LOOK = {
	{ hair = C.ink, hi = hex("4A4757"), mask = C.red, sh = C.deep, eye = C.gold, coat = C.ink, trim = C.gold, scarf = C.paper },
	{ hair = C.rose, hi = hex("FFB3C2"), mask = hex("24232C"), sh = C.ink, eye = C.gold, coat = C.ink, trim = C.rose, scarf = C.red },
	{ hair = hex("22212B"), hi = C.red, mask = C.paper, sh = hex("CFC7CC"), eye = C.red, coat = C.ink, trim = C.paper, scarf = C.red },
	{ hair = C.red, hi = hex("FF6E86"), mask = C.paper, sh = hex("E3CFD6"), eye = C.rose, coat = C.ink, trim = C.rose, scarf = C.rose },
	{ hair = C.paper, hi = C.white, mask = hex("77747F"), sh = hex("55525D"), eye = C.gold, coat = C.ink, trim = C.grey, scarf = C.red },
	{ hair = C.ink, hi = hex("3B3947"), mask = C.paper, sh = hex("DDD3D7"), eye = C.red, coat = C.paper, trim = C.red, scarf = C.red },
	{ hair = hex("FFE9A8"), hi = C.white, mask = C.rose, sh = hex("C63F5C"), eye = C.red, coat = C.ink, trim = C.gold, scarf = C.gold },
	{ hair = C.red, hi = hex("FF6E86"), mask = C.gold, sh = hex("E0A800"), eye = C.red, coat = C.ink, trim = C.gold, scarf = C.red },
	{ hair = C.ink, hi = hex("4A4757"), mask = C.paper, sh = hex("D5CCD1"), eye = C.gold, coat = C.ink, trim = C.paper, scarf = C.rose },
	{ hair = hex("3B1230"), hi = C.rose, mask = hex("5A1A48"), sh = hex("3B1230"), eye = C.gold, coat = C.ink, trim = hex("8E2C6E"), scarf = C.gold },
	{ hair = hex("5B2A1E"), hi = hex("A65A3C"), mask = hex("8A4630"), sh = hex("6B3322"), eye = C.gold, coat = C.ink, trim = C.red, scarf = C.gold },
	{ hair = C.paper, hi = C.white, mask = C.orange, sh = hex("DB6A08"), eye = C.gold, coat = C.ink, trim = C.orange, scarf = C.red },
	{ hair = hex("6C6976"), hi = hex("A9A5B4"), mask = C.paper, sh = hex("D5CCD1"), eye = C.gold, coat = C.ink, trim = C.red, scarf = C.gold },
	{ hair = C.ink, hi = C.rose, mask = hex("BDB8C6"), sh = hex("9B95A6"), eye = C.red, coat = C.ink, trim = C.teal, scarf = C.teal },
	{ hair = C.ink, hi = hex("5A3A40"), mask = hex("5A2A30"), sh = hex("421D22"), eye = C.gold, coat = C.ink, trim = C.red, scarf = C.gold },
	{ hair = hex("FFF6EC"), hi = C.white, mask = C.coal, sh = hex("2A2833"), eye = C.rose, coat = C.ink, trim = C.rose, scarf = C.rose },
	{ hair = C.gold, hi = C.white, mask = hex("5C80A0"), sh = hex("456580"), eye = C.gold, coat = C.ink, trim = hex("5C80A0"), scarf = C.red },
	{ hair = hex("123C49"), hi = C.teal, mask = hex("12857F"), sh = hex("0C6561"), eye = C.rose, coat = C.ink, trim = C.teal, scarf = C.gold },
	{ hair = C.red, hi = hex("FF6E86"), mask = C.paper, sh = hex("DDD3D7"), eye = C.red, coat = C.ink, trim = C.paper, scarf = C.red },
	{ hair = hex("5B3A1E"), hi = hex("8F6236"), mask = hex("D9A05B"), sh = hex("C08745"), eye = C.gold, coat = hex("4A3B32"), trim = hex("D9A05B"), scarf = C.ink },
}

-- Kedalaman tiap lapisan, dalam stud ke arah depan.
local BACK, EAR, MASK, DETAIL, EYE, FRINGE = -0.2, 0.1, 0.72, 0.8, 0.84, 0.86

local MASKS = {
	{ -84, -58, 84, -58, 80, 4, 44, 30, 14, 34, 0, 58, -14, 34, -44, 30, -80, 4 },
	{ -84, -58, 84, -58, 80, 6, 40, 28, 0, 40, -40, 28, -80, 6 },
	{ -82, -58, 82, -58, 78, 2, 34, 24, -34, 24, -78, 2 },
	{ -82, -58, 82, -58, 84, -10, 60, 26, 0, 38, -60, 26, -84, -10 },
	{ -84, -58, 84, -58, 98, -16, 88, 14, 30, 30, 0, 60, -30, 30, -88, 14, -98, -16 },
	{ -80, -62, 80, -62, 76, 20, 40, 76, 0, 102, -40, 76, -76, 20 },
	{ -82, -58, 82, -58, 80, 0, 34, 28, 0, 62, -34, 28, -80, 0 },
	{ -84, -58, 84, -58, 104, -30, 86, -14, 96, 6, 62, 32, 18, 50, 0, 40, -18, 50, -62, 32, -96, 6, -86, -14, -104, -30 },
	{ -82, -58, 82, -58, 84, 0, 42, 36, 0, 52, -42, 36, -84, 0 },
	{ -78, -62, 78, -62, 72, 0, 40, 40, 0, 72, -40, 40, -72, 0 },
	{ -82, -58, 82, -58, 80, 0, 40, 44, -40, 44, -80, 0 },
	{ -84, -58, 84, -58, 92, 4, 60, 34, 12, 30, 0, 60, -12, 30, -60, 34, -92, 4 },
	{ -84, -58, 84, -58, 94, -10, 80, 22, 20, 38, 0, 58, -20, 38, -80, 22, -94, -10 },
	{ -82, -58, 82, -58, 80, 0, 36, 26, 0, 60, -36, 26, -80, 0 },
	{ -84, -58, 84, -58, 80, 0, 44, 24, 36, 60, -36, 60, -44, 24, -80, 0 },
	{ -80, -58, 80, -58, 76, 2, 34, 34, 0, 62, -34, 34, -76, 2 },
	{ -84, -58, 84, -58, 86, -4, 58, 32, -58, 32, -86, -4 },
	{ -84, -58, 84, -58, 86, -14, 52, 20, 0, 40, -52, 20, -86, -14 },
	{ -84, -58, 84, -58, 88, -20, 58, 18, 0, 34, -58, 18, -88, -20 },
	{ -82, -58, 82, -58, 80, 0, 40, 26, -40, 26, -80, 0 },
}

-- Gigi poni: {kiri, kanan, ujung x, ujung y}
local T1 = { { -82, -46, -72, -28 }, { -46, 0, -20, -40 }, { 0, 46, 24, -36 }, { 46, 82, 72, -28 } }
local T2 = { { -82, -40, -72, -20 }, { -40, 40, -18, -42 }, { 40, 82, 78, -18 } }
local SPIKY = { { -72, -22, -58, -128 }, { -30, 24, -4, -140 }, { 16, 70, 50, -126 } }

local function spikes(pen, k, list, z, depth)
	for _, t in ipairs(list) do
		pen:poly({ t[1], -62, t[2], -62, t[3], t[4] }, k.hair, z, depth)
	end
end
-- Rambut belakang: balok tebal ditambah sudut runcing di kedua sisi.
local function shaggy(pen, k, list)
	pen:rect(0, -28, 136, 116, k.hair, BACK, 1.1)
	pen:mirror(function(p)
		for _, t in ipairs(list or { { -86, 100, -70, -46 }, { -52, 116, -14, -8 }, { -10, 104, 38, 28 } }) do
			p:poly({ 64, t[1], t[2], t[3], 64, t[4] }, k.hair, BACK, 0.5)
		end
	end)
end

-- Bagian khas tiap karakter. back = belakang kepala, ears = telinga (dicerminkan), face = hiasan topeng, top = di depan poni.
local SHAPE = {}
SHAPE[1] = {
	ears = function(p, k)
		p:poly({ 22, -62, 50, -156, 98, -44 }, k.mask, EAR, 0.3)
		p:poly({ 42, -116, 50, -160, 74, -104 }, C.ink, EAR, 0.36)
		p:poly({ 48, -70, 56, -106, 76, -60 }, C.paper, EAR + 0.16, 0.06)
	end,
	face = function(p)
		p:mirror(function(q)
			q:poly({ 82, 2, 44, 8, 14, 34, 44, 30 }, C.paper, DETAIL)
		end)
		p:ellipse(0, 48, 13, 10, C.ink, DETAIL, 0.2)
	end,
}
SHAPE[2] = {
	back = function(p, k)
		p:rect(0, -28, 140, 112, k.hair, BACK, 1.1)
		p:mirror(function(q)
			q:poly({ 60, -60, 120, -68, 168, -20, 174, 90, 146, 70, 138, 130, 112, 92, 96, 138, 74, 60 }, k.hair, BACK - 0.1, 0.5)
		end)
	end,
	ears = function(p, k)
		p:poly({ 18, -66, 62, -142, 96, -40 }, k.mask, EAR, 0.3)
		p:poly({ 42, -72, 62, -116, 80, -58 }, C.rose, EAR + 0.16, 0.06)
	end,
	face = function(p)
		p:ellipse(0, 30, 10, 8, C.rose, DETAIL, 0.16)
		p:mirror(function(q)
			q:line({ 40, 14, 108, 4 }, 4, C.paper, DETAIL)
			q:line({ 40, 22, 104, 28 }, 4, C.paper, DETAIL)
		end)
	end,
	teeth = T2,
}
SHAPE[3] = {
	back = function(p, k)
		shaggy(p, k, { { -96, 128, -132, -64 }, { -76, 148, -70, -36 }, { -44, 130, -6, 12 } })
	end,
	face = function(p)
		p:poly({ -18, 26, 18, 26, -4, 116 }, C.gold, DETAIL + 0.1, 0.3)
		p:poly({ 2, 27, 18, 27, -4, 116 }, hex("E0A800"), DETAIL + 0.26, 0.04)
	end,
	spiky = true,
}
SHAPE[4] = {
	back = function(p, k)
		p:rect(0, -28, 136, 112, k.hair, BACK, 1.1)
		p:poly({ 50, -84, 130, -118, 200, -90, 236, -8, 200, -24, 212, 48, 168, 12, 160, 78, 112, 24, 60, 10 }, k.hair, BACK - 0.1, 0.5)
		p:line({ 96, -60, 150, -50, 190, -14 }, 7, k.hi, BACK + 0.18)
	end,
	ears = function(p, k, s)
		if s > 0 then
			p:poly({ 14, -62, 14, -150, 28, -204, 48, -212, 62, -180, 62, -120, 52, -62 }, k.mask, EAR, 0.3)
			p:poly({ 26, -76, 28, -150, 42, -188, 52, -160, 44, -74 }, C.rose, EAR + 0.16, 0.06)
		else
			p:poly({ 14, -62, 20, -136, 50, -176, 66, -138, 58, -90, 52, -62 }, k.mask, EAR, 0.3)
			p:poly({ 48, -178, 114, -136, 86, -128, 60, -138 }, C.rose, EAR + 0.12, 0.3)
		end
	end,
	face = function(p)
		p:ellipse(0, 28, 10, 7, C.red, DETAIL, 0.16)
		p:mirror(function(q)
			q:ellipse(60, 10, 13, 8, C.rose, DETAIL, 0.08)
		end)
	end,
	teeth = T2,
}
SHAPE[5] = {
	ears = function(p, k)
		p:poly({ 14, -62, 34, -96, 68, -154, 84, -100, 98, -36 }, k.mask, EAR, 0.3)
		p:poly({ 48, -72, 66, -122, 78, -58 }, C.ink, EAR + 0.16, 0.06)
	end,
	face = function(p)
		p:poly({ -20, 6, 20, 6, 0, 58 }, C.paper, DETAIL)
		p:ellipse(0, 50, 13, 10, C.ink, DETAIL, 0.2)
	end,
	spiky = true,
}
SHAPE[6] = {
	back = function(p, k)
		p:rect(0, -20, 164, 120, k.hair, BACK, 1.1)
		p:poly({ -82, 38, 82, 38, 100, 168, -100, 168 }, k.hair, BACK - 0.2, 0.6)
	end,
	face = function(p)
		p:mirror(function(q)
			q:ellipse(36, -42, 13, 7, C.ink, DETAIL, 0.08)
			q:line({ 48, 22, 42, 58 }, 7, C.red, DETAIL)
		end)
		p:ellipse(0, 60, 13, 8, C.red, DETAIL, 0.12)
	end,
	fringe = function(p, k)
		p:rect(0, -82, 170, 40, k.hair, FRINGE, 0.34)
		p:poly({ -85, -102, -50, -118, 50, -118, 85, -102 }, k.hair, FRINGE - 0.4, 1.1)
		p:mirror(function(q)
			q:poly({ 70, -62, 88, -62, 88, 44, 78, 44 }, k.hair, FRINGE - 0.1, 0.3)
		end)
	end,
	mouth = false,
}
SHAPE[7] = {
	back = function(p, k)
		p:poly({ -60, -84, 60, -84, 104, -60, 112, 10, 96, 70, 70, 44, -70, 44, -96, 70, -112, 10, -104, -60 }, k.hair, BACK, 1)
	end,
	ears = function(p, k)
		p:line({ 34, -66, 42, -116, 40, -168 }, 12, C.gold, EAR, 0.16)
		p:line({ 42, -118, 74, -158 }, 10, C.gold, EAR, 0.16)
		p:line({ 41, -140, 20, -172 }, 10, C.gold, EAR, 0.16)
		p:poly({ 62, -58, 100, -92, 132, -90, 116, -56, 78, -38 }, k.mask, EAR - 0.05, 0.26)
		p:poly({ 82, -60, 104, -78, 118, -80, 106, -60 }, C.paper, EAR + 0.1, 0.06)
	end,
	face = function(p)
		p:mirror(function(q)
			q:circle(60, 4, 6, C.paper, DETAIL)
			q:circle(45, 16, 6, C.paper, DETAIL)
		end)
		p:ellipse(0, 50, 14, 11, C.ink, DETAIL, 0.2)
	end,
	teeth = T2,
}
SHAPE[8] = {
	back = function(p, k)
		shaggy(p, k, { { -84, 140, -96, -52 }, { -62, 168, -40, -14 }, { -26, 160, 30, 26 }, { 4, 118, 76, 40 } })
	end,
	ears = function(p)
		p:poly({ 30, -62, 52, -120, 60, -188, 94, -130, 90, -80, 76, -46 }, C.paper, EAR, 0.3)
		p:line({ 48, -106, 92, -100 }, 5, C.ink, EAR + 0.16)
		p:line({ 58, -134, 88, -130 }, 5, C.ink, EAR + 0.16)
	end,
	face = function(p)
		p:mirror(function(q)
			q:line({ 72, -4, 54, 14 }, 7, C.red, DETAIL)
			q:line({ 86, -30, 68, -20 }, 7, C.red, DETAIL)
			q:line({ 10, 30, 4, 38 }, 6, C.ink, DETAIL)
		end)
	end,
	spiky = true,
}
SHAPE[9] = {
	ears = function(p)
		p:circle(68, -92, 31, C.ink, EAR, 0.4)
		p:circle(70, -90, 15, hex("4A4757"), EAR + 0.2)
	end,
	face = function(p)
		p:mirror(function(q)
			q:ellipse(40, -8, 40, 27, C.ink, DETAIL - 0.02, 0.1, 0.45)
		end)
		p:ellipse(0, 36, 14, 10, C.ink, DETAIL, 0.2)
	end,
}
SHAPE[10] = {
	back = function(p, k)
		p:poly({ -34, -118, 34, -118, 126, -104, 166, -30, 150, 66, 72, 150, -72, 150, -150, 66, -166, -30, -126, -104 }, hex("8E2C6E"), BACK - 0.2, 0.3)
		p:poly({ -60, -94, 60, -94, 122, -64, 134, 10, 74, 112, -74, 112, -134, 10, -122, -64 }, C.gold, BACK, 0.2)
		p:rect(0, -26, 140, 116, k.hair, BACK + 0.1, 1.1)
		p:mirror(function(q)
			q:line({ 82, -20, 128, -20 }, 8, C.ink, BACK + 0.12)
			q:line({ 82, 16, 130, 16 }, 8, C.ink, BACK + 0.12)
			q:line({ 78, 52, 112, 52 }, 8, C.ink, BACK + 0.12)
		end)
	end,
	face = function(p)
		for _, d in ipairs({ { 0, -40 }, { -13, -26 }, { 13, -26 }, { 0, -12 }, { -10, 4 }, { 10, 4 }, { 0, 18 } }) do
			p:rect(d[1], d[2], 11, 11, C.gold, DETAIL, 0.06, math.pi / 4)
		end
		p:line({ 0, 66, 0, 84, -9, 95 }, 5, C.red, DETAIL + 0.06)
		p:line({ 0, 84, 9, 95 }, 5, C.red, DETAIL + 0.06)
	end,
	mouth = false,
}
SHAPE[11] = {
	ears = function(p, k)
		p:circle(94, -14, 32, k.mask, EAR, 0.3)
		p:circle(96, -12, 19, C.blush, EAR + 0.16)
	end,
	face = function(p)
		p:ellipse(0, 40, 36, 27, C.blush, DETAIL, 0.24)
		p:mirror(function(q)
			q:ellipse(8, 32, 4, 6, C.ink, DETAIL + 0.12, 0.06)
		end)
	end,
	spiky = true,
}
SHAPE[12] = {
	ears = function(p, k)
		p:circle(64, -96, 36, k.mask, EAR, 0.3)
		p:circle(66, -92, 19, C.paper, EAR + 0.16)
	end,
	face = function(p)
		p:mirror(function(q)
			q:poly({ 92, 6, 40, 14, 12, 28, 60, 34 }, C.paper, DETAIL)
			q:line({ 92, -28, 68, -20 }, 9, C.ink, DETAIL)
			q:line({ 92, 0, 66, 4 }, 9, C.ink, DETAIL)
		end)
		p:poly({ -9, -58, 9, -58, 0, -26 }, C.ink, DETAIL)
		p:ellipse(0, 28, 14, 10, C.ink, DETAIL, 0.2)
	end,
	spiky = true,
}
SHAPE[13] = {
	ears = function(p, k)
		p:poly({ 26, -66, 52, -134, 92, -108, 94, -46 }, k.hair, EAR, 0.3)
		p:poly({ 46, -78, 58, -112, 78, -98, 80, -62 }, C.ink, EAR + 0.16, 0.06)
	end,
	face = function(p)
		p:mirror(function(q)
			q:poly({ 88, -36, 0, -22, 0, 2, 44, 24, 92, 12 }, C.ink, DETAIL - 0.02)
		end)
		p:rect(0, -26, 14, 62, C.grey, DETAIL + 0.02)
		p:ellipse(0, 46, 13, 10, C.ink, DETAIL, 0.2)
	end,
	spiky = true,
}
SHAPE[14] = {
	ears = function(p, k)
		p:circle(80, -98, 47, k.mask, EAR, 0.24)
		p:circle(82, -96, 29, C.rose, EAR + 0.13)
	end,
	face = function(p)
		p:ellipse(0, 48, 11, 9, C.red, DETAIL, 0.2)
		p:mirror(function(q)
			q:ellipse(56, 12, 12, 8, C.rose, DETAIL, 0.08)
		end)
	end,
	top = function(p)
		p:rect(0, -80, 172, 14, C.ink, FRINGE + 0.2, 0.1)
		p:mirror(function(q)
			q:circle(31, -82, 26, C.teal, FRINGE + 0.26, 0.14)
			q:circle(31, -82, 15, C.ink, FRINGE + 0.34, 0.04)
		end)
	end,
}
SHAPE[15] = {
	ears = function(p, k)
		p:poly({ 44, -84, 84, -82, 106, -104, 108, -160, 134, -120, 136, -76, 110, -46, 78, -36 }, C.paper, EAR, 0.34)
		p:poly({ 70, -30, 100, -32, 124, -10, 100, 0, 70, -8 }, k.mask, EAR + 0.1, 0.24)
	end,
	face = function(p)
		p:poly({ -38, 30, 38, 30, 34, 60, -34, 60 }, hex("C98A7A"), DETAIL, 0.16)
		p:poly({ -16, -58, 16, -58, 0, -20 }, C.paper, DETAIL)
		p:mirror(function(q)
			q:ellipse(14, 44, 6, 7, C.ink, DETAIL + 0.1, 0.06)
			q:rect(14, 66, 6, 18, C.gold, DETAIL + 0.12, 0.08)
		end)
		p:rect(0, 76, 34, 6, C.gold, DETAIL + 0.12, 0.08)
	end,
	spiky = true,
}
SHAPE[16] = {
	back = function(p, k)
		p:rect(0, -24, 150, 110, k.hair, BACK, 1)
		for _, b in ipairs({ { 86, 44, 34 }, { 98, 4, 36 }, { 84, -44, 40 }, { 46, -84, 42 } }) do
			p:mirror(function(q)
				q:ellipse(b[1], b[2], b[3], b[3], k.hair, BACK, 1.1)
			end)
		end
		p:ellipse(0, -98, 44, 40, k.hair, BACK, 1.2)
	end,
	ears = function(p)
		p:circle(100, -34, 44, C.gold, EAR + 0.35, 0.4)
		p:circle(102, -30, 28, hex("B98A00"), EAR + 0.56, 0.06)
		p:circle(103, -28, 16, C.gold, EAR + 0.6, 0.06)
	end,
	face = function(p)
		p:ellipse(0, 48, 10, 7, C.rose, DETAIL, 0.16)
		p:line({ 0, 52, 0, 62 }, 4, C.rose, DETAIL)
	end,
	fringe = function(p, k)
		for _, b in ipairs({ { -58, -66, 26 }, { 58, -66, 26 }, { -22, -78, 31 }, { 24, -78, 31 }, { 0, -96, 30 } }) do
			p:ellipse(b[1], b[2], b[3], b[3], k.hair, FRINGE - 0.1, 0.7)
		end
		p:poly({ 52, -100, 92, -124, 100, -78, 72, -82, 50, -64 }, C.red, FRINGE + 0.3, 0.12)
	end,
}
SHAPE[17] = {
	back = function(p, k)
		shaggy(p, k)
		p:poly({ -26, -80, -10, -150, 22, -182, 58, -194, 42, -150, 58, -80 }, k.mask, BACK, 0.3)
	end,
	ears = function(p, k)
		p:poly({ 66, -34, 150, -66, 128, 6, 72, 26 }, k.mask, EAR, 0.24)
		p:poly({ 78, -20, 126, -40, 112, 0, 78, 14 }, k.sh, EAR + 0.13, 0.06)
	end,
	face = function(p)
		p:rect(0, 18, 118, 10, C.white, DETAIL)
		for i = -2, 2 do
			p:poly({ i * 23 - 12, 22, i * 23 + 12, 22, i * 23, 44 }, C.white, DETAIL)
		end
		p:rect(0, 12, 122, 5, C.ink, DETAIL + 0.04)
	end,
	spiky = true,
}
SHAPE[18] = {
	back = function(p, k)
		p:rect(0, -4, 140, 160, k.hair, BACK, 1.1)
		for i = 0, 6 do
			local a = math.pi * (1.14 + i * 0.12)
			local x, y = math.cos(a), math.sin(a)
			local q = p:at(0, 0, a)
			q:poly({ 40, -8, 110, -26, 184, -28, 206, 0, 184, 28, 110, 26, 40, 8 }, if i % 2 == 0 then hex("0C6561") else hex("12857F"), BACK - 0.45 - (i % 2) * 0.08, 0.08)
			p:circle(x * 180, y * 180, 20, C.gold, BACK - 0.38)
			p:circle(x * 183, y * 183, 11, C.red, BACK - 0.34)
			p:circle(x * 180, y * 180, 20, C.gold, BACK - 0.6)
			p:circle(x * 183, y * 183, 11, C.red, BACK - 0.64)
		end
	end,
	face = function(p)
		p:poly({ -15, 20, 15, 20, 0, 74 }, C.gold, DETAIL + 0.06, 0.2)
		p:mirror(function(q)
			q:line({ 84, -36, 54, -46, 20, -40 }, 7, C.gold, DETAIL)
			q:circle(74, 4, 6, C.gold, DETAIL)
		end)
	end,
	top = function(p)
		for _, a in ipairs({ -0.42, 0, 0.42 }) do
			local q = p:at(0, -106, a)
			q:line({ 0, 6, 0, -34 }, 5, C.teal, 0.4)
			q:ellipse(0, -42, 11, 13, C.gold, 0.4, 0.2)
		end
	end,
}
SHAPE[19] = {
	back = function(p, k)
		p:rect(0, -28, 136, 112, k.hair, BACK, 1.1)
		p:poly({ -10, -92, -60, -164, -130, -156, -168, -60, -146, -62, -148, 0, -118, -40, -104, -4, -60, -60 }, k.hair, BACK - 0.05, 0.5)
		p:mirror(function(q)
			q:poly({ 60, 80, 120, 62, 170, 20, 214, -52, 200, 0, 222, -8, 184, 42, 204, 44, 140, 98, 74, 112 }, C.paper, BACK - 0.5, 0.12)
			q:line({ 98, 86, 150, 54, 184, 6 }, 6, hex("CFC2C8"), BACK - 0.42)
			q:line({ 98, 86, 150, 54, 184, 6 }, 6, hex("CFC2C8"), BACK - 0.58)
		end)
	end,
	face = function(p)
		p:poly({ -34, 14, 0, -34, 34, 14, 0, 6 }, C.ink, DETAIL)
		p:poly({ -26, 18, 0, 8, 26, 18, 0, 36 }, C.orange, DETAIL + 0.06, 0.24)
		p:mirror(function(q)
			q:line({ 86, -14, 62, 8 }, 6, C.red, DETAIL)
		end)
	end,
	top = function(p)
		p:poly({ -34, -98, -38, -132, -18, -114, 0, -142, 18, -114, 38, -132, 34, -98 }, C.gold, FRINGE + 0.1, 0.14)
		p:circle(0, -110, 7, C.red, FRINGE + 0.2)
		p:poly({ -70, -96, -108, -118, -100, -88, -120, -64, -58, -62 }, C.paper, FRINGE + 0.1, 0.12)
	end,
	teeth = T2,
}
SHAPE[20] = {
	ears = function(p)
		p:poly({ 58, -58, 96, -62, 122, -24, 120, 30, 98, 58, 80, 34, 70, -12 }, hex("8F5A2B"), EAR + 0.25, 0.3)
	end,
	face = function(p)
		p:poly({ -14, -58, 14, -58, 20, 10, -20, 10 }, C.paper, DETAIL)
		p:ellipse(0, 40, 38, 24, C.paper, DETAIL, 0.26)
		p:ellipse(0, 26, 15, 11, C.ink, DETAIL + 0.1, 0.2)
		p:line({ 0, 36, 0, 52 }, 5, C.ink, DETAIL + 0.12)
	end,
	top = function(p)
		local hat = hex("4A3B32")
		p:poly({ -126, -62, -70, -88, 70, -88, 126, -62, 70, -54, -70, -54 }, hat, FRINGE - 0.45, 1.7)
		p:poly({ -60, -84, -56, -140, -24, -150, 0, -136, 24, -150, 56, -140, 60, -84 }, hat, FRINGE - 0.55, 1.1)
		p:rect(0, -92, 122, 18, C.red, FRINGE - 0.55, 1.2)
	end,
}

-- Rakit kepala. Hasilnya Model dengan PrimaryPart di pusat wajah, menghadap sumbu -Z.
-- fine = versi halus untuk potret di layar. Tanpa itu, jumlah part dihemat untuk HP.
function Kepala.build(look, scale, fine)
	local k, sh = Kepala.LOOK[look], SHAPE[look]
	local model = Instance.new("Model")
	model.Name = "Kepala"
	local core = Paper.block(model, Vector3.new(1.6, 1.4, 0.9), CFrame.new(0, 0, 0), k.hair)
	core.Name = "Inti"
	model.PrimaryPart = core
	local pen = Paper.pen(model, CFrame.new(), Kepala.SCALE)

	if sh.back then
		sh.back(pen, k)
	else
		shaggy(pen, k)
	end
	if sh.ears then
		pen:mirror(function(p, s)
			sh.ears(p, k, s)
		end)
	end
	-- Wajah
	pen:rect(0, -12, 150, 82, C.skin, 0.5, 0.36)
	pen:poly({ -75, 28, 75, 28, 40, 72, 0, 98, -40, 72 }, C.skin, 0.5, 0.36)
	if fine then
		pen:poly({ 75, 28, 40, 72, 0, 98, 30, 60 }, C.blush, 0.69, 0.03)
	end
	if sh.mouth ~= false then
		pen:line({ -24, 64, 4, 69, 32, 54 }, 6, C.ink, 0.71, 0.04)
	end
	-- Topeng, dengan tepi gelap di belakangnya
	if fine then
		local edge = {}
		for i = 1, #MASKS[look], 2 do
			edge[i], edge[i + 1] = MASKS[look][i] * 1.06, MASKS[look][i + 1] * 1.06 + 1
		end
		pen:poly(edge, C.ink, MASK - 0.05, 0.06)
	end
	pen:poly(MASKS[look], k.mask, MASK, 0.08)
	if sh.face then
		sh.face(pen, k)
	end
	-- Mata miring berkelopak tebal
	pen:mirror(function(p)
		local e = p:at(38, -12)
		e:poly({ -24, 8, -6, -14, 34, -20, 18, 11 }, C.white, EYE - 0.02, 0.05)
		e:circle(6, -4, 12, k.eye, EYE + 0.01, 0.05)
		e:circle(6, -4, 6, C.ink, EYE + 0.03, 0.05)
		e:line({ -26, 7, -8, -16, 38, -25 }, 9, C.ink, EYE + 0.02, 0.06)
	end)
	-- Poni
	if sh.fringe then
		sh.fringe(pen, k)
	else
		pen:rect(0, -76, 166, 30, k.hair, FRINGE - 0.42, 1.24)
		pen:poly({ -83, -90, -42, -114, 36, -115, 83, -90 }, k.hair, FRINGE - 0.42, 1.24)
		spikes(pen, k, sh.teeth or T1, FRINGE, 0.3)
		if sh.spiky then
			spikes(pen, k, SPIKY, FRINGE - 0.42, 0.7)
		end
		pen:line({ -50, -90, -18, -99, 26, -98 }, 7, k.hi, FRINGE + 0.2, 0.04)
	end
	if sh.top then
		sh.top(pen, k)
	end
	if scale and scale ~= 1 then
		model:ScaleTo(scale)
	end
	return model
end

return Kepala
