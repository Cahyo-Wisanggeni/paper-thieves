-- Kota kertas. Dirakit sekali saat build (tools/build) sehingga langsung terlihat di Studio.
-- Bila folder Arena atau Lobby dihapus, server merakitnya lagi saat permainan mulai.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local Paper = require(Shared:WaitForChild("Paper"))
local Badan = require(Shared:WaitForChild("Badan"))
local C = Theme.C
local S = Config.SKALA

local Peta = {}
local WALL_H = 10
local HX, HZ = D.BX / S, D.BY / S

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function seed(n)
	local v = math.sin(n * 127.1) * 43758.5453
	return v - math.floor(v)
end
local function solid(p)
	p.CanCollide, p.CanQuery = true, true
	return p
end
-- Pena mendatar: sumbu gambar x = timur, y = selatan, menghadap ke atas.
local function floorPen(parent, center, y)
	return Paper.pen(parent, CFrame.fromMatrix(center + Vector3.new(0, y, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, -1, 0)), 1)
end
local function glow(part, color, range, power)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, range, power
	l.Parent = part
	return l
end
local function barrier(parent, size, pos)
	local p = solid(Paper.block(parent, size, CFrame.new(pos), C.ink))
	p.Transparency = 1
	p.Name = "Batas"
	p.CanQuery = false
	return p
end

local function lamp(parent, pos)
	local m = Instance.new("Model")
	m.Name = "Lampu"
	local post = Paper.block(m, Vector3.new(0.5, 13, 0.5), CFrame.new(pos + Vector3.new(0, 6.5, 0)), C.ink)
	Paper.block(m, Vector3.new(1.8, 0.4, 1.8), CFrame.new(pos + Vector3.new(0, 0.2, 0)), C.ink)
	local pen = Paper.pen(m, CFrame.new(pos + Vector3.new(0, 13.4, 0)), 1)
	pen:poly({ -1.1, -1.2, 1.1, -1.2, 2.1, 1.3, -2.1, 1.3 }, C.ink, 0, 1.3)
	pen:poly({ -0.9, -0.9, 0.9, -0.9, 1.7, 1, -1.7, 1 }, C.gold, 0, 1.4)
	local bulb = Paper.block(m, Vector3.new(2.6, 0.3, 1.2), CFrame.new(pos + Vector3.new(0, 12.1, 0)), C.gold)
	bulb.Name = "Bohlam"
	bulb.Material = Enum.Material.Neon
	glow(bulb, Color3.fromRGB(255, 214, 120), 30, 1.1)
	m.PrimaryPart = post
	m.Parent = parent
end

local function tree(parent, pos, s, color)
	local pen = Paper.pen(parent, CFrame.new(pos) * CFrame.Angles(0, seed(pos.X + pos.Z) * 3, 0), s)
	pen:rect(0, -1.2, 0.7, 2.4, C.ink, 0, 0.5)
	for i = 0, 2 do
		pen:poly({ -2.6 + i * 0.5, -2 - i * 1.7, 2.6 - i * 0.5, -2 - i * 1.7, 0, -5 - i * 1.7 }, if i % 2 == 0 then color else C.paper, i * 0.06, 0.6 - i * 0.1)
	end
end

