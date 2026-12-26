-- Ronde penuh berisi bot: sesi 6 menit, tim, kejadian malam, dan beban server.
local load = require("./load")
local T = require("./t")
local test, eq = T.test, T.eq
local D, Sim = load("shared/Data"), load("shared/Sim")

local function seeded(s)
	return function()
		s = bit32.band(s * 1103515 + 1013904223, 0x7fffffff)
		s = bit32.bxor(s, bit32.rshift(s, 13))
		return s / 0x80000000
	end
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
print("Ronde penuh")
test("ronde penuh dengan bot: selesai, uang tidak minus, tak ada yang menembus dinding", function()
	for _, seed in ipairs({ 1, 2, 3 }) do
		local S = Sim.new(seeded(seed))
		local steals = 0
		while S.phase == "main" do
			S:step(1 / 30)
			steals += count(S:drain(), "steal")
			for _, p in ipairs(S.p) do
				assert(p.cash >= -1e-6 and p.x == p.x and math.abs(p.x) <= D.BX and math.abs(p.y) <= D.BY)
				if not p.leap then
					for _, w in ipairs(D.WALLS) do
						assert(not (p.x > w.x0 and p.x < w.x1 and p.y > w.y0 and p.y < w.y1), "menembus dinding")
					end
				end
			end
		end
		eq(#S.rank, 8)
		assert(steals > 10, `hanya {steals} curian`)
		local ids = {}
		for _, g in ipairs(S.g) do
			for s = 1, 10 do
				if g.slots[s] then
					assert(not ids[g.slots[s].id], "karya ganda")
					ids[g.slots[s].id] = true
				end
			end
		end
	end
end)
test("ronde tim penuh dengan bot berjalan sampai selesai", function()
	for x = 2, 4 do
		local S = Sim.new(seeded(x), { team = x })
		local n = 0
		while S.phase == "main" do
			S:step(1 / 30)
			for _, e in ipairs(S:drain()) do
				if e.e == "steal" then
					n += 1
					assert(S.p[e.p].team ~= S.p[e.g].team)
				end
			end
		end
		eq(#S.rank, x * 2)
		assert(n > 3, `{x}v{x}: {n} curian`)
	end
end)
test("dua kejadian berbeda muncul tiap ronde, dan pemimpin jadi buronan", function()
	local S = Sim.new(seeded(4))
	local ks, wanted = {}, false
	while S.phase == "main" do
		S:step(1 / 30)
		for _, e in ipairs(S:drain()) do
			if e.e == "event" then
				table.insert(ks, e.k)
			end
			wanted = wanted or e.e == "wanted"
		end
	end
	eq(#ks, 2)
	assert(ks[1] ~= ks[2])
	assert(wanted)
end)
test("sesi berlangsung tepat 6 menit", function()
	local S = quiet()
	S:newRound()
	local t = 0
	while S.phase == "main" do
		S:step(1 / 30)
		t += 1 / 30
	end
	assert(math.abs(t - 360) < 0.1, t)
	eq(S.left, D.RESULTS)
end)
test("satu langkah mesin cukup ringan untuk 30 kali per detik", function()
	local S, t0, n, worst = Sim.new(seeded(8), { diff = 3 }), os.clock(), 0, 0
	while S.phase == "main" do
		local a = os.clock()
		S:step(1 / 30)
		worst = math.max(worst, os.clock() - a)
		n += 1
	end
	local avg = (os.clock() - t0) / n * 1000
	print(string.format("        rata-rata %.2f ms, terberat %.1f ms", avg, worst * 1000))
	assert(avg < 6, avg)
end)

return T.done()
