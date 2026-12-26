-- Efek kertas: serpihan, tulisan komik, cincin, kilat, api, dan karya yang terbang ke galeri.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local Theme = require(Shared:WaitForChild("Theme"))
local Paper = require(Shared:WaitForChild("Paper"))
local Karya = require(Shared:WaitForChild("Karya"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local C = Theme.C

local Efek = { shake = 0 }
local folder
local live = {}

function Efek.start(parent)
	folder = Instance.new("Folder")
	folder.Name = "Efek"
	folder.Parent = parent
end
local function add(T, step, stop)
	table.insert(live, { t = 0, T = T, step = step, stop = stop })
end
function Efek.frame(dt)
	Efek.shake = math.max(0, Efek.shake - dt * 3)
	for i = #live, 1, -1 do
		local e = live[i]
		e.t += dt
		if e.t >= e.T then
			table.remove(live, i)
			e.stop()
		else
			e.step(e.t / e.T, dt)
		end
	end
end

local bits, count = {}, 0
function Efek.scraps(pos, n, colors, power)
	power = power or 22
	for i = 1, n do
		if count > 130 then
			return
		end
		count += 1
		local s = 0.35 + math.random() * 0.6
		local p = table.remove(bits) or Paper.wedge(folder, Vector3.new(0.05, 1, 1), CFrame.new(), C.paper)
		p.Size, p.Color, p.Transparency, p.Parent = Vector3.new(0.05, s, s * 1.2), colors[(i - 1) % #colors + 1], 0, folder
		local a, v = math.random() * math.pi * 2, power * (0.3 + math.random() * 0.8)
		local vel, at = Vector3.new(math.cos(a) * v, 12 + math.random() * 20, math.sin(a) * v), pos
		local spin = CFrame.Angles(math.random() * 0.3, math.random() * 0.3, math.random() * 0.3)
		local rot = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		add(0.8 + math.random() * 0.7, function(k, dt)
			vel = Vector3.new(vel.X * (1 - dt * 2.4), math.max(vel.Y - 60 * dt, -14), vel.Z * (1 - dt * 2.4))
			at += vel * dt
			if at.Y < 0.3 then
				at = Vector3.new(at.X, 0.3, at.Z)
				vel = Vector3.zero
			else
				rot *= spin
			end
			p.CFrame = CFrame.new(at) * rot
			p.Transparency = math.max(0, k * 3 - 2)
		end, function()
			p.Parent = nil
			table.insert(bits, p)
			count -= 1
		end)
	end
end

local function anchor(pos)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	return a
end
-- Tulisan komik di atas kepala.
function Efek.boom(pos, text, bg, fg)
	local at = anchor(pos + Vector3.new(0, 5.5, 0))
	local g, f = Ui.world({ AlwaysOnTop = true, MaxDistance = 170, Adornee = at, Parent = folder }, #text * 21 + 26, 46)
	local l = Ui.text({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = bg or C.gold, TextColor3 = fg or C.ink, FontFace = Theme.TITLE, TextSize = 32, Text = text, Rotation = math.random(-9, 9), Parent = f })
	Ui.new("UIStroke", { Color = C.ink, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = l })
	local s = Ui.new("UIScale", { Scale = 0.4, Parent = l })
	Ui.tween(s, 0.16, { Scale = 1 })
	add(0.75, function(k)
		if k > 0.75 then
			s.Scale = math.max(0.05, (1 - k) * 4)
		end
	end, function()
		g:Destroy()
		at:Destroy()
	end)
end
function Efek.float(pos, text, color)
	local at = anchor(pos + Vector3.new(0, 7, 0))
	local g, f = Ui.world({ AlwaysOnTop = true, MaxDistance = 200, Adornee = at, Parent = folder }, 320, 34)
	local l = Ui.text({ Size = UDim2.fromScale(1, 1), TextColor3 = color or C.gold, TextSize = 26, Text = text, Parent = f })
	Ui.new("UIStroke", { Color = C.ink, Thickness = 3, Parent = l })
	add(1.4, function(k)
		g.StudsOffset = Vector3.new(0, k * 4, 0)
		l.TextTransparency = math.max(0, k * 3 - 2)
	end, function()
		g:Destroy()
		at:Destroy()
	end)
end
function Efek.ring(pos, radius, color, T)
	local p = Paper.disc(folder, 1, 0.12, CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(math.pi / 2, 0, 0), color)
	p.Transparency = 0.35
	add(T or 0.5, function(k)
		local r = radius * (0.25 + 0.75 * math.sqrt(k)) * 2
		p.Size = Vector3.new(0.12, r, r)
		p.Transparency = 0.35 + k * 0.65
	end, function()
		p:Destroy()
	end)
end
-- Garis menyala melewati beberapa titik. zig = berkelok seperti petir.
function Efek.bolt(points, color, zig)
	local list = {}
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local n = if zig then math.max(2, math.floor((b - a).Magnitude / 3)) else 1
		local prev = a
		for j = 1, n do
			local q = a:Lerp(b, j / n)
			if zig and j < n then
				q += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.4
			end
			local len = (q - prev).Magnitude
			if len > 0.05 then
				local p = Paper.block(folder, Vector3.new(0.4, 0.4, len), CFrame.lookAt((prev + q) / 2, q), color)
				p.Material = Enum.Material.Neon
				table.insert(list, p)
			end
			prev = q
		end
	end
	add(0.45, function(k)
		for _, p in ipairs(list) do
			p.Transparency = k
		end
	end, function()
		for _, p in ipairs(list) do
			p:Destroy()
		end
	end)
end
function Efek.fire(pos, dir)
	local list = {}
	local right = dir:Cross(Vector3.yAxis)
	for i = 1, 22 do
		local s = 1 + math.random() * 1.4
		local p = Paper.wedge(folder, Vector3.new(0.3, s, s), CFrame.new(pos), if i % 3 == 0 then C.gold elseif i % 3 == 1 then C.red else C.orange)
		p.Material = Enum.Material.Neon
		list[i] = { p = p, v = dir * (12 + math.random() * 22) + right * (math.random() - 0.5) * 20 + Vector3.new(0, math.random() * 5, 0), at = pos + Vector3.new(0, 3, 0) }
	end
	add(0.6, function(k, dt)
		for _, q in ipairs(list) do
			q.at += q.v * dt
			q.p.CFrame = CFrame.new(q.at) * CFrame.Angles(k * 9, k * 7, 0)
			q.p.Transparency = k * k
		end
	end, function()
		for _, q in ipairs(list) do
			q.p:Destroy()
		end
	end)
end
-- Karya yang baru dibeli melayang ke galeri pembelinya.
function Efek.fly(k, from, to)
	local m = Karya.build(k)
	m:ScaleTo(0.6)
	m.Parent = folder
	add(0.9, function(t)
		m:PivotTo(CFrame.new(from:Lerp(to, t * t) + Vector3.new(0, 5 + math.sin(t * math.pi) * 16, 0)) * CFrame.Angles(0, t * 9, t * 2))
	end, function()
		m:Destroy()
		Efek.scraps(to + Vector3.new(0, 4, 0), 8, { C.paper, C.gold })
	end)
end

return Efek
