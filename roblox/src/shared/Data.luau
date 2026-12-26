-- Data permainan. Angkanya sama dengan public/js/data.js di versi web, dalam satuan yang sama
-- (10 satuan = 1 stud, lihat Config.SKALA). Semua indeks mulai dari 1, dan 0 berarti "tidak ada".
local D = {}

-- ---------- Waktu sesi ----------
D.ROUND, D.OPENING, D.RESULTS = 360, 18, 16

-- ---------- Gerak dan aksi ----------
D.SEATS, D.R = 8, 17
D.SPEED, D.CARRY_SPEED, D.DASH_SPEED, D.DASH_TIME, D.DASH_CD = 235, 178, 640, 0.17, 2.6
D.HIT_RANGE, D.HIT_CD, D.STUN, D.SAFE = 76, 0.65, 1.15, 1.7
D.KNOCK, D.KNOCK_DECAY = 520, 7
D.LIFT, D.REACH, D.BUY_REACH = 0.7, 62, 66
D.CARD_PREP, D.CARD_WINDOW, D.CARD_CD, D.SHIELD = 8, 22, 14, 25
D.START_CASH, D.TICKET, D.INSURANCE = 300, 6, 0.3
D.GLUE_R, D.GLUE_LIFE, D.INK_R, D.TRAP_MAX = 58, 70, 34, 3
D.EXPAND = { [6] = 1500, [8] = 9000 }

D.RARITY = {
	{ n = "Common", price = 100, inc = 4, rep = 10 },
	{ n = "Rare", price = 900, inc = 28, rep = 25 },
	{ n = "Epic", price = 7000, inc = 170, rep = 60 },
	{ n = "Legendary", price = 45000, inc = 900, rep = 150 },
}
D.ART = {
	{ n = "Kucing Miring", r = 1 },
	{ n = "Kopi Tumpah", r = 1 },
	{ n = "Pisang Serius", r = 1 },
	{ n = "Ikan Kaget", r = 1 },
	{ n = "Bulan Digunting", r = 2 },
	{ n = "Topeng Tertawa", r = 2 },
	{ n = "Tangan Keempat", r = 2 },
	{ n = "Naga Lipat", r = 3 },
	{ n = "Kota Terbalik", r = 3 },
	{ n = "Seribu Mata", r = 3 },
	{ n = "Ratu Kertas", r = 4 },
	{ n = "Matahari Hitam", r = 4 },
}
D.ART_BY_RARITY = { {}, {}, {}, {} }
for k, a in ipairs(D.ART) do
	table.insert(D.ART_BY_RARITY[a.r], k)
end
function D.priceOf(k)
	return D.RARITY[D.ART[k].r].price
end
function D.incomeOf(k)
	return D.RARITY[D.ART[k].r].inc
end

