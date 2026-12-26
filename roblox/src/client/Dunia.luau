-- Dunia di layar: bot, papan nama, karya, lelang, perangkap, segel, truk, dan penunjuk arah.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local Paper = require(Shared:WaitForChild("Paper"))
local Karya = require(Shared:WaitForChild("Karya"))
local Badan = require(Shared:WaitForChild("Badan"))
local Kode = require(Shared:WaitForChild("Kode"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local K = require(script.Parent:WaitForChild("Keadaan"))
local C = Theme.C

local Dunia = { hot = nil, hint = nil }
local folder
local rigs, tags, hung, lots, traps, seals = {}, {}, {}, {}, {}, {}
local bananas, bombs = {}, {}
local time = 0

local function world(x, y, h)
	return Config.toWorld(x, y, h)
end
function Dunia.at(i, h)
	local o = K.pos[i]
	return if o then world(o.x, o.y, h or 0) else Vector3.zero
end

function Dunia.start(parent)
	folder = Instance.new("Folder")
	folder.Name = "Dunia"
	folder.Parent = parent
	Dunia.folder = folder
end

-- ---------- Pencuri ----------
local function rigFor(i, look)
	local r = rigs[i]
	if r and r.look ~= look then
		r.m:Destroy()
		r = nil
	end
	if not r then
		local m, joints = Badan.build(look)
		m.Name = "Bot" .. i
		m.Parent = folder
		r = { m = m, joints = joints, look = look, phase = i, run = 0, tr = 0, face = 0 }
		rigs[i] = r
	end
	return r
end
local function dropRig(i)
	if rigs[i] then
		rigs[i].m:Destroy()
		rigs[i] = nil
	end
end
local function fade(model, v)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") or p:IsA("Decal") then
			p.LocalTransparencyModifier = v
		end
	end
end

local function tagFor(i)
	local t = tags[i]
	if t then
		return t
	end
	local g, f = Ui.world({ Name = "Nama" .. i, StudsOffsetWorldSpace = Vector3.new(0, 5.6, 0), MaxDistance = 130, AlwaysOnTop = false, Parent = folder }, 230, 62)
	local name = Ui.text({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(20, 26),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0,
		BackgroundColor3 = C.ink,
		TextSize = 20,
		Text = "",
		Parent = f,
	})
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), Parent = name })
	local edge = Ui.new("UIStroke", { Color = C.paper, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = name })
	local state = Ui.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, 0, 0, 28), FontFace = Theme.TITLE, TextSize = 22, TextColor3 = C.gold, Text = "", Parent = f })
	Ui.new("UIStroke", { Color = C.ink, Thickness = 3, Parent = state })
	t = { g = g, name = name, edge = edge, state = state }
	tags[i] = t
	return t
end

local function stateText(i, p)
	if p.stun > 0 then
		return "TERSUNGKUR", C.rose
	elseif K.has(i, "root") then
		return "KAKU", C.gold
	elseif K.view.wanted == i then
		return "BURONAN", C.gold
	elseif K.has(i, "guard") then
		return "KEBAL", C.teal
	elseif K.has(i, "howl") or K.has(i, "slow") then
		return "LAMBAT", C.grey
	elseif K.has(i, "boost") then
		return "NGEBUT", C.rose
	end
	return "", C.gold
end

