-- Potret keadaan dalam bentuk buffer kecil (sekitar 350 byte), dikirim 20 kali per detik.
local D = require(script.Parent.Data)
local Sim = require(script.Parent.Sim)

local Kode = {}
Kode.EFF = { boost = 1, quiet = 2, hide = 4, guard = 8, root = 16, howl = 32, charge = 64, flow = 128, slow = 256, swing = 512, dash = 1024, human = 2048, held = 4096, off = 8192, cardcarry = 16384 }
local E = Kode.EFF

local Writer = {}
Writer.__index = Writer
local function writer(size)
	return setmetatable({ b = buffer.create(size), at = 0 }, Writer)
end
local function clampInt(v, lo, hi)
	return math.clamp(math.floor(v + 0.5), lo, hi)
end
function Writer:u8(v)
	buffer.writeu8(self.b, self.at, clampInt(v, 0, 255))
	self.at += 1
end
function Writer:u16(v)
	buffer.writeu16(self.b, self.at, clampInt(v, 0, 65535))
	self.at += 2
end
function Writer:i16(v)
	buffer.writei16(self.b, self.at, clampInt(v, -32768, 32767))
	self.at += 2
end
function Writer:f32(v)
	buffer.writef32(self.b, self.at, v)
	self.at += 4
end
local Reader = {}
Reader.__index = Reader
function Reader:u8()
	self.at += 1
	return buffer.readu8(self.b, self.at - 1)
end
function Reader:u16()
	self.at += 2
	return buffer.readu16(self.b, self.at - 2)
end
function Reader:i16()
	self.at += 2
	return buffer.readi16(self.b, self.at - 2)
end
function Reader:f32()
	self.at += 4
	return buffer.readf32(self.b, self.at - 4)
end