-- ---------- 20 karakter, masing-masing satu skill ----------
-- rep = reputasi untuk membuka. cd = jeda (detik). hit = tidak bisa dipakai sambil membawa karya.
D.LOOKS = {
	{ n = "Rubah", rep = 0, skill = "tukar" },
	{ n = "Kucing", rep = 0, skill = "senyap" },
	{ n = "Gagak", rep = 0, skill = "terbang" },
	{ n = "Kelinci", rep = 0, skill = "ngebut" },
	{ n = "Serigala", rep = 0, skill = "auman" },
	{ n = "Hantu", rep = 300, skill = "hilang" },
	{ n = "Kancil", rep = 400, skill = "seruduk" },
	{ n = "Naga", rep = 1200, skill = "api" },
	{ n = "Panda", rep = 0, skill = "perisai" },
	{ n = "Kobra", rep = 220, skill = "hipnotis" },
	{ n = "Monyet", rep = 0, skill = "pisang" },
	{ n = "Harimau", rep = 650, skill = "terkam" },
	{ n = "Rakun", rep = 1000, skill = "liar" },
	{ n = "Tikus", rep = 0, skill = "retas" },
	{ n = "Banteng", rep = 150, skill = "hantam" },
	{ n = "Domba", rep = 520, skill = "bom" },
	{ n = "Hiu", rep = 0, skill = "setrum" },
	{ n = "Merak", rep = 800, skill = "cambuk" },
	{ n = "Angsa", rep = 0, skill = "salto" },
	{ n = "Anjing", rep = 60, skill = "sergap" },
}
D.SKILL = {
	tukar = { n = "Tukar", cd = 13, d = "Bertukar tempat dengan lawan terdekat." },
	senyap = { n = "Senyap", cd = 15, d = "5 detik mencuri lebih cepat dan kebal lem serta tinta." },
	terbang = { n = "Terbang", cd = 14, d = "Melompati dinding ke arah depan." },
	ngebut = { n = "Ngebut", cd = 13, d = "Lari jauh lebih cepat selama 2,5 detik." },
	auman = { n = "Auman", cd = 15, d = "Memperlambat semua lawan di sekitar selama 3 detik." },
	hilang = { n = "Hilang", cd = 21, d = "Tidak terlihat lawan selama 3 detik." },
	seruduk = { n = "Seruduk", cd = 12, hit = true, d = "Menerjang lurus dan menjatuhkan siapa pun di jalur." },
	api = { n = "Api", cd = 15, hit = true, d = "Semburan api yang menjatuhkan lawan di depan." },
	perisai = { n = "Perisai", cd = 18, d = "Kebal pukulan dan perangkap selama 2,5 detik." },
	hipnotis = { n = "Hipnotis", cd = 15, d = "Membuat lawan terdekat diam di tempat selama 1,8 detik." },
	pisang = { n = "Pisang", cd = 11, d = "Menaruh kulit pisang di mana saja. Yang menginjak terpeleset." },
	terkam = { n = "Terkam", cd = 11, hit = true, d = "Melompat ke lawan terdekat dan menjatuhkannya." },
	liar = { n = "Kartu Liar", cd = 14, d = "Meniru skill lawan terdekat." },
	retas = { n = "Retas", cd = 18, d = "Membobol segel dan perangkap galeri lawan terdekat." },
	hantam = { n = "Hantam", cd = 11, hit = true, d = "Menjatuhkan semua lawan di sekeliling." },
	bom = { n = "Bom", cd = 13, hit = true, d = "Melempar bom ke depan yang meledak setelah sesaat." },
	setrum = { n = "Setrum", cd = 16, d = "Menyambar hingga 3 lawan berdekatan sampai kaku." },
	cambuk = { n = "Cambuk", cd = 13, d = "Menarik lawan terdekat ke depanmu." },
	salto = { n = "Salto", cd = 16, d = "4 detik bisa Lesat berkali-kali hampir tanpa jeda." },
	sergap = { n = "Sergap", cd = 17, hit = true, d = "Muncul di dekat pencuri karyamu, atau langsung pulang." },
}
function D.skillOf(look)
	return D.SKILL[D.LOOKS[look].skill]
end
D.BOMB_R, D.BOMB_FLY, D.BOMB_FUSE, D.HACK, D.HACK_RANGE = 108, 0.4, 0.95, 8, 620
D.BANANA_R, D.BANANA_LIFE = 30, 25

-- Urutan menu: yang terbuka lebih dulu tampil lebih dulu.
D.ORDER = {}
for i in ipairs(D.LOOKS) do
	D.ORDER[i] = i
end
table.sort(D.ORDER, function(a, b)
	local ra, rb = D.LOOKS[a].rep, D.LOOKS[b].rep
	if ra ~= rb then
		return ra < rb
	end
	return a < b
end)