local function thieves(dt)
	local v, city = K.view, K.city
	local focus = K.focus()
	for i = 1, D.SEATS do
		local c, p, o = city.p[i], v.p[i], K.pos[i]
		if c.off or not o then
			dropRig(i)
			if tags[i] then
				tags[i].g.Enabled = false
			end
			continue
		end
		local char, root = K.charOf(i)
		local ally = K.ally(i)
		local hidden = K.has(i, "hide") and not ally
		local adornee = root
		if root then
			dropRig(i)
			-- Karakter pemain lain yang memakai skill Hilang
			if i ~= K.me then
				if hidden then
					fade(char, 1)
					o.faded = true
				elseif o.faded then
					o.faded = false
					fade(char, 0)
				end
			end
		else
			local r = rigFor(i, c.look)
			local step = math.sqrt(o.dx * o.dx + o.dy * o.dy)
			local spd = if dt > 0 then step / dt else 0
			local down = p.stun > 0
			r.run += (math.clamp(spd / D.SPEED, 0, 1.25) - r.run) * math.min(1, dt * 12)
			r.phase += math.min(step, 40) * 0.062
			local want = math.atan2(-o.fx, -o.fy)
			local diff = (want - r.face + math.pi) % (math.pi * 2) - math.pi
			r.face += diff * math.min(1, dt * 14)
			local hop = if p.leap > 0 then math.sin(p.leap * math.pi) * 11 else 0
			r.m.PrimaryPart.CFrame = CFrame.new(world(o.x, o.y, Config.ROOT_Y + 0.25 + hop)) * CFrame.Angles(0, r.face, 0)
			Badan.pose(r.joints, r.phase, if down then 0 else r.run, { down = down, carry = p.carry > 0, swing = K.has(i, "swing") })
			local tr = if hidden then 1 elseif K.has(i, "hide") then 0.6 else 0
			if r.tr ~= tr then
				r.tr = tr
				fade(r.m, tr)
			end
			adornee = r.m.PrimaryPart
		end
		-- Papan nama
		local t = tagFor(i)
		t.g.Enabled = not hidden and i ~= K.me
		if t.g.Enabled then
			t.g.Adornee = adornee
			local text, color = stateText(i, p)
			if t.name.Text ~= c.name then
				t.name.Text = c.name
			end
			t.state.Text, t.state.TextColor3 = text, color
			local mate = ally and i ~= focus and v.team > 0
			t.name.BackgroundColor3 = if mate then C.rose elseif c.human then C.red else C.ink
			t.edge.Color = if v.wanted == i then C.gold else C.paper
		end
		-- Karya yang sedang dibawa, melayang di atas kepala dan menghadap ke para pengejar
		if o.artK ~= p.carry then
			if o.art then
				o.art:Destroy()
				o.art = nil
			end
			o.artK = p.carry
			if p.carry > 0 then
				o.art = Karya.build(p.carry)
				o.art:ScaleTo(0.55)
				o.art.Parent = folder
			end
		end
		if o.art then
			local base = if root then root.Position else adornee.Position
			local dir = Vector3.new(o.fx, 0, o.fy)
			o.art:PivotTo(CFrame.lookAt(base + Vector3.new(0, 6 + math.sin(time * 9 + i) * 0.15, 0), base + Vector3.new(0, 6, 0) - (if dir.Magnitude > 0.05 then dir else Vector3.zAxis)) * CFrame.Angles(0.2, 0, 0))
		end
	end
end

-- ---------- Galeri ----------
local arena
local painted = {}
local function paint(i)
	local city = K.city
	local own, ally, off = i == K.me, K.ally(i), city.p[i].off
	local key = (if own then 1 else 0) + (if ally then 2 else 0) + (if off then 4 else 0) + city.g[i].open * 8
	if painted[i] == key then
		return
	end
	painted[i] = key
	local g = arena.Galeri:FindFirstChild("Galeri" .. i)
	for _, p in ipairs(g:GetDescendants()) do
		if p:IsA("BasePart") then
			if p.Name == "Lis" then
				p.Color = if off then C.grey elseif own then C.gold elseif ally then C.rose else C.paper
			elseif p.Name == "Kertas" or p.Name == "Lantai" then
				p.Color = if off then C.mid elseif ally then C.rose else C.paper
			elseif p.Name == "Keset" then
				p.Color = if own then C.gold else C.ink
			elseif p.Name:sub(1, 4) == "Slot" then
				p.Transparency = if off or tonumber(p.Name:sub(5)) > city.g[i].open then 0.85 else 0
			end
		end
	end
	local gui = g.Papan:FindFirstChildOfClass("SurfaceGui")
	gui.Teks.Text = if off then "TUTUP" elseif own then "RUMAHMU" else city.p[i].name:upper()
	gui.Teks.TextColor3 = if own then C.gold else C.paper
end

local function placeArt(m, i, s)
	local x, y = D.slotPos(i, s)
	local pos = world(x, y, Karya.HEIGHT + 0.2)
	local f = D.flip(i)
	m:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, f)))
