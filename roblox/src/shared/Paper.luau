-- Gunting kertas: mengubah gambar datar menjadi lapisan part. Tidak memakai aset unggahan sama sekali.
local Paper = {}

local MIN = 0.03

local function base(class, parent, size, cf, color)
	local p = Instance.new(class)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

function Paper.block(parent, size, cf, color)
	return base("Part", parent, size, cf, color)
end
function Paper.wedge(parent, size, cf, color)
	return base("WedgePart", parent, size, cf, color)
end
-- Cakram tegak menghadap sumbu Z dari cf.
function Paper.disc(parent, r, depth, cf, color)
	local p = base("Part", parent, Vector3.new(depth, r * 2, r * 2), cf * CFrame.Angles(0, math.pi / 2, 0), color)
	p.Shape = Enum.PartType.Cylinder
	return p
end
function Paper.ellipsoid(parent, size, cf, color)
	local p = base("Part", parent, size, cf, color)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

-- Segitiga bebas dari dua wedge.
function Paper.tri(parent, a, b, c, depth, color)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local n = ac:Cross(ab)
	if n.Magnitude < 1e-4 then
		return
	end
	local right = n.Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	local h = math.abs(ab:Dot(up))
	local z1, z2 = math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
	if h < MIN then
		return
	end
	if z1 > MIN then
		base("WedgePart", parent, Vector3.new(depth, h, z1), CFrame.fromMatrix((a + b) / 2, right, up, back), color)
	end
	if z2 > MIN then
		base("WedgePart", parent, Vector3.new(depth, h, z2), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color)
	end
end

-- Potong poligon sederhana (daftar x, y, x, y, ...) menjadi segitiga.
function Paper.triangulate(pts)
	local v = {}
	for i = 1, #pts, 2 do
		table.insert(v, { pts[i], pts[i + 1] })
	end
	local area = 0
	for i = 1, #v do
		local a, b = v[i], v[i % #v + 1]
		area += a[1] * b[2] - b[1] * a[2]
	end
	if area < 0 then
		local r = {}
		for i = #v, 1, -1 do
			table.insert(r, v[i])
		end
		v = r
	end
	local function cross(a, b, c)
		return (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
	end
	local out = {}
	while #v > 3 do
		local cut
		for i = 1, #v do
			local a, b, c = v[(i - 2) % #v + 1], v[i], v[i % #v + 1]
			if cross(a, b, c) > 1e-6 then
				local clean = true
				for _, q in ipairs(v) do
					if q ~= a and q ~= b and q ~= c and cross(a, b, q) >= 0 and cross(b, c, q) >= 0 and cross(c, a, q) >= 0 then
						clean = false
						break
					end
				end
				if clean then
					cut = i
					table.insert(out, { a, b, c })
					break
				end
			end
		end
		table.remove(v, cut or 1)
	end
	table.insert(out, v)
	return out
end

-- ---------- Pena: menggambar di bidang datar dengan koordinat gambar (y ke bawah) ----------
-- Bidang menghadap arah pandang cf (sumbu -Z). z = jarak ke arah penonton, dalam stud.
local Pen = {}
Pen.__index = Pen

function Paper.pen(parent, cf, scale)
	return setmetatable({ parent = parent, cf = cf, s = scale, rot = 0, ox = 0, oy = 0, mx = 1 }, Pen)
end
function Pen:at(x, y, rot)
	local p = table.clone(self)
	setmetatable(p, Pen)
	p.ox, p.oy = self:map(x, y)
	p.rot = self.rot + (rot or 0) * self.mx
	return p
end
function Pen:mirror(fn)
	fn(self, 1)
	local p = table.clone(self)
	setmetatable(p, Pen)
	p.mx = -self.mx
	fn(p, -1)
end
function Pen:map(x, y)
	x *= self.mx
	local c, s = math.cos(self.rot), math.sin(self.rot)
	return self.ox + x * c - y * s, self.oy + x * s + y * c
end
function Pen:point(x, y, z)
	local a, b = self:map(x, y)
	return self.cf * Vector3.new(-a * self.s, -b * self.s, -z)
end
function Pen:poly(pts, color, z, depth)
	for _, t in ipairs(Paper.triangulate(pts)) do
		Paper.tri(self.parent, self:point(t[1][1], t[1][2], z), self:point(t[2][1], t[2][2], z), self:point(t[3][1], t[3][2], z), depth or 0.06, color)
	end
end
function Pen:frame(x, y, z, rot)
	local a, b = self:map(x, y)
	return self.cf * CFrame.new(-a * self.s, -b * self.s, -z) * CFrame.Angles(0, 0, self.rot + (rot or 0) * self.mx)
end
-- Persegi dengan pusat (x, y).
function Pen:rect(x, y, w, h, color, z, depth, rot)
	return Paper.block(self.parent, Vector3.new(w * self.s, h * self.s, depth or 0.06), self:frame(x, y, z, rot), color)
end
function Pen:circle(x, y, r, color, z, depth)
	return Paper.disc(self.parent, r * self.s, depth or 0.06, self:frame(x, y, z), color)
end
function Pen:ellipse(x, y, rx, ry, color, z, depth, rot)
	return Paper.ellipsoid(self.parent, Vector3.new(rx * 2 * self.s, ry * 2 * self.s, depth or 0.12), self:frame(x, y, z, rot), color)
end
function Pen:line(pts, w, color, z, depth)
	for i = 1, #pts - 2, 2 do
		local x0, y0, x1, y1 = pts[i], pts[i + 1], pts[i + 2], pts[i + 3]
		local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
		self:rect((x0 + x1) / 2, (y0 + y1) / 2, len + w * 0.6, w, color, z, depth, math.atan2(y1 - y0, x1 - x0))
	end
end
-- Bintang: n ujung berupa segitiga dari lingkaran dalam ke luar.
function Pen:star(x, y, n, r0, r1, color, z, depth, turn)
	for i = 0, n - 1 do
		local a, h = (turn or 0) + i * math.pi * 2 / n, math.pi / n
		self:poly({
			x + math.cos(a - h) * r0,
			y + math.sin(a - h) * r0,
			x + math.cos(a) * r1,
			y + math.sin(a) * r1,
			x + math.cos(a + h) * r0,
			y + math.sin(a + h) * r0,
		}, color, z, depth)
	end
end

-- ---------- Tulisan di permukaan ----------
function Paper.label(part, face, text, props)
	props = props or {}
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = props.ppu or 40
	g.LightInfluence = props.light or 0.4
	g.MaxDistance = props.far or 260
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = props.color or Color3.new(1, 1, 1)
	t.FontFace = props.font or Font.fromEnum(Enum.Font.LuckiestGuy)
	t.TextScaled = true
	t.Rotation = props.rot or 0
	t.Name = "Teks"
	t.Parent = g
	g.Parent = part
	return t
end

-- Satukan isi model ke satu part supaya bergerak bersama.
function Paper.weld(root, model)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root then
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = root, p
			w.C0 = root.CFrame:ToObjectSpace(p.CFrame)
			w.Parent = p
			p.Anchored = false
			p.Massless = true
		end
	end
end

return Paper