-- ---------- Tim, bot, dan kejadian malam ----------
-- Kursi tiap tim untuk 2v2, 3v3, 4v4. Letaknya simetris terhadap balai lelang. Kursi lain ditutup.
D.TEAMS = {
	[2] = { { 1, 3 }, { 5, 7 } },
	[3] = { { 1, 2, 3 }, { 5, 6, 7 } },
	[4] = { { 1, 2, 3, 4 }, { 5, 6, 7, 8 } },
}
D.TEAM_NAME = { "Tim A", "Tim B" }
-- skill = {minimum, rentang}, act = keagresifan, sense = jangkauan sadar, heat = jeda antar-incaran ke pemain.
D.BOTS = {
	{ n = "Santai", skill = { 0.08, 0.25 }, act = 0.45, sense = 0.6, heat = 48, speed = 0.82, think = 6, shop = 0.7, rep = 0.5 },
	{ n = "Normal", skill = { 0.35, 0.6 }, act = 1, sense = 1, heat = 26, speed = 0.9, think = 5, shop = 0.8, rep = 1 },
	{ n = "Ganas", skill = { 0.85, 0.3 }, act = 1.8, sense = 1.35, heat = 13, speed = 0.92, think = 1.5, shop = 0.97, rep = 1.5 },
}
D.EV_BLACKOUT, D.EV_SALE, D.EV_TRUCK = 1, 2, 3
D.EVENTS = {
	{ n = "Listrik padam", t = 25, d = "Kota gelap. Alarm mati, saatnya mencuri." },
	{ n = "Lelang kilat", t = 20, d = "Semua karya setengah harga." },
	{ n = "Truk mogok", t = 45, d = "Ada karya mahal di truk. Siapa cepat, dia dapat." },
}
D.TRUCKS = { { -420, -360 }, { 420, 360 }, { -420, 360 }, { 420, -360 } }
D.WANTED_FROM, D.WANTED_EVERY, D.HOLD = 75, 20, 45
D.ADJ = { "Gesit", "Senyap", "Nekat", "Licik", "Sobek", "Kusut", "Tajam", "Miring", "Lipat", "Bandel", "Necis", "Misterius" }
D.CARDS = {
	"Karyamu jadi milikku malam ini.",
	"Simpan air matamu. Simpan juga bingkainya.",
	"Aku datang untuk yang paling mahal.",
	"Kunci pintumu. Percuma juga, sih.",
	"Galerimu terlalu rapi. Biar kubantu.",
	"Tersenyumlah, kamu sedang dirampok.",
}

-- ---------- Peta: 8 galeri mengelilingi balai lelang ----------
D.PX, D.PY, D.GW, D.GH, D.WALL = 840, 720, 600, 460, 18
D.BX, D.BY, D.PODIUM, D.RING, D.LOTS = 1270, 1080, 46, 138, 6
local spec = {
	{ 0, -1, "S", 0, "E", -100 },
	{ 1, -1, "S", -150, "W", -80 },
	{ 1, 0, "W", 0, "N", 120 },
	{ 1, 1, "N", -150, "W", 80 },
	{ 0, 1, "N", 0, "W", 100 },
	{ -1, 1, "N", 150, "E", 80 },
	{ -1, 0, "E", 0, "S", -120 },
	{ -1, -1, "S", 150, "E", -80 },
}
D.GALLERIES = {}
for i, s in ipairs(spec) do
	D.GALLERIES[i] = {
		i = i,
		x = s[1] * D.PX,
		y = s[2] * D.PY,
		door = { s = s[3], o = s[4], w = 130 },
		win = { s = s[5], o = s[6], w = 92 },
	}
end
D.SLOTS = 10
D.SLOT = {}
for _, y in ipairs({ -128, 52 }) do
	for _, x in ipairs({ 0, -110, 110, -220, 220 }) do
		table.insert(D.SLOT, { x, y })
	end
end
D.HOME = { 0, 145 }

D.WALLS = {}
for _, g in ipairs(D.GALLERIES) do
	for _, s in ipairs({ "N", "S", "W", "E" }) do
		local horiz = s == "N" or s == "S"
		local half = if horiz then D.GW / 2 else D.GH / 2
		local gaps = {}
		for _, d in ipairs({ g.door, g.win }) do
			if d.s == s then
				table.insert(gaps, { d.o - d.w / 2, d.o + d.w / 2 })
			end
		end
		table.sort(gaps, function(a, b)
			return a[1] < b[1]
		end)
		local a = -half
		local segs = {}
		for _, q in ipairs(gaps) do
			table.insert(segs, { a, q[1] })
			a = q[2]
		end
		table.insert(segs, { a, half })
		for _, q in ipairs(segs) do
			if horiz then
				local y = g.y + (if s == "N" then -1 else 1) * (D.GH / 2 - D.WALL / 2)
				table.insert(D.WALLS, { x0 = g.x + q[1], x1 = g.x + q[2], y0 = y - D.WALL / 2, y1 = y + D.WALL / 2, g = g.i, s = s })
			else
				local x = g.x + (if s == "W" then -1 else 1) * (D.GW / 2 - D.WALL / 2)
				table.insert(D.WALLS, { x0 = x - D.WALL / 2, x1 = x + D.WALL / 2, y0 = g.y + q[1], y1 = g.y + q[2], g = g.i, s = s })
			end
		end
	end
