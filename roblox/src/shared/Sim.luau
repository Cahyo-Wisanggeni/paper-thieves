--!native
--!optimize 2
-- Mesin permainan. Semua uang, curian, dan kepemilikan dihitung di sini, dan hanya berjalan di server.
-- Port dari public/js/sim.js. Bedanya, pemain manusia digerakkan karakter Roblox (p.ext = true):
-- server melaporkan posisinya lewat Sim:place, dan mesin tidak ikut menggerakkannya.
local D = require(script.Parent.Data)
local Nav = require(script.Parent.Nav)

local ART, RARITY, GALLERIES, SEATS = D.ART, D.RARITY, D.GALLERIES, D.SEATS
local priceOf, incomeOf, slotPos, lotPos, inGallery = D.priceOf, D.incomeOf, D.slotPos, D.lotPos, D.inGallery
local clear = Nav.clear
local function hyp(x, y)
	return math.sqrt(x * x + y * y)
end
local function dist(a, x, y)
	return hyp(a.x - x, a.y - y)
end
local function round(n)
	return math.floor(n + 0.5)
end

local TIMERS = { "dashCd", "hitCd", "swing", "stun", "safe", "cardCd", "skCd", "boost", "quiet", "hide", "guard", "root", "howl", "charge", "flow" }
local function resetFx(p)
	p.boost, p.quiet, p.hide, p.guard, p.root, p.howl, p.charge, p.flow = 0, 0, 0, 0, 0, 0, 0, 0
	p.leap = nil
end
local function immune(q)
	return q.safe > 0 or q.stun > 0 or q.guard > 0 or q.leap ~= nil or q.off
end

local Sim = {}
Sim.__index = Sim

function Sim.speedOf(p)
	if p.stun > 0 or p.root > 0 then
		return 0
	end
	return (if p.carry then D.CARRY_SPEED else D.SPEED) * (if p.slow then 0.45 else 1) * (if p.boost > 0 then 1.45 else 1) * (if p.howl > 0 then 0.55 else 1)
end

local function shuffle(list, rand)
	for i = #list, 2, -1 do
		local j = math.floor(rand() * i) + 1
		list[i], list[j] = list[j], list[i]
	end
	return list