-- Siluet gedung dengan garis tepi putih seperti stiker.
local function building(parent, cf, w, h, n)
	local tone = ({ C.ink, C.mid, C.deep })[n % 3 + 1]
	Paper.block(parent, Vector3.new(w + 1.4, h + 0.9, 0.6), cf * CFrame.new(0, h / 2 + 0.2, 1), C.paper)
	Paper.block(parent, Vector3.new(w, h, 1.6), cf * CFrame.new(0, h / 2, 0), tone)
	local kind = n % 4
	local top = Paper.pen(parent, cf * CFrame.new(0, h, 0), 1)
	if kind == 0 then
		top:poly({ -w / 2 - 0.7, 0, w / 2 + 0.7, 0, 0, -w * 0.62 - 1 }, C.paper, -1, 0.6)
		top:poly({ -w / 2, 0, w / 2, 0, 0, -w * 0.62 }, tone, 0, 1.6)
	elseif kind == 1 then
		top:rect(w * 0.18, -2, w * 0.4 + 1.2, 5, C.paper, -1, 0.6)
		top:rect(w * 0.18, -1.6, w * 0.4, 4.4, tone, 0, 1.6)
	elseif kind == 2 then
		top:rect(0, -3, 0.5, 6, C.ink, 0, 0.5)
		top:poly({ 0, -6, 3.4, -5, 0, -4 }, C.red, 0, 0.3)
	end
	local cols, rows = math.max(1, w // 5), math.max(1, h // 8)
	for x = 1, cols do
		for y = 1, rows do
			if seed(n * 13 + x * 7 + y * 3) > 0.45 then
				local win = Paper.block(parent, Vector3.new(2, 2.8, 0.2), cf * CFrame.new((x - (cols + 1) / 2) * 4.6, y * 7.4 - 2.6, -0.86), if seed(n + x + y * 5) > 0.75 then C.rose else C.gold)
				win.Material = Enum.Material.Neon
				win.Name = "Jendela"
			end
		end
	end
end
local function skyline(parent, center, hx, hz, gap)
	local n = 0
	local function side(from, to, look)
		local len = (to - from).Magnitude
		local d, at = (to - from).Unit, 0
		while at < len do
			n += 1
			local w, h = 13 + seed(n) * 12, 24 + seed(n + 40) * 40
			local pos = from + d * (at + w / 2) - look * (seed(n + 9) * 7)
			building(parent, CFrame.lookAt(pos, pos + look), w, h, n)
			at += w + 1.5
		end
	end
	local a, b = hx + gap, hz + gap
	side(center + Vector3.new(-a, 0, -b), center + Vector3.new(a, 0, -b), Vector3.new(0, 0, 1))
	side(center + Vector3.new(-a, 0, b), center + Vector3.new(a, 0, b), Vector3.new(0, 0, -1))
	side(center + Vector3.new(-a, 0, -b), center + Vector3.new(-a, 0, b), Vector3.new(1, 0, 0))
	side(center + Vector3.new(a, 0, -b), center + Vector3.new(a, 0, b), Vector3.new(-1, 0, 0))
end

-- Lantai merah dengan pancaran sinar, dibatasi persegi.
local function rays(parent, center, hx, hz, n, y)
	local pen = floorPen(parent, center, y)
	local function edge(a)
		local c, s = math.cos(a), math.sin(a)
		local k = math.min(hx / math.max(math.abs(c), 1e-6), hz / math.max(math.abs(s), 1e-6))
		return c * k, s * k
	end
	local corner = math.atan2(hz, hx)
	for i = 0, n - 1, 2 do
		local a, b = i / n * math.pi * 2 + 0.05, (i + 1) / n * math.pi * 2 + 0.05
		local pts = { 0, 0 }
		local x, z = edge(a)
		table.insert(pts, x)
		table.insert(pts, z)
		for _, q in ipairs({ corner, math.pi - corner, math.pi + corner, math.pi * 2 - corner }) do
			if q > a and q < b then
				x, z = edge(q)
				table.insert(pts, x)
				table.insert(pts, z)
			end
		end
		x, z = edge(b)
		table.insert(pts, x)
		table.insert(pts, z)
		pen:poly(pts, C.ray, 0, 0.1)
	end
end
-- Tepi sobek: gerigi putih di sekeliling lantai.
local function torn(parent, center, hx, hz, y, n0)
	local pen = floorPen(parent, center, y)
	local function run(ax, az, bx, bz, ox, oz)
		local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local n = math.floor(len / 9)
		for i = 0, n - 1 do
			local k0, k1 = i / n, (i + 1) / n
			local r = 1.2 + seed(n0 + i + ax) * 2
			local m = k0 + (k1 - k0) * (0.3 + seed(i * 3 + n0) * 0.4)
			pen:poly({
				ax + (bx - ax) * k0,
				az + (bz - az) * k0,
				ax + (bx - ax) * m + ox * r,
				az + (bz - az) * m + oz * r,
				ax + (bx - ax) * k1,
				az + (bz - az) * k1,
			}, C.paper, 0, 0.5)
		end
	end
	run(-hx, -hz, hx, -hz, 0, -1)
	run(hx, -hz, hx, hz, 1, 0)
	run(hx, hz, -hx, hz, 0, 1)
	run(-hx, hz, -hx, -hz, -1, 0)
end

-- ---------- Galeri ----------
local function gallery(parent, g)
	local f = Instance.new("Model")
	f.Name = "Galeri" .. g.i
	f:SetAttribute("Nomor", g.i)
	local w, h = D.GW / S, D.GH / S
	local at = Config.toWorld(g.x, g.y)
	local base = solid(Paper.block(f, Vector3.new(w, 0.5, h), CFrame.new(at + Vector3.new(0, -0.05, 0)), C.paper))
	base.Name = "Lantai"
	f.PrimaryPart = base
	solid(Paper.block(f, Vector3.new(w + 2.4, 0.4, h + 2.4), CFrame.new(at + Vector3.new(0, -0.1, 0)), C.white))
	torn(f, at, w / 2 + 1.1, h / 2 + 1.1, -0.15, g.i * 17)

	for _, q in ipairs(D.WALLS) do
		if q.g == g.i then
			local sx, sz = (q.x1 - q.x0) / S, (q.y1 - q.y0) / S
			local c = Config.toWorld((q.x0 + q.x1) / 2, (q.y0 + q.y1) / 2)
			local wall = solid(Paper.block(f, Vector3.new(sx, WALL_H, sz), CFrame.new(c + Vector3.new(0, WALL_H / 2, 0)), C.ink))
			wall.Name, wall.CastShadow = "Dinding", true
			local horiz = q.s == "N" or q.s == "S"
			local cap = Paper.block(f, Vector3.new(sx + 0.5, 0.5, sz + 0.5), CFrame.new(c + Vector3.new(0, WALL_H + 0.2, 0)), C.paper)
			cap.Name = "Lis"
			-- Kertas dinding di sisi dalam
			local inn = (if q.s == "N" or q.s == "W" then 1 else -1) * 0.95
			local paper = Paper.block(
				f,
				if horiz then Vector3.new(sx, WALL_H - 2.4, 0.12) else Vector3.new(0.12, WALL_H - 2.4, sz),
				CFrame.new(c + (if horiz then Vector3.new(0, WALL_H / 2 + 0.7, inn) else Vector3.new(inn, WALL_H / 2 + 0.7, 0))),
				C.paper
			)
			paper.Name = "Kertas"
			local band = Paper.block(f, if horiz then Vector3.new(sx, 0.3, 0.2) else Vector3.new(0.2, 0.3, sz), CFrame.new(c + (if horiz then Vector3.new(0, 1.8, inn) else Vector3.new(inn, 1.8, 0))), C.paper)
			band.Name = "Lis"
			-- Poster di sisi luar dinding panjang
			local len = math.max(sx, sz)
			for n = 1, math.floor(len / 17) do
				local r = seed(g.i * 31 + n * 7 + c.X + c.Z)
				local along = (n - 0.5) / math.floor(len / 17) * len - len / 2 + (r - 0.5) * 5
				local side = if q.s == "N" or q.s == "W" then -1 else 1
				local at2 = c + (if horiz then Vector3.new(along, 5.2 + r, side * 0.96) else Vector3.new(side * 0.96, 5.2 + r, along))
				local pen = Paper.pen(f, CFrame.lookAt(at2, at2 + (if horiz then Vector3.new(0, 0, side) else Vector3.new(side, 0, 0))) * CFrame.Angles(0, 0, (r - 0.5) * 0.3), 1)
				local tone = if n % 2 == 0 then C.red else C.paper
				pen:rect(0, 0, 3.4, 4.6, tone, 0, 0.1)
				pen:rect(0, -0.3, 1.5, 1.5, if n % 2 == 0 then C.paper else C.red, 0.06, 0.08, math.pi / 4)
				pen:rect(0, 1.6, 2.4, 0.35, C.ink, 0.06, 0.08)
			end
		end
	end
	-- Ambang pintu dan jendela
	for kind, d in pairs({ Pintu = g.door, Jendela = g.win }) do
		local horiz = d.s == "N" or d.s == "S"
		local out = if d.s == "N" or d.s == "W" then -1 else 1
		local x = if horiz then g.x + d.o else g.x + out * (D.GW / 2 - D.WALL / 2)
		local y = if horiz then g.y + out * (D.GH / 2 - D.WALL / 2) else g.y + d.o
		local pos = Config.toWorld(x, y)
		local dir = if horiz then Vector3.new(0, 0, out) else Vector3.new(out, 0, 0)
		local cf = CFrame.lookAt(pos, pos + dir)
		local lintel = solid(Paper.block(f, Vector3.new(d.w / S, if kind == "Pintu" then 1.8 else 1.4, 1.8), cf * CFrame.new(0, WALL_H - (if kind == "Pintu" then 0.9 else 0.7), 0), C.ink))
		lintel.Name = "Ambang"
		local cap = Paper.block(f, Vector3.new(d.w / S, 0.5, 2.3), cf * CFrame.new(0, WALL_H + 0.2, 0), C.paper)
		cap.Name = "Lis"
		if kind == "Pintu" then
			-- Papan nama dan keset di pintu
			local board = Paper.block(f, Vector3.new(9, 3.4, 0.4), cf * CFrame.new(0, WALL_H + 1.5, -1.2) * CFrame.Angles(0, 0, 0.03), C.paper)
			board.Name = "PapanTepi"
			local sign = Paper.block(f, Vector3.new(8.4, 2.8, 0.5), cf * CFrame.new(0, WALL_H + 1.5, -1.25) * CFrame.Angles(0, 0, 0.03), C.ink)
			sign.Name = "Papan"
			Paper.label(sign, Enum.NormalId.Front, "GALERI " .. g.i, { color = C.paper })
			local mat = Paper.block(f, Vector3.new(10.4, 0.12, 8.6), cf * CFrame.new(0, 0.24, 0), C.ink)
			mat.Name = "Keset"
			local arrow = floorPen(f, pos, 0.33)
			local p = arrow:at(0, 0, math.atan2(dir.X, -dir.Z) + math.pi)
			for i = 0, 1 do
				p:poly({ -2, 1 - i * 2.6, 0, -1 - i * 2.6, 2, 1 - i * 2.6, 2, 2 - i * 2.6, 0, 0 - i * 2.6, -2, 2 - i * 2.6 }, C.paper, 0, 0.06)
			end
		else
			-- Tirai sobek di jendela
			local pen = Paper.pen(f, cf * CFrame.new(0, WALL_H - 1.4, 0), 1)
			for i = -2, 2 do
				pen:poly({ i * 1.8 - 0.9, 0, i * 1.8 + 0.9, 0, i * 1.8 + (seed(i + g.i) - 0.5), 1.4 + seed(i * 3 + g.i) * 1.6 }, if i % 2 == 0 then C.red else C.paper, 0, 0.1)
			end
		end
	end
	-- Tanda slot pajangan
	local pen = floorPen(f, Vector3.zero, 0.24)
	for s = 1, D.SLOTS do
		local x, y = D.slotPos(g.i, s)
		x, y = x / S, y / S
		for _, q in ipairs({ { 0, -1.6, 5.6, 0.25 }, { 0, 1.6, 5.6, 0.25 }, { -2.7, 0, 0.25, 3.2 }, { 2.7, 0, 0.25, 3.2 } }) do
			local m = pen:rect(x + q[1], y + q[2], q[3], q[4], C.grey, 0, 0.06)
			m.Name = "Slot" .. s
		end
	end
	local hx, hy = D.homePos(g.i)
	local home = floorPen(f, Config.toWorld(hx, hy), 0.24)
	home:star(0, 0, 5, 1.5, 3.4, C.ink, 0, 0.06, -math.pi / 2)
	home:circle(0, 0, 1.7, C.ink, 0, 0.06)
	f.Parent = parent
end

-- ---------- Balai lelang ----------
local function auction(parent)
	local f = Instance.new("Model")
	f.Name = "BalaiLelang"
	local o = Vector3.zero
	local w, b = floorPen(f, o, 0.12), floorPen(f, o, 0.18)
	w:star(0, 0, 22, 27, 33.5, C.paper, 0, 0.12)
	w:circle(0, 0, 28, C.paper, 0, 0.12)
	b:star(0, 0, 22, 25.4, 31, C.ink, 0, 0.12)
	b:circle(0, 0, 26, C.ink, 0, 0.12)
	local st = floorPen(f, o, 0.25)
	st:star(0, 0, 5, 10.4, 25.4, C.paper, 0, 0.08, -math.pi / 2)
	st:star(0, 0, 5, 9.6, 23.6, C.red, 0.06, 0.08, -math.pi / 2)
	st:circle(0, 0, 9.6, C.red, 0.06, 0.08)
	-- Rel berputar: titik emas di lingkaran
	st:circle(0, 0, 15.6, C.ink, 0.1, 0.06)
	st:circle(0, 0, 12, C.red, 0.13, 0.06)
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		st:rect(math.cos(a) * D.RING / S, math.sin(a) * D.RING / S, 1.5, 0.35, C.gold, 0.15, 0.06, a + math.pi / 2)
	end
	-- Podium juru lelang. Jari-jarinya sama dengan rintangan di mesin permainan.
	local r = D.PODIUM / S
	local function drum(rad, h, y, color)
		local p = solid(Paper.block(f, Vector3.new(h, rad * 2, rad * 2), CFrame.new(0, y + h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), color))
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	drum(r, 2.6, 0.2, C.ink)
	drum(r + 0.3, 0.5, 2.6, C.gold)
	drum(r - 1, 1.4, 3, C.red)
	drum(r - 0.8, 0.3, 4.3, C.paper)
	for i = 0, 1 do
		local pen = Paper.pen(f, CFrame.new(0, 8.4, 0) * CFrame.Angles(0, i * math.pi, 0), 1)
		pen:rect(0.9, -1.4, 4.6, 2.4, C.gold, 0.05, 1.1, -0.5)
		pen:rect(-0.6, 1.2, 0.8, 5, C.ink, 0, 0.8, -0.5)
	end
	-- Papan nama besar
	for i = 0, 1 do
		local cf = CFrame.Angles(0, i * math.pi, 0) * CFrame.new(0, 14.6, 0)
		Paper.block(f, Vector3.new(17, 5, 0.5), cf * CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, 0.05), C.paper)
		local s = Paper.block(f, Vector3.new(16, 4, 0.8), cf * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, 0, 0.05), C.red)
		Paper.label(s, Enum.NormalId.Front, "BALAI LELANG", { color = C.paper })
	end
	for _, x in ipairs({ -6.5, 6.5 }) do
		Paper.block(f, Vector3.new(0.4, 12.4, 0.4), CFrame.new(x * 0.45, 8.4, 0) * CFrame.Angles(0, 0, -x * 0.02), C.ink)
	end
	-- Zebra cross ke empat arah
	local z = floorPen(f, o, 0.1)
	for i = -3, 3 do
		z:rect(i * 2.6, -42.4, 1.5, 7.6, C.paper, 0, 0.08)
		z:rect(i * 2.6, 42.4, 1.5, 7.6, C.paper, 0, 0.08)
		z:rect(-47, i * 2.6, 10, 1.5, C.paper, 0, 0.08)
		z:rect(47, i * 2.6, 10, 1.5, C.paper, 0, 0.08)
	end
	f.Parent = parent
