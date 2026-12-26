-- HUD selama ronde: uang, jam, status, tombol aksi, toko, minimap, kabar, cut-in, dan koran hasil.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Theme = require(Shared:WaitForChild("Theme"))
local Kode = require(Shared:WaitForChild("Kode"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local K = require(script.Parent:WaitForChild("Keadaan"))
local Dunia = require(script.Parent:WaitForChild("Dunia"))
local Kendali = require(script.Parent:WaitForChild("Kendali"))
local Suara = require(script.Parent:WaitForChild("Suara"))
local C, new, text = Theme.C, Ui.new, Ui.text
local V2, U, O = Vector2.new, UDim2.new, UDim2.fromOffset
local LEFT = Enum.TextXAlignment.Left

local Layar = { taught = false, onLeave = nil, onHelp = nil }
local gui, root, scale
local el = {}
local shown, lastTick = 0, -1

local function set(l, t)
	if l.Text ~= t then
		l.Text = t
	end
end

-- ---------- Rakitan ----------
local function padButton(code, name, key, x, y, w, h, color)
	local b = Ui.button({ Name = name, AnchorPoint = V2(1, 1), Position = U(1, -x, 1, -y), Size = O(w, h), BackgroundColor3 = color, Rotation = (x % 7 - 3) * 0.8, Parent = el.pad }, C.ink, 4)
	b.MouseButton1Down:Connect(function()
		Kendali.act(code)
	end)
	local label = text({ AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -5), Size = U(1, -6, 0, 26), FontFace = Theme.TITLE, TextSize = 21, TextColor3 = C.white, Text = name, ZIndex = 3, Parent = b })
	local hint = text({ AnchorPoint = V2(1, 0), Position = U(1, 5, 0, -6), Size = O(#key * 9 + 14, 22), BackgroundTransparency = 0, BackgroundColor3 = C.ink, TextSize = 14, Text = key, ZIndex = 5, Parent = b })
	local shade = new("Frame", { Name = "Jeda", AnchorPoint = V2(0, 1), Position = U(0, 0, 1, 0), Size = U(1, 0, 0, 0), BackgroundColor3 = C.ink, BackgroundTransparency = 0.35, ZIndex = 4, Parent = b })
	local num = text({ Size = U(1, 0, 1, 0), FontFace = Theme.TITLE, TextSize = 38, Text = "", ZIndex = 5, Parent = b })
	local r = { b = b, label = label, hint = hint, shade = shade, num = num, color = color }
	function r.cool(s, full)
		shade.Size = U(1, 0, math.clamp(s / full, 0, 1), 0)
		set(num, if s > 0 then tostring(math.ceil(s)) else "")
	end
	function r.off(v)
		b.BackgroundColor3 = if v then C.coal else color
		label.TextTransparency = if v then 0.45 else 0
	end
	return r
end
-- Gambar tombol dari potongan bentuk, tanpa aset.
local function glyph(b, list)
	for _, g in ipairs(list) do
		new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, g[1], 0.4, g[2]), Size = O(g[3], g[4]), Rotation = g[5] or 0, BackgroundColor3 = g[6] or C.white, ZIndex = 2, Parent = b })
	end
end

function Layar.build()
	gui, root, scale = Ui.screen("PaperThievesRonde", 2)
	gui.Enabled = false

	-- Uang
	el.cash = Ui.sheet({ Name = "Uang", Position = O(16, 10), Size = O(236, 84), BackgroundColor3 = C.ink, Rotation = -1.2, Parent = root }, C.paper, 3)
	el.money = text({ Position = O(14, 4), Size = U(1, -20, 0, 46), TextSize = 38, TextColor3 = C.gold, TextXAlignment = LEFT, Text = "Rp0", Parent = el.cash })
	el.income = text({ Position = O(14, 50), Size = O(100, 26), TextSize = 18, TextXAlignment = LEFT, Text = "", Parent = el.cash })
	el.place = text({ Position = O(104, 50), Size = U(1, -112, 0, 26), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = el.cash })

	-- Misi pengantar dan kabar
	local side = new("Frame", { Name = "Kabar", BackgroundTransparency = 1, Position = O(16, 106), Size = O(380, 300), Parent = root }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	el.goal = text({
		Name = "Misi",
		Size = O(360, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 0,
		BackgroundColor3 = C.white,
		TextColor3 = C.ink,
		FontFace = Theme.BODY,
		TextSize = 19,
		TextWrapped = true,
		TextXAlignment = LEFT,
		Text = "",
		LayoutOrder = 0,
		Visible = false,
		Parent = side,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8), Parent = el.goal })
	new("UIStroke", { Color = C.ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = el.goal })
	el.side = side

	-- Jam, skor tim, kejadian, dan status
	el.clock = Ui.sheet({ Name = "Jam", AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 8), Size = O(132, 52), BackgroundColor3 = C.paper, Rotation = 1, Parent = root }, C.ink, 4)
	el.time = text({ Size = U(1, 0, 1, 0), FontFace = Theme.TITLE, TextSize = 38, TextColor3 = C.ink, Text = "6:00", Parent = el.clock })
	el.duel = new("Frame", { Name = "SkorTim", AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 66), Size = O(240, 14), BackgroundColor3 = C.ink, Parent = root })
	new("UIStroke", { Color = C.ink, Thickness = 3, Parent = el.duel })
	el.duelBar = new("Frame", { Size = U(0.5, 0, 1, 0), BackgroundColor3 = C.gold, Parent = el.duel })
	local mid = new("Frame", { Name = "Status", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 88), Size = O(520, 90), Parent = root }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function chip(name, order, size, bg, fg)
		local l = text({
			Name = name,
			Size = O(0, size + 16),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 0,
			BackgroundColor3 = bg,
			TextColor3 = fg,
			TextSize = size,
			Text = "",
			LayoutOrder = order,
			Visible = false,
			Parent = mid,
		})
		new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = l })
		new("UIStroke", { Color = C.ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = l })
		return l
	end
	el.event = chip("Kejadian", 1, 19, C.gold, C.ink)
	el.status = chip("Keadaan", 2, 25, C.red, C.white)

	-- Kanan atas: tombol kecil dan minimap
	local function small(name, x, w, onPress)
		return Ui.button({ Name = name, AnchorPoint = V2(1, 0), Position = U(1, -x, 0, 10), Size = O(w, 38), BackgroundColor3 = C.ink, TextColor3 = C.paper, TextSize = 17, Text = name, Parent = root }, C.paper, 2, onPress)
	end
	small("Keluar", 16, 76, function()
		if Layar.onLeave then
			Layar.onLeave()
		end
	end)
	small("Cara", 100, 58, function()
		if Layar.onHelp then
			Layar.onHelp()
		end
	end)
	local mute
	mute = small("Suara", 166, 70, function()
		mute.TextTransparency = if Suara.toggle() then 0 else 0.6
	end)
	el.map = Ui.sheet({ Name = "Minimap", AnchorPoint = V2(1, 0), Position = U(1, -16, 0, 58), Size = O(D.BX * 2 / 14, D.BY * 2 / 14), BackgroundColor3 = C.red, Rotation = 0, Parent = root }, C.ink, 3)
	el.rooms, el.dots = {}, {}
	for i, g in ipairs(D.GALLERIES) do
		el.rooms[i] =
			new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5 + g.x / D.BX / 2, 0.5 + g.y / D.BY / 2), Size = UDim2.fromScale(D.GW / D.BX / 2, D.GH / D.BY / 2), BackgroundColor3 = C.paper, Parent = el.map })
		new("UIStroke", { Color = C.ink, Thickness = 2, Parent = el.rooms[i] })
	end
	local hub = new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(26, 26), BackgroundColor3 = C.ink, Parent = el.map })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = hub })
	el.pin = new("Frame", { AnchorPoint = V2(0.5, 0.5), Size = O(12, 12), Rotation = 45, BackgroundColor3 = C.gold, Visible = false, ZIndex = 3, Parent = el.map })
	new("UIStroke", { Color = C.ink, Thickness = 2, Parent = el.pin })
	for i = 1, D.SEATS do
		el.dots[i] = new("Frame", { AnchorPoint = V2(0.5, 0.5), Size = O(8, 8), BackgroundColor3 = C.ink, ZIndex = 4, Parent = el.map })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = el.dots[i] })
		new("UIStroke", { Color = C.white, Thickness = 1.5, Parent = el.dots[i] })
	end

	-- Tombol aksi
	el.pad = new("Frame", { Name = "Tombol", BackgroundTransparency = 1, AnchorPoint = V2(1, 1), Position = UDim2.fromScale(1, 1), Size = O(460, 330), Parent = root })
	el.a = padButton("a", "Beli", "E", 18, 18, 138, 116, C.red)
	el.a.sub = text({ AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 58), Size = U(1, -6, 0, 24), TextSize = 18, Text = "", ZIndex = 3, Parent = el.a.b })
	el.a.label.AnchorPoint, el.a.label.Position, el.a.label.TextSize, el.a.label.Size = V2(0.5, 0), U(0.5, 0, 0, 20), 34, U(1, 0, 0, 38)
	el.h = padButton("h", "Pukul", "F", 168, 18, 96, 96, C.red)
	glyph(el.h.b, { { 0, 0, 40, 12, 0 }, { 0, 0, 40, 12, 60 }, { 0, 0, 40, 12, 120 }, { 0, 0, 20, 20, 30 } })
	el.s = padButton("s", "Skill", "R", 18, 148, 96, 96, C.red)
	el.d = padButton("d", "Lesat", "Spasi", 124, 148, 96, 96, C.red)
	glyph(el.d.b, { { -8, -8, 34, 9, -24 }, { 4, 2, 34, 9, -24 }, { -10, 12, 26, 9, -24 } })
	el.c = padButton("c", "Kartu", "Q", 230, 148, 96, 96, C.red)
	glyph(el.c.b, { { 0, -2, 32, 42, -10 }, { 0, -2, 15, 15, 45, C.red } })
	el.shop = new("Frame", { Name = "Toko", BackgroundTransparency = 1, AnchorPoint = V2(1, 1), Position = U(1, -18, 1, -258), Size = O(390, 60), Visible = false, Parent = el.pad }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	el.buys = {}
	for n, q in ipairs({ { "g", "Lem", "1" }, { "i", "Tinta", "2" }, { "u", "Perluas", "3" } }) do
		local b = Ui.button({ Name = q[2], Size = O(118, 58), BackgroundColor3 = C.paper, LayoutOrder = n, Parent = el.shop }, C.ink, 3)
		b.MouseButton1Down:Connect(function()
			Kendali.act(q[1])
		end)
		text({ Position = O(0, 3), Size = U(1, 0, 0, 28), FontFace = Theme.TITLE, TextSize = 22, TextColor3 = C.ink, Text = q[2], Parent = b })
		local price = text({ Position = O(0, 30), Size = U(1, 0, 0, 24), TextSize = 17, TextColor3 = C.red, Text = "", Parent = b })
		local key = text({ AnchorPoint = V2(1, 0), Position = U(1, 4, 0, -6), Size = O(20, 20), BackgroundTransparency = 0, BackgroundColor3 = C.ink, TextSize = 14, Text = q[3], Parent = b })
		el.buys[n] = { b = b, price = price, key = key }
	end

	-- Batang menonton
	el.watch = new("Frame", { Name = "Menonton", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -18), Size = O(620, 60), Visible = false, Parent = root })
	Ui.button({ Name = "Sebelum", Size = O(60, 54), Text = "<", FontFace = Theme.TITLE, TextSize = 32, Parent = el.watch }, C.ink, 4, function()
		Layar.turn(-1)
	end)
	local card = Ui.sheet({ Position = O(70, 0), Size = O(300, 54), BackgroundColor3 = C.ink, Parent = el.watch }, C.paper, 3)
	el.watchName = text({ Size = U(1, 0, 1, 0), TextSize = 24, Text = "", Parent = card })
	Ui.button({ Name = "Sesudah", Position = O(380, 0), Size = O(60, 54), Text = ">", FontFace = Theme.TITLE, TextSize = 32, Parent = el.watch }, C.ink, 4, function()
		Layar.turn(1)
	end)
	Ui.button({ Name = "Berhenti", Position = O(450, 0), Size = O(170, 54), Text = "Ke lobby", BackgroundColor3 = C.paper, FontFace = Theme.TITLE, Parent = el.watch }, C.ink, 4, function()
		if Layar.onLeave then
			Layar.onLeave()
		end
	end)

	el.cut = new("Frame", { Name = "CutIn", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = root })
	el.over = new("Frame", { Name = "Koran", BackgroundColor3 = C.ink, BackgroundTransparency = 0.35, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 10, Parent = root })
