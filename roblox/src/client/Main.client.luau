-- Titik masuk pemain: menghubungkan server, dunia, kendali, dan antarmuka.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local here = script.Parent
RS:WaitForChild("PaperThieves")

local K = require(here:WaitForChild("Keadaan"))
local Efek = require(here:WaitForChild("Efek"))
local Dunia = require(here:WaitForChild("Dunia"))
local Kendali = require(here:WaitForChild("Kendali"))
local Suara = require(here:WaitForChild("Suara"))
local Layar = require(here:WaitForChild("Layar"))
local Lobi = require(here:WaitForChild("Lobi"))
local Kabar = require(here:WaitForChild("Kabar"))

local folder = RS:WaitForChild("Jaringan")
local net = {}
for _, n in ipairs({ "Potret", "Kabar", "Aksi", "Perintah" }) do
	net[n] = folder:WaitForChild(n)
end
local status = folder:WaitForChild("Status")

local holder = Instance.new("Folder")
holder.Name = "PaperThievesLayar"
holder.Parent = workspace
Efek.start(holder)
Dunia.start(holder)
Dunia.arena()
Kendali.start(net)
Layar.build()
Lobi.build(net, status)

local watching, active = false, false
local pending -- isi kota terbaru yang belum digambar

local function core(fn)
	task.spawn(function()
		for _ = 1, 8 do
			if pcall(fn) then
				return
			end
			task.wait(1)
		end
	end)
end
core(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

-- ---------- Ukuran layar ----------
local camera = workspace.CurrentCamera
local function fit()
	local size, touch = camera.ViewportSize, UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	size = Vector2.new(size.X, size.Y - 44)
	Layar.fit(size, touch)
	Lobi.fit(size, touch)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
UserInputService.LastInputTypeChanged:Connect(fit)
fit()

-- ---------- Masuk dan keluar tampilan ronde ----------
local function activate(on)
	if active == on then
		return
	end
	active = on
	Lobi.show(not on)
	Suara.music(on)
	if on then
		Layar.enter(watching or (player:GetAttribute("Taught") or 0) > 0)
		Dunia.sync()
		Kabar.enter()
	else
		Layar.leave()
		Dunia.clear()
		Kendali.bind(false)
	end
	core(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not on)
		StarterGui:SetCore("ResetButtonCallback", not on)
	end)
end
local function subject()
	if not camera.Parent then
		camera = workspace.CurrentCamera
	end
	local want
	if watching and K.me == 0 and K.watch > 0 then
		local char = K.charOf(K.watch)
		want = if char then char:FindFirstChildOfClass("Humanoid") else Dunia.folder:FindFirstChild("Bot" .. K.watch) and Dunia.folder["Bot" .. K.watch].PrimaryPart
	else
		want = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	end
	if want and camera.CameraSubject ~= want then
		camera.CameraSubject = want
	end
end
Lobi.onWatch = function()
	if K.view and K.city then
		watching = true
		K.watch = if K.view.wanted > 0 then K.view.wanted else 1
		if K.city.p[K.watch].off then
			Layar.turn(1)
		end
	end
end
Layar.onLeave = function()
	Suara.fx("click")
	if K.me > 0 then
		net.Perintah:FireServer("keluar")
	end
	watching = false
end
Layar.onHelp = Lobi.help

-- ---------- Pesan dari server ----------
net.Potret.OnClientEvent:Connect(function(b)
	K.push(b, os.clock())
end)
net.Kabar.OnClientEvent:Connect(function(kind, data)
	if kind == "kota" then
		K.setCity(data)
		pending = true
	elseif kind == "ev" then
		if active then
			Kabar.play(data)
		end
	elseif kind == "lobby" then
		watching = false
		activate(false)
		K.clear()
	elseif kind == "info" then
		Lobi.toast(data)
	end
end)
-- Data reputasi sudah dimuat server begitu atribut ini muncul.
task.spawn(function()
	while player:GetAttribute("Rep") == nil do
		task.wait(0.1)
	end
	net.Perintah:FireServer("halo")
	Lobi.refresh()
end)

-- ---------- Tiap bingkai ----------
RunService.Heartbeat:Connect(function(dt)
	Kendali.frame(dt)
end)
RunService:BindToRenderStep("PaperThieves", Enum.RenderPriority.Camera.Value + 1, function(dt)
	K.frame(os.clock())
	if K.me > 0 then
		watching = false
	end
	local ready = K.view ~= nil and K.city ~= nil
	activate(ready and (K.me > 0 or watching))
	if active then
		if pending then
			pending = false
			Dunia.sync()
		end
		Kendali.bind(K.me > 0)
		Dunia.frame(dt)
		Layar.frame(dt)
	end
	subject()
	Efek.frame(dt)
	Suara.frame(dt)
	if Efek.shake > 0 then
		local s, t = Efek.shake * 0.5, os.clock()
		camera.CFrame *= CFrame.new(math.sin(t * 71) * s, math.cos(t * 63) * s, 0)
	end
end)
