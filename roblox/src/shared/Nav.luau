--!native
--!optimize 2
-- Pencari jalan untuk bot: kisi 32 satuan, dengan medan jarak yang disimpan per tujuan.
local D = require(script.Parent.Data)
local Nav = {}

local CELL = 32
local NX, NY = math.ceil(D.BX * 2 / CELL), math.ceil(D.BY * 2 / CELL)
local N = NX * NY
local FAR = 65535
local blocked = buffer.create(N)

local function cellOf(x, y)
	return math.clamp((y + D.BY) // CELL, 0, NY - 1) * NX + math.clamp((x + D.BX) // CELL, 0, NX - 1)
end
local function cx(c)
	return (c % NX + 0.5) * CELL - D.BX
end
local function cy(c)
	return (c // NX + 0.5) * CELL - D.BY
end
for c = 0, N - 1 do
	local b = { x = cx(c), y = cy(c) }
	D.collide(b, D.R + 3)
	if D.dist(b.x, b.y, cx(c), cy(c)) > 1 then
		buffer.writeu8(blocked, c, 1)
	end
end

local NB = { { 1, 0, 10 }, { -1, 0, 10 }, { 0, 1, 10 }, { 0, -1, 10 }, { 1, 1, 14 }, { 1, -1, 14 }, { -1, 1, 14 }, { -1, -1, 14 } }
-- Tetangga yang bisa dilewati dihitung sekali saja di awal.
local links = table.create(N)
for c = 0, N - 1 do
	local list = {}
	if buffer.readu8(blocked, c) == 0 then
		local x, y = c % NX, c // NX
		for _, nb in ipairs(NB) do
			local a, b = x + nb[1], y + nb[2]
			if a >= 0 and b >= 0 and a < NX and b < NY then
				local n = b * NX + a
				local corner = nb[1] ~= 0 and nb[2] ~= 0 and (buffer.readu8(blocked, y * NX + a) == 1 or buffer.readu8(blocked, b * NX + x) == 1)
				if buffer.readu8(blocked, n) == 0 and not corner then
					table.insert(list, n)
					table.insert(list, nb[3])
				end
			end
		end
	end
	links[c] = list
end

local function openCell(c)
	if buffer.readu8(blocked, c) == 0 then
		return c
	end
	for r = 1, 4 do
		for j = -r, r do
			for i = -r, r do
				local x, y = c % NX + i, c // NX + j
				if x >= 0 and y >= 0 and x < NX and y < NY and buffer.readu8(blocked, y * NX + x) == 0 then
					return y * NX + x
				end
			end
		end
	end
	return c
end

local cache, order = {}, {}
local function field(goal)
	goal = openCell(goal)
	local f = cache[goal]
	if f then
		return f
	end
	f = buffer.create(N * 2)
	for i = 0, N - 1 do
		buffer.writeu16(f, i * 2, FAR)
	end
	buffer.writeu16(f, goal * 2, 0)
	local q, qn = { goal }, 1
	while qn > 0 do
		local nq, nn = {}, 0
		for i = 1, qn do
			local c = q[i]
			local base, l = buffer.readu16(f, c * 2), links[c]
			for k = 1, #l, 2 do
				local n, w = l[k], base + l[k + 1]
				if w < buffer.readu16(f, n * 2) then
					buffer.writeu16(f, n * 2, w)
					nn += 1
					nq[nn] = n
				end
			end
		end
		q, qn = nq, nn
	end
	if #order >= 400 then
		cache[table.remove(order, 1)] = nil
	end
	table.insert(order, goal)
	cache[goal] = f
	return f
end

-- Garis lurus bebas dinding?
function Nav.clear(x0, y0, x1, y1)
	local n = math.ceil(D.dist(x0, y0, x1, y1) / 14)
	for i = 1, n do
		if buffer.readu8(blocked, cellOf(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n)) == 1 then
			return false
		end
	end
	return true
end

-- Arah langkah berikutnya menuju (tx, ty), sebagai selisih x dan y.
function Nav.steer(x, y, tx, ty)
	if Nav.clear(x, y, tx, ty) then
		return tx - x, ty - y
	end
	local f = field(cellOf(tx, ty))
	local c = openCell(cellOf(x, y))
	local best = c
	for k = 0, 8 do
		local m, n = buffer.readu16(f, c * 2), c
		local l = links[c]
		for i = 1, #l, 2 do
			local q = buffer.readu16(f, l[i] * 2)
			if q < m then
				m, n = q, l[i]
			end
		end
		if n == c then
			break
		end
		c = n
		if k == 0 or Nav.clear(x, y, cx(c), cy(c)) then
			best = c
		else
			break
		end
	end
	return cx(best) - x, cy(best) - y
end

-- Jarak tempuh sebenarnya mengitari dinding. Dipakai server untuk mendeteksi pemain yang menembus dinding.
function Nav.travel(x0, y0, x1, y1)
	local d = buffer.readu16(field(cellOf(x1, y1)), openCell(cellOf(x0, y0)) * 2)
	return if d == FAR then math.huge else d * CELL / 10
end

return Nav
