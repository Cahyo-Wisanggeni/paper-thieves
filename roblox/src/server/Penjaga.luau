-- Pemeriksa gerak. Karakter Roblox digerakkan perangkat pemain, jadi server memastikan
-- jaraknya masuk akal dan tidak menembus dinding sebelum diteruskan ke mesin permainan.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Nav = require(Shared:WaitForChild("Nav"))

local Penjaga = {}
Penjaga.__index = Penjaga

local CAP = 300 -- jatah jarak yang bisa ditabung, untuk menampung jaringan tersendat
local PATIENCE = 0.5

function Penjaga.new()
	return setmetatable({ bank = CAP, bad = 0, expect = nil }, Penjaga)
end
-- Server baru saja memindahkan karakter: tunggu sampai laporan posisinya menyusul.
function Penjaga:moved(x, y, now, wait)
	self.expect = { x = x, y = y, till = now + (wait or 1) }
	self.bank, self.bad = CAP, 0
end
-- Jatah tambahan untuk Lesat, Seruduk, dan terpental.
function Penjaga:burst(n)
	self.bank += n
end

local function crosses(x0, y0, x1, y1)
	for _, w in ipairs(D.WALLS) do
		local a, b = 0, 1
		local dx, dy = x1 - x0, y1 - y0
		local hit = true
		for _, q in ipairs({ { x0, dx, w.x0 + 3, w.x1 - 3 }, { y0, dy, w.y0 + 3, w.y1 - 3 } }) do
			if math.abs(q[2]) < 1e-6 then
				if q[1] < q[3] or q[1] > q[4] then
					hit = false
				end
			else
				local s, e = (q[3] - q[1]) / q[2], (q[4] - q[1]) / q[2]
				a, b = math.max(a, math.min(s, e)), math.min(b, math.max(s, e))
			end
		end
		if hit and a <= b then
			return true
		end
	end
	return false
end

-- Hasil: "ok" pakai posisi baru, "tunggu" abaikan dulu, "balik" kembalikan karakter ke posisi sah.
function Penjaga:check(x0, y0, x, y, speed, dt, now)
	if self.expect then
		if D.dist(x, y, self.expect.x, self.expect.y) < 70 then
			self.expect = nil
		elseif now < self.expect.till then
			return "tunggu"
		else
			self.expect = nil
			return "balik"
		end
	end
	if self.bank < CAP then
		self.bank = math.min(CAP, self.bank + (speed * 1.3 + 25) * dt)
	end
	local d = D.dist(x0, y0, x, y)
	local fine = d <= self.bank + 6
	if fine and d > 1 and crosses(x0, y0, x, y) then
		fine = Nav.travel(x0, y0, x, y) <= self.bank * 1.2 + 48
	end
	if fine then
		self.bank -= d
		self.bad = 0
		return "ok"
	end
	self.bad += dt
	if self.bad > PATIENCE then
		self.bad = 0
		return "balik"
	end
	return "tunggu"
end

return Penjaga