end

-- Nomor galeri tempat titik ini berada, atau 0.
function D.inGallery(x, y, pad)
	pad = pad or 0
	for _, g in ipairs(D.GALLERIES) do
		if math.abs(x - g.x) < D.GW / 2 - D.WALL + pad and math.abs(y - g.y) < D.GH / 2 - D.WALL + pad then
			return g.i
		end
	end
	return 0
end
-- Galeri berpintu utara dicerminkan supaya karya utama selalu jauh dari pintu.
function D.flip(g)
	return if D.GALLERIES[g].door.s == "N" then -1 else 1
end
function D.slotPos(g, s)
	return D.GALLERIES[g].x + D.SLOT[s][1], D.GALLERIES[g].y + D.SLOT[s][2] * D.flip(g)
end
function D.homePos(g)
	return D.GALLERIES[g].x + D.HOME[1], D.GALLERIES[g].y + D.HOME[2] * D.flip(g)
end
function D.lotPos(i, t)
	local a = t * 0.13 + (i - 1) * math.pi * 2 / D.LOTS
	return math.cos(a) * D.RING, math.sin(a) * D.RING
end
-- Titik tepat di luar pintu, dipakai penunjuk arah.
function D.doorPos(g)
	local d, q = D.GALLERIES[g].door, D.GALLERIES[g]
	if d.s == "E" or d.s == "W" then
		return q.x + (if d.s == "E" then 1 else -1) * D.GW / 2, q.y + d.o
	end
	return q.x + d.o, q.y + (if d.s == "S" then 1 else -1) * D.GH / 2
end

function D.dist(x0, y0, x1, y1)
	local dx, dy = x0 - x1, y0 - y1
	return math.sqrt(dx * dx + dy * dy)
end

-- Dorong lingkaran keluar dari dinding. Mengubah b.x / b.y.
function D.collide(b, r)
	r = r or D.R
	for _ = 1, 2 do
		for _, w in ipairs(D.WALLS) do
			local cx, cy = math.clamp(b.x, w.x0, w.x1), math.clamp(b.y, w.y0, w.y1)
			local dx, dy = b.x - cx, b.y - cy
			local d2 = dx * dx + dy * dy
			if d2 >= r * r then
				continue
			end
			if d2 > 1e-6 then
				local d = math.sqrt(d2)
				b.x, b.y = cx + dx / d * r, cy + dy / d * r
			else
				local l, ri, u, dn = b.x - w.x0, w.x1 - b.x, b.y - w.y0, w.y1 - b.y
				local m = math.min(l, ri, u, dn)
				if m == l then
					b.x = w.x0 - r
				elseif m == ri then
					b.x = w.x1 + r
				elseif m == u then
					b.y = w.y0 - r
				else
					b.y = w.y1 + r
				end
			end
		end
	end
	local d, m = math.sqrt(b.x * b.x + b.y * b.y), D.PODIUM + r
	if d < m then
		if d < 1e-3 then
			b.y = m
		else
			b.x, b.y = b.x * m / d, b.y * m / d
		end
	end
	b.x, b.y = math.clamp(b.x, -D.BX + r, D.BX - r), math.clamp(b.y, -D.BY + r, D.BY - r)
end

-- Satu langkah gerak untuk bot.
function D.stepBody(b, ix, iy, speed, dt)
	local k = math.min(1, dt * 14)
	b.vx += (ix * speed - b.vx) * k
	b.vy += (iy * speed - b.vy) * k
	local vx, vy = b.vx, b.vy
	if b.dash > 0 then
		b.dash -= dt
		vx, vy = b.dx * D.DASH_SPEED, b.dy * D.DASH_SPEED
	end
	vx += b.kx
	vy += b.ky
	local f = math.exp(-dt * D.KNOCK_DECAY)
	b.kx *= f
	b.ky *= f
	local n = math.max(1, math.ceil(math.sqrt(vx * vx + vy * vy) * dt / 8))
	for _ = 1, n do
		b.x += vx * dt / n
		b.y += vy * dt / n
		D.collide(b)
	end
end

return D
