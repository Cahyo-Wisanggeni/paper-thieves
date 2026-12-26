-- Panggung uji: menyalakan server dan satu klien, lalu menggerakkan karakter seperti pemain sungguhan.
local R = require("./roblox")
local Place = require("../tools/place")
local rbx = require("@lune/roblox")
local Vector3, CFrame = rbx.Vector3, rbx.CFrame

local P = { R = R, bots = {}, pulled = 0 }
local DT = 1 / 60

function P.module(side, folder, name)
	local old = R.side
	R.side = side
	local m = R.env(folder).require(folder:FindFirstChild(name))
	R.side = old
	return m
end

function P.start(opts)
	opts = opts or {}
	R.viewport, R.touch = opts.viewport, opts.touch
	R.game = Place.make(R)
	local g = R.game
	local ws = g:GetService("Workspace")
	R.create("Camera").Parent = ws
	R.create("Terrain").Parent = ws
	P.players, P.run = g:GetService("Players"), g:GetService("RunService")
	P.server = g:GetService("ServerScriptService").PaperThieves
	P.shared = g:GetService("ReplicatedStorage").PaperThieves
	P.client = g:GetService("StarterPlayer").StarterPlayerScripts.PaperThieves
	P.D, P.Nav, P.Config = P.module("server", P.shared, "Data"), P.module("server", P.shared, "Nav"), P.module("server", P.shared, "Config")
	R.boot(P.server.Main, "server")
	P.Sesi = P.module("server", P.server, "Sesi")
	P.Profil = P.module("server", P.server, "Profil")
end

function P.character(player)
	local c = R.create("Model")
	c.Name = player.Name
	local function part(name, size, y)
		local p = R.create("Part")
		p.Name, p.Size, p.CFrame = name, size, CFrame.new(0, y, 0)
		p.Parent = c
		return p
	end
	local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), 3)
	part("UpperTorso", Vector3.new(2, 1.6, 1), 3.2)
	part("Head", Vector3.new(1.2, 1.2, 1.2), 4.6)
	c.PrimaryPart = root
	local hum = R.create("Humanoid")
	hum.HipHeight, hum.RigType = 2, rbx.Enum.HumanoidRigType.R15
	hum.Parent = c
	c.Parent = R.game:GetService("Workspace")
	player.Character = c
	player.CharacterAdded:Fire(c)
	R.task.delay(0.2, function()
		player.CharacterAppearanceLoaded:Fire(c)
	end)
end
function P.join(id, name, isMe)
	local p = R.create("Player")
	p.Name, p.UserId, p.DisplayName = name, id, name
	local pg = R.create("PlayerGui")
	pg.Parent = p
	p.Parent = P.players
	if isMe then
		R.me = p
	end
	P.players.PlayerAdded:Fire(p)
	P.character(p)
	P.bots[p] = { dir = Vector3.zero }
	if isMe then
		R.boot(P.client.Main, "client")
		for _, n in ipairs({ "Keadaan", "Kendali", "Layar", "Lobi", "Dunia", "Efek" }) do
			P[n] = P.module("client", P.client, n)
		end
	else
		-- Pemain lain hanya mengirim perintah lewat remote, seperti kliennya sendiri.
		R.task.delay(0.3, function()
			P.Sesi.command(p, "halo")
		end)
	end
	return p
end
function P.quit(p)
	P.players.PlayerRemoving:Fire(p)
	P.bots[p] = nil
	if p.Character then
		p.Character:Destroy()
	end
	p.Parent = nil
end

-- Satu bingkai: gerak badan, lalu Heartbeat server dan klien, lalu gambar.
function P.frame()
	R.advance(DT)
	for p, b in pairs(P.bots) do
		local c = p.Character
		local root, hum = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChild("Humanoid")
		if root then
			if b.at and (root.CFrame.Position - b.at).Magnitude > 0.01 then
				b.jump = (b.jump or 0) + 1 -- dipindahkan server atau skill
			end
			local v = b.dir * hum.WalkSpeed
			local push = root:FindFirstChild("Dorong")
			if push and push.Enabled then
				v = Vector3.new(push.PlaneVelocity.X, 0, push.PlaneVelocity.Y)
			end
			if v.Magnitude > 0 then
				local pos = root.CFrame.Position + v * DT
				if pos.Z < 200 then
					local q = { x = pos.X * 10, y = pos.Z * 10 }
					P.D.collide(q)
					pos = Vector3.new(q.x / 10, pos.Y, q.y / 10)
				end
				local look = if b.dir.Magnitude > 0 then b.dir else root.CFrame.LookVector
				c:PivotTo(CFrame.lookAt(pos, pos + look))
			end
			rawget(root, "__props").AssemblyLinearVelocity = v
			rawget(hum, "__props").MoveDirection = b.dir
			b.at = root.CFrame.Position
		end
	end
	P.run.Heartbeat:Fire(DT)
	P.run.Render:Fire(DT)
