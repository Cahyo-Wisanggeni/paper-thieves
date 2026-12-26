-- Aturan permainan satu per satu. Isinya sama dengan test/sim.test.mjs di versi web, ditambah aturan khusus Roblox.
local load = require("./load")
local T = require("./t")
local test, eq = T.test, T.eq
local D, Sim, Nav = load("shared/Data"), load("shared/Sim"), load("shared/Nav")

local function seeded(s)
	return function()
		s = bit32.band(s * 1103515 + 1013904223, 0x7fffffff)
		s = bit32.bxor(s, bit32.rshift(s, 13))
		return s / 0x80000000
	end
end
local function run(S, sec)
	local ev = {}
	for _ = 1, math.floor(sec * 30 + 0.5) do
		S:step(1 / 30)
		for _, e in ipairs(S:drain()) do
			table.insert(ev, e)
		end
	end
	return ev
end
local function find(ev, kind)
	for _, e in ipairs(ev) do
		if e.e == kind then
			return e
		end
	end
	return nil
end
local function count(ev, kind)
	local n = 0
	for _, e in ipairs(ev) do
		if e.e == kind then
			n += 1
		end
	end
	return n
end
local function put(S, i, x, y)
	local p = S.p[i]
	p.x, p.y, p.vx, p.vy, p.kx, p.ky = x, y, 0, 0, 0, 0
end
-- Sim tanpa gangguan bot: semua kursi dianggap manusia yang diam.
local function quiet(opts)
	local S = Sim.new(seeded(7), opts)
	for _, p in ipairs(S.p) do
		p.human = true
	end
	S:drain()
	S.t, S.sched = 20, {}
	for _, g in ipairs(S.g) do
		g.shield = 0
	end
	return S
end
local function atArt(S, i, g, s)
	local x, y = D.slotPos(g, s or 1)
	put(S, i, x, y + 30)
end
local function home(S, i, g)
	put(S, i, S:homeOf(g or i))
end
local function carry(g)
	return { g = g, s = 1, id = 0, k = 1, card = false }
end