end
function Dunia.sync()
	local city = K.city
	if not city then
		return
	end
	for i = 1, D.SEATS do
		paint(i)
		for s = 1, D.SLOTS do
			local id = i * 100 + s
			local k, out = Kode.slot(city.g[i].slots[s])
			if out > 0 then
				k = 0
			end
			local h = hung[id]
			if h and h.k ~= k then
				h.m:Destroy()
				hung[id] = nil
				h = nil
			end
			if k > 0 and not h then
				local m = Karya.stand(k)
				placeArt(m, i, s)
				m.Parent = folder
				hung[id] = { m = m, k = k }
			end
		end
	end
	-- Perangkap
	local seen = {}
	for i = 1, D.SEATS do
		for _, t in ipairs(city.g[i].traps) do
			local id = `{i}:{t[1]}:{t[2]}:{t[3]}`
			seen[id] = true
			if not traps[id] then
				local m = Instance.new("Model")
				m.Name = if t[1] == 0 then "Lem" else "Tinta"
				local pen = Paper.pen(m, CFrame.fromMatrix(world(t[2], t[3], 0.36), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, -1, 0)), 1)
				if t[1] == 0 then
					local r = D.GLUE_R / Config.SKALA
					pen:star(0, 0, 9, r * 0.8, r, C.gold, 0, 0.08)
					pen:circle(0, 0, r * 0.82, C.gold, 0, 0.08)
					pen:circle(1.4, -1, 1.2, C.white, 0.06, 0.06)
					pen:circle(-1.8, 1.4, 0.7, C.white, 0.06, 0.06)
				else
					pen:star(0, 0, 7, 1, 2.2, C.ink, 0.04, 0.1)
					pen:circle(0, 0, 1.3, C.ink, 0.06, 0.12)
					pen:circle(0, 0, 0.6, C.red, 0.12, 0.12)
				end
				m.Parent = folder
				traps[id] = { m = m, kind = t[1], g = i, x = t[2], y = t[3] }
			end
		end
	end
	for id, t in pairs(traps) do
		if not seen[id] then
			t.m:Destroy()
			traps[id] = nil
		end
	end
end

-- Pita segel di pintu dan jendela.
local function sealFor(i)
	if seals[i] then
		return seals[i]
	end
	local m, g, labels = Instance.new("Model"), D.GALLERIES[i], {}
	m.Name = "Segel" .. i
	for _, d in ipairs({ g.door, g.win }) do
		local horiz = d.s == "N" or d.s == "S"
		local out = if d.s == "N" or d.s == "W" then -1 else 1
		local x = if horiz then g.x + d.o else g.x + out * (D.GW / 2 - D.WALL / 2)
		local y = if horiz then g.y + out * (D.GH / 2 - D.WALL / 2) else g.y + d.o
		local pos = world(x, y, 0)
		local cf = CFrame.lookAt(pos, pos + (if horiz then Vector3.new(0, 0, out) else Vector3.new(out, 0, 0)))
		for n, a in ipairs({ 0.22, -0.2 }) do
			local p = Paper.block(m, Vector3.new(d.w / Config.SKALA + 1, 1.5, 0.16), cf * CFrame.new(0, 2.4 + n * 2, -0.95 - n * 0.1) * CFrame.Angles(0, 0, a), C.gold)
			for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
				table.insert(labels, Paper.label(p, face, "", { color = C.ink, font = Theme.BOLD, light = 0.1 }))
			end
		end
	end
	m.Parent = folder
	seals[i] = { m = m, labels = labels, shown = -1 }
	return seals[i]
end
local function sealing()
	for i = 1, D.SEATS do
		local n = K.view.shield[i]
		if n > 0 and not K.city.p[i].off then
			local s = sealFor(i)
			if s.shown ~= n then
				s.shown = n
				for _, l in ipairs(s.labels) do
					l.Text = `SEGEL {n}  /  SEGEL {n}`
				end
			end
		elseif seals[i] then
			seals[i].m:Destroy()
			seals[i] = nil
		end
	end
end

