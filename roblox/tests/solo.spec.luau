-- Uji main dari ujung ke ujung: lobby, ronde 6 menit, koran hasil, dan kembali ke lobby.
local P = require("./panggung")
local T = require("./t")
local R = P.R
local test, eq = T.test, T.eq
local function clean()
	assert(#R.errors == 0, "\n" .. P.errors())
end
local function status(k)
	return R.game:GetService("ReplicatedStorage").Jaringan.Status:GetAttribute(k)
end
local function gui(name)
	return R.me.PlayerGui:FindFirstChild(name)
end
local function press(b)
	R.side = "client"
	b.Activated:Fire()
	R.side = "server"
end

print("Main dari ujung ke ujung")
P.start()
R.store(P.Config.STORE).data.u_7 = { rep = 320, look = 6, adj = 3, steals = 4 }
local me = P.join(7, "Tester", true)

test("server dan klien menyala tanpa galat, data lama dimuat", function()
	P.play(1)
	clean()
	eq(me:GetAttribute("Rep"), 320)
	eq(me:GetAttribute("Look"), 6)
	eq(me.leaderstats.Reputasi.Value, 320)
	eq(status("Fase"), "lobby")
	eq(status("Pemain"), 1)
	assert(gui("PaperThievesLobby").Enabled and not gui("PaperThievesRonde").Enabled)
end)
test("pemain muncul di lobby dan bisa melompat di sana", function()
	local pos = me.Character.HumanoidRootPart.CFrame.Position
	assert((pos - P.Config.LOBBY).Magnitude < 40, tostring(pos))
	eq(me.Character.Humanoid.JumpPower, 50)
end)
test("kostum topeng terpasang dan kepala asli disembunyikan", function()
	local suit = me.Character:FindFirstChild("KostumKertas")
	eq(suit:GetAttribute("Look"), 6)
	eq(me.Character.Head.Transparency, 1)
end)
test("topeng diganti dari menu, yang terkunci ditolak", function()
	local net = R.game:GetService("ReplicatedStorage").Jaringan
	net.Perintah:FireServer("topeng", 8)
	P.play(0.2)
	eq(me:GetAttribute("Look"), 6)
	net.Perintah:FireServer("topeng", 1)
	P.play(0.2)
	eq(me:GetAttribute("Look"), 1)
	eq(me.Character.KostumKertas:GetAttribute("Look"), 1)
end)
test("semua panel lobby terbuka tanpa galat", function()
	for _, n in ipairs({ "Topeng", "Mode", "Cara main" }) do
		press(gui("PaperThievesLobby").Isi.Menu:FindFirstChild(n))
		P.play(0.2)
		assert(gui("PaperThievesPanel").Isi:FindFirstChild("Panel"), n)
	end
	R.side = "client"
	P.Lobi.close()
	R.side = "server"
	clean()
end)
test("berdiri di pijakan memberi suara mode", function()
	local env = R.env(P.shared)
	me.Character:PivotTo(env.CFrame.new(P.Config.LOBBY + env.Vector3.new(9, 3, 34)))
	P.play(0.5)
	eq(status("Mode3"), 1)
	R.game:GetService("ReplicatedStorage").Jaringan.Perintah:FireServer("mode", 0)
	P.play(0.3)
	eq(status("Mode0"), 1)
end)
test("tombol Siap memendekkan hitung mundur, lalu ronde dimulai", function()
	assert(status("Sisa") > 10)
	press(gui("PaperThievesLobby").Isi.Utama)
	P.play(0.5)
	assert(status("Sisa") <= 5, status("Sisa"))
	assert(P.till(function()
		return status("Fase") == "ronde"
	end, 6))
	P.play(0.5)
	clean()
	assert(P.Keadaan.me > 0, "dapat kursi")
	assert(gui("PaperThievesRonde").Enabled and not gui("PaperThievesLobby").Enabled)
	local o = P.Keadaan.pos[P.Keadaan.me]
	eq(P.D.inGallery(o.x, o.y), P.Keadaan.me)
	eq(me.Character.Humanoid.JumpPower, 0)
	assert(math.abs(me.Character.Humanoid.WalkSpeed - 23.5) < 0.1)
end)

local counts = { steal = 0, buy = 0, hit = 0 }
R.game:GetService("ReplicatedStorage").Jaringan.Kabar.OnClientEvent:Connect(function(kind, list)
	if kind == "ev" then
		for _, e in ipairs(list) do
			if e.p == P.Keadaan.me and counts[e.e] then
				counts[e.e] += 1
			end
		end
	end
end)
local pulled = 0
local Penjaga = P.module("server", P.server, "Penjaga")
local check = Penjaga.check
Penjaga.check = function(...)
	local r = check(...)
	if r == "balik" then
		pulled += 1
	end
	return r
end
test("pemain otomatis membeli, mencuri, dan pulang selama satu ronde penuh", function()
	local t0 = R.now
	assert(P.till(function()
		return P.Keadaan.view.phase == "end"
	end, 365, P.autopilot))
	print(`        {counts.buy} beli, {counts.steal} curian, {counts.hit} kali terpukul, potret terbesar {R.biggest} byte, {R.played} suara`)
	clean()
	assert(math.abs(R.now - t0 - 359.5) < 1.5, `lama ronde {R.now - t0}`)
	assert(counts.buy >= 3 and counts.steal >= 2)
end)
test("pemain jujur tidak pernah ditarik balik oleh pemeriksa gerak", function()
	eq(pulled, 0)
end)
test("koran hasil muncul dan reputasi bertambah", function()
	P.bots[me].dir *= 0
	P.play(2)
	clean()
	assert(gui("PaperThievesRonde").Isi.Koran.Visible)
	assert(me:GetAttribute("Rep") > 320)
	assert(me.leaderstats.Curian.Value >= 6)
end)
test("kembali ke lobby, layar dibersihkan, dan hitung mundur dimulai lagi", function()
	assert(P.till(function()
		return status("Fase") == "lobby"
	end, 17))
	P.bots[me].dir *= 0
	P.play(2.5)
	clean()
	eq(P.Keadaan.me, 0)
	eq(#P.Dunia.folder:GetChildren(), 0)
	assert(gui("PaperThievesLobby").Enabled and not gui("PaperThievesRonde").Enabled)
	assert(status("Sisa") > 20)
	assert((me.Character.HumanoidRootPart.CFrame.Position - P.Config.LOBBY).Magnitude < 40)
	eq(me.Character.Humanoid.JumpPower, 50)
	assert(R.game:GetService("Workspace").Lobby.PapanKoran.Layar.Isi:FindFirstChildOfClass("TextLabel"))
end)

return T.done()