end

local LAMPS = { { -420, -400 }, { 420, -400 }, { -420, 400 }, { 420, 400 }, { -420, -1010 }, { 420, -1010 }, { -420, 1010 }, { 420, 1010 }, { -1230, -370 }, { 1230, -370 }, { -1230, 370 }, { 1230, 370 } }

local function arena(ws)
	local f = folder(ws, "Arena")
	local ground = solid(Paper.block(f, Vector3.new(HX * 2, 4, HZ * 2), CFrame.new(0, -2, 0), C.red))
	ground.Name = "Tanah"
	Paper.block(f, Vector3.new(HX * 2 + 5, 3, HZ * 2 + 5), CFrame.new(0, -2.8, 0), C.paper)
	torn(f, Vector3.zero, HX + 2.4, HZ + 2.4, -1.5, 5)
	rays(f, Vector3.zero, HX, HZ, 28, 0.02)
	auction(f)
	local gs = folder(f, "Galeri")
	for _, g in ipairs(D.GALLERIES) do
		gallery(gs, g)
	end
	local deco = folder(f, "Hiasan")
	for _, l in ipairs(LAMPS) do
		lamp(deco, Config.toWorld(l[1], l[2]))
	end
	local scraps = floorPen(deco, Vector3.zero, 0.1)
	local tones = { C.ink, C.paper, C.rose, C.deep }
	for i = 1, 110 do
		local x, y = (seed(i) - 0.5) * 2 * D.BX, (seed(i + 500) - 0.5) * 2 * D.BY
		if D.inGallery(x, y, 40) == 0 and D.dist(x, y, 0, 0) > 345 then
			local s = 0.5 + seed(i + 30) * 1.1
			scraps:at(x / S, y / S, seed(i + 90) * 6):poly({ -s, -s * 0.5, s * 0.8, -s * 0.7, s * 0.2, s * 0.8 }, tones[i % 4 + 1], 0, 0.06)
		end
	end
	for i, t in ipairs({ { -1180, -330 }, { -1200, 330 }, { 1200, -330 }, { 1180, 330 }, { -430, -900 }, { 430, 900 }, { -430, 860 }, { 430, -860 }, { -1215, -60 }, { 1215, 60 } }) do
		tree(deco, Config.toWorld(t[1], t[2]), 0.9 + seed(i) * 0.4, if i % 2 == 0 then C.deep else C.ink)
	end
	local sky = folder(f, "Kota")
	skyline(sky, Vector3.new(0, -3, 0), HX, HZ, 10)
	-- Bulan kertas yang digantung
	local moon = Paper.pen(sky, CFrame.lookAt(Vector3.new(-70, 92, -190), Vector3.new(0, 20, 0)), 1)
	moon:circle(0, 0, 27, C.white, 0, 1)
	moon:circle(0, 0, 25, C.paper, 0.6, 1)
	moon:circle(8, -6, 5, Color3.fromHex("D9CDD2"), 1.1, 0.2)
	moon:circle(-9, 7, 3.4, Color3.fromHex("D9CDD2"), 1.1, 0.2)
	moon:rect(0, -76, 0.4, 100, C.paper, 0, 0.3)
	barrier(f, Vector3.new(HX * 2 + 8, 60, 4), Vector3.new(0, 28, -HZ - 2))
	barrier(f, Vector3.new(HX * 2 + 8, 60, 4), Vector3.new(0, 28, HZ + 2))
	barrier(f, Vector3.new(4, 60, HZ * 2 + 8), Vector3.new(-HX - 2, 28, 0))
	barrier(f, Vector3.new(4, 60, HZ * 2 + 8), Vector3.new(HX + 2, 28, 0))