-- ---------- Balai lelang ----------
local function lotting()
	local v = K.view
	for i = 1, D.LOTS do
		local l, h = v.lots[i], lots[i]
		if h and h.k ~= l.k then
			h.m:Destroy()
			h.g:Destroy()
			lots[i], h = nil, nil
		end
		if l.k > 0 and not h then
			local m = Karya.stand(l.k)
			m.Parent = folder
			local a = D.ART[l.k]
			-- Ukuran kartu memakai stud, jadi mengecil sendiri bila jauh.
			local g = Ui.new("BillboardGui", { Name = "Harga" .. i, Size = UDim2.fromScale(6.4, 2.5), StudsOffsetWorldSpace = Vector3.new(0, 5.2, 0), LightInfluence = 0, MaxDistance = 90, Adornee = m.PrimaryPart, Parent = folder })
			local card = Ui.sheet({ Size = UDim2.fromScale(0.98, 0.96), Position = UDim2.fromScale(0.01, 0.02), BackgroundColor3 = C.paper, Rotation = (i % 3 - 1) * 2, Parent = g }, C.ink, 3)
			Ui.new("Frame", { Size = UDim2.fromScale(0.05, 1), BackgroundColor3 = Theme.RARITY[a.r], Parent = card })
			Ui.text({
				Position = UDim2.fromScale(0.09, 0.05),
				Size = UDim2.fromScale(0.88, 0.33),
				TextColor3 = C.ink,
				TextXAlignment = Enum.TextXAlignment.Left,
				FontFace = Theme.BODY,
				Text = `{a.n} · +{Theme.rp(D.RARITY[a.r].inc)}/dtk`,
				TextScaled = true,
				Parent = card,
			})
			local price = Ui.text({ Position = UDim2.fromScale(0.09, 0.36), Size = UDim2.fromScale(0.88, 0.48), TextColor3 = C.red, TextXAlignment = Enum.TextXAlignment.Left, Text = "", TextScaled = true, Parent = card })
			local bar = Ui.new("Frame", { Position = UDim2.fromScale(0.09, 0.87), Size = UDim2.fromScale(0.86, 0.06), BackgroundColor3 = C.ink, Parent = card })
			h = { m = m, g = g, k = l.k, price = price, bar = bar }
			lots[i] = h
		end
		if h then
			local x, y = D.lotPos(i, K.t)
			local pos = world(x, y, Karya.HEIGHT + 0.35)
			h.m:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(x, 0, y)))
			local sale = v.ev == D.EV_SALE
			local text = Theme.rp(D.priceOf(l.k) * (if sale then 0.5 else 1)) .. (if sale then " -50%" else "")
			if h.price.Text ~= text then
				h.price.Text = text
			end
			h.bar.Size = UDim2.fromScale(math.clamp(l.life / 30, 0, 1) * 0.86, 0.06)
		end
	end
end

