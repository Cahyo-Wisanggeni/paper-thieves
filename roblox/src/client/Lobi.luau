-- Antarmuka lobby: hitung mundur, tombol Siap, pilih topeng, suara mode, dan cara main.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Theme = require(Shared:WaitForChild("Theme"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local Suara = require(script.Parent:WaitForChild("Suara"))
local C, new, text = Theme.C, Ui.new, Ui.text
local V2, U, O = Vector2.new, UDim2.new, UDim2.fromOffset
local LEFT = Enum.TextXAlignment.Left

local Lobi = { onWatch = nil }
local player = Players.LocalPlayer
local net, status
local gui, root, scale
local el = {}
local ready, touch = false, false
local open -- panel yang sedang terbuka
local popRoot, popScale

local function send(cmd, v)
	net.Perintah:FireServer(cmd, v)
end
local function attr(name, default)
	local v = status:GetAttribute(name)
	return if v == nil then default else v
end
local function set(l, t)
	if l.Text ~= t then
		l.Text = t
	end
end

-- ---------- Panel ----------
function Lobi.close()
	if open then
		open:Destroy()
		open = nil
		el.mask, el.vote = nil, nil
	end
end
local function panel(title, w, h)
	Lobi.close()
	Suara.fx("click")
	local shade = new("TextButton", { Name = "Panel", Text = "", AutoButtonColor = false, BackgroundColor3 = C.ink, BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Parent = popRoot })
	shade.Activated:Connect(Lobi.close)
	local page = Ui.sheet({ Name = "Lembar", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(w, h), BackgroundColor3 = C.paper, Active = true, Parent = shade }, C.ink, 5)
	local tag = Ui.sheet({ Position = O(22, -20), Size = O(#title * 17 + 40, 50), BackgroundColor3 = C.red, Rotation = -2, ZIndex = 4, Parent = page }, C.ink, 4)
	text({ Size = U(1, 0, 1, 0), FontFace = Theme.TITLE, TextSize = 30, Text = title, ZIndex = 4, Parent = tag })
	Ui.button(
		{ Name = "Tutup", AnchorPoint = V2(1, 0), Position = U(1, 12, 0, -16), Size = O(50, 46), BackgroundColor3 = C.ink, TextColor3 = C.paper, FontFace = Theme.TITLE, TextSize = 26, Text = "X", ZIndex = 4, Parent = page },
		C.paper,
		3,
		Lobi.close
	)
	open = shade
	return page
end

-- Pilih topeng
local function maskPanel()
	local page = panel("PILIH TOPENG", 960, 500)
	local side = Ui.sheet({ Position = O(24, 46), Size = O(330, 430), BackgroundColor3 = C.red, ClipsDescendants = true, Parent = page }, C.ink, 4)
	for i = 0, 7 do
		new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0, 150), Size = O(18, 700), Rotation = i * 22.5, BackgroundColor3 = C.ray, Parent = side })
	end
	local face = Ui.head({ AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, -8), Size = O(300, 300), ZIndex = 2, Parent = side }, player:GetAttribute("Look") or 1, true)
	local foot = new("Frame", { AnchorPoint = V2(0, 1), Position = U(0, 0, 1, 0), Size = U(1, 0, 0, 150), BackgroundColor3 = C.ink, ZIndex = 3, Parent = side })
	local name = text({ Position = O(14, 6), Size = U(1, -120, 0, 34), FontFace = Theme.TITLE, TextSize = 26, TextXAlignment = LEFT, Text = "", ZIndex = 4, Parent = foot })
	Ui.button({ Name = "Julukan", AnchorPoint = V2(1, 0), Position = U(1, -10, 0, 8), Size = O(94, 30), BackgroundColor3 = C.paper, TextSize = 15, Text = "Ganti julukan", ZIndex = 4, Parent = foot }, C.ink, 2, function()
		Suara.fx("click")
		send("julukan")
	end)
	local skill = text({ Position = O(14, 44), Size = O(10, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = C.red, TextSize = 19, Text = "", ZIndex = 4, Parent = foot })
	new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), Parent = skill })
	local desc = text({ Position = O(14, 76), Size = U(1, -26, 0, 46), FontFace = Theme.BODY, TextSize = 17, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, Text = "", ZIndex = 4, Parent = foot })
	local need = text({ Position = O(14, 122), Size = U(1, -26, 0, 24), FontFace = Theme.BODY, TextSize = 15, TextColor3 = C.gold, TextXAlignment = LEFT, Text = "", ZIndex = 4, Parent = foot })

	local grid = new("Frame", { BackgroundTransparency = 1, Position = O(376, 46), Size = O(562, 430), Parent = page }, {
		new("UIGridLayout", { CellSize = O(104, 100), CellPadding = O(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local cells = {}
	local pick = player:GetAttribute("Look") or 1
	local function show(l)
		pick = l
		local rep = player:GetAttribute("Rep") or 0
		local L, S = D.LOOKS[l], D.skillOf(l)
		Ui.setHead(face, l, true)
		set(name, L.n .. " " .. D.ADJ[player:GetAttribute("Adj") or 1])
		set(skill, S.n)
		set(desc, `{S.d} Jeda {S.cd} detik.`)
		set(need, if rep >= L.rep then `Reputasimu {Theme.dots(rep)}` else `Terkunci. Butuh reputasi {Theme.dots(L.rep)}, kamu punya {Theme.dots(rep)}.`)
	end
	for n, l in ipairs(D.ORDER) do
		local b = Ui.button({ Name = "Topeng" .. l, BackgroundColor3 = C.ink, LayoutOrder = n, Parent = grid }, C.ink, 3)
		local head = Ui.head({ AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = O(96, 96), Parent = b }, l)
		local lock = text({
			AnchorPoint = V2(0.5, 1),
			Position = U(0.5, 0, 1, -3),
			Size = U(1, -8, 0, 22),
			BackgroundTransparency = 0,
			BackgroundColor3 = C.ink,
			TextColor3 = C.gold,
			TextSize = 15,
			Text = "REP " .. D.LOOKS[l].rep,
			ZIndex = 3,
			Parent = b,
		})
		cells[l] = { b = b, head = head, lock = lock }
		b.Activated:Connect(function()
			show(l)
			if (player:GetAttribute("Rep") or 0) >= D.LOOKS[l].rep then
				Suara.fx("click")
				send("topeng", l)
			else
				Suara.fx("no")
			end
		end)
	end
	el.mask = function()
		local rep, look = player:GetAttribute("Rep") or 0, player:GetAttribute("Look")
		for l, c in pairs(cells) do
			local has = rep >= D.LOOKS[l].rep
			c.lock.Visible = not has
			c.head.ImageColor3 = if has then C.white else Color3.fromRGB(46, 44, 54)
			c.b.BackgroundColor3 = if l == look then C.gold elseif has then C.mid else C.ink
		end
		show(pick)
	end
	el.mask()
end

-- Suara mode dan bot
local function votePanel()
	local page = panel("SUARA RONDE BERIKUTNYA", 780, 440)
	local groups = {}
	local function row(y, title, cmd, attrName, prefix, list)
		text({ Position = O(28, y), Size = O(90, 62), FontFace = Theme.TITLE, TextSize = 24, TextColor3 = C.ink, TextXAlignment = LEFT, Text = title, Parent = page })
		local w = (632 - (#list - 1) * 12) / #list
		for i, q in ipairs(list) do
			local b = Ui.button({ Name = title .. i, Position = O(120 + (i - 1) * (w + 12), y), Size = O(w, 62), BackgroundColor3 = C.white, Text = "", Parent = page }, C.ink, 3, function()
				Suara.fx("click")
				send(cmd, q[1])
			end)
			text({ Position = O(0, 4), Size = U(1, 0, 0, 30), FontFace = Theme.TITLE, TextSize = 24, TextColor3 = C.ink, Text = q[2], Parent = b })
			local sub = text({ Position = O(0, 33), Size = U(1, 0, 0, 22), TextSize = 16, TextColor3 = C.deep, Text = "", Parent = b })
			table.insert(groups, { b = b, sub = sub, v = q[1], attr = attrName, key = prefix and (prefix .. q[1]), note = q[3] })
		end
	end
	row(52, "Mode", "mode", "Mode", "Mode", { { 0, "Bebas" }, { 2, "2v2" }, { 3, "3v3" }, { 4, "4v4" } })
	row(132, "Bot", "bot", "Bot", "Bot", { { 1, "Santai" }, { 2, "Normal" }, { 3, "Ganas" } })
	row(212, "Tim", "sisi", "Sisi", nil, { { 0, "Otomatis", "diseimbangkan" }, { 1, "Tim A", "bila mode tim" }, { 2, "Tim B", "bila mode tim" } })
	text({
		Position = O(28, 292),
		Size = U(1, -56, 0, 130),
		FontFace = Theme.BODY,
		TextSize = 19,
		TextColor3 = C.ink,
		TextWrapped = true,
		TextXAlignment = LEFT,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "Suara terbanyak menang, seri diundi. Kamu juga bisa memilih mode dengan berdiri di pijakannya di lobby.\nBebas: delapan pencuri, semua lawan semua. Mode tim: total nilai galeri tertinggi menang, dan curian boleh diantar ke galeri teman.\nBot Santai memberi setengah reputasi, bot Ganas 1,5x lipat.",
		Parent = page,
	})
	el.vote = function()
		for _, g in ipairs(groups) do
			local mine = player:GetAttribute(g.attr)
			g.b.BackgroundColor3 = if mine == g.v or (g.attr == "Sisi" and mine == nil and g.v == 0) then C.gold else C.white
			set(g.sub, if g.key then `{attr(g.key, 0)} suara` else g.note)
		end
	end
	el.vote()
end

function Lobi.help()
	local page = panel("CARA MAIN", 860, 480)
	local list = {
		"Beli karya di balai lelang. Karya yang dipajang menghasilkan uang tiap detik.",
		"Masuk ke galeri lawan, tekan Curi di dekat karya, lalu bawa pulang ke galerimu.",
		`Kirim Kartu sebelum mencuri. Lawan diberi waktu {D.CARD_PREP} detik untuk bersiap, tetapi reputasimu 3x lipat dan ada bonus uang.`,
		"Galerimu didatangi pencuri? Pukul dia sampai karyanya jatuh, atau pasang lem dan bom tinta.",
		"Setiap topeng punya satu skill. Topeng baru terbuka lewat reputasi, yang tersimpan antar-sesi.",
		`Satu ronde {D.ROUND // 60} menit. Nilai galeri ditambah uang tertinggi menang.`,
	}
	for i, t in ipairs(list) do
		local y = 44 + (i - 1) * 50
		text({ Position = O(26, y), Size = O(34, 40), FontFace = Theme.TITLE, TextSize = 30, TextColor3 = C.red, Text = tostring(i), Parent = page })
		text({ Position = O(70, y), Size = U(1, -96, 0, 46), FontFace = Theme.BODY, TextSize = 19, TextColor3 = C.ink, TextWrapped = true, TextXAlignment = LEFT, Text = t, Parent = page })
	end
	local keys = Ui.sheet({ Position = O(24, 354), Size = U(1, -48, 0, 106), BackgroundColor3 = C.ink, Parent = page }, C.ink, 2)
	if touch then
		text({
			Position = O(18, 8),
			Size = U(1, -36, 1, -16),
			FontFace = Theme.BODY,
			TextSize = 21,
			TextWrapped = true,
			TextXAlignment = LEFT,
			Text = "Geser jempol kiri untuk bergerak dan jempol kanan untuk memutar kamera. Tombol Beli/Curi, Pukul, Lesat, Kartu, dan Skill ada di kanan bawah. Lem, Tinta, dan Perluas muncul saat kamu di galeri sendiri.",
			Parent = keys,
		})
		return
	end
	local K2 = { { "E", "Beli / Curi" }, { "F / klik", "Pukul" }, { "Spasi", "Lesat" }, { "Q", "Kartu" }, { "R", "Skill" }, { "1", "Lem" }, { "2", "Tinta" }, { "3", "Perluas" } }
	for i, k in ipairs(K2) do
		local x, y = 18 + ((i - 1) % 4) * 198, 12 + ((i - 1) // 4) * 44
		local w = #k[1] * 10 + 18
		text({ Position = O(x, y), Size = O(w, 34), BackgroundTransparency = 0, BackgroundColor3 = C.gold, TextColor3 = C.ink, TextSize = 18, Text = k[1], Parent = keys })
		text({ Position = O(x + w + 10, y), Size = O(120, 34), TextSize = 19, TextXAlignment = LEFT, Text = k[2], Parent = keys })
	end
end

-- ---------- Tampilan utama ----------
function Lobi.build(remotes, statusFolder)
	net, status = remotes, statusFolder
	gui, root, scale = Ui.screen("PaperThievesLobby", 1)
	local _
	_, popRoot, popScale = Ui.screen("PaperThievesPanel", 5)

	local logo = new("Frame", { Name = "Logo", BackgroundTransparency = 1, Position = O(18, 12), Size = O(420, 110), Rotation = -2, Parent = root })
	Ui.ransom({ Position = O(0, 0), Parent = logo }, "PAPER", 48, 2)
	Ui.ransom({ Position = O(24, 52), Parent = logo }, "THIEVES", 48, 5)

	local card = Ui.sheet({ Name = "Hitungan", AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 10), Size = O(300, 112), BackgroundColor3 = C.ink, Rotation = 0.8, Parent = root }, C.paper, 3)
	el.title = text({ Position = O(0, 6), Size = U(1, 0, 0, 24), TextSize = 19, Text = "Ronde berikutnya", Parent = card })
	el.time = text({ Position = O(0, 28), Size = U(1, 0, 0, 52), FontFace = Theme.TITLE, TextSize = 50, TextColor3 = C.gold, Text = "0:30", Parent = card })
	el.sub = text({ Position = O(0, 80), Size = U(1, 0, 0, 24), FontFace = Theme.BODY, TextSize = 17, Text = "", Parent = card })

	el.go = Ui.button(
		{ Name = "Utama", AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -20), Size = O(330, 82), BackgroundColor3 = C.gold, FontFace = Theme.TITLE, TextSize = 38, Text = "SIAP!", Rotation = -1, Parent = root },
		C.ink,
		5,
		function()
			Suara.fx("click")
			if attr("Fase", "lobby") ~= "lobby" then
				if attr("Kosong", 0) > 0 then
					send("masuk")
				elseif Lobi.onWatch then
					Lobi.onWatch()
				end
				return
			end
			ready = not ready
			send("siap", ready)
			Lobi.refresh()
		end
	)
	el.watch = Ui.button(
		{ Name = "Tonton", AnchorPoint = V2(0, 1), Position = U(0.5, 180, 1, -24), Size = O(130, 60), BackgroundColor3 = C.paper, FontFace = Theme.TITLE, Text = "Tonton", Visible = false, Parent = root },
		C.ink,
		4,
		function()
			Suara.fx("click")
			if Lobi.onWatch then
				Lobi.onWatch()
			end
		end
	)

	local menu = new("Frame", { Name = "Menu", BackgroundTransparency = 1, AnchorPoint = V2(1, 0.5), Position = U(1, -18, 0.5, 6), Size = O(170, 268), Parent = root }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function item(name, order, color, fg, fn)
		return Ui.button({ Name = name, Size = O(166, 56), BackgroundColor3 = color, TextColor3 = fg, FontFace = Theme.TITLE, TextSize = 24, Text = name, LayoutOrder = order, Rotation = (order % 2) * 2 - 1, Parent = menu }, C.ink, 4, fn)
	end
	item("Topeng", 1, C.red, C.white, maskPanel)
	item("Mode", 2, C.paper, C.ink, votePanel)
	item("Cara main", 3, C.paper, C.ink, Lobi.help)
	el.afk = item("Ikut main", 4, C.ink, C.paper, function()
		Suara.fx("click")
		send("santai", not player:GetAttribute("Santai"))
		ready = false
	end)
	el.toast = text({
		Name = "Pesan",
		AnchorPoint = V2(0.5, 0),
		Position = U(0.5, 0, 0, 136),
		Size = O(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 0,
		BackgroundColor3 = C.red,
		TextSize = 20,
		Text = "",
		Visible = false,
		Parent = root,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), Parent = el.toast })
	new("UIStroke", { Color = C.ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = el.toast })

	status.AttributeChanged:Connect(Lobi.refresh)
	player.AttributeChanged:Connect(Lobi.refresh)
	Lobi.refresh()
end

function Lobi.fit(size, onTouch)
	touch = onTouch
	local k = Ui.fit(size, touch)
	for s, r in pairs({ [scale] = root, [popScale] = popRoot }) do
		s.Scale = k
		r.Size = UDim2.fromScale(1 / k, 1 / k)
	end
end

local toastN = 0
function Lobi.toast(t)
	toastN += 1
	local mine = toastN
	el.toast.Text, el.toast.Visible = t, true
	task.delay(4, function()
		if toastN == mine then
			el.toast.Visible = false
		end
	end)
end

local MODE = { [0] = "Bebas", [2] = "2v2", [3] = "3v3", [4] = "4v4" }
function Lobi.refresh()
	if not gui then
		return
	end
	local ronde, left = attr("Fase", "lobby") ~= "lobby", attr("Sisa", 0)
	local afk = player:GetAttribute("Santai") == true
	set(el.time, Theme.clock(left))
	set(el.afk, if afk then "Santai dulu" else "Ikut main")
	el.afk.BackgroundColor3 = if afk then C.grey else C.ink
	if ronde then
		ready = false
		local free = attr("Kosong", 0)
		set(el.title, "Ronde sedang berjalan")
		set(el.sub, `Mode {MODE[attr("Main", 0)] or "Bebas"} · {free} kursi masih dijaga bot`)
		set(el.go, if free > 0 then "MASUK SEKARANG" else "TONTON")
		el.go.TextSize = 32
		el.go.BackgroundColor3 = C.gold
		el.watch.Visible = free > 0
	else
		set(el.title, "Ronde berikutnya")
		set(el.sub, `{attr("Siap", 0)} dari {attr("Pemain", 0)} pemain siap`)
		set(el.go, if ready then "MENUNGGU..." else "SIAP!")
		el.go.TextSize = 38
		el.go.BackgroundColor3 = if ready then C.paper else C.gold
		el.go.Visible = not afk
		el.watch.Visible = false
	end
	if ronde then
		el.go.Visible = true
	end
	if el.mask then
		el.mask()
	end
	if el.vote then
		el.vote()
	end
	Lobi.statues()
end

-- Patung topeng yang masih terkunci tampil sebagai siluet.
local tones = {}
function Lobi.statues()
	local rep, look = player:GetAttribute("Rep"), player:GetAttribute("Look")
	local hall = workspace:FindFirstChild("Lobby") and workspace.Lobby:FindFirstChild("Topeng")
	if not rep or not hall then
		return
	end
	for _, m in ipairs(hall:GetChildren()) do
		local l = m:GetAttribute("Look")
		local has = rep >= D.LOOKS[l].rep
		local t = tones[l]
		if not t then
			t = { has = true, list = {} }
			for _, p in ipairs(m.Tubuh:GetDescendants()) do
				if p:IsA("BasePart") then
					table.insert(t.list, { p, p.Color })
				end
			end
			tones[l] = t
		end
		if t.has ~= has then
			t.has = has
			for _, q in ipairs(t.list) do
				q[1].Color = if has then q[2] else C.mid
			end
		end
		m.Tepi.Color = if l == look then C.red elseif has then C.gold else C.grey
	end
end

function Lobi.show(on)
	if gui.Enabled ~= on then
		gui.Enabled = on
		if not on then
			Lobi.close()
			ready = false
		end
	end
end

return Lobi