end

-- ---------- Lobby: Markas Kertas ----------
Peta.PADS = {
	{ mode = 0, n = "BEBAS", d = "8 pencuri", x = -27, z = 30 },
	{ mode = 2, n = "2v2", d = "tim berdua", x = -9, z = 34 },
	{ mode = 3, n = "3v3", d = "tim bertiga", x = 9, z = 34 },
	{ mode = 4, n = "4v4", d = "tim berempat", x = 27, z = 30 },
}
Peta.PAD_R = 6

local function board(parent, name, cf, w, h, title)
	local m = Instance.new("Model")
	m.Name = name
	Paper.block(m, Vector3.new(w + 1.4, h + 1.4, 0.6), cf * CFrame.new(0, 0, 0.3) * CFrame.Angles(0, 0, 0.012), C.paper)
	local face = solid(Paper.block(m, Vector3.new(w, h, 0.8), cf, C.ink))
	face.Name = "Layar"
	m.PrimaryPart = face
	for _, x in ipairs({ -w * 0.36, w * 0.36 }) do
		Paper.block(m, Vector3.new(0.7, 9, 0.7), cf * CFrame.new(x, -h / 2 - 3, 0.5), C.ink)
	end
	local tag = Paper.block(m, Vector3.new(w * 0.72, 2.6, 0.5), cf * CFrame.new(-w * 0.08, h / 2 + 0.6, -0.5) * CFrame.Angles(0, 0, 0.04), C.red)
	Paper.label(tag, Enum.NormalId.Front, title, { color = C.paper })
	m.Parent = parent
	return face
