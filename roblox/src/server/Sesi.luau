-- Pengatur sesi. Alurnya berputar terus:
--   lobby (hitung mundur + suara mode) -> ronde 6 menit -> hasil 16 detik -> lobby
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Config = require(Shared:WaitForChild("Config"))
local Sim = require(Shared:WaitForChild("Sim"))
local Kode = require(Shared:WaitForChild("Kode"))
local Badan = require(Shared:WaitForChild("Badan"))
local Profil = require(script.Parent:WaitForChild("Profil"))
local Penjaga = require(script.Parent:WaitForChild("Penjaga"))
local Peta = require(script.Parent:WaitForChild("Peta"))

local Sesi = {}
local MODES = { 0, 2, 3, 4 }
local LOBBY_SPEED, LOBBY_JUMP = 22, 50

local net, status -- RemoteEvent dan papan status (atribut)
local recs = {} -- [Player] = catatan sesi
local seats = {} -- [nomor kursi] = Player
local held = {} -- [UserId] = { seat, till } untuk yang terputus
local S -- mesin ronde yang sedang berjalan
local phase, left, night = "lobby", Config.LOBBY_TIME, 0
local acc, snapAcc, seq, cityV, emptyFor = 0, 0, 0, -1, 0
local events = {}
local clockNow = 0
local order = 0
Sesi.paper = nil -- koran ronde terakhir

local function has(player)
	return recs[player]
end

-- ---------- Karakter ----------
local function parts(player)
	local char = player.Character
	if not char then
		return nil
	end
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return nil
	end
	return char, root, hum
end
local function facing(pos, to)
	local flat = Vector3.new(to.X, pos.Y, to.Z)
	return if (flat - pos).Magnitude > 0.1 then CFrame.lookAt(pos, flat) else CFrame.new(pos)
end
local function rootHeight(root, hum)
	return hum.HipHeight + root.Size.Y / 2 + (if hum.RigType == Enum.HumanoidRigType.R6 then 2 else 0)
end
local function toArena(player, x, y, look)
	local char, root, hum = parts(player)
	if not char then
		return
	end
	local pos = Config.toWorld(x, y, rootHeight(root, hum) + 0.4)
	char:PivotTo(if look then facing(pos, look) else CFrame.new(pos) * root.CFrame.Rotation)
	root.AssemblyLinearVelocity = Vector3.zero
	recs[player].guard:moved(x, y, clockNow)
end
local function toLobby(player)
	local char, root, hum = parts(player)
	if not char then
		return
	end
	local a = math.random() * math.pi * 2
	local pos = Config.LOBBY + Vector3.new(math.cos(a) * 22, rootHeight(root, hum) + 0.6, math.sin(a) * 22)
	char:PivotTo(facing(pos, pos + (pos - Config.LOBBY)))
	root.AssemblyLinearVelocity = Vector3.zero
end
local function pace(player, speed, jump)
	local _, _, hum = parts(player)
	if hum then
		if math.abs(hum.WalkSpeed - speed) > 0.05 then
			hum.WalkSpeed = speed
		end
		hum.UseJumpPower = true
		if hum.JumpPower ~= jump then
			hum.JumpPower = jump
		end
	end
end
local function dress(player)
	local char = player.Character
	local p = Profil.get(player)
	if not char or not p then
		return
	end
	Badan.wear(char, p.look)
	for _, q in ipairs(char:GetDescendants()) do
		if q:IsA("BasePart") then
			q.CollisionGroup = "Pencuri"
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end
local function onCharacter(player, char)
	char:WaitForChild("Humanoid", 10)
	char:WaitForChild("HumanoidRootPart", 10)
	char:WaitForChild("Head", 10)
	local rec = recs[player]
	if not rec or player.Character ~= char then
		return
	end
	dress(player)
	task.wait()
	if S and rec.seat > 0 then
		local p = S.p[rec.seat]
		toArena(player, p.x, p.y, Vector3.zero)
	else
		toLobby(player)
		pace(player, LOBBY_SPEED, LOBBY_JUMP)
	end