-- ---------- Truk, pisang, dan bom ----------
local truck, loot
local function trucking()
	local v = K.view
	local on = v.ev == D.EV_TRUCK
	if on and not truck then
		truck = Instance.new("Model")
		truck.Name = "Truk"
		local cf = CFrame.new(world(v.evX, v.evY, 0)) * CFrame.Angles(0, 0.12, 0)
		local body = Paper.block(truck, Vector3.new(13, 6.5, 6), cf * CFrame.new(-1.6, 5, 0), C.paper)
		truck.PrimaryPart = body
		Paper.block(truck, Vector3.new(12, 5.4, 6.2), cf * CFrame.new(-1.6, 5, 0), C.red)
		Paper.block(truck, Vector3.new(4, 4.4, 5.6), cf * CFrame.new(7, 3.8, 0), C.ink)
		Paper.block(truck, Vector3.new(1.4, 1.8, 5.7), cf * CFrame.new(8.2, 4.6, 0), C.gold)
		for _, w in ipairs({ -5.6, 0.4, 7 }) do
			for _, z in ipairs({ -2.9, 2.9 }) do
				Paper.disc(truck, 1.5, 0.8, cf * CFrame.new(w, 1.5, z), C.ink)
				Paper.disc(truck, 0.7, 0.9, cf * CFrame.new(w, 1.5, z), C.grey)
			end
		end
		for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			Paper.label(truck:GetChildren()[2], f, "KARYA SENI", { color = C.paper })
		end
		truck.Parent = folder
	elseif not on and truck then
		truck:Destroy()
		truck = nil
	end
	local lying = v.lootK > 0 and v.lootBy == 0
	if loot and (not lying or loot.k ~= v.lootK) then
		loot.m:Destroy()
		loot = nil
	end
	if lying then
		if not loot then
			loot = { m = Karya.stand(v.lootK), k = v.lootK }
			loot.m.Parent = folder
			Dunia.marker(loot.m, loot.m.PrimaryPart, "REBUT!", C.gold)
		end
		loot.m:PivotTo(CFrame.new(world(v.lootX, v.lootY, Karya.HEIGHT + 0.3 + math.sin(time * 4) * 0.25)) * CFrame.Angles(0, time * 1.4, 0))
	end
	-- Pisang
	for n = 1, math.max(#v.bananas, #bananas) do
		local b, m = v.bananas[n], bananas[n]
		if b and not m then
			m = Instance.new("Model")
			m.Name = "Pisang"
			local pen = Paper.pen(m, CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, -1, 0)), 1)
			for a = 0, 3 do
				pen:at(0, 0, a * math.pi / 2):poly({ 0, -0.6, 2, -1, 2.7, 0.4, 1.4, 0.3, 0, 0.7 }, C.gold, 0.1, 0.24)
			end
			m.PrimaryPart = pen:circle(0, 0, 0.8, C.paper, 0.2, 0.3)
			m.Parent = folder
			bananas[n] = m
		elseif m and not b then
			m:Destroy()
			bananas[n] = nil
			continue
		end
		if b then
			m:PivotTo(CFrame.new(world(b.x, b.y, 0.5)) * m:GetPivot().Rotation)
		end
	end
	-- Bom: terbang melengkung, lalu lingkaran bahaya berkedip
	for n = 1, math.max(#v.bombs, #bombs) do
		local b, m = v.bombs[n], bombs[n]
		if b and not m then
			m = { ball = Paper.ellipsoid(folder, Vector3.new(2.4, 2.4, 2.4), CFrame.new(), C.ink), zone = Paper.disc(folder, D.BOMB_R / Config.SKALA, 0.1, CFrame.new(), C.red) }
			bombs[n] = m
		elseif m and not b then
			m.ball:Destroy()
			m.zone:Destroy()
			bombs[n] = nil
			continue
		end
		if b then
			local t = b.t + (os.clock() - v.at)
			local k = math.min(1, t / D.BOMB_FLY)
			m.ball.CFrame = CFrame.new(world(b.x0 + (b.x - b.x0) * k, b.y0 + (b.y - b.y0) * k, 1.4 + math.sin(k * math.pi) * 8))
			m.zone.CFrame = CFrame.new(world(b.x, b.y, 0.45)) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
			m.zone.Transparency = 0.45 + 0.35 * math.abs(math.sin(t * 20))
		end
	end
end

-- ---------- Penanda ----------
function Dunia.marker(parent, adornee, text, color)
	local g, f = Ui.world({ Name = "Penanda", StudsOffsetWorldSpace = Vector3.new(0, 6, 0), AlwaysOnTop = true, Adornee = adornee, Parent = parent }, #text * 13 + 24, 30)
	local l = Ui.text({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = color, TextColor3 = C.ink, FontFace = Theme.TITLE, TextSize = 20, Text = text, Rotation = -2, Parent = f })
	Ui.new("UIStroke", { Color = C.ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = l })
	return g
end
local pointer, pointerTag, homeTag, glow
local function pointing()
	-- Panah emas naik turun di tujuan berikutnya
	local h = Dunia.hint
	if h and not pointer then
		pointer = Instance.new("Model")
		pointer.Name = "Panah"
		for a = 0, 1 do
			local pen = Paper.pen(pointer, CFrame.Angles(0, a * math.pi / 2, 0), 1)
			pen:poly({ -2.4, 0, 2.4, 0, 0, 3.4 }, C.gold, 0, 0.5)
			pen:rect(0, -1.4, 1.8, 3, C.gold, 0, 0.5)
		end
		pointer.PrimaryPart = pointer:GetChildren()[1]
		pointer.Parent = folder
		pointerTag = Dunia.marker(folder, pointer.PrimaryPart, "KE SINI", C.gold)
	elseif not h and pointer then
		pointer:Destroy()
		pointerTag:Destroy()
		pointer = nil
	end
	if pointer then
		pointer:PivotTo(CFrame.new(world(h[1], h[2], 13 + math.sin(time * 5))) * CFrame.Angles(0, time * 2, 0))
	end
	-- Tanda rumah saat membawa karya
	local me = K.me
	local carry = me > 0 and K.view.p[me].carry > 0
	if carry and not homeTag then
		local sign = arena.Galeri:FindFirstChild("Galeri" .. me).Papan
		homeTag = Dunia.marker(folder, sign, "BAWA PULANG", C.gold)
	elseif not carry and homeTag then
		homeTag:Destroy()
		homeTag = nil
	end
	-- Sorotan pada karya yang bisa diambil
	local target
	local hot = Dunia.hot
	if hot then
		target = if hot.loot then loot and loot.m elseif hot.lot then lots[hot.lot] and lots[hot.lot].m else hung[hot.g * 100 + hot.s] and hung[hot.g * 100 + hot.s].m
	end
	if not glow then
		glow = Ui.new("Highlight", { Name = "Sorot", FillTransparency = 1, OutlineColor = C.gold, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.Occluded, Parent = folder })
	end
	glow.Adornee, glow.Enabled = target, target ~= nil
end

-- ---------- Cahaya ----------
local BASE = { Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
local DARK = { Brightness = 0.1, Ambient = Color3.fromRGB(52, 42, 66), OutdoorAmbient = Color3.fromRGB(52, 42, 66) }
local dark = false
local function lights(on)
	if dark == on then
		return
	end
	dark = on
	Ui.tween(Lighting, 0.6, if on then DARK else BASE, Enum.EasingStyle.Quad)
	for _, p in ipairs(arena:GetDescendants()) do
		if p.Name == "Jendela" and p:IsA("BasePart") then
			p.Color = if on then C.mid else (p:GetAttribute("Asli") or p.Color)
		elseif p:IsA("PointLight") then
			p.Enabled = not on
		elseif p.Name == "Bohlam" then
			p.Material = if on then Enum.Material.SmoothPlastic else Enum.Material.Neon
		end
	end
end

function Dunia.frame(dt)
	time += dt
	if not K.view or not K.city then
		return
	end
	thieves(dt)
	sealing()
	lotting()
	trucking()
	pointing()
	for _, t in pairs(traps) do
		if t.kind == 1 then
			-- Bom tinta hanya terlihat oleh pemiliknya, timnya, atau yang sudah sangat dekat.
			local f = K.pos[K.focus()]
			local show = K.ally(t.g) or (f ~= nil and D.dist(f.x, f.y, t.x, t.y) < 95)
			if t.show ~= show then
				t.show = show
				fade(t.m, if show then 0 else 1)
			end
		end
	end
	lights(K.view.ev == D.EV_BLACKOUT)
end

function Dunia.arena()
	arena = workspace:WaitForChild("Arena")
	for _, p in ipairs(arena:GetDescendants()) do
		if p.Name == "Jendela" and p:IsA("BasePart") then
			p:SetAttribute("Asli", p.Color)
		end
	end
end
-- Bersihkan semuanya saat ronde selesai.
function Dunia.clear()
	if arena then
		lights(false)
	end
	for _, o in pairs(K.pos) do
		if o.art then
			o.art:Destroy()
		end
	end
	folder:ClearAllChildren()
	rigs, tags, hung, lots, traps, seals, bananas, bombs, painted = {}, {}, {}, {}, {}, {}, {}, {}, {}
	truck, loot, pointer, pointerTag, homeTag, glow = nil, nil, nil, nil, nil, nil
	Dunia.hot, Dunia.hint = nil, nil
end

return Dunia