end

function Layar.fit(size, touch)
	local k = Ui.fit(size, touch)
	scale.Scale = k
	root.Size = UDim2.fromScale(1 / k, 1 / k)
	for _, b in ipairs({ el.a, el.h, el.s, el.d, el.c }) do
		b.hint.Visible = not touch
	end
	for _, b in ipairs(el.buys) do
		b.key.Visible = not touch
	end
	-- Di HP yang pendek, minimap digeser ke kiri tombol kecil supaya tidak menimpa tombol aksi.
	local short = size.Y / k < 640
	el.map.Position = if short then U(1, -250, 0, 10) else U(1, -16, 0, 58)
	el.map.Size = if short then O(136, 116) else O(D.BX * 2 / 14, D.BY * 2 / 14)
end

-- ---------- Kabar kecil di kiri ----------
local lines, order = {}, 0
function Layar.feed(t, tone)
	order += 1
	local bg, fg = C.ink, C.paper
	if tone == "g" then
		bg, fg = C.gold, C.ink
	elseif tone == "w" then
		bg, fg = C.white, C.ink
	end
	local l = text({
		Size = O(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 0,
		BackgroundColor3 = bg,
		TextColor3 = fg,
		FontFace = Theme.BODY,
		TextSize = 18,
		TextWrapped = true,
		TextXAlignment = LEFT,
		Text = t,
		LayoutOrder = order,
		Parent = el.side,
	})
	new("UISizeConstraint", { MaxSize = V2(360, 200), Parent = l })
	new("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6), Parent = l })
	table.insert(lines, l)
	if #lines > 4 then
		table.remove(lines, 1):Destroy()
	end
	task.delay(4.6, function()
		local i = table.find(lines, l)
		if i then
			table.remove(lines, i)
			l:Destroy()
		end
	end)
end

-- ---------- Cut-in ----------
local cutN = 0
function Layar.cutin(look, big, small, o)
	o = o or {}
	cutN += 1
	local mine = cutN
	el.cut:ClearAllChildren()
	local h = if o.sm then 112 else 160
	local band = new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(-0.7, 0, 0.32, 0), Size = U(1.2, 0, 0, h), Rotation = -4, BackgroundColor3 = C.paper, Parent = el.cut })
	new("Frame", { Position = O(0, 8), Size = U(1, 0, 1, -16), BackgroundColor3 = if o.gold then C.gold else C.red, Parent = band })
	for i = 0, 9 do
		new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(0.05 + i * 0.1, 0, 0.5, 0), Size = U(0, 26, 1, -16), Rotation = 0, BackgroundColor3 = C.ink, BackgroundTransparency = 0.93, Parent = band })
	end
	local x = 0.5
	if look then
		Ui.head({ AnchorPoint = V2(0.5, 0.5), Position = U(0.3, 0, 0.44, 0), Size = O(h * 1.5, h * 1.5), Rotation = 4, ZIndex = 3, Parent = band }, look, true)
		x = 0.4
	end
	Ui.ransom({ AnchorPoint = if look then V2(0, 0.5) else V2(0.5, 0.5), Position = U(x, 0, 0.36, 0), ZIndex = 3, Parent = band }, big, h * 0.42, #big + (look or 3))
	text({
		AnchorPoint = if look then V2(0, 0.5) else V2(0.5, 0.5),
		Position = U(x, 4, 0.78, 0),
		Size = O(620, 30),
		TextXAlignment = if look then LEFT else Enum.TextXAlignment.Center,
		TextColor3 = if o.gold then C.ink else C.white,
		TextSize = if o.sm then 19 else 23,
		Text = small,
		ZIndex = 3,
		Parent = band,
	})
	Ui.tween(band, 0.28, { Position = U(0.5, 0, 0.32, 0) }, Enum.EasingStyle.Quart)
	task.delay(o.time or 1.7, function()
		if cutN == mine then
			Ui.tween(band, 0.22, { Position = U(1.8, 0, 0.32, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.24, function()
				if cutN == mine then
					el.cut:ClearAllChildren()
				end
			end)
		end
	end)
end

-- ---------- Koran hasil ----------
function Layar.results(paper, me, earned)
	el.over:ClearAllChildren()
	el.cut:ClearAllChildren()
	local rows = paper.rows
	local top, mine, pos = rows[1], nil, 0
	for i, r in ipairs(rows) do
		if r.i == me then
			mine, pos = r, i
		end
	end
	local head = if pos == 1 then "Kamu menguasai kota!" else top.n .. " menguasai kota"
	local story = if mine then `Galerimu bernilai {Theme.rp(mine.w)}, peringkat {pos} dari {#rows}.` else `Galerinya bernilai {Theme.rp(top.w)}. Polisi mengaku tidak melihat apa-apa.`
	if paper.team > 0 then
		local sum = { 0, 0 }
		for _, r in ipairs(rows) do
			sum[r.team] += r.w
		end
		local win = if sum[1] >= sum[2] then 1 else 2
		if sum[1] == sum[2] then
			head = "Kota terbagi dua!"
		elseif mine then
			head = if mine.team == win then "Timmu menguasai kota!" else "Tim lawan menguasai kota"
		else
			head = D.TEAM_NAME[win] .. " menguasai kota"
		end
		story = if mine then `Timmu {Theme.rp(sum[mine.team])}, lawan {Theme.rp(sum[3 - mine.team])}. Kamu menyumbang {Theme.rp(mine.w)}.` else `Tim A {Theme.rp(sum[1])}, Tim B {Theme.rp(sum[2])}.`
		for _, r in ipairs(rows) do
			if r.team == win then
				top = r
				break
			end
		end
	end
	local page = Ui.sheet({ AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(860, 520), BackgroundColor3 = C.paper, Rotation = -1, ZIndex = 11, Parent = el.over }, C.ink, 5)
	text({ Position = O(28, 14), Size = O(500, 30), FontFace = Theme.SERIF, TextSize = 22, TextColor3 = C.ink, TextXAlignment = LEFT, Text = "KORAN TENGAH MALAM", ZIndex = 12, Parent = page })
	text({ AnchorPoint = V2(1, 0), Position = U(1, -28, 0, 14), Size = O(260, 30), TextSize = 18, TextColor3 = C.deep, TextXAlignment = Enum.TextXAlignment.Right, Text = "Malam ke-" .. paper.night, ZIndex = 12, Parent = page })
	new("Frame", { Position = O(28, 48), Size = U(1, -56, 0, 4), BackgroundColor3 = C.ink, ZIndex = 12, Parent = page })
	text({ Position = O(28, 58), Size = U(1, -56, 0, 56), FontFace = Theme.TITLE, TextSize = 44, TextScaled = false, TextColor3 = C.red, TextXAlignment = LEFT, Text = head, ZIndex = 12, Parent = page })
	local photo = Ui.sheet({ Position = O(30, 124), Size = O(270, 250), BackgroundColor3 = C.red, ClipsDescendants = true, ZIndex = 12, Parent = page }, C.ink, 4)
	for i = 0, 6 do
		new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(16, 460), Rotation = i * 26, BackgroundColor3 = C.deep, ZIndex = 12, Parent = photo })
	end
	Ui.head({ AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = O(270, 270), ZIndex = 13, Parent = photo }, top.look, true)
	text({ Position = O(30, 386), Size = O(270, 60), FontFace = Theme.BODY, TextSize = 19, TextColor3 = C.ink, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, Text = story, ZIndex = 12, Parent = page })
	if mine then
		text({
			Position = O(30, 450),
			Size = O(290, 50),
			TextSize = 18,
			TextColor3 = C.deep,
			TextWrapped = true,
			TextXAlignment = LEFT,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = `{mine.st} karya dicuri, {mine.sv} pencurian digagalkan, +{earned} reputasi.`,
			ZIndex = 12,
			Parent = page,
		})
	end
	for i, r in ipairs(rows) do
		local y = 124 + (i - 1) * 40
		local bg = if r.i == me then C.gold elseif i % 2 == 0 then C.white else Color3.fromHex("E9E0E3")
		local row = new("Frame", { Position = O(322, y), Size = O(508, 36), BackgroundColor3 = bg, ZIndex = 12, Parent = page })
		text({ Position = O(8, 0), Size = O(30, 36), FontFace = Theme.TITLE, TextSize = 24, TextColor3 = C.ink, Text = tostring(i), ZIndex = 13, Parent = row })
		Ui.head({ Position = O(40, -2), Size = O(40, 40), ZIndex = 13, Parent = row }, r.look)
		local who = if r.i == me then "Kamu, " .. r.n else r.n
		text({
			Position = O(86, 0),
			Size = O(208, 36),
			TextSize = 19,
			TextColor3 = C.ink,
			TextXAlignment = LEFT,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = who .. (if paper.team > 0 then ` · {D.TEAM_NAME[r.team]}` else ""),
			ZIndex = 13,
			Parent = row,
		})
		text({ Position = O(296, 0), Size = O(112, 36), TextSize = 20, TextColor3 = C.deep, TextXAlignment = Enum.TextXAlignment.Right, Text = Theme.rp(r.w), ZIndex = 13, Parent = row })
		text({ Position = O(412, 0), Size = O(88, 36), FontFace = Theme.BODY, TextSize = 17, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Right, Text = r.st .. " curian", ZIndex = 13, Parent = row })
	end
	el.back = text({ AnchorPoint = V2(1, 1), Position = U(1, -28, 1, -16), Size = O(500, 36), FontFace = Theme.TITLE, TextSize = 24, TextColor3 = C.ink, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = 12, Parent = page })
	el.over.Visible = true
	page.Position = UDim2.fromScale(0.5, -0.6)
	Ui.tween(page, 0.5, { Position = UDim2.fromScale(0.5, 0.5) })
end

-- ---------- Menonton ----------
function Layar.turn(d)
	if not K.city then
		return
	end
	local i = K.watch
	for _ = 1, D.SEATS do
		i = (i - 1 + d) % D.SEATS + 1
		if not K.city.p[i].off then
			K.watch = i
			return
		end
	end
end

-- ---------- Pembaruan ----------
local step = 0
function Layar.enter(taught)
	step = if taught then 9 else 0
	shown, lastTick = 0, -1
	el.over.Visible = false
	el.cut:ClearAllChildren()
	gui.Enabled = true
end
function Layar.leave()
	gui.Enabled = false
	el.over.Visible = false
	Dunia.hot, Dunia.hint = nil, nil
end
function Layar.learned()
	step = 9
end

local function goalText(v, city, me, p, o, near, gi)
	local own = 0
	for _, s in ipairs(city.g[me].slots) do
		own += if s > 0 then 1 else 0
	end
	local carry = p.carry > 0
	if step == 0 and own >= 2 then
		step = 1
	end
	if step == 1 and v.t > D.OPENING and carry then
		step = 2
	end
	if step == 2 and not carry then
		step = 1
	end
	if step == 0 then
		return "Pergi ke balai lelang dan beli dua karya. Karya yang dipajang menghasilkan uang.", if D.dist(o.x, o.y, 0, 0) > 320 then { 0, 200 } else nil
	elseif step == 1 then
		if v.t < D.OPENING + 1 then
			return "Kumpulkan karya dulu. Segel semua galeri sebentar lagi lepas.", nil
		end
		if near > 0 and not K.ally(near) then
			return if p.card > 0 then "Bersiap di dekat karya incaranmu, lalu tekan Curi." else "Tekan Kartu untuk hadiah 3x lipat, atau langsung Curi.", nil
		end
		local hint, best = nil, 1e9
		if gi == 0 then
			for i = 1, D.SEATS do
				local any = false
				for _, s in ipairs(city.g[i].slots) do
					any = any or s > 0
				end
				if any and not K.ally(i) and not city.p[i].off and v.shield[i] == 0 then
					local x, y = D.doorPos(i)
					local d = D.dist(x, y, o.x, o.y)
					if d < best then
						hint, best = { x, y }, d
					end
				end
			end
		end
		return "Sekarang datangi galeri lawan yang ada karyanya.", hint
	elseif step == 2 then
		return "Bawa pulang ke galerimu. Jangan sampai kena pukul!", nil
	end
	return nil, nil
end

local function statusText(v, city, me, p)
	local function name(i)
		return K.name(i)
	end
	local thief, mate = 0, 0
	for i = 1, D.SEATS do
		local f = v.p[i].from
		if f == me and v.p[i].carry > 0 then
			thief = i
		elseif f > 0 and v.p[i].carry > 0 and K.ally(f, me) then
			mate = i
		end
	end
	local g = city.g[me]
	if p.stun > 0 then
		return "Kamu tersungkur!", true
	elseif K.has(me, "root") then
		return "Kamu tidak bisa bergerak!", true
	elseif thief > 0 then
		return if v.ev == D.EV_BLACKOUT then "Karyamu dicuri dalam gelap!" else `{name(thief)} membawa kabur karyamu!`, true
	elseif g.card > 0 then
		local q = v.p[g.card]
		return if q.prep > 0 then `{name(g.card)} datang dalam {math.ceil(q.prep)}` else `Jaga galerimu! {math.ceil(q.window)}`, true
	elseif p.card > 0 then
		return if p.prep > 0 then `Pertunjukan dimulai dalam {math.ceil(p.prep)}` elseif p.carry > 0 then "Bawa pulang untuk hadiah 3x!" else `Curi sekarang! {math.ceil(p.window)}`, false
	elseif p.carry > 0 then
		return "Bawa pulang!", false
	elseif mate > 0 and v.ev ~= D.EV_BLACKOUT then
		return `{name(mate)} mencuri dari timmu!`, true
	end
	return nil, false
end

local function minimap(v, city, me)
	for i, r in ipairs(el.rooms) do
		r.BackgroundColor3 = if city.p[i].off then C.mid elseif i == me then C.gold elseif K.ally(i) then C.rose elseif v.shield[i] > 0 then C.grey else C.paper
	end
	for i, d in ipairs(el.dots) do
		local o, c = K.pos[i], city.p[i]
		local show = o ~= nil and not c.off and (K.ally(i) or not K.has(i, "hide"))
		d.Visible = show
		if show then
			local mine = v.p[i].from == me and v.p[i].carry > 0 and me > 0
			local big = i == K.focus() or mine or v.wanted == i
			d.Position = UDim2.fromScale(0.5 + o.x / D.BX / 2, 0.5 + o.y / D.BY / 2)
			d.Size = if big then O(13, 13) else O(8, 8)
			d.BackgroundColor3 = if i == K.focus() then C.gold elseif mine then C.red elseif K.ally(i) then C.rose elseif v.wanted == i then C.orange else C.ink
		end
	end
	local pin = if v.lootK > 0 and v.lootBy == 0 then { v.lootX, v.lootY } else Dunia.hint
	el.pin.Visible = pin ~= nil
	if pin then
		el.pin.Position = UDim2.fromScale(0.5 + pin[1] / D.BX / 2, 0.5 + pin[2] / D.BY / 2)
	end
end

local acc = 0
function Layar.frame(dt)
	acc += dt
	if acc < 0.07 or not K.view or not K.city or not gui.Enabled then
		return
	end
	acc = 0
	local v, city, me = K.view, K.city, K.me
	local playing = me > 0
	el.cash.Visible, el.pad.Visible, el.watch.Visible = playing, playing, not playing and v.phase == "main"

	-- Jam dan kejadian
	local left = math.max(0, math.ceil(v.left))
	set(el.time, if v.phase == "main" then Theme.clock(left) else "0:00")
	el.time.TextColor3 = if left <= 30 then C.red else C.ink
	if left <= 10 and left ~= lastTick and v.phase == "main" then
		Suara.fx("tick")
	end
	lastTick = left
	el.event.Visible = v.ev > 0
	if v.ev > 0 then
		set(el.event, `{D.EVENTS[v.ev].n} · {math.ceil(v.evLeft)}`)
	end
	if el.over.Visible and el.back then
		set(el.back, `Kembali ke lobby dalam {left}`)
	end
	minimap(v, city, me)

	el.duel.Visible = v.team > 0
	if v.team > 0 then
		local us, them, side = 0, 0, city.p[math.max(1, K.focus())].team
		for i, q in ipairs(v.p) do
			if not city.p[i].off then
				if city.p[i].team == side then
					us += q.worth
				else
					them += q.worth
				end
			end
		end
		el.duelBar.Size = U(us / math.max(1, us + them), 0, 1, 0)
		local d = us - them
		set(el.place, if math.abs(d) < 1 then "Seri" else (if d > 0 then "Unggul " else "Tertinggal ") .. Theme.rp(math.abs(d)))
	end
	if not playing then
		el.status.Visible, el.goal.Visible = false, false
		if K.watch > 0 then
			set(el.watchName, `Menonton {city.p[K.watch].name}`)
		end
		Suara.heat(false)
		return
	end

	local p, o = v.p[me], K.pos[me]
	if not o then
		return
	end
	-- Uang
	shown += (p.cash - shown) * 0.45
	if math.abs(p.cash - shown) < 2 then
		shown = p.cash
	end
	set(el.money, Theme.rp(shown))
	local inc = D.TICKET
	for _, s in ipairs(city.g[me].slots) do
		local k, out = Kode.slot(s)
		if k > 0 and out == 0 then
			inc += D.incomeOf(k)
		end
	end
	set(el.income, `+{Theme.rp(inc)}/dtk`)
	if v.team == 0 then
		local rank = 1
		for _, q in ipairs(v.p) do
			rank += if q.worth > p.worth then 1 else 0
		end
		set(el.place, "Peringkat " .. rank)
	end

	-- Apa yang bisa dilakukan di sini
	local carry = p.carry > 0
	local onLoot = not carry and v.lootK > 0 and v.lootBy == 0 and D.dist(v.lootX, v.lootY, o.x, o.y) < D.REACH
	local lot, ld = 0, D.BUY_REACH
	for i, l in ipairs(v.lots) do
		if l.k > 0 then
			local x, y = D.lotPos(i, K.t)
			local d = D.dist(x, y, o.x, o.y)
			if d < ld then
				lot, ld = i, d
			end
		end
	end
	local gi, near = D.inGallery(o.x, o.y), D.inGallery(o.x, o.y, 150)
	local slot, sd = 0, D.REACH
	if gi > 0 and not K.ally(gi) then
		for s = 1, D.SLOTS do
			local k, out = Kode.slot(city.g[gi].slots[s])
			if k > 0 and out == 0 then
				local x, y = D.slotPos(gi, s)
				local d = D.dist(x, y + 14, o.x, o.y)
				if d < sd then
					slot, sd = s, d
				end
			end
		end
	end
	Dunia.hot = if carry then nil elseif onLoot then { loot = true } elseif lot > 0 then { lot = lot } elseif slot > 0 then { g = gi, s = slot } else nil

	local t, s, off = "Beli", "", true
	if carry then
		t = "Lari!"
	elseif p.chan > 0 then
		t, s, off = "Angkat", math.floor(p.chan * 100) .. "%", false
	elseif onLoot then
		t, s, off = "Ambil", D.RARITY[D.ART[v.lootK].r].n, false
	elseif lot > 0 then
		local price = D.priceOf(v.lots[lot].k) * (if v.ev == D.EV_SALE then 0.5 else 1)
		s, off = Theme.rp(price), p.cash < price
	elseif slot > 0 then
		local k = Kode.slot(city.g[gi].slots[slot])
		local sealed = v.shield[gi] > 0
		t, s, off = "Curi", if sealed then "disegel" else D.RARITY[D.ART[k].r].n, sealed or p.prep > 0
	elseif gi > 0 and not K.ally(gi) and not city.p[gi].off then
		t = "Curi"
	end
	set(el.a.label, t)
	set(el.a.sub, s)
	el.a.off(off)
	local canCard = p.card == 0 and not carry and p.cardCd <= 0 and near > 0 and not K.ally(near) and not city.p[near].off and v.shield[near] == 0 and city.g[near].card == 0
	el.c.off(not canCard)
	el.c.cool(if p.card == 0 then p.cardCd else 0, D.CARD_CD)
	el.h.off(carry)
	el.d.cool(p.dashCd, D.DASH_CD)
	local look = city.p[me].look
	local sk = D.skillOf(look)
	if el.s.look ~= look then
		el.s.look = look
		set(el.s.label, sk.n)
		if el.s.face then
			el.s.face:Destroy()
		end
		el.s.face = Ui.head({ AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.42, 0), Size = O(78, 78), ZIndex = 2, Parent = el.s.b }, look)
	end
	el.s.off(sk.hit == true and carry)
	el.s.cool(p.skCd, sk.cd)

	-- Toko di galeri sendiri
	el.shop.Visible = gi == me and v.phase == "main"
	if el.shop.Visible then
		local ex = D.EXPAND[city.g[me].open]
		local prices = { math.floor(math.max(100, inc * 9) / 10 + 0.5) * 10, math.floor(math.max(160, inc * 14) / 10 + 0.5) * 10, ex }
		for n, b in ipairs(el.buys) do
			b.b.Visible = prices[n] ~= nil
			if prices[n] then
				set(b.price, Theme.rp(prices[n]))
				b.b.BackgroundColor3 = if p.cash < prices[n] then C.grey else C.paper
			end
		end
	end

	-- Misi, penunjuk, dan status
	local goal, hint = goalText(v, city, me, p, o, near, gi)
	Dunia.hint = if v.phase == "main" then hint else nil
	el.goal.Visible = goal ~= nil and v.phase == "main"
	if goal then
		set(el.goal, goal)
	end
	local st, bad = statusText(v, city, me, p)
	el.status.Visible = st ~= nil and v.phase == "main"
	if st then
		set(el.status, st)
		el.status.BackgroundColor3, el.status.TextColor3 = if bad then C.red else C.gold, if bad then C.white else C.ink
	end
	local hot = carry or p.card > 0 or city.g[me].card > 0
	for i = 1, D.SEATS do
		hot = hot or (v.p[i].from == me and v.p[i].carry > 0)
	end
	Suara.heat(hot)
end

return Layar
