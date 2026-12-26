-- Keadaan ronde di sisi pemain: potret terakhir, isi galeri, dan posisi yang dihaluskan.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Config = require(Shared:WaitForChild("Config"))
local Kode = require(Shared:WaitForChild("Kode"))

local K = {
	view = nil, -- potret terbaru dari server
	city = nil, -- isi galeri dan daftar kursi
	pos = {}, -- posisi tiap kursi yang sudah dihaluskan
	me = 0, -- kursi pemain ini, 0 bila di lobby
	watch = 0, -- kursi yang sedang ditonton
}
local buf = {}
local DELAY = 0.12

function K.push(b, now)
	local v = Kode.unpack(b)
	local last = buf[#buf]
	if last then
		local ahead = (v.seq - last.seq) % 65536
		if ahead == 0 or ahead > 32768 then
			return
		end
	end
	v.at = now
	table.insert(buf, v)
	if #buf > 14 then
		table.remove(buf, 1)
	end
	K.view = v
end
function K.clear()
	buf = {}
	K.view, K.city, K.pos, K.me, K.watch = nil, nil, {}, 0, 0
end
function K.setCity(c)
	K.city = c
end

-- Karakter Roblox milik kursi ini, bila ada.
function K.charOf(i)
	local p = K.city and K.city.p[i]
	if not p or p.uid == 0 then
		return nil
	end
	local player = Players:GetPlayerByUserId(p.uid)
	local char = player and player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return if root then char else nil, root
end

function K.frame(now)
	K.me = Players.LocalPlayer:GetAttribute("Kursi") or 0
	if #buf == 0 then
		return
	end
	local at = now - DELAY
	local i = #buf
	while i > 1 and buf[i].at > at do
		i -= 1
	end
	local a, b = buf[i], buf[i + 1] or buf[i]
	local k = if a == b then 0 else math.clamp((at - a.at) / (b.at - a.at), 0, 1)
	for s = 1, D.SEATS do
		local p, q = a.p[s], b.p[s]
		local x, y, fx, fy = q.x, q.y, q.fx, q.fy
		if D.dist(p.x, p.y, q.x, q.y) < 260 then
			x, y = p.x + (q.x - p.x) * k, p.y + (q.y - p.y) * k
			fx, fy = p.fx + (q.fx - p.fx) * k, p.fy + (q.fy - p.fy) * k
		end
		local _, root = K.charOf(s)
		if root then
			x, y = Config.toSim(root.Position)
			local l = root.CFrame.LookVector
			fx, fy = l.X, l.Z
		end
		local o = K.pos[s] or { vx = 0, vy = 0, x = x, y = y }
		K.pos[s] = o
		o.dx, o.dy = x - o.x, y - o.y
		o.x, o.y, o.fx, o.fy, o.root = x, y, fx, fy, root
	end
	-- Waktu ronde berjalan mulus di antara dua potret.
	K.t = K.view.t + (now - K.view.at)
end

function K.has(i, name)
	return K.view ~= nil and Kode.has(K.view.p[i].eff, name)
end
function K.ally(i, j)
	local c = K.city
	j = j or (if K.me > 0 then K.me else K.watch)
	return c ~= nil and j > 0 and c.p[i].team == c.p[j].team and not c.p[i].off
end
function K.name(i)
	return if i == K.me then "Kamu" else (K.city and K.city.p[i].name or "?")
end
-- Kursi yang jadi pusat perhatian: milik sendiri, atau yang ditonton.
function K.focus()
	return if K.me > 0 then K.me else K.watch
end

return K