end
function P.play(sec, each)
	for _ = 1, math.floor(sec / DT + 0.5) do
		if each then
			each()
		end
		P.frame()
	end
end
function P.till(cond, max, each)
	local t = 0
	while not cond() do
		if t > max then
			return false
		end
		if each then
			each()
		end
		P.frame()
		t += DT
	end
	return true
end

-- Pemain otomatis untuk pemain lokal: beli dulu, lalu mencuri dan pulang.
function P.autopilot()
	local K, b, D = P.Keadaan, P.bots[R.me], P.D
	local v, city, me = K.view, K.city, K.me
	b.wait = (b.wait or 0) - DT
	if not v or not city or me == 0 or v.phase ~= "main" then
		b.dir = Vector3.zero
		return
	end
	local o, p = K.pos[me], v.p[me]
	if not o then
		return
	end
	local function go(x, y, near)
		if D.dist(o.x, o.y, x, y) < near then
			b.dir = Vector3.zero
			return true
		end
		local dx, dy = P.Nav.steer(o.x, o.y, x, y)
		local m = math.max(math.sqrt(dx * dx + dy * dy), 0.01)
		b.dir = Vector3.new(dx / m, 0, dy / m)
		return false
	end
	local function press(code)
		if b.wait <= 0 then
			b.wait = 0.25
			b.pressed = b.pressed or {}
			b.pressed[code] = (b.pressed[code] or 0) + 1
			local old = R.side
			R.side = "client"
			P.Kendali.act(code)
			R.side = old
		end
	end
	if p.carry > 0 then
		local x, y = D.homePos(me)
		go(x, y, 12)
		if p.dashCd == 0 then
			press("d")
		end
		return
	end
	if p.chan > 0 then
		b.dir = Vector3.zero
		return
	end
	local n = 0
	for _, s in ipairs(city.g[me].slots) do
		n += if s > 0 then 1 else 0
	end
	if n < 3 or v.t < D.OPENING + 1 then
		local best, bd = 0, 1e9
		for i, l in ipairs(v.lots) do
			local x, y = D.lotPos(i, K.t)
			local d = D.dist(o.x, o.y, x, y)
			if l.k > 0 and D.priceOf(l.k) <= p.cash and d < bd then
				best, bd = i, d
			end
		end
		if best > 0 then
			local x, y = D.lotPos(best, K.t)
			go(x * 1.25, y * 1.25, 20)
			if bd < D.BUY_REACH - 10 then
				press("a")
			end
			return
		end
		go(0, 260, 40)
		return
	end
	local best, bs, bd = 0, 0, 1e9
	for i = 1, 8 do
		if not K.ally(i) and not city.p[i].off and v.shield[i] == 0 then
			for s, q in ipairs(city.g[i].slots) do
				if q >= 10 and q % 10 == 0 then
					local x, y = D.slotPos(i, s)
					local d = D.dist(o.x, o.y, x, y)
					if d < bd then
						best, bs, bd = i, s, d
					end
				end
			end
		end
	end
	if best > 0 then
		local x, y = D.slotPos(best, bs)
		if go(x, y + 26, 20) then
			press("a")
		elseif p.skCd == 0 and bd < 200 then
			press("s")
		elseif bd < 260 and p.card == 0 and p.cardCd == 0 then
			press("c")
		end
	else
		go(0, 260, 40)
	end
end

function P.errors()
	return table.concat(R.errors, "\n---\n")
end

-- Hitung ulang posisi part yang tersambung ke akar yang ditambatkan.
function P.solve(root)
	local up, all = {}, {}
	for _, j in ipairs(root:GetDescendants()) do
		if j:IsA("JointInstance") and j.Part0 and j.Part1 then
			up[j.Part1] = j
			table.insert(all, j)
		end
	end
	local done = {}
	local function place(j)
		if done[j.Part1] then
			return
		end
		done[j.Part1] = true
		if up[j.Part0] then
			place(up[j.Part0])
		end
		rawget(j.Part1, "__props").CFrame = j.Part0.CFrame * j.C0 * j.C1:Inverse()
	end
	for _, j in ipairs(all) do
		place(j)
	end
end

return P