end

local function lobby(ws)
	local f = folder(ws, "Lobby")
	local o = Config.LOBBY
	local R = 62
	local ground = solid(Paper.block(f, Vector3.new(4, R * 2, R * 2), CFrame.new(o + Vector3.new(0, -2, 0)) * CFrame.Angles(0, 0, math.pi / 2), C.red))
	ground.Shape, ground.Name = Enum.PartType.Cylinder, "Tanah"
	local rim = Paper.block(f, Vector3.new(3, R * 2 + 5, R * 2 + 5), CFrame.new(o + Vector3.new(0, -2.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), C.paper)
	rim.Shape = Enum.PartType.Cylinder
	local pen = floorPen(f, o, 0.03)
	for i = 0, 27, 2 do
		local a, b = i / 28 * math.pi * 2, (i + 1) / 28 * math.pi * 2
		pen:poly({ 0, 0, math.cos(a) * R, math.sin(a) * R, math.cos(b) * R, math.sin(b) * R }, C.ray, 0, 0.08)
	end
	pen:star(0, 0, 30, R + 1, R + 5, C.paper, -1, 0.4)

	-- Panggung tengah dan menara jam empat sisi
	local st = floorPen(f, o, 0.1)
	st:star(0, 0, 18, 15, 19, C.paper, 0, 0.12)
	st:circle(0, 0, 15.6, C.paper, 0, 0.12)
	st:star(0, 0, 18, 13.8, 17.2, C.ink, 0.06, 0.12)
	st:circle(0, 0, 14.4, C.ink, 0.06, 0.12)
	st:star(0, 0, 5, 5.4, 12.6, C.gold, 0.14, 0.08, -math.pi / 2)
	st:circle(0, 0, 5.6, C.gold, 0.14, 0.08)
	local tower = Instance.new("Model")
	tower.Name = "MenaraJam"
	solid(Paper.block(tower, Vector3.new(3, 13, 3), CFrame.new(o + Vector3.new(0, 6.5, 0)), C.ink))
	Paper.block(tower, Vector3.new(4.4, 1, 4.4), CFrame.new(o + Vector3.new(0, 0.6, 0)), C.gold)
	Paper.block(tower, Vector3.new(12.6, 8.2, 12.6), CFrame.new(o + Vector3.new(0, 16.8, 0)), C.paper)
	local clock = Paper.block(tower, Vector3.new(13, 7.2, 13), CFrame.new(o + Vector3.new(0, 16.8, 0)), C.ink)
	clock.Name = "Jam"
	tower.PrimaryPart = clock
	for i = 0, 3 do
		local cf = CFrame.new(o + Vector3.new(0, 20.9, 0)) * CFrame.Angles(0, i * math.pi / 2, 0)
		local wp = Paper.wedge(tower, Vector3.new(14, 5, 7), cf * CFrame.new(0, 2.5, -3.5), if i % 2 == 0 then C.red else C.deep)
		wp.Name = "Atap"
	end
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
		local t = Paper.label(clock, face, "PAPER\nTHIEVES", { color = C.gold, far = 400, ppu = 30 })
		t.Parent.Name = "Muka" .. face.Name
		t.Size, t.Position = UDim2.fromScale(0.92, 0.6), UDim2.fromScale(0.04, 0.32)
		local s = t:Clone()
		s.Name, s.Text = "Judul", "RONDE BERIKUTNYA"
		s.TextColor3 = C.paper
		s.Size, s.Position = UDim2.fromScale(0.92, 0.22), UDim2.fromScale(0.04, 0.08)
		s.Parent = t.Parent
	end
	tower.Parent = f

	-- Titik muncul
	local spawns = folder(f, "Muncul")
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.2
		local pos = o + Vector3.new(math.cos(a) * 21, 0.6, math.sin(a) * 21)
		local s = Instance.new("SpawnLocation")
		s.Size, s.CFrame = Vector3.new(5, 0.3, 5), CFrame.lookAt(pos, pos + (pos - o) * Vector3.new(1, 0, 1))
		s.Anchored, s.Neutral, s.Duration, s.CanCollide, s.Transparency, s.Enabled = true, true, 0, false, 1, true
		s.Color, s.Material = C.gold, Enum.Material.SmoothPlastic
		s.Parent = spawns
	end

	-- Pameran topeng: 20 patung di setengah lingkaran
	local show = folder(f, "Topeng")
	for n, look in ipairs(D.ORDER) do
		local a = math.pi + (n - 0.5) / 20 * math.pi
		local pos = o + Vector3.new(math.cos(a) * 50, 0, math.sin(a) * 50)
		local cf = CFrame.lookAt(pos, Vector3.new(o.X, pos.Y, o.Z))
		local m = Instance.new("Model")
		m.Name = "Patung" .. look
		m:SetAttribute("Look", look)
		local ped = solid(Paper.block(m, Vector3.new(4.6, 2, 4.2), cf * CFrame.new(0, 1, 0), C.ink))
		ped.Name = "Alas"
		m.PrimaryPart = ped
		Paper.block(m, Vector3.new(5.2, 0.4, 4.8), cf * CFrame.new(0, 2, 0), C.gold).Name = "Tepi"
		local plate = Paper.block(m, Vector3.new(4.4, 1.3, 0.3), cf * CFrame.new(0, 1, -2.2), C.paper)
		plate.Name = "Plakat"
		local need = D.LOOKS[look].rep
		Paper.label(plate, Enum.NormalId.Front, D.LOOKS[look].n:upper() .. (if need > 0 then "\nREP " .. need else ""), { color = C.ink, far = 90 })
		local body, joints = Badan.build(look)
		Badan.pose(joints, n * 1.3, 0, {})
		body:PivotTo(cf * CFrame.new(0, 5.2, 0))
		body.Name = "Tubuh"
		-- Patung tidak bergerak, jadi sambungannya dilepas dan semua part ditambatkan.
		for _, p in ipairs(body:GetDescendants()) do
			if p:IsA("JointInstance") then
				p:Destroy()
			elseif p:IsA("BasePart") then
				p.Anchored = true
			end
		end
		body.Parent = m
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText, prompt.ObjectText = "Pakai", "Topeng " .. D.LOOKS[look].n
		prompt.MaxActivationDistance, prompt.RequiresLineOfSight, prompt.HoldDuration = 9, false, 0
		prompt.Parent = ped
		m.Parent = show
	end

	-- Pijakan suara untuk memilih mode
	local pads = folder(f, "Mode")
	for i, p in ipairs(Peta.PADS) do
		local pos = o + Vector3.new(p.x, 0, p.z)
		local m = Instance.new("Model")
		m.Name = "Mode" .. p.mode
		m:SetAttribute("Mode", p.mode)
		local q = floorPen(m, pos, 0.14)
		q:star(0, 0, 12, 5.6, 7.4, C.paper, 0, 0.12)
		q:circle(0, 0, Peta.PAD_R, C.paper, 0, 0.12)
		local disc = q:circle(0, 0, Peta.PAD_R - 0.6, if i % 2 == 0 then C.gold else C.rose, 0.06, 0.12)
		disc.Name = "Pijakan"
		m.PrimaryPart = disc
		local out = (pos - o) * Vector3.new(1, 0, 1)
		local cf = CFrame.lookAt(pos + out.Unit * 8.4 + Vector3.new(0, 5.4, 0), pos + Vector3.new(0, 5.4, 0))
		Paper.block(m, Vector3.new(9.6, 5.8, 0.4), cf * CFrame.new(0, 0, 0.2) * CFrame.Angles(0, 0, -0.03), C.paper)
		local s = solid(Paper.block(m, Vector3.new(9, 5.2, 0.6), cf, C.ink))
		s.Name = "Papan"
		Paper.block(m, Vector3.new(0.6, 5, 0.6), cf * CFrame.new(0, -4.4, 0.3), C.ink)
		local t = Paper.label(s, Enum.NormalId.Front, p.n, { color = C.gold })
		t.Name = "Nama"
		t.Size, t.Position = UDim2.fromScale(0.9, 0.5), UDim2.fromScale(0.05, 0.06)
		local v = t:Clone()
		v.Name, v.Text, v.TextColor3 = "Suara", p.d, C.paper
		v.Size, v.Position = UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.05, 0.6)
		v.Parent = t.Parent
		m.Parent = pads
	end

	board(f, "PapanReputasi", CFrame.lookAt(o + Vector3.new(-50, 10.5, 14), o + Vector3.new(0, 10.5, 4)), 15, 13, "PENCURI TERNAMA")
	board(f, "PapanKoran", CFrame.lookAt(o + Vector3.new(50, 10.5, 14), o + Vector3.new(0, 10.5, 4)), 15, 13, "KORAN MALAM INI")

	-- Menara lompat dari tumpukan kertas, untuk mengisi waktu sambil menunggu ronde
	local park = folder(f, "Lompatan")
	local pc = o + Vector3.new(-31, 0, -6)
	local core = solid(Paper.block(park, Vector3.new(34, 5, 5), CFrame.new(pc + Vector3.new(0, 17, 0)) * CFrame.Angles(0, 0, math.pi / 2), C.paper))
	core.Shape = Enum.PartType.Cylinder
	for i = 0, 5 do
		local band = Paper.block(park, Vector3.new(1, 5.4, 5.4), CFrame.new(pc + Vector3.new(0, 3 + i * 6, 0)) * CFrame.Angles(0, 0, math.pi / 2), if i % 2 == 0 then C.red else C.ink)
		band.Shape = Enum.PartType.Cylinder
	end
	for i = 0, 13 do
		local a = i * math.rad(46)
		local cf = CFrame.new(pc + Vector3.new(math.cos(a) * 6.4, 1.6 + i * 2.35, math.sin(a) * 6.4)) * CFrame.Angles(0, -a, 0)
		solid(Paper.block(park, Vector3.new(4.6, 0.7, 4.2), cf, if i % 3 == 0 then C.gold elseif i % 3 == 1 then C.rose else C.paper))
		Paper.block(park, Vector3.new(4.2, 0.4, 3.8), cf * CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0.12, 0), C.ink)
	end
	local top = Paper.pen(park, CFrame.lookAt(pc + Vector3.new(0, 38, 0), o + Vector3.new(0, 38, 0)), 1)
	top:poly({ -3, 2, -3.6, -2.4, -1.6, -0.4, 0, -3.4, 1.6, -0.4, 3.6, -2.4, 3, 2 }, C.gold, 0, 0.8)
	top:rect(0, 3, 0.6, 2.4, C.ink, 0, 0.5)

	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + math.pi / 6
		lamp(f, o + Vector3.new(math.cos(a) * 57, 0, math.sin(a) * 57))
	end
	skyline(folder(f, "Kota"), o + Vector3.new(0, -4, 0), R, R, 14)
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local pos = o + Vector3.new(math.cos(a) * (R + 0.5), 28, math.sin(a) * (R + 0.5))
		barrier(f, Vector3.new(17, 60, 2), pos).CFrame = CFrame.lookAt(pos, Vector3.new(o.X, pos.Y, o.Z))
	end
end

-- Malam bernuansa merah tua. Cahaya sekitar dibuat terang supaya warna kertas tetap rata.
local function night()
	local L = game:GetService("Lighting")
	L.ClockTime, L.Brightness, L.GlobalShadows = 0, 1.6, true
	L.Ambient, L.OutdoorAmbient = Color3.fromRGB(196, 184, 192), Color3.fromRGB(196, 184, 192)
	L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = 0, 0
	if not L:FindFirstChildOfClass("Atmosphere") then
		local a = Instance.new("Atmosphere")
		a.Density, a.Offset, a.Glare, a.Haze = 0.26, 0, 0, 2
		a.Color, a.Decay = Color3.fromRGB(104, 36, 54), Color3.fromRGB(58, 16, 32)
		a.Parent = L
	end
end

function Peta.build(ws)
	night()
	if not ws:FindFirstChild("Arena") then
		arena(ws)
	end
	if not ws:FindFirstChild("Lobby") then
		lobby(ws)
	end
end

return Peta
