-- Titik masuk server.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local Peta = require(script.Parent:WaitForChild("Peta"))
local Profil = require(script.Parent:WaitForChild("Profil"))
local Sesi = require(script.Parent:WaitForChild("Sesi"))

-- Pemain tidak saling mendorong, supaya pintu galeri tidak bisa dihalangi.
PhysicsService:RegisterCollisionGroup("Pencuri")
PhysicsService:CollisionGroupSetCollidable("Pencuri", "Pencuri", false)

Peta.build(workspace)

local folder = Instance.new("Folder")
folder.Name = "Jaringan"
local function remote(class, name)
	local r = Instance.new(class)
	r.Name = name
	r.Parent = folder
	return r
end
local net = {
	Potret = remote("UnreliableRemoteEvent", "Potret"), -- posisi dan angka, 20x per detik
	Kabar = remote("RemoteEvent", "Kabar"), -- kejadian, isi galeri, hasil
	Aksi = remote("RemoteEvent", "Aksi"), -- tombol pemain di dalam ronde
	Perintah = remote("RemoteEvent", "Perintah"), -- pilihan di lobby
}
local status = Instance.new("Configuration")
status.Name = "Status"
status.Parent = folder
Sesi.start(net, status)
folder.Parent = RS

net.Aksi.OnServerEvent:Connect(Sesi.act)
net.Perintah.OnServerEvent:Connect(Sesi.command)
for _, m in ipairs(workspace.Lobby.Topeng:GetChildren()) do
	local prompt = m:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt.Triggered:Connect(function(player)
			Sesi.prompt(player, m:GetAttribute("Look"))
		end)
	end
end

-- ---------- Papan di lobby ----------
local function rows(face, list, empty)
	local gui = face:FindFirstChild("Isi")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "Isi"
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0.2
		gui.Parent = face
	end
	gui:ClearAllChildren()
	local function text(t, x, y, w, h, color, align, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position, l.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
		l.Text, l.TextColor3, l.TextXAlignment = t, color, align
		l.FontFace, l.TextScaled = font or Theme.BOLD, true
		l.Parent = gui
	end
	if #list == 0 then
		text(empty, 0.08, 0.4, 0.84, 0.16, Theme.C.grey, Enum.TextXAlignment.Center)
	end
	for i, r in ipairs(list) do
		local y = 0.13 + (i - 1) * 0.083
		local c = if i == 1 then Theme.C.gold else Theme.C.paper
		text(tostring(i), 0.05, y, 0.08, 0.066, c, Enum.TextXAlignment.Left, Theme.TITLE)
		text(r[1], 0.15, y, 0.48, 0.066, c, Enum.TextXAlignment.Left)
		text(r[2], 0.64, y, 0.31, 0.066, c, Enum.TextXAlignment.Right)
	end
end
local repFace, newsFace = workspace.Lobby.PapanReputasi.Layar, workspace.Lobby.PapanKoran.Layar
rows(repFace, {}, "Belum ada catatan. Jadilah yang pertama.")
rows(newsFace, {}, "Terbit setelah ronde pertama selesai.")
Sesi.onPaper = function(paper)
	local list = {}
	for i, r in ipairs(paper.rows) do
		list[i] = { r.n .. (if paper.team > 0 then ` ({D.TEAM_NAME[r.team]})` else ""), Theme.rp(r.w) }
	end
	rows(newsFace, list, "")
end
task.spawn(function()
	while true do
		local list = {}
		for i, r in ipairs(Profil.top()) do
			list[i] = { r.n, Theme.dots(r.rep) }
		end
		if #list > 0 then
			rows(repFace, list, "")
		end
		task.wait(Config.BOARD_EVERY)
	end
end)

-- Menara jam lobby dan papan mode
local clock = workspace.Lobby.MenaraJam.Jam
local MODE_NAME = { [0] = "8 pencuri", [2] = "tim berdua", [3] = "tim bertiga", [4] = "tim berempat" }
local function refresh()
	local ronde = status:GetAttribute("Fase") ~= "lobby"
	local title = if ronde then "RONDE SELESAI DALAM" else "RONDE BERIKUTNYA"
	local time = Theme.clock(status:GetAttribute("Sisa") or 0)
	for _, g in ipairs(clock:GetChildren()) do
		if g:IsA("SurfaceGui") then
			g.Judul.Text, g.Teks.Text = title, time
		end
	end
	for _, m in ipairs(workspace.Lobby.Mode:GetChildren()) do
		local mode = m:GetAttribute("Mode")
		local n = status:GetAttribute("Mode" .. mode) or 0
		local label = m.Papan:FindFirstChildOfClass("SurfaceGui").Suara
		label.Text = if n > 0 then `{n} suara` else MODE_NAME[mode]
	end
end
status.AttributeChanged:Connect(refresh)
refresh()

-- ---------- Pemain ----------
Players.PlayerAdded:Connect(Sesi.join)
Players.PlayerRemoving:Connect(Sesi.leave)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(Sesi.join, p)
end
RunService.Heartbeat:Connect(function(dt)
	Sesi.step(math.min(dt, 0.25))
end)
task.spawn(function()
	while true do
		task.wait(Config.AUTOSAVE)
		Profil.saveAll()
	end
end)
game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(Profil.save, p)
	end
	task.wait(if RunService:IsStudio() then 1 else 4)
end)