end

-- ---------- Status untuk semua layar ----------
local function tally()
	local mode, bot, ready, n = {}, {}, 0, 0
	for _, r in pairs(recs) do
		if r.here and not r.afk then
			n += 1
			ready += if r.ready then 1 else 0
			if r.mode then
				mode[r.mode] = (mode[r.mode] or 0) + 1
			end
			if r.bot then
				bot[r.bot] = (bot[r.bot] or 0) + 1
			end
		end
	end
	return mode, bot, ready, n
end
local function setStatus(k, v)
	if status:GetAttribute(k) ~= v then
		status:SetAttribute(k, v)
	end
end
local function publish()
	local mode, bot, ready, n = tally()
	setStatus("Fase", phase)
	setStatus("Sisa", math.max(0, math.ceil(if S then S.left else left)))
	for _, m in ipairs(MODES) do
		setStatus("Mode" .. m, mode[m] or 0)
	end
	for i in ipairs(D.BOTS) do
		setStatus("Bot" .. i, bot[i] or 0)
	end
	setStatus("Siap", ready)
	setStatus("Pemain", n)
	setStatus("Malam", night)
	setStatus("Main", if S then S.team else -1)
	setStatus("Kosong", if S and S.phase == "main" then S:freeSeats() else 0)
end

-- Suara terbanyak menang. Bila seri, diundi di antara yang teratas.
function Sesi.winner(votes, list, fallback)
	local best, tops = 0, {}
	for _, k in ipairs(list) do
		local v = votes[k] or 0
		if v > best then
			best, tops = v, { k }
		elseif v == best and v > 0 then
			table.insert(tops, k)
		end
	end
	return if best == 0 then fallback else tops[math.random(#tops)]
end

-- ---------- Kursi ----------
local function sit(player, seat)
	local rec = recs[player]
	rec.seat, rec.ready, rec.missed = seat, false, 0
	seats[seat] = player
	player:SetAttribute("Kursi", seat)
	local p = S.p[seat]
	rec.warp, rec.leaping = p.warp, false
	toArena(player, p.x, p.y, Vector3.zero)
	pace(player, 0, 0)
end
local function stand(player)
	local rec = recs[player]
	if rec and rec.seat > 0 then
		seats[rec.seat] = nil
		rec.seat = 0
		player:SetAttribute("Kursi", 0)
		toLobby(player)
		pace(player, LOBBY_SPEED, LOBBY_JUMP)
	end
end
local function who()
	local out = {}
	for i, player in pairs(seats) do
		out[i] = { uid = player.UserId, name = player.DisplayName }
	end
	return out
end
local function sendCity(player)
	if not S then
		return
	end
	local city = Kode.city(S, who())
	if player then
		net.Kabar:FireClient(player, "kota", city)
	else
		net.Kabar:FireAllClients("kota", city)
	end
end

-- ---------- Pergantian fase ----------
local function startRound()
	local mode, bot = tally()
	S = Sim.new(math.random, { team = Sesi.winner(mode, MODES, 0), diff = Sesi.winner(bot, { 1, 2, 3 }, 2) })
	night += 1
	S.night = night
	S:drain()
	seats, held, events, acc, snapAcc, cityV, emptyFor = {}, {}, {}, 0, 0, -1, 0
	-- Yang tidak kebagian kursi di ronde lalu didahulukan.
	local list = {}
	for player, r in pairs(recs) do
		if r.here and not r.afk then
			table.insert(list, player)
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = recs[a], recs[b]
		return if ra.missed ~= rb.missed then ra.missed > rb.missed else ra.order < rb.order
	end)
	phase = "ronde"
	for _, player in ipairs(list) do
		local prof = Profil.get(player)
		local seat = S:seat(prof.look, prof.adj, recs[player].side)
		if seat > 0 then
			S:drain()
			sit(player, seat)
			Profil.add(player, "rounds", 1)
		else
			recs[player].missed += 1
			net.Kabar:FireClient(player, "info", "Kursi ronde ini penuh. Kamu didahulukan di ronde berikutnya.")
		end
	end
	S:emit({ e = "night", n = night })
	sendCity()
	publish()
end

local function endRound()
	S, phase, left = nil, "lobby", Config.LOBBY_TIME
	for player, r in pairs(recs) do
		if r.seat > 0 then
			stand(player)
		end
		r.ready = false
	end
	seats, held = {}, {}
	net.Kabar:FireAllClients("lobby")
	publish()
end

-- Koran ronde terakhir, dipajang di lobby.
local function print_(rank)
	local rows = {}
	for i, r in ipairs(rank) do
		local p, player = S.p[r.i], seats[r.i]
		rows[i] = {
			i = r.i,
			n = if player then player.DisplayName else D.LOOKS[p.look].n .. " " .. D.ADJ[p.adj],
			look = p.look,
			team = p.team,
			w = r.w,
			st = r.st,
			sv = r.sv,
			rep = r.rep,
			human = player ~= nil,
		}
	end
	Sesi.paper = { night = night, team = S.team, rows = rows }
	local sum = { 0, 0 }
	if S.team > 0 then
		for _, r in ipairs(rows) do
			sum[r.team] += r.w
		end
	end
	for i, r in ipairs(rows) do
		local player = seats[r.i]
		local won = if S.team > 0 then sum[r.team] > sum[3 - r.team] else i == 1
		if player and won then
			Profil.add(player, "wins", 1)
		end
	end
	if Sesi.onPaper then
		Sesi.onPaper(Sesi.paper)
	end
	return Sesi.paper
end

-- ---------- Ronde berjalan ----------
local function feed(player, rec, dt)
	local p = S.p[rec.seat]
	local char, root = parts(player)
	p.ext = char ~= nil
	if not char then
		return
	end
	local x, y = Config.toSim(root.Position)
	if p.leap then
		rec.leaping = true
		return
	elseif rec.leaping then
		rec.leaping = false
		rec.guard:moved(p.x, p.y, clockNow, 0.45)
	end
	local verdict = if root.Position.Y < -15 then "balik" else rec.guard:check(p.x, p.y, x, y, Sim.speedOf(p), dt, clockNow)
	if verdict == "ok" then
		local v = root.AssemblyLinearVelocity * Config.SKALA
		S:place(rec.seat, x, y, v.X, v.Z)
		local flat = math.sqrt(v.X * v.X + v.Z * v.Z)
		if flat > 30 and p.stun <= 0 then
			S:input(rec.seat, v.X / flat, v.Z / flat)
		else
			S:input(rec.seat, 0, 0)
			local l = root.CFrame.LookVector
			local m = math.sqrt(l.X * l.X + l.Z * l.Z)
			if m > 0.1 and p.stun <= 0 then
				p.fx, p.fy = l.X / m, l.Z / m
			end
		end
	elseif verdict == "balik" then
		toArena(player, p.x, p.y)
	end
end

local GAIN = { steal = "steals", lootwin = "steals", save = "stops" }
local function digest(list)
	for _, e in ipairs(list) do
		table.insert(events, e)
		local player = seats[e.p]
		if player then
			if GAIN[e.e] then
				Profil.add(player, "rep", e.r)
				Profil.add(player, GAIN[e.e], 1)
				if e.e == "steal" then
					Profil.set(player, "taught", 1)
				end
			end
			local g = recs[player].guard
			if e.e == "hit" then
				g:burst(110)
			elseif e.e == "dash" then
				g:burst(D.DASH_SPEED * D.DASH_TIME * 1.25)
			elseif e.e == "skill" and e.id == "seruduk" then
				g:burst(D.DASH_SPEED * 0.42 * 1.25)
			end
		end
		if e.e == "end" then
			e.paper = print_(e.rank)
		end
	end
end

local function runRound(dt)
	acc = math.min(0.25, acc + dt)
	while acc >= Config.STEP do
		acc -= Config.STEP
		for _, player in pairs(seats) do
			feed(player, recs[player], Config.STEP)
		end
		S:step(Config.STEP)
		digest(S:drain())
		for seat, player in pairs(seats) do
			local p, rec = S.p[seat], recs[player]
			if p.warp ~= rec.warp then
				rec.warp = p.warp
				toArena(player, p.x, p.y)
			end
			pace(player, if S.phase == "main" and not p.leap then Sim.speedOf(p) / Config.SKALA else 0, 0)
		end
	end
	for uid, h in pairs(held) do
		if clockNow > h.till then
			held[uid] = nil
			S:leave(h.seat)
		end
	end
	if S.gv ~= cityV then
		cityV = S.gv
		sendCity()
	end
	if #events > 0 then
		net.Kabar:FireAllClients("ev", events)
		events = {}
	end
	snapAcc += dt
	if snapAcc >= Config.SNAP then
		snapAcc = snapAcc % Config.SNAP
		seq += 1
		net.Potret:FireAllClients(Kode.pack(S, seq))
	end
	emptyFor = if next(seats) or next(held) then 0 else emptyFor + dt
	if (S.phase == "end" and S.left <= 0) or emptyFor > Config.EMPTY_TIME then
		endRound()
	end
end

-- ---------- Lobby ----------
local function pads()
	for player, r in pairs(recs) do
		if r.here and r.seat == 0 then
			local _, root = parts(player)
			if root then
				local rel = root.Position - Config.LOBBY
				local on
				for _, pad in ipairs(Peta.PADS) do
					if rel.Y < 12 and (Vector3.new(rel.X, 0, rel.Z) - Vector3.new(pad.x, 0, pad.z)).Magnitude < Peta.PAD_R then
						on = pad.mode
					end
				end
				-- Hanya dihitung saat baru diinjak, supaya pilihan di menu tidak tertimpa.
				if on and on ~= r.pad then
					r.mode = on
					player:SetAttribute("Mode", on)
				end
				r.pad = on
				if root.Position.Y < -30 then
					toLobby(player)
				end
			end
		end
	end
end
local function runLobby(dt)
	local _, _, ready, n = tally()
	if n < Config.MIN_PLAYERS then
		left = Config.LOBBY_TIME
		return
	end
	left -= dt
	if ready == n then
		left = math.min(left, Config.LOBBY_READY)
	end
	if left <= 0 then
		startRound()
	end
end

local pubAcc = 0
function Sesi.step(dt)
	clockNow += dt
	if S then
		runRound(dt)
	else
		runLobby(dt)
	end
	pubAcc += dt
	if pubAcc >= 0.2 then
		pubAcc = 0
		pads()
		publish()
	end
	for _, r in pairs(recs) do
		r.tokens = math.min(40, r.tokens + 25 * dt)
	end
end

-- ---------- Perintah dari pemain ----------
local function spend(player, n)
	local r = recs[player]
	if not r or r.tokens < n then
		return nil
	end
	r.tokens -= n
	return r
end
local CODES = { a = true, h = true, d = true, c = true, g = true, i = true, u = true, s = true }
function Sesi.act(player, code, dx, dy, arg)
	local r = spend(player, 1)
	if not r or not S or r.seat == 0 or type(code) ~= "string" or not CODES[code] then
		return
	end
	if type(dx) == "number" and type(dy) == "number" and dx == dx and dy == dy and math.abs(dx) <= 1.01 and math.abs(dy) <= 1.01 then
		S:input(r.seat, dx, dy)
	end
	local card = if type(arg) == "number" and D.CARDS[arg] then arg else nil
	S:act(r.seat, code, card)
end

local CMD = {}
function CMD.halo(player, r)
	r.here = true
	sendCity(player)
	if Sesi.paper then
		net.Kabar:FireClient(player, "koran", Sesi.paper)
	end
	-- Kembali ke kursi yang dijaga bot setelah sambungan putus.
	local h = held[player.UserId]
	if S and h and S:back(h.seat) then
		held[player.UserId] = nil
		sit(player, h.seat)
	end
end
function CMD.siap(_, r, v)
	r.ready = v == true
end
function CMD.mode(player, r, v)
	if table.find(MODES, v) then
		r.mode = v
		player:SetAttribute("Mode", v)
	end
end
function CMD.bot(player, r, v)
	if D.BOTS[v] then
		r.bot = v
		player:SetAttribute("Bot", v)
	end
end
function CMD.sisi(player, r, v)
	r.side = if v == 1 or v == 2 then v else 0
	player:SetAttribute("Sisi", r.side)
end
function CMD.santai(player, r, v)
	r.afk = v == true
	r.ready = false
	player:SetAttribute("Santai", r.afk)
end
function CMD.topeng(player, r, v)
	local prof, l = Profil.get(player), D.LOOKS[v]
	if r.seat == 0 and prof and l and prof.rep >= l.rep and prof.look ~= v then
		Profil.set(player, "look", v)
		dress(player)
	end
end
function CMD.julukan(player, r)
	local prof = Profil.get(player)
	if r.seat == 0 and prof then
		Profil.set(player, "adj", prof.adj % #D.ADJ + 1)
	end
end
-- Masuk ke ronde yang sedang berjalan, menggantikan satu bot.
function CMD.masuk(player, r)
	if not S or S.phase ~= "main" or r.seat > 0 then
		return
	end
	local prof = Profil.get(player)
	local seat = S:seat(prof.look, prof.adj, r.side)
	if seat == 0 then
		net.Kabar:FireClient(player, "info", "Semua kursi sudah terisi pemain. Tonton dulu, ya.")
		return
	end
	r.afk = false
	player:SetAttribute("Santai", false)
	sit(player, seat)
	Profil.add(player, "rounds", 1)
	cityV = -1
end
function CMD.keluar(player, r)
	if S and r.seat > 0 then
		local seat = r.seat
		stand(player)
		S:leave(seat)
		cityV = -1
	end
end
function Sesi.command(player, cmd, v)
	local r = spend(player, 2)
	if r and type(cmd) == "string" and CMD[cmd] and Profil.get(player) then
		CMD[cmd](player, r, v)
	end
end
-- Patung topeng di lobby.
function Sesi.prompt(player, look)
	local r = recs[player]
	if r and Profil.get(player) then
		if Profil.get(player).rep < D.LOOKS[look].rep then
			net.Kabar:FireClient(player, "info", `Topeng {D.LOOKS[look].n} butuh reputasi {D.LOOKS[look].rep}.`)
		else
			CMD.topeng(player, r, look)
		end
	end
end

-- ---------- Masuk dan keluar server ----------
function Sesi.join(player)
	order += 1
	recs[player] = { seat = 0, ready = false, afk = false, here = false, side = 0, tokens = 40, missed = 0, order = order, guard = Penjaga.new() }
	player:SetAttribute("Kursi", 0)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	player.CharacterAppearanceLoaded:Connect(function()
		dress(player)
	end)
	Profil.load(player)
	if recs[player] and player.Character then
		onCharacter(player, player.Character)
	end
end
function Sesi.leave(player)
	local r = recs[player]
	if r and r.seat > 0 and S then
		seats[r.seat] = nil
		if S.phase == "main" then
			S:hold(r.seat)
			held[player.UserId] = { seat = r.seat, till = clockNow + D.HOLD }
		end
	end
	recs[player] = nil
	Profil.release(player)
end

function Sesi.start(remotes, statusFolder)
	net, status = remotes, statusFolder
	publish()
end
Sesi.has = has
function Sesi.peek()
	return { S = S, phase = phase, left = left, seats = seats, held = held, recs = recs }
end

return Sesi
