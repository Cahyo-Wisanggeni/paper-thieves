-- Uji banyak pemain: kursi, menonton, anti-curang, sambung ulang, dan penyimpanan data.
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

print("Banyak pemain")
P.start()
local me = P.join(7, "Tester", true)
P.play(1)
local others = {}
test("tim 2v2 dengan enam pemain: empat main, dua didahulukan di ronde berikutnya", function()
	for i = 1, 5 do
		others[i] = P.join(100 + i, "Teman" .. i, false)
	end
	P.play(1)
	eq(status("Pemain"), 6)
	P.module("client", P.client, "Kabar").earned = 99 -- sisa ronde sebelumnya
	for _, p in ipairs(others) do
		P.Sesi.command(p, "mode", 2)
		P.Sesi.command(p, "siap", true)
	end
	P.Sesi.command(me, "siap", true)
	P.play(1)
	assert(P.till(function()
		return status("Fase") == "ronde"
	end, 8))
	P.play(1)
	clean()
	eq(status("Main"), 2)
	eq(P.module("client", P.client, "Kabar").earned, 0)
	eq(status("Kosong"), 0)
	local n = 0
	for _, p in ipairs({ me, table.unpack(others) }) do
		n += if p:GetAttribute("Kursi") > 0 then 1 else 0
	end
	eq(n, 4)
	eq(others[4]:GetAttribute("Kursi"), 0)
	eq(others[5]:GetAttribute("Kursi"), 0)
end)
test("teleport dan menembus dinding ditarik balik", function()
	local cheat = others[1]
	P.play(20)
	local seat = cheat:GetAttribute("Kursi")
	local S = P.Sesi.peek().S
	local x, y = S.p[seat].x, S.p[seat].y
	cheat.Character:PivotTo(R.env(P.shared).CFrame.new(-x / 10, 3, -y / 10))
	P.play(0.3)
	assert(P.D.dist(S.p[seat].x, S.p[seat].y, x, y) < 30, "mesin tidak percaya posisi palsu")
	P.play(1)
	local pos = cheat.Character.HumanoidRootPart.CFrame.Position
	assert(P.D.dist(pos.X * 10, pos.Z * 10, x, y) < 30, "karakter dikembalikan")
	-- Lompat ke balik dinding terdekat
	local g = P.D.GALLERIES[seat]
	local out = if g.door.s == "N" or g.door.s == "S" then { g.x - 340, g.y } else { g.x, g.y - 270 }
	S:warpTo(S.p[seat], g.x + (out[1] - g.x) * 0.8, g.y + (out[2] - g.y) * 0.8)
	P.play(0.5)
	local a, b = S.p[seat].x, S.p[seat].y
	cheat.Character:PivotTo(R.env(P.shared).CFrame.new(out[1] / 10, 3, out[2] / 10))
	P.play(1)
	assert(P.D.dist(S.p[seat].x, S.p[seat].y, a, b) < 30, "tidak bisa menembus dinding")
end)
test("aksi aneh dari klien diabaikan", function()
	local p = others[1]
	for _, a in ipairs({ { nil }, { 5 }, { "zz" }, { "a", "x", {} }, { "h", 0 / 0, 1 }, { "d", 99, 99 }, { "c", 0, 0, "halo" } }) do
		P.Sesi.act(p, a[1], a[2], a[3], a[4])
	end
	for _, c in ipairs({ { "mode", 77 }, { "topeng", "x" }, { "bot", {} }, { "__index" }, { 4 }, { "topeng", 999 } }) do
		P.Sesi.command(p, c[1], c[2])
	end
	P.play(0.5)
	clean()
end)
test("menonton ronde dari lobby", function()
	P.Sesi.command(me, "keluar")
	P.play(0.5)
	eq(P.Keadaan.me, 0)
	assert(gui("PaperThievesLobby").Enabled)
	R.side = "client"
	P.Lobi.onWatch()
	R.side = "server"
	P.play(1)
	clean()
	assert(P.Keadaan.watch > 0)
	assert(gui("PaperThievesRonde").Enabled and gui("PaperThievesRonde").Isi.Menonton.Visible)
	R.side = "client"
	P.Layar.turn(1)
	P.Layar.onLeave()
	R.side = "server"
	P.play(0.5)
	assert(gui("PaperThievesLobby").Enabled)
end)
test("masuk di tengah ronde menggantikan bot", function()
	assert(status("Kosong") >= 1)
	press(gui("PaperThievesLobby").Isi.Utama)
	P.play(1)
	clean()
	assert(P.Keadaan.me > 0)
end)
test("pemain yang terputus kembali ke kursinya", function()
	local p = others[2]
	local seat = p:GetAttribute("Kursi")
	assert(seat > 0)
	P.quit(p)
	P.play(2)
	assert(P.Sesi.peek().S.p[seat].held)
	local again = P.join(102, "Teman2", false)
	P.play(1)
	eq(again:GetAttribute("Kursi"), seat)
	others[2] = again
	clean()
end)
test("karakter yang mati muncul lagi di posisi terakhirnya", function()
	local old = me.Character
	old:Destroy()
	P.play(0.5)
	P.character(me)
	P.play(1)
	local o = P.Sesi.peek().S.p[P.Keadaan.me]
	local pos = me.Character.HumanoidRootPart.CFrame.Position
	assert(P.D.dist(pos.X * 10, pos.Z * 10, o.x, o.y) < 40)
	clean()
end)
test("ronde dihentikan bila semua pemain keluar ke lobby", function()
	for _, p in ipairs({ me, table.unpack(others) }) do
		P.Sesi.command(p, "keluar")
		P.Sesi.command(p, "santai", true)
	end
	P.play(P.Config.EMPTY_TIME + 1)
	eq(status("Fase"), "lobby")
	clean()
end)
test("data tersimpan saat keluar, dan tidak tertimpa bila pemuatan gagal", function()
	local p = others[3]
	P.Profil.add(p, "rep", 77)
	P.quit(p)
	P.play(0.2)
	eq(R.store(P.Config.STORE).data.u_103.rep, 77)
	R.storeDown = true
	local q = P.join(103, "Teman3", false)
	P.play(8)
	eq(q:GetAttribute("Rep"), 0)
	P.Profil.add(q, "rep", 5)
	R.storeDown = false
	P.quit(q)
	P.play(0.2)
	eq(R.store(P.Config.STORE).data.u_103.rep, 77)
end)
return T.done()