print("Aturan dasar")
test("membeli memotong uang dan memajang karya", function()
	local S = quiet()
	for i, l in ipairs(S.lots) do
		l.k = if i == 1 then 1 else 0
	end
	local x, y = D.lotPos(1, S.t)
	put(S, 1, x * 1.2, y * 1.2)
	assert(S:act(1, "a"))
	eq(S.p[1].cash, 200)
	eq(S.g[1].slots[1].k, 1)
	eq(S.lots[1].k, 0)
end)
test("tidak bisa membeli tanpa uang cukup", function()
	local S = quiet()
	for i, l in ipairs(S.lots) do
		l.k = if i == 1 then 11 else 0
	end
	local x, y = D.lotPos(1, S.t)
	put(S, 1, x * 1.2, y * 1.2)
	eq(S:act(1, "a"), false)
	eq(S.p[1].cash, 300)
end)
test("karya tetap milik korban sampai pencuri tiba di markas, tanpa duplikasi", function()
	local S = quiet()
	S:store(2, 8)
	local id = S.g[2].slots[1].id
	atArt(S, 1, 2)
	S:act(1, "a")
	assert(find(run(S, 1), "lift"))
	eq(S.g[2].slots[1].id, id)
	eq(S.g[2].slots[1].out, 1)
	eq(S.g[1].slots[1], nil)
	home(S, 1)
	assert(find(run(S, 0.1), "steal"))
	eq(S.g[2].slots[1], nil)
	eq(S.g[1].slots[1].k, 8)
	assert(S.g[2].shield > 0, "galeri korban disegel")
	eq(S.p[2].revenge, 1)
	assert(S.p[2].cash >= 2400, "asuransi 30%")
end)
test("pencuri yang dipukul menjatuhkan karya kembali ke pemilik", function()
	local S = quiet()
	S:store(2, 5)
	atArt(S, 1, 2)
	S:act(1, "a")
	run(S, 1.4)
	assert(S.p[1].carry)
	put(S, 2, S.p[1].x + 40, S.p[1].y)
	S:act(2, "h")
	eq(S.p[1].carry, nil)
	eq(S.g[2].slots[1].out, 0)
	assert(S.p[1].stun > 0)
	eq(S.p[2].rep, 10)
end)
test("kartu menunda pencurian lalu melipatkan hadiah", function()
	local S = quiet()
	S:store(2, 5)
	atArt(S, 1, 2)
	assert(S:act(1, "c", 3))
	eq(S:act(1, "a"), false)
	run(S, D.CARD_PREP + 0.2)
	atArt(S, 1, 2)
	assert(S:act(1, "a"))
	run(S, 1)
	home(S, 1)
	local e = find(run(S, 0.1), "steal")
	eq(e.card, true)
	eq(e.r, 75)
	eq(e.cash, 270)
	eq(S.g[2].card, 0)
end)
test("kartu hangus bila waktunya habis", function()
	local S = quiet()
	S:store(2, 5)
	atArt(S, 1, 2)
	S:act(1, "c")
	assert(find(run(S, D.CARD_PREP + D.CARD_WINDOW + 1), "cardfail"))
	eq(S.p[1].card, nil)
end)
test("galeri tersegel tidak bisa dicuri", function()
	local S = quiet()
	S:store(2, 5)
	S.g[2].shield = 10
	atArt(S, 1, 2)
	eq(S:act(1, "a"), false)
	eq(S:act(1, "c"), false)
end)
test("bom tinta melumpuhkan pencuri, bukan pemiliknya", function()
	local S = quiet()
	S.p[2].cash = 999
	home(S, 2)
	assert(S:act(2, "i"))
	run(S, 0.2)
	eq(S.p[2].stun, 0)
	local t = S.g[2].traps[1]
	put(S, 2, 300, 300)
	put(S, 1, t.x, t.y)
	run(S, 0.1)
	assert(S.p[1].stun > 0)
	eq(#S.g[2].traps, 0)
end)
test("galeri penuh menjual karya termurah, bukan menggandakan", function()
	local S = quiet()
	for _ = 1, 6 do
		S:store(1, 1)
	end
	local c = S.p[1].cash
	assert(S:store(1, 8))
	eq(S.p[1].cash, c + 50)
	local n = 0
	for s = 1, 10 do
		n += if S.g[1].slots[s] then 1 else 0
	end
	eq(n, 6)
	eq(S:store(1, 1), false)
end)
test("masuk dan keluar kursi", function()
	local S = Sim.new(seeded(5))
	local a, b = S:seat(3, 4), S:seat(2, 2)
	assert(a ~= b)
	for _ = 1, 6 do
		assert(S:seat(1, 1) > 0)
	end
	eq(S:seat(1, 1), 0)
	S:leave(a)
	eq(S:seat(1, 1), a)
end)

print("Skill")
local function duel(look, dx)
	local S = quiet()
	for i, p in ipairs(S.p) do
		p.skCd = 0
		put(S, i, -1100 + i * 40, 1000)
	end
	S.p[1].look = look
	put(S, 1, -400, 380)
	put(S, 2, -400 + (dx or 100), 380)
	S.p[1].fx, S.p[1].fy = 1, 0
	return S
end
local function cast(S)
	assert(S:act(1, "s"), "skill ditolak")
	return find(S:drain(), "skill")
end
test("setiap karakter punya skill, dan jedanya berlaku", function()
	for i, l in ipairs(D.LOOKS) do
		local S = duel(i)
		assert(S:act(1, "s"), l.n)
		eq(S.p[1].skCd, D.skillOf(i).cd, l.n)
		run(S, 0.7)
		eq(S:act(1, "s"), false, l.n)
	end
end)
test("tukar menukar posisi dan memindahkan kedua karakter", function()
	local S = duel(1)
	local a, b = S.p[1].warp, S.p[2].warp
	S:act(1, "s")
	eq(S.p[1].x, -300)
	eq(S.p[2].x, -400)
	eq(S.p[1].warp, a + 1)
	eq(S.p[2].warp, b + 1)
end)
test("terbang melewati dinding tanpa tersangkut", function()
	local S = duel(3)
	local g = D.GALLERIES[1]
	put(S, 1, g.x - 360, g.y)
	S:act(1, "s")
	run(S, 0.7)
	eq(D.inGallery(S.p[1].x, S.p[1].y), 1)
end)
test("seruduk, api, dan terkam menjatuhkan lawan, tetapi tidak saat membawa karya", function()
	for _, l in ipairs({ 7, 8, 12 }) do
		local S = duel(l)
		S:act(1, "s")
		run(S, 0.4)
		assert(S.p[2].stun > 0, D.LOOKS[l].n)
		local Z = duel(l)
		Z.p[1].carry = carry(3)
		eq(Z:act(1, "s"), false)
	end
end)
test("perisai menahan pukulan", function()
	local S = duel(9, 50)
	S:act(1, "s")
	S:act(2, "h")
	eq(S.p[1].stun, 0)
end)
test("hipnotis menghentikan lawan tanpa menjatuhkan karya", function()
	local S = duel(10)
	S.p[2].carry = carry(3)
	S:act(1, "s")
	S:input(2, 1, 0)
	local x = S.p[2].x
	run(S, 1)
	assert(math.abs(S.p[2].x - x) < 2)
	assert(S.p[2].carry)
end)
test("pisang mengenai lawan, bukan pemiliknya", function()
	local S = duel(11)
	S:act(1, "s")
	run(S, 0.3)
	eq(S.p[1].stun, 0)
	put(S, 2, -400, 380)
	run(S, 0.1)
	assert(S.p[2].stun > 0)
	eq(#S.bn, 0)
end)
test("kartu liar meniru skill lawan terdekat", function()
	local S = duel(13)
	S.p[2].look = 9
	eq(cast(S).id, "perisai")
	assert(S.p[1].guard > 0)
	eq(S.p[1].skCd, D.SKILL.liar.cd)
end)
test("retas membuka segel dan perangkap galeri lawan, tetapi tidak saat pembukaan", function()
	local S = duel(14)
	S.p[1].x, S.p[1].y = -400, 640
	S.g[5].shield = 20
	table.insert(S.g[5].traps, { kind = 1, x = 0, y = 720, life = 9 })
	eq(cast(S).g, 5)
	eq(S.g[5].shield, 0)
	eq(#S.g[5].traps, 0)
	local Z = duel(14)
	Z.t = 5
	eq(Z:act(1, "s"), false)
	eq(Z.p[1].skCd, 0)
end)
test("hantam dan bom menjatuhkan lawan di jangkauannya saja", function()
	local A = duel(15)
	cast(A)
	assert(A.p[2].stun > 0)
	local B = duel(15, 200)
	cast(B)
	eq(B.p[2].stun, 0)
	local C = duel(16, 200)
	cast(C)
	run(C, 0.6)
	eq(C.p[2].stun, 0)
	run(C, 0.5)
	assert(C.p[2].stun > 0)
	eq(C.p[1].stun, 0)
	eq(#C.bm, 0)
end)
test("setrum menyambar paling banyak tiga lawan", function()
	local S = duel(17)
	for n, i in ipairs({ 3, 4, 5 }) do
		put(S, i, -300 + n * 60, 380)
	end
	eq(#cast(S).hs, 3)
	local n = 0
	for _, p in ipairs(S.p) do
		n += if p.root > 0 then 1 else 0
	end
	eq(n, 3)
end)
test("cambuk menarik lawan ke dekat pemakainya", function()
	local S = duel(18, 260)
	cast(S)
	run(S, 0.4)
	assert(D.dist(S.p[1].x, S.p[1].y, S.p[2].x, S.p[2].y) < 75)
end)
test("salto mempersingkat jeda lesat", function()
	local S = duel(19)
	cast(S)
	assert(S:act(1, "d"))
	run(S, 0.5)
	assert(S:act(1, "d"))
	run(S, 4)
	S:act(1, "d")
	run(S, 0.5)
	eq(S:act(1, "d"), false)
end)
test("sergap muncul di dekat pencuri, atau pulang bila tidak ada", function()
	local S = duel(20)
	S:store(1, 5)
	S.p[2].carry = { g = 1, s = 1, id = S.g[1].slots[1].id, k = 5 }
	S.g[1].slots[1].out = 2
	put(S, 2, 900, 380)
	cast(S)
	assert(D.dist(S.p[1].x, S.p[1].y, 900, 380) < 90)
	local Z = duel(20)
	cast(Z)
	eq(D.inGallery(Z.p[1].x, Z.p[1].y), 1)
	Z.p[1].skCd = 0
	eq(Z:act(1, "s"), false)
end)

print("Tim")
test("2v2, 3v3, dan 4v4 membuka kursi yang benar", function()
	for x = 2, 4 do
		local S = Sim.new(seeded(1), { team = x })
		local on, a = 0, 0
		for _, p in ipairs(S.p) do
			on += if p.off then 0 else 1
			a += if not p.off and p.team == 1 then 1 else 0
		end
		eq(on, x * 2)
		eq(a, x)
		local n = 0
		while S:seat(1, 1) > 0 do
			n += 1
		end
		eq(n, x * 2)
	end
end)
test("pemain baru diseimbangkan ke dua tim, atau ke sisi yang dipilih", function()
	local S = Sim.new(seeded(1), { team = 3 })
	local a, b = S.p[S:seat(1, 1)].team, S.p[S:seat(2, 1)].team
	assert(a ~= b)
	local Z = Sim.new(seeded(1), { team = 3 })
	for _ = 1, 3 do
		eq(Z.p[Z:seat(1, 1, 2)].team, 2)
	end
	eq(Z.p[Z:seat(1, 1, 2)].team, 1)
end)
test("teman setim tidak bisa dipukul, dicuri, dikirimi kartu, atau kena perangkap", function()
	local S = quiet({ team = 2 })
	S:store(3, 8)
	atArt(S, 1, 3)
	eq(S:act(1, "a"), false)
	eq(S:act(1, "c"), false)
	put(S, 3, S.p[1].x + 40, S.p[1].y)
	S:act(1, "h")
	eq(S.p[3].stun, 0)
	table.insert(S.g[3].traps, { kind = 1, x = S.p[1].x, y = S.p[1].y, life = 99 })
	run(S, 0.2)
	eq(S.p[1].stun, 0)
	put(S, 5, S.p[1].x + 40, S.p[1].y)
	S.p[1].hitCd = 0
	S:act(1, "h")
	assert(S.p[5].stun > 0)
end)
test("curian boleh diantar ke galeri teman setim", function()
	local S = quiet({ team = 2 })
	S:store(5, 8)
	atArt(S, 1, 5)
	S:act(1, "a")
	run(S, 1)
	assert(S.p[1].carry)
	home(S, 1, 3)
	run(S, 0.1)
	eq(S.p[1].carry, nil)
	eq(S.g[3].slots[1].k, 8)
	eq(S.p[1].steals, 1)
end)

print("Kejadian malam, buronan, dan sambungan")
test("lelang kilat memotong harga", function()
	local S = quiet()
	S:begin(D.EV_SALE)
	for i, l in ipairs(S.lots) do
		l.k = if i == 1 then 1 else 0
	end
	local x, y = D.lotPos(1, S.t)
	put(S, 1, x * 1.2, y * 1.2)
	assert(S:act(1, "a"))
	eq(S.p[1].cash, 250)
end)
test("karya di truk diambil, jatuh saat dipukul, lalu bisa diantar orang lain", function()
	local S = quiet()
	S:begin(D.EV_TRUCK)
	put(S, 1, S.loot.x, S.loot.y + 20)
	assert(S:act(1, "a"))
	run(S, 1.4)
	eq(S.p[1].carry.g, 0)
	put(S, 2, S.p[1].x + 40, S.p[1].y)
	S:act(2, "h")
	eq(S.p[1].carry, nil)
	eq(S.loot.by, 0)
	put(S, 2, S.loot.x, S.loot.y)
	S:act(2, "a")
	run(S, 1)
	assert(S.p[2].carry)
	home(S, 2)
	assert(find(run(S, 0.1), "lootwin"))
	eq(S.loot, nil)
	assert(S.g[2].slots[1])
	eq(S.evn, nil)
end)
test("ronde selesai saat karya truk sedang dibawa", function()
	local S = quiet()
	S:begin(D.EV_TRUCK)
	S.loot.by = 1
	S.p[1].carry = { g = 0, s = 0, id = S.loot.id, k = S.loot.k, card = false }
	S.left = 0.01
	run(S, 0.1)
	eq(S.phase, "end")
end)
test("mencuri dari buronan memberi bonus", function()
	local S = quiet()
	S:store(2, 5)
	S.wanted = 2
	atArt(S, 1, 2)
	S:act(1, "a")
	run(S, 1)
	home(S, 1)
	local e = find(run(S, 0.1), "steal")
	eq(e.wt, true)
	eq(e.r, 38)
	eq(e.cash, 360)
end)
test("kursi yang putus dijaga, tidak bisa diambil orang, dan bisa kembali", function()
	local S = Sim.new(seeded(5), { team = 2 })
	local a = S:seat(4, 2)
	S:hold(a)
	eq(S.p[a].human, false)
	local n = 0
	while S:seat(1, 1) > 0 do
		n += 1
	end
	eq(n, 3)
	assert(S:back(a))
	eq(S.p[a].look, 4)
	assert(S.p[a].human)
	eq(S:back(a), false)
end)

print("Khusus Roblox")
test("pemain dengan karakter Roblox tidak digerakkan mesin, kecuali saat melompat", function()
	local S = duel(3)
	local p = S.p[1]
	p.ext = true
	S:input(1, 1, 0)
	run(S, 0.5)
	eq(p.x, -400)
	S:place(1, -390, 380, 235, 0)
	eq(p.x, -390)
	S:act(1, "s")
	run(S, 0.2)
	S:place(1, -390, 380)
	assert(p.x > -390, "posisi klien diabaikan selama terbang")
	run(S, 0.5)
	assert(p.x < -80 and p.x > -100, p.x)
end)
test("titik mendarat yang dikirim ke layar sama dengan posisi akhir di server", function()
	local S = duel(3)
	local w = D.WALLS[1]
	put(S, 1, (w.x0 + w.x1) / 2, w.y0 - 300)
	S.p[1].fx, S.p[1].fy = 0, 1
	S:act(1, "s")
	local e = find(S:drain(), "leap")
	run(S, 0.7)
	assert(D.dist(S.p[1].x, S.p[1].y, e.x, e.y) < 1.5)
end)
test("bot selalu punya jalan dari markas ke setiap galeri", function()
	for a = 1, 8 do
		for b = 1, 8 do
			local p = { vx = 0, vy = 0, kx = 0, ky = 0, dash = 0 }
			p.x, p.y = D.homePos(a)
			local tx, ty = D.slotPos(b, 1)
			local t = 0
			while D.dist(p.x, p.y, tx, ty + 26) > 25 do
				local x, y = Nav.steer(p.x, p.y, tx, ty + 26)
				local m = math.max(math.sqrt(x * x + y * y), 0.01)
				D.stepBody(p, x / m, y / m, D.SPEED, 1 / 30)
				t += 1 / 30
				assert(t < 30, `macet dari galeri {a} ke {b}`)
			end
		end
	end
end)

return T.done()