function Kode.pack(S, seq)
	local w = writer(900)
	w:u16(seq % 65536)
	w:f32(S.t)
	w:f32(S.left)
	w:u8(if S.phase == "main" then 1 else 2)
	w:u8(S.team)
	w:u8(S.diff)
	w:u8(S.wanted)
	w:u8(if S.evn then S.evn.k else 0)
	w:u8(if S.evn then S.evn.left * 4 else 0)
	w:i16(if S.evn then S.evn.x else 0)
	w:i16(if S.evn then S.evn.y else 0)
	w:u8(if S.loot then S.loot.k else 0)
	w:i16(if S.loot then S.loot.x else 0)
	w:i16(if S.loot then S.loot.y else 0)
	w:u8(if S.loot then S.loot.by else 0)
	for i, p in ipairs(S.p) do
		w:i16(p.x * 10)
		w:i16(p.y * 10)
		w:u8((math.atan2(p.fy, p.fx) / (math.pi * 2) % 1) * 256 % 256)
		local e = 0
		for _, k in ipairs({ "boost", "quiet", "hide", "guard", "root", "howl", "charge", "flow", "swing", "dash" }) do
			if p[k] > 0 then
				e += E[k]
			end
		end
		e += (if p.slow then E.slow else 0) + (if p.human then E.human else 0) + (if p.held then E.held else 0) + (if p.off then E.off else 0)
		e += if p.carry and p.carry.card then E.cardcarry else 0
		w:u16(e)
		w:u8(p.stun * 100)
		w:u8(p.safe * 50)
		w:u8(p.dashCd * 50)
		w:u8(p.skCd * 10)
		w:u8(if p.chan then math.max(1, p.chan.t / D.LIFT * 200) else 0)
		w:u8(if p.leap then math.max(1, p.leap.t / p.leap.T * 200) else 0)
		w:u8(if p.carry then p.carry.k else 0)
		w:u8(if p.carry then p.carry.g else 0)
		w:u8(if p.card then p.card.g else 0)
		w:u8(if p.card then math.max(0, p.card.prep) * 20 else 0)
		w:u8(if p.card then math.max(0, p.card.left) * 10 else 0)
		w:u8(p.cardCd * 10)
		w:u8(p.revenge)
		w:u16(Sim.speedOf(p))
		w:f32(p.cash)
		w:f32(S:worth(i))
	end
	for _, l in ipairs(S.lots) do
		w:u8(l.k)
		w:u8(l.life * 4)
	end
	for _, g in ipairs(S.g) do
		w:u8(math.ceil(g.shield))
		w:u8(math.ceil(g.hack))
	end
	w:u8(#S.bm)
	for _, b in ipairs(S.bm) do
		w:i16(b.x0)
		w:i16(b.y0)
		w:i16(b.x)
		w:i16(b.y)
		w:u8(b.t * 200)
	end
	w:u8(#S.bn)
	for _, b in ipairs(S.bn) do
		w:u8(b.o)
		w:i16(b.x)
		w:i16(b.y)
	end
	local out = buffer.create(w.at)
	buffer.copy(out, 0, w.b, 0, w.at)
	return out
end

function Kode.unpack(b)
	local r = setmetatable({ b = b, at = 0 }, Reader)
	local v = { seq = r:u16(), t = r:f32(), left = r:f32() }
	v.phase = if r:u8() == 1 then "main" else "end"
	v.team, v.diff, v.wanted = r:u8(), r:u8(), r:u8()
	v.ev, v.evLeft, v.evX, v.evY = r:u8(), r:u8() / 4, r:i16(), r:i16()
	v.lootK, v.lootX, v.lootY, v.lootBy = r:u8(), r:i16(), r:i16(), r:u8()
	v.p = {}
	for i = 1, D.SEATS do
		local p = { x = r:i16() / 10, y = r:i16() / 10 }
		local a = r:u8() / 256 * math.pi * 2
		p.fx, p.fy = math.cos(a), math.sin(a)
		p.eff = r:u16()
		p.stun, p.safe, p.dashCd, p.skCd = r:u8() / 100, r:u8() / 50, r:u8() / 50, r:u8() / 10
		p.chan, p.leap = r:u8() / 200, r:u8() / 200
		p.carry, p.from, p.card = r:u8(), r:u8(), r:u8()
		p.prep, p.window, p.cardCd, p.revenge = r:u8() / 20, r:u8() / 10, r:u8() / 10, r:u8()
		p.speed, p.cash, p.worth = r:u16(), r:f32(), r:f32()
		v.p[i] = p
	end
	v.lots = {}
	for i = 1, D.LOTS do
		v.lots[i] = { k = r:u8(), life = r:u8() / 4 }
	end
	v.shield, v.hack = {}, {}
	for i = 1, D.SEATS do
		v.shield[i], v.hack[i] = r:u8(), r:u8()
	end
	v.bombs, v.bananas = {}, {}
	for i = 1, r:u8() do
		v.bombs[i] = { x0 = r:i16(), y0 = r:i16(), x = r:i16(), y = r:i16(), t = r:u8() / 200 }
	end
	for i = 1, r:u8() do
		v.bananas[i] = { o = r:u8(), x = r:i16(), y = r:i16() }
	end
	return v
end
function Kode.has(eff, name)
	return bit32.band(eff, E[name]) ~= 0
end

-- Isi galeri dan daftar kursi. Jarang berubah, jadi dikirim terpisah lewat jalur yang terjamin sampai.
function Kode.city(S, who)
	local out = { g = {}, p = {} }
	for i, g in ipairs(S.g) do
		local slots = {}
		for s = 1, D.SLOTS do
			local a = g.slots[s]
			slots[s] = if a then a.k * 10 + a.out else 0
		end
		local traps = {}
		for n, t in ipairs(g.traps) do
			traps[n] = { t.kind, math.floor(t.x), math.floor(t.y) }
		end
		out.g[i] = { open = g.open, card = g.card, slots = slots, traps = traps }
	end
	for i, p in ipairs(S.p) do
		local w = who and who[i]
		out.p[i] = { look = p.look, adj = p.adj, team = p.team, off = p.off, human = p.human, uid = if w then w.uid else 0, name = if w then w.name else D.LOOKS[p.look].n .. " " .. D.ADJ[p.adj] }
	end
	return out
end
function Kode.slot(v)
	return v // 10, v % 10
end

return Kode