end
local function pick(list, rand)
	return list[math.min(#list, math.floor(rand() * #list) + 1)]
end

-- opts.team: 0 = bebas, 2-4 = jumlah pemain per tim. opts.diff: 1 santai, 2 normal, 3 ganas.
function Sim.new(rand, opts)
	opts = opts or {}
	local self = setmetatable({}, Sim)
	self.team, self.diff = opts.team or 0, opts.diff or 2
	self.lv = D.BOTS[self.diff]
	self.rand = rand or math.random
	self.uid, self.ev, self.night, self.gv = 1, {}, 0, 0
	local looks = {}
	for i in ipairs(D.LOOKS) do
		looks[i] = i
	end
	shuffle(looks, self.rand)
	self.p = {}
	for i = 1, SEATS do
		local off, team = false, i
		if self.team > 0 then
			off, team = true, 1
			for t, seats in ipairs(D.TEAMS[self.team]) do
				if table.find(seats, i) then
					off, team = false, t
				end
			end
		end
		self.p[i] = {
			i = i,
			look = looks[i],
			adj = math.floor(self.rand() * #D.ADJ) + 1,
			human = false,
			held = false,
			ext = false,
			off = off,
			team = team,
			skill = self.lv.skill[1] + self.rand() * self.lv.skill[2],
			ix = 0,
			iy = 0,
			warp = 0,
		}
	end
	self:newRound()
	return self
end

function Sim:newRound()
	self.t, self.phase, self.left = 0, "main", D.ROUND
	self.night += 1
	self.gv += 1
	self.bn, self.bm, self.evn, self.loot = {}, {}, nil, nil
	self.wanted, self.wt, self.rank = 0, 0, nil
	local ks = shuffle({ 1, 2, 3 }, self.rand)
	self.sched = { { at = 95 + self.rand() * 20, k = ks[1] }, { at = 210 + self.rand() * 30, k = ks[2] } }
	self.lots = {}
	for i = 1, D.LOTS do
		self.lots[i] = { k = self:roll(), life = 25 + self.rand() * 30, wait = 0 }
	end
	self.g = {}
	for i = 1, SEATS do
		self.g[i] = { slots = {}, open = 6, shield = D.OPENING, card = 0, traps = {}, heat = 0, hack = 0 }
	end
	for _, p in ipairs(self.p) do
		p.x, p.y = self:homeOf(p.i)
		p.vx, p.vy, p.kx, p.ky = 0, 0, 0, 0
		p.dash, p.dx, p.dy, p.fx, p.fy = 0, 1, 0, 1, 0
		p.dashCd, p.hitCd, p.swing, p.stun, p.safe, p.slow = 0, 0, 0, 0, 0, false
		p.cash, p.rep, p.steals, p.stops = D.START_CASH, 0, 0, 0
		p.carry, p.chan, p.card, p.cardCd, p.revenge = nil, nil, nil, 0, 0
		p.goal, p.think, p.wish = nil, self.rand(), false
		resetFx(p)
		p.skCd = 4
		p.warp += 1
	end
	self:emit({ e = "night", n = self.night })
end

function Sim:emit(o)
	table.insert(self.ev, o)
end
function Sim:drain()
	local e = self.ev
	self.ev = {}
	return e
end
function Sim:homeOf(i)
	return D.homePos(i)
end
-- Markas terdekat untuk mengantar curian. Dalam tim, galeri teman juga boleh.
function Sim:dropOf(p)
	local bx, by, bd = 0, 0, 1e9
	for _, q in ipairs(self.p) do
		if q.team == p.team and not q.off then
			local hx, hy = self:homeOf(q.i)
			local d = dist(p, hx, hy)
			if d < bd then
				bx, by, bd = hx, hy, d
			end
		end
	end
	return bx, by
end
function Sim:cost(k)
	return round(priceOf(k) * (if self.evn and self.evn.k == D.EV_SALE then 0.5 else 1))
end
function Sim:mine(p, q)
	return q.carry ~= nil and q.carry.g > 0 and q.team ~= p.team and self.p[q.carry.g].team == p.team
end
function Sim:prey(p, q)
	return self:mine(p, q) or (q.carry ~= nil and q.carry.g == 0 and q.team ~= p.team)
end

-- ---------- Nilai galeri ----------
function Sim:income(i)
	local s = D.TICKET
	for k = 1, D.SLOTS do
		local a = self.g[i].slots[k]
		if a and a.out == 0 then
			s += incomeOf(a.k)
		end
	end
	return s
end
function Sim:worth(i)
	local s = self.p[i].cash
	for k = 1, D.SLOTS do
		local a = self.g[i].slots[k]
		if a then
			s += priceOf(a.k)
		end
	end
	return round(s)
end
function Sim:teamWorth(t)
	local s = 0
	for _, p in ipairs(self.p) do
		if p.team == t and not p.off then
			s += self:worth(p.i)
		end
	end
	return s
end
function Sim:trapCost(i, kind)
	local v = math.max(if kind == 1 then 160 else 100, self:income(i) * (if kind == 1 then 14 else 9))
	return round(v / 10) * 10
end
function Sim:has(i)
	for k = 1, D.SLOTS do
		local a = self.g[i].slots[k]
		if a and a.out == 0 then
			return true
		end
	end
	return false
end

-- ---------- Kejadian malam dan buronan ----------
function Sim:events(dt)
	if #self.sched > 0 and self.t >= self.sched[1].at then
		self:begin(table.remove(self.sched, 1).k)
	end
	if self.evn then
		self.evn.left -= dt
		if self.evn.left <= 0 then
			self:emit({ e = "eventend", k = self.evn.k })
			self.evn = nil
		end
	end
	if self.loot and self.loot.by == 0 then
		self.loot.life -= dt
		if self.loot.life <= 0 then
			self.loot = nil
			self:emit({ e = "lootgone" })
		end
	end
	if self.t < D.WANTED_FROM then
		return
	end
	self.wt -= dt
	if self.wt > 0 then
		return
	end
	self.wt = D.WANTED_EVERY
	local lead = if self.team > 0 then (if self:teamWorth(2) > self:teamWorth(1) then 2 else 1) else 0
	local top, best = 0, -1
	for _, p in ipairs(self.p) do
		if not p.off and (lead == 0 or p.team == lead) then
			local w = self:worth(p.i)
			if w > best then
				top, best = p.i, w
			end
		end
	end
	if top ~= self.wanted then
		self.wanted = top
		self:emit({ e = "wanted", p = top })
	end
end
function Sim:begin(k)
	self.evn = { k = k, left = D.EVENTS[k].t, x = 0, y = 0 }
	if k == D.EV_SALE then
		for _, l in ipairs(self.lots) do
			local a, b = self:roll(), self:roll()
			l.k = if priceOf(a) > priceOf(b) then a else b
			l.life = D.EVENTS[k].t + 2
		end
	elseif k == D.EV_TRUCK then
		local spot = D.TRUCKS[math.floor(self.rand() * (if self.team > 0 then 2 else 4)) + 1]
		self.evn.x, self.evn.y = spot[1], spot[2]
		self.loot = {
			k = pick(D.ART_BY_RARITY[if self.t > 180 then 4 else 3], self.rand),
			x = spot[1],
			y = spot[2] + 62,
			by = 0,
			id = self.uid,
			life = D.EVENTS[k].t,
		}
		self.uid += 1
	end
	for _, p in ipairs(self.p) do
		if not p.human then
			p.think = math.min(p.think, 0.3 + self.rand() * 2)
		end
	end
	self:emit({ e = "event", k = k, x = self.evn.x, y = self.evn.y })
end
function Sim:roll()
	local f = math.min(1, self.t / D.ROUND * 1.15)
	local w = { 72 - 54 * f, 26 + 12 * f, 2 + 32 * f, if f < 0.25 then 0 else 12 * f }
	local r, k = self.rand() * (w[1] + w[2] + w[3] + w[4]), 1
	while k < 4 and r > w[k] do
		r -= w[k]
		k += 1
	end
	return pick(D.ART_BY_RARITY[k], self.rand)
end

-- ---------- Kursi pemain ----------
function Sim:freeSeats()
	local n = 0
	for _, p in ipairs(self.p) do
		if not p.human and not p.held and not p.off then
			n += 1
		end
	end
	return n
end
-- Mengambil alih satu bot. side: 1 atau 2 untuk memilih tim, selain itu otomatis. Hasil 0 berarti penuh.
function Sim:seat(look, adj, side)
	local free = {}
	for _, p in ipairs(self.p) do
		if not p.human and not p.held and not p.off then
			table.insert(free, p)
		end
	end
	if #free == 0 then
		return 0
	end
	if self.team > 0 then
		local n = { 0, 0 }
		for _, p in ipairs(self.p) do
			if (p.human or p.held) and not p.off then
				n[p.team] += 1
			end
		end
		local want = if side == 1 or side == 2 then side else (if n[1] > n[2] then 2 else 1)
		local f = {}
		for _, p in ipairs(free) do
			if p.team == want then
				table.insert(f, p)
			end
		end
		if #f > 0 then
			free = f
		end
	end
	-- Kursi dengan nilai di tengah, supaya yang masuk di pertengahan ronde tidak langsung menang atau kalah.
	table.sort(free, function(a, b)
		local wa, wb = self:worth(a.i), self:worth(b.i)
		return if wa ~= wb then wa > wb else a.i < b.i
	end)
	local p = free[#free // 2 + 1]
	for _, q in ipairs(self.p) do
		if q ~= p and not q.human and not q.held and q.look == look then
			q.look = p.look
			break
		end
	end
	p.human, p.look, p.adj = true, look, adj
	resetFx(p)
	p.skCd, p.ix, p.iy, p.goal = 2, 0, 0, nil
	self.gv += 1
	self.g[p.i].shield = math.max(self.g[p.i].shield, D.OPENING)
	self:emit({ e = "join", p = p.i })
	return p.i
end
-- Sambungan putus: bot menjaga kursi sampai pemiliknya kembali.
function Sim:hold(i)
	local p = self.p[i]
	p.human, p.held, p.ext, p.goal, p.ix, p.iy = false, true, false, nil, 0, 0
	self.gv += 1
	self:emit({ e = "away", p = i })
end
function Sim:back(i)
	local p = self.p[i]
	if not p.held then
		return false
	end
	p.held, p.human, p.goal, p.ix, p.iy = false, true, nil, 0, 0
	self.gv += 1
	self:emit({ e = "back", p = i })
	return true
end
function Sim:leave(i)
	local p = self.p[i]
	p.human, p.held, p.ext, p.goal, p.ix, p.iy = false, false, false, nil, 0, 0
	p.adj = math.floor(self.rand() * #D.ADJ) + 1
	self.gv += 1
	self:emit({ e = "leave", p = i })
end

-- Arah dari pemain: dipakai untuk membidik skill dan Lesat.
function Sim:input(i, x, y)
	local m = hyp(x, y)
	local k = if m > 1 then 1 / m else 1
	self.p[i].ix, self.p[i].iy = x * k, y * k
end
-- Posisi karakter Roblox yang sudah diperiksa server. Diabaikan selama mesin yang mengatur lompatan.
function Sim:place(i, x, y, vx, vy)
	local p = self.p[i]
	if p.leap then
		return
	end
	p.x, p.y, p.vx, p.vy = x, y, vx or 0, vy or 0
	D.collide(p)
end

-- ---------- Menyimpan karya ----------
-- Tempatkan karya baru; bila penuh, jual yang termurah separuh harga.
function Sim:store(i, k)
	local g = self.g[i]
	self.gv += 1
	for s = 1, g.open do
		if not g.slots[s] then
			g.slots[s] = { k = k, id = self.uid, out = 0 }
			self.uid += 1
			return true
		end
	end
	local low = 0
	for s = 1, g.open do
		if g.slots[s].out == 0 and (low == 0 or priceOf(g.slots[s].k) < priceOf(g.slots[low].k)) then
			low = s
		end
	end
	if low == 0 or priceOf(g.slots[low].k) >= priceOf(k) then
		return false
	end
	self.p[i].cash += priceOf(g.slots[low].k) / 2
	self:emit({ e = "sold", p = i, k = g.slots[low].k })
	g.slots[low] = { k = k, id = self.uid, out = 0 }
	self.uid += 1
	return true
end
function Sim:canStore(i, k)
	local g = self.g[i]
	for s = 1, g.open do
		local a = g.slots[s]
		if not a or (a.out == 0 and priceOf(a.k) < priceOf(k)) then
			return true
		end
	end
	return false
end
function Sim:nearLot(p)
	local b, bd = 0, D.BUY_REACH
	for i, l in ipairs(self.lots) do
		if l.k > 0 then
			local x, y = lotPos(i, self.t)
			local d = dist(p, x, y)
			if d < bd then
				b, bd = i, d
			end
		end
	end
	return b
end
function Sim:nearArt(p)
	local gi = inGallery(p.x, p.y)
	if gi == 0 or self.p[gi].team == p.team then
		return 0, 0
	end
	local b, bd = 0, D.REACH
	for s = 1, D.SLOTS do
		local a = self.g[gi].slots[s]
		if a and a.out == 0 then
			local x, y = slotPos(gi, s)
			local d = dist(p, x, y + 14)
			if d < bd then
				b, bd = s, d
			end
		end
	end
	return if b > 0 then gi else 0, b
end
function Sim:cardTarget(p)
	if p.card or p.carry or p.cardCd > 0 then
		return 0
	end
	local gi = inGallery(p.x, p.y, 150)
	if gi == 0 or self.p[gi].team == p.team or self.p[gi].off or self.g[gi].shield > 0 or self.g[gi].card > 0 or not self:has(gi) then
		return 0
	end
	return gi
end

-- ---------- Skill karakter ----------
function Sim:target(p, range, see)
	local b, bd = nil, range
	for _, q in ipairs(self.p) do
		if q.team ~= p.team and not immune(q) and q.hide <= 0 then
			local d = dist(p, q.x, q.y)
			if d < bd and (not see or clear(p.x, p.y, q.x, q.y)) then
				b, bd = q, d
			end
		end
	end
	return b
end
-- Titik mendarat dihitung sejak awal supaya layar pemain dan server sepakat.
function Sim:leapTo(p, x, y, T, hit, arc)
	local to = { x = x, y = y }
	D.collide(to)
	D.collide(to)
	p.leap = { x0 = p.x, y0 = p.y, x = to.x, y = to.y, t = 0, T = T, hit = hit or 0 }
	p.chan, p.dash, p.charge = nil, 0, 0
	self:emit({ e = "leap", p = p.i, x = round(to.x), y = round(to.y), T = T, arc = arc })
end
-- Pindah seketika. Server ikut memindahkan karakter Roblox saat p.warp berubah.
function Sim:warpTo(p, x, y)
	p.x, p.y = x, y
	p.vx, p.vy, p.kx, p.ky, p.dash, p.charge, p.chan = 0, 0, 0, 0, 0, 0, nil
	p.warp += 1
end
-- Galeri lawan yang bisa diretas: yang sedang dimasuki, atau yang terdekat.
function Sim:hackTarget(p)
	local b, bd = 0, D.HACK_RANGE
	for _, q in ipairs(self.p) do
		if q.team ~= p.team and not q.off then
			local d = dist(p, GALLERIES[q.i].x, GALLERIES[q.i].y)
			if d < bd then
				b, bd = q.i, d
			end
		end
	end
	return b
end

local AIMED = { tukar = { 300, false }, hipnotis = { 250, true }, terkam = { 250, true }, setrum = { 250, true }, cambuk = { 300, true } }
local CAST = {}
-- Tiap fungsi: (sim, p, dx, dy, o, q). o = isi kabar, q = sasaran bila ada. Kembalikan teks bila batal.
function CAST.tukar(self, p, _, _, _, q)
	local x, y = p.x, p.y
	self:warpTo(p, q.x, q.y)
	self:warpTo(q, x, y)
end
function CAST.senyap(_, p)
	p.quiet = 5
end
function CAST.terbang(self, p, dx, dy)
	local r = if p.carry then 230 else 300
	self:leapTo(p, p.x + dx * r, p.y + dy * r, 0.5, 0, 15)
end
function CAST.ngebut(_, p)
	p.boost = 2.5
end
function CAST.auman(self, p)
	for _, v in ipairs(self.p) do
		if v.team ~= p.team and not immune(v) and dist(p, v.x, v.y) < 250 then
			v.howl = 3
		end
	end
end
function CAST.hilang(self, p)
	p.hide = 3
	for _, v in ipairs(self.p) do
		if v.goal and v.goal.t == "chase" and v.goal.q == p.i then
			v.goal = nil
		end
	end
end
function CAST.seruduk(_, p, dx, dy)
	p.dx, p.dy, p.dash, p.charge, p.chan = dx, dy, 0.42, 0.42, nil
end
function CAST.api(self, p, dx, dy)
	for _, v in ipairs(self.p) do
		if v.team ~= p.team and not immune(v) then
			local d = math.max(dist(p, v.x, v.y), 0.01)
			local a, b = (v.x - p.x) / d, (v.y - p.y) / d
			if d < 175 and a * dx + b * dy > 0.6 and clear(p.x, p.y, v.x, v.y) then
				self:knock(v, p, a, b)
			end
		end
	end
end
function CAST.perisai(_, p)
	p.guard = 2.5
end
function CAST.hipnotis(_, _, _, _, _, q)
	q.root, q.chan, q.dash, q.charge = 1.8, nil, 0, 0
end
function CAST.pisang(self, p)
	local first, n = nil, 0
	for i, b in ipairs(self.bn) do
		if b.o == p.i then
			first = first or i
			n += 1
		end
	end
	if n > 1 then
		table.remove(self.bn, first)
	end
	table.insert(self.bn, { o = p.i, x = p.x, y = p.y, life = D.BANANA_LIFE })
end
function CAST.terkam(self, p, _, _, _, q)
	self:leapTo(p, q.x, q.y, 0.32, q.i, 7)
end
function CAST.retas(self, p, _, _, o)
	local t = if self.t > D.OPENING then self:hackTarget(p) else 0
	if t == 0 then
		return "hack"
	end
	local g = self.g[t]
	g.shield, g.traps, g.hack = 0, {}, D.HACK
	self.gv += 1
	o.g = t
	return nil
end
function CAST.hantam(self, p)
	for _, v in ipairs(self.p) do
		if v.team ~= p.team and not immune(v) and dist(p, v.x, v.y) < 125 and clear(p.x, p.y, v.x, v.y) then
			local d = math.max(dist(p, v.x, v.y), 0.01)
			self:knock(v, p, (v.x - p.x) / d, (v.y - p.y) / d)
		end
	end
end
function CAST.bom(self, p, dx, dy)
	local b = { x = p.x + dx * 205, y = p.y + dy * 205 }
	D.collide(b)
	table.insert(self.bm, { o = p.i, x0 = p.x, y0 = p.y, x = b.x, y = b.y, t = 0 })
end
function CAST.setrum(self, p, _, _, o, q)
	local hit = { q }
	while #hit < 3 do
		local a, n, nd = hit[#hit], nil, 210
		for _, v in ipairs(self.p) do
			if v.team ~= p.team and not table.find(hit, v) and not immune(v) then
				local d = dist(a, v.x, v.y)
				if d < nd and clear(a.x, a.y, v.x, v.y) then
					n, nd = v, d
				end
			end
		end
		if not n then
			break
		end
		table.insert(hit, n)
	end
	o.pts, o.hs = { round(p.x), round(p.y) }, {}
	for _, v in ipairs(hit) do
		v.root, v.chan, v.dash, v.charge = 1.1, nil, 0, 0
		table.insert(o.pts, round(v.x))
		table.insert(o.pts, round(v.y))
		table.insert(o.hs, v.i)
	end
end
function CAST.cambuk(self, p, _, _, _, q)
	local d = math.max(dist(p, q.x, q.y), 0.01)
	local r = math.min(d, 52)
	self:leapTo(q, p.x + (q.x - p.x) / d * r, p.y + (q.y - p.y) / d * r, 0.24, 0, 3)
	q.root = 0.7
end
function CAST.salto(_, p)
	p.flow, p.dashCd = 4, 0
end
function CAST.sergap(self, p, _, _, o)
	local v, bd = nil, 1e9
	for _, q in ipairs(self.p) do
		if self:mine(p, q) and not q.leap then
			local d = dist(p, q.x, q.y)
			if d < bd then
				v, bd = q, d
			end
		end
	end
	local x, y
	if v then
		x, y = v.x - v.fx * 48, v.y - v.fy * 48
		o.v = v.i
	else
		if inGallery(p.x, p.y) == p.i then
			return "home"
		end
		x, y = self:homeOf(p.i)
	end
	self:warpTo(p, x, y)
	D.collide(p)
	o.x1, o.y1 = round(p.x), round(p.y)
	return nil
end

function Sim:skill(p)
	if p.skCd > 0 or p.root > 0 or p.leap then
		return false
	end
	local own = D.LOOKS[p.look].skill
	local id = own
	local function no(m)
		self:emit({ e = "no", p = p.i, m = m })
		return false
	end
	if own == "liar" then
		local q, bd = nil, 1e9
		for _, v in ipairs(self.p) do
			if v.team ~= p.team and not v.off and D.LOOKS[v.look].skill ~= "liar" then
				local d = dist(p, v.x, v.y)
				if d < bd then
					q, bd = v, d
				end
			end
		end
		if not q then
			return false
		end
		id = D.LOOKS[q.look].skill
	end
	if D.SKILL[id].hit and p.carry then
		return if own == "liar" then no("hands") else false
	end
	local m = hyp(p.ix, p.iy)
	local dx, dy = p.fx, p.fy
	if m > 0.1 then
		dx, dy = p.ix / m, p.iy / m
	end
	local o = { e = "skill", p = p.i, id = id, x = round(p.x), y = round(p.y), dx = round(dx * 100) / 100, dy = round(dy * 100) / 100 }
	if id ~= own then
		o.w = true
	end
	local q
	if AIMED[id] then
		q = self:target(p, AIMED[id][1], AIMED[id][2])
		if not q then
			return no("far")
		end
		o.v, o.x1, o.y1 = q.i, round(q.x), round(q.y)
	end
	local why = CAST[id](self, p, dx, dy, o, q)
	if why then
		return no(why)
	end
	p.skCd = D.SKILL[own].cd
	self:emit(o)
	return true
end

-- ---------- Aksi: s=skill a=beli/curi h=pukul d=lesat c=kartu g=lem i=tinta u=perluas ----------
function Sim:act(i, code, arg)
	local p = self.p[i]
	if self.phase ~= "main" or p.stun > 0 or p.leap then
		return false
	end
	local g = self.g[i]
	local function no(m)
		self:emit({ e = "no", p = i, m = m })
		return false
	end
	if code == "s" then
		return self:skill(p)
	end
	if code == "a" then
		if p.carry then
			return false
		end
		local o = self.loot
		if o and o.by == 0 and dist(p, o.x, o.y) < D.REACH then
			if p.chan then
				return false
			end
			p.chan = { loot = true, t = 0 }
			return true
		end
		local l = self:nearLot(p)
		if l > 0 then
			local k = self.lots[l].k
			local c = self:cost(k)
			if p.cash < c then
				return no("cash")
			end
			if not self:canStore(i, k) then
				return no("full")
			end
			p.cash -= c
			self:store(i, k)
			self.lots[l].k, self.lots[l].wait = 0, 2.5
			self:emit({ e = "buy", p = i, k = k, l = l })
			return true
		end
		local ag, as = self:nearArt(p)
		if ag == 0 or p.chan then
			return false
		end
		if self.g[ag].shield > 0 then
			return no("seal")
		end
		if p.card and p.card.g == ag and p.card.prep > 0 then
			return no("prep")
		end
		p.chan = { g = ag, s = as, t = 0 }
		return true
	end
	if code == "h" then
		if p.hitCd > 0 or p.carry then
			return false
		end
		p.hitCd, p.swing, p.chan, p.hide = D.HIT_CD, 0.22, nil, 0
		local v, bd = nil, 1e9
		for _, q in ipairs(self.p) do
			if q.team ~= p.team and not immune(q) then
				local d = dist(p, q.x, q.y)
				local w = d - (if q.carry then 60 else 0)
				if d < D.HIT_RANGE and w < bd and clear(p.x, p.y, q.x, q.y) then
					v, bd = q, w
				end
			end
		end
		self:emit({ e = "swing", p = i })
		if v then
			local d = math.max(dist(p, v.x, v.y), 0.01)
			p.fx, p.fy = (v.x - p.x) / d, (v.y - p.y) / d
			self:knock(v, p, p.fx, p.fy)
		end
		return true
	end
	if code == "d" then
		if p.dashCd > 0 or p.root > 0 or p.charge > 0 then
			return false
		end
		local m = hyp(p.ix, p.iy)
		if m > 0.1 then
			p.dx, p.dy = p.ix / m, p.iy / m
		else
			p.dx, p.dy = p.fx, p.fy
		end
		p.dash = if p.carry then D.DASH_TIME * 0.6 else D.DASH_TIME
		p.dashCd = if p.flow > 0 then 0.4 else D.DASH_CD
		p.chan = nil
		self:emit({ e = "dash", p = i })
		return true
	end
	if code == "c" then
		local t = self:cardTarget(p)
		if t == 0 then
			return false
		end
		p.card = { g = t, prep = D.CARD_PREP, left = D.CARD_WINDOW }
		self.g[t].card, self.g[t].alert = i, self.rand() < 0.6
		self.gv += 1
		self:emit({ e = "card", p = i, g = t, m = arg or math.floor(self.rand() * #D.CARDS) + 1 })
		return true
	end
	if inGallery(p.x, p.y) ~= i then
		return false
	end
	if code == "g" or code == "i" then
		local kind = if code == "i" then 1 else 0
		local n = 0
		for _, t in ipairs(g.traps) do
			if t.kind == kind then
				n += 1
			end
		end
		if n >= D.TRAP_MAX then
			return no("trap")
		end
		local c = self:trapCost(i, kind)
		if p.cash < c then
			return no("cash")
		end
		p.cash -= c
		table.insert(g.traps, { kind = kind, x = p.x, y = p.y, life = if kind == 1 then 1e9 else D.GLUE_LIFE })
		self.gv += 1
		self:emit({ e = "trap", p = i, kind = kind })
		return true
	end
	if code == "u" then
		local c = D.EXPAND[g.open]
		if not c then
			return false
		end
		if p.cash < c then
			return no("cash")
		end
		p.cash -= c
		g.open += 2
		self.gv += 1
		self:emit({ e = "expand", p = i })
		return true
	end
	return false
end

-- Menjatuhkan v. by boleh kosong (perangkap). Karya yang dibawa kembali ke pemiliknya.
function Sim:knock(v, by, nx, ny)
	v.stun, v.safe = D.STUN, D.STUN + D.SAFE
	v.kx, v.ky, v.chan = nx * D.KNOCK, ny * D.KNOCK, nil
	v.dash, v.charge, v.hide, v.boost, v.root = 0, 0, 0, 0, 0
	self:emit({ e = "hit", p = v.i, by = if by then by.i else 0, nx = round(nx * 100) / 100, ny = round(ny * 100) / 100 })
	local c = v.carry
	if c and c.g == 0 then
		v.carry = nil
		local o = self.loot
		o.by, o.x, o.y, o.life = 0, v.x, v.y, math.max(12, o.life)
		self:emit({ e = "lootdrop", p = v.i })
	elseif c then
		local a = self.g[c.g].slots[c.s]
		if a then
			a.out = 0
		end
		self.gv += 1
		v.carry = nil
		local saver = by or self.p[c.g]
		local r = round((if c.card then 30 else 10) * self.lv.rep)
		saver.rep += r
		saver.stops += 1
		local cash = 0
		if saver.team == self.p[c.g].team then
			cash = round(priceOf(c.k) * (if c.card then 0.2 else 0.1))
			saver.cash += cash
		end
		self:emit({ e = "save", p = saver.i, v = v.i, g = c.g, k = c.k, cash = cash, r = r, x = round(v.x), y = round(v.y) })
	end
	if v.card then
		self:endCard(v, true)
	end
end
function Sim:endCard(p, failed)
	if not p.card then
		return
	end
	self.g[p.card.g].card = 0
	self.gv += 1
	if failed then
		self:emit({ e = "cardfail", p = p.i, g = p.card.g })
	end
	p.card, p.cardCd = nil, D.CARD_CD
end
function Sim:deliver(p, gi)
	local c = p.carry
	p.carry = nil
	if c.g == 0 then
		local r = round(RARITY[ART[c.k].r].rep * self.lv.rep)
		local cash = if self:store(gi, c.k) then 0 else priceOf(c.k) / 2
		self.loot = nil
		p.cash += cash
		p.rep += r
		p.steals += 1
		if self.evn and self.evn.k == D.EV_TRUCK then
			self.evn.left = 0
		end
		self:emit({ e = "lootwin", p = p.i, k = c.k, r = r, cash = cash })
		return
	end
	local vic, gv = self.p[c.g], self.g[c.g]
	local a = gv.slots[c.s]
	if not a or a.id ~= c.id then
		return
	end
	gv.slots[c.s] = nil
	self.gv += 1
	local price, rev, wt = priceOf(c.k), p.revenge == c.g, self.wanted == c.g
	local r, cash = RARITY[ART[c.k].r].rep, 0
	if c.card then
		r *= 3
		cash = price * 0.3
	end
	if rev then
		r *= 2
		cash += price * 0.3
		p.revenge = 0
	end
	if wt then
		r *= 1.5
		cash += price * 0.4
	end
	r = round(r * self.lv.rep)
	if not self:store(gi, c.k) then
		cash += price / 2
	end
	cash = round(cash)
	p.cash += cash
	p.rep += r
	p.steals += 1
	local ins = round(price * D.INSURANCE)
	vic.cash += ins
	vic.revenge = p.i
	gv.shield = D.SHIELD
	self:emit({ e = "steal", p = p.i, g = c.g, k = c.k, card = c.card, rev = rev, wt = wt, cash = cash, r = r, ins = ins })
	if p.card then
		self:endCard(p, false)
	end
end

-- ---------- Langkah waktu ----------
function Sim:step(dt)
	if self.phase == "end" then
		self.left -= dt
		return
	end
	self.t += dt
	self.left -= dt
	if self.left <= 0 then
		self:finish()
		return
	end
	self:events(dt)
	for _, l in ipairs(self.lots) do
		if l.k == 0 then
			l.wait -= dt
			if l.wait <= 0 then
				l.k, l.life = self:roll(), 26 + self.rand() * 26
			end
		else
			l.life -= dt
			if l.life <= 0 then
				l.k, l.wait = 0, 0.6
			end
		end
	end
	for i, g in ipairs(self.g) do
		if g.shield > 0 then
			g.shield -= dt
			if g.shield <= 0 then
				g.shield = 0
				self.gv += 1
			end
		end
		g.heat, g.hack = math.max(0, g.heat - dt), math.max(0, g.hack - dt)
		for n = #g.traps, 1, -1 do
			local t = g.traps[n]
			t.life -= dt
			if t.life <= 0 then
				table.remove(g.traps, n)
				self.gv += 1
			end
		end
		self.p[i].cash += self:income(i) * dt
	end
	for n = #self.bn, 1, -1 do
		self.bn[n].life -= dt
		if self.bn[n].life <= 0 then
			table.remove(self.bn, n)
		end
	end
	for n = #self.bm, 1, -1 do
		local b = self.bm[n]
		b.t += dt
		if b.t >= D.BOMB_FUSE then
			table.remove(self.bm, n)
			local by = self.p[b.o]
			self:emit({ e = "bomb", p = b.o, x = round(b.x), y = round(b.y) })
			for _, v in ipairs(self.p) do
				if v.team ~= by.team and not immune(v) and dist(v, b.x, b.y) < D.BOMB_R and clear(b.x, b.y, v.x, v.y) then
					local d = math.max(dist(v, b.x, b.y), 0.01)
					self:knock(v, by, (v.x - b.x) / d, (v.y - b.y) / d)
				end
			end
		end
	end
	for _, p in ipairs(self.p) do
		if not p.off then
			self:stepOne(p, dt)
		end
	end
end

function Sim:stepOne(p, dt)
	for _, k in ipairs(TIMERS) do
		if p[k] > 0 then
			p[k] = math.max(0, p[k] - dt)
		end
	end
	if not p.human then
		self:bot(p, dt)
	end
	local m = hyp(p.ix, p.iy)
	if m > 0.15 and p.stun <= 0 then
		p.fx, p.fy = p.ix / m, p.iy / m
	end
	-- Perangkap dan pisang
	local gi = inGallery(p.x, p.y)
	p.slow = false
	if gi > 0 and self.p[gi].team ~= p.team and not p.leap and p.quiet <= 0 then
		for _, t in ipairs(self.g[gi].traps) do
			local d = dist(p, t.x, t.y)
			if t.kind == 0 and d < D.GLUE_R then
				p.slow = true
			end
			if t.kind == 1 and d < D.INK_R and not immune(p) then
				t.life = 0
				self:emit({ e = "ink", p = p.i, g = gi, x = round(t.x), y = round(t.y) })
				self:knock(p, nil, 0, 0)
			end
		end
	end
	if not immune(p) and p.quiet <= 0 then
		for n, b in ipairs(self.bn) do
			if self.p[b.o].team ~= p.team and dist(p, b.x, b.y) < D.BANANA_R then
				table.remove(self.bn, n)
				self:emit({ e = "slip", p = p.i, o = b.o, x = round(b.x), y = round(b.y) })
				self:knock(p, self.p[b.o], p.fx * 0.7, p.fy * 0.7)
				break
			end
		end
	end
	-- Gerak
	if p.leap then
		local j = p.leap
		j.t += dt
		local k = math.min(1, j.t / j.T)
		p.x, p.y = j.x0 + (j.x - j.x0) * k, j.y0 + (j.y - j.y0) * k
		p.vx, p.vy, p.kx, p.ky = 0, 0, 0, 0
		if k < 1 then
			return
		end
		p.leap = nil
		local v = self.p[j.hit]
		if v and not immune(v) and dist(p, v.x, v.y) < 95 then
			local d = math.max(dist(p, v.x, v.y), 0.01)
			self:knock(v, p, (v.x - p.x) / d, (v.y - p.y) / d)
		end
	elseif p.ext then
		p.dash = math.max(0, p.dash - dt)
		p.kx, p.ky = 0, 0
	else
		local still = p.stun > 0
		D.stepBody(p, if still then 0 else p.ix, if still then 0 else p.iy, Sim.speedOf(p), dt)
	end
	if p.charge > 0 then
		for _, v in ipairs(self.p) do
			if v.team ~= p.team and not immune(v) and dist(p, v.x, v.y) < 50 then
				self:knock(v, p, p.dx, p.dy)
			end
		end
	end
	self:lifting(p, dt)
	if p.card then
		if p.card.prep > 0 then
			p.card.prep -= dt
			if p.card.prep <= 0 then
				self:emit({ e = "show", p = p.i, g = p.card.g })
			end
		elseif not (p.carry and p.carry.card) then
			p.card.left -= dt
			if p.card.left <= 0 then
				self:endCard(p, true)
			end
		end
	end
	if p.carry then
		local h = inGallery(p.x, p.y)
		if h > 0 and self.p[h].team == p.team and not self.p[h].off then
			self:deliver(p, h)
		end
	end
end

-- Mengangkat karya butuh waktu, dan batal bila menjauh atau dijatuhkan.
function Sim:lifting(p, dt)
	local c = p.chan
	if not c then
		return
	end
	local fast = if p.quiet > 0 then 3 else 1
	if c.loot then
		local o = self.loot
		if not o or o.by > 0 or p.stun > 0 or dist(p, o.x, o.y) > D.REACH + 16 then
			p.chan = nil
			return
		end
		c.t += dt * fast
		if c.t >= D.LIFT then
			o.by = p.i
			p.carry = { g = 0, s = 0, id = o.id, k = o.k, card = false }
			p.chan, p.safe = nil, math.max(p.safe, 0.5)
			self:emit({ e = "loot", p = p.i, k = o.k })
		end
		return
	end
	local a = self.g[c.g].slots[c.s]
	local x, y = slotPos(c.g, c.s)
	if not a or a.out > 0 or p.stun > 0 or dist(p, x, y + 14) > D.REACH + 16 then
		p.chan = nil
		return
	end
	if fast == 1 and self.g[c.g].hack > 0 then
		fast = 2.4
	end
	c.t += dt * fast
	if c.t >= D.LIFT then
		a.out = p.i
		self.gv += 1
		local card = p.card ~= nil and p.card.g == c.g
		p.carry = { g = c.g, s = c.s, id = a.id, k = a.k, card = card }
		p.chan, p.safe = nil, math.max(p.safe, 0.5)
		self:emit({ e = "lift", p = p.i, g = c.g, k = a.k, card = card })
	end
end

function Sim:finish()
	for _, p in ipairs(self.p) do
		if p.carry and p.carry.g > 0 then
			local a = self.g[p.carry.g].slots[p.carry.s]
			if a then
				a.out = 0
			end
		end
		p.carry, p.card, p.chan, p.leap, p.ix, p.iy = nil, nil, nil, nil, 0, 0
	end
	for _, g in ipairs(self.g) do
		g.card = 0
	end
	self.evn, self.loot, self.wanted, self.phase, self.left = nil, nil, 0, "end", D.RESULTS
	self.gv += 1
	self.rank = {}
	for _, p in ipairs(self.p) do
		if not p.off then
			table.insert(self.rank, { i = p.i, w = self:worth(p.i), rep = p.rep, st = p.steals, sv = p.stops })
		end
	end
	table.sort(self.rank, function(a, b)
		return if a.w ~= b.w then a.w > b.w else a.i < b.i
	end)
	self:emit({ e = "end", rank = self.rank })
end

-- ---------- Bot ----------
function Sim:go(p, x, y, near)
	if dist(p, x, y) < near then
		p.ix, p.iy = 0, 0
		return true
	end
	local a, b = Nav.steer(p.x, p.y, x, y)
	local m = math.max(hyp(a, b), 0.01)
	local s = math.min(1, self.lv.speed + p.skill * 0.1) / m
	p.ix, p.iy = a * s, b * s
	return false
end

function Sim:bot(p, dt)
	p.think -= dt
	local g, rand = self.g[p.i], self.rand
	if p.stun > 0 or p.chan then
		p.ix, p.iy = 0, 0
		return
	end
	local see = self.lv.sense * (if self.evn and self.evn.k == D.EV_BLACKOUT then 0.5 else 1)
	local act = dt * self.lv.act
	local foe, fd = nil, 1e9
	for _, q in ipairs(self.p) do
		if q.team ~= p.team and not immune(q) and q.hide <= 0 then
			local d = dist(p, q.x, q.y)
			if d < fd then
				foe, fd = q, d
			end
		end
	end
	self:botSkill(p, foe, fd, dt)
	if p.leap then
		return
	end
	if p.carry then
		local x, y = self:dropOf(p)
		self:go(p, x, y, 10)
		if foe and fd < 120 and rand() < dt * 3 * p.skill then
			self:act(p.i, "d")
		end
		return
	end
	-- Pencuri membawa karya lewat di dekat bot
	if foe and fd < D.HIT_RANGE - 8 and p.hitCd <= 0 then
		local mine, intr = self:prey(p, foe), inGallery(foe.x, foe.y) == p.i
		local w = if mine then 3 elseif intr then 0.4 + 0.8 * p.skill elseif foe.carry then 0.55 * p.skill else 0.06
		if rand() < act * w then
			self:act(p.i, "h")
		end
	end
	local thief, td = nil, (330 + p.skill * 420) * see
	for _, q in ipairs(self.p) do
		if q.hide <= 0 and self:prey(p, q) then
			local d = dist(p, q.x, q.y) * (if q.carry.g == p.i then 1 else 1.3)
			if d < td then
				thief, td = q, d
			end
		end
	end
	local hx, hy = self:homeOf(p.i)
	if thief then
		p.goal = { t = "chase", q = thief.i }
	elseif g.card > 0 and g.alert and (not p.goal or p.goal.t ~= "guard") and dist(p, hx, hy) < (380 + p.skill * 620) * see then
		p.goal = { t = "guard" }
	end
	if p.think <= 0 or not p.goal then
		p.think = self.lv.think * (1 + rand())
		if not p.goal or (p.goal.t ~= "chase" and p.goal.t ~= "guard" and p.goal.t ~= "rob") then
			p.goal = self:plan(p)
		end
	end
	if self.loot and self.loot.by == 0 and not p.wish then
		p.wish = true
		if rand() < 0.8 and dist(p, self.loot.x, self.loot.y) < 1100 * see then
			p.goal = { t = "loot" }
		end
	elseif not self.loot then
		p.wish = false
	end
	self:pursue(p, p.goal, dt, act)
end

function Sim:pursue(p, o, dt, act)
	local g, rand = self.g[p.i], self.rand
	if o.t == "chase" then
		local q = self.p[o.q]
		if not self:prey(p, q) or q.hide > 0 then
			p.goal = nil
			return
		end
		self:go(p, q.x + q.vx * 0.15, q.y + q.vy * 0.15, 30)
		local d = dist(p, q.x, q.y)
		if d > 110 and d < 230 and rand() < dt * 2 * p.skill then
			self:act(p.i, "d")
		end
		if d < 62 and rand() < act * 4 then
			self:act(p.i, "h")
		end
	elseif o.t == "guard" then
		if g.card == 0 then
			p.goal = nil
			return
		end
		local q = self.p[g.card]
		if inGallery(q.x, q.y, 30) == p.i then
			self:go(p, q.x, q.y, 34)
			if dist(p, q.x, q.y) < 60 and rand() < act * (0.5 + 1.3 * p.skill) then
				self:act(p.i, "h")
			end
		else
			self:go(p, GALLERIES[p.i].x, GALLERIES[p.i].y, 40)
		end
	elseif o.t == "loot" then
		local l = self.loot
		if not l or l.by > 0 then
			p.goal = nil
			return
		end
		if self:go(p, l.x, l.y + 24, 26) then
			self:act(p.i, "a")
		end
	elseif o.t == "buy" then
		local l = self.lots[o.l]
		if l.k ~= o.k or p.cash < self:cost(l.k) then
			p.goal = nil
			return
		end
		local x, y = lotPos(o.l, self.t)
		self:go(p, x * 1.25, y * 1.25, 26)
		if dist(p, x, y) < D.BUY_REACH - 14 and rand() < dt * 3 then
			self:act(p.i, "a")
			p.goal = nil
		end
	elseif o.t == "home" then
		local x, y = self:homeOf(p.i)
		if self:go(p, x + o.x, y + o.y, 24) then
			if o.a then
				self:act(p.i, o.a)
			end
			p.goal = nil
		end
	elseif o.t == "rob" then
		local v = self.g[o.g]
		o.time = (o.time or 0) + dt
		if v.shield > 0 or o.time > 34 or (v.card > 0 and v.card ~= p.i) then
			p.goal = nil
			return
		end
		if not v.slots[o.s] or v.slots[o.s].out > 0 then
			local s = self:best(o.g)
			if s == 0 then
				p.goal = nil
				return
			end
			o.s = s
		end
		if o.card and not p.card and self:cardTarget(p) == o.g then
			self:act(p.i, "c")
			o.card = false
		end
		local x, y = slotPos(o.g, o.s)
		if p.card and p.card.g == o.g and p.card.prep > 0 then
			local G = GALLERIES[o.g]
			self:go(p, G.x * 0.62 + o.jx, G.y * 0.62, 40)
		elseif self:go(p, x, y + 26, 22) then
			self:act(p.i, "a")
		end
	elseif self:go(p, o.x, o.y, 30) then
		p.goal = nil
	end
end

function Sim:botSkill(p, foe, near, dt)
	if p.skCd > 0 or not foe or self.rand() > dt * 2.2 * p.skill * self.lv.act then
		return
	end
	local id, q = D.LOOKS[p.look].skill, foe
	local mine = self:prey(p, q)
	local prey = mine or (q.carry ~= nil and self.rand() < 0.3) or (self.g[p.i].card == q.i and inGallery(q.x, q.y) == p.i)
	local flee, aim = p.carry ~= nil and near < 170, near < 160 and prey
	local robbing = p.goal ~= nil and p.goal.t == "rob" and inGallery(p.x, p.y) == p.goal.g
	if ((id == "api" or id == "seruduk") and aim) or (id == "bom" and prey and near > 110) then
		p.ix, p.iy = (q.x - p.x) / math.max(near, 0.01), (q.y - p.y) / math.max(near, 0.01)
	end
	local use = false
	if id == "terbang" or id == "hilang" or id == "perisai" then
		use = flee
	elseif id == "ngebut" or id == "salto" then
		use = flee or prey
	elseif id == "senyap" or id == "retas" then
		use = robbing
	elseif id == "pisang" then
		use = flee or (prey and near < 220)
	elseif id == "tukar" then
		use = flee and near > 70
	elseif id == "auman" or id == "hipnotis" then
		use = flee or (prey and near < 240)
	elseif id == "terkam" then
		use = prey and near < 240
	elseif id == "liar" then
		use = flee or aim
	elseif id == "hantam" then
		use = aim and near < 115
	elseif id == "bom" then
		use = prey and near > 120 and near < 290
	elseif id == "setrum" then
		use = flee or (prey and near < 230)
	elseif id == "cambuk" then
		use = prey and near > 80 and near < 280
	elseif id == "sergap" then
		if not p.carry then
			for _, v in ipairs(self.p) do
				use = use or (self:mine(p, v) and dist(p, v.x, v.y) > 260)
			end
		end
	else
		use = aim
	end
	if use then
		self:skill(p)
	end
end

function Sim:best(gi)
	local b = 0
	for s = 1, D.SLOTS do
		local a = self.g[gi].slots[s]
		if a and a.out == 0 and (b == 0 or priceOf(a.k) > priceOf(self.g[gi].slots[b].k)) then
			b = s
		end
	end
	return b
end

function Sim:plan(p)
	local g, cash, r, rand = self.g[p.i], p.cash, self.rand(), self.rand
	local n = 0
	for s = 1, D.SLOTS do
		if g.slots[s] then
			n += 1
		end
	end
	local l = 0
	for i, a in ipairs(self.lots) do
		if a.k > 0 and self:cost(a.k) <= cash and self:canStore(p.i, a.k) and (l == 0 or priceOf(a.k) > priceOf(self.lots[l].k)) then
			l = i
		end
	end
	if l > 0 and (n < g.open or priceOf(self.lots[l].k) > cash * 0.12) and r < self.lv.shop then
		return { t = "buy", l = l, k = self.lots[l].k }
	end
	if n >= g.open and D.EXPAND[g.open] and cash > D.EXPAND[g.open] * 1.3 then
		return { t = "home", x = 0, y = 0, a = "u" }
	end
	if r > 0.93 and cash > self:trapCost(p.i, 1) * 3 then
		local d = GALLERIES[p.i].door
		local v = ({ N = { d.o, -160 }, S = { d.o, 165 }, W = { -225, d.o }, E = { 225, d.o } })[d.s]
		local hx, hy = self:homeOf(p.i)
		return { t = "home", x = GALLERIES[p.i].x + v[1] - hx, y = GALLERIES[p.i].y + v[2] - hy, a = if rand() < 0.5 then "g" else "i" }
	end
	if self.t > D.OPENING and not p.card then
		local b
		for i = 1, SEATS do
			local v = self.g[i]
			if self.p[i].team ~= p.team and not self.p[i].off and v.shield <= 0 and v.card == 0 and v.heat <= 0 then
				local s = self:best(i)
				if s > 0 and self:canStore(p.i, v.slots[s].k) then
					local w = math.sqrt(priceOf(v.slots[s].k)) * (if i == p.revenge then 1.8 else 1) * (if i == self.wanted then 1.5 else 1) * (0.5 + rand()) / (500 + dist(p, GALLERIES[i].x, GALLERIES[i].y))
					if not b or w > b.v then
						b = { v = w, i = i, s = s }
					end
				end
			end
		end
		if b then
			self.g[b.i].heat = if self.p[b.i].human then self.lv.heat * (if b.i == self.wanted then 0.65 else 1) else 9
			return { t = "rob", g = b.i, s = b.s, card = p.cardCd <= 0 and rand() < 0.3 + p.skill * 0.35, jx = rand() * 120 - 60 }
		end
	end
	local a = rand() * 6.28
	return { t = "walk", x = math.cos(a) * 240, y = math.sin(a) * 230 }
end

return Sim
