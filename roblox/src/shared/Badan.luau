-- Badan pencuri: jubah, syal, dan anggota badan. Dipakai bot, patung lobby, dan kostum pemain.
local Paper = require(script.Parent.Paper)
local Theme = require(script.Parent.Theme)
local Kepala = require(script.Parent.Kepala)
local C = Theme.C

local Badan = {}

-- Jubah belakang dan syal, relatif terhadap titik leher.
local function cloak(model, k, cf)
	local pen = Paper.pen(model, cf, 1)
	pen:poly({ -0.72, 0.1, 0.72, 0.1, 1.2, 1.95, -1.2, 1.95 }, k.trim, -0.62, 0.05)
	pen:poly({ -0.66, 0.06, 0.66, 0.06, 1, 1.72, 0, 1.4, -1, 1.72 }, k.coat, -0.69, 0.08)
	-- Kerah tinggi
	pen:mirror(function(p)
		p:poly({ 0.2, 0.3, 0.95, -0.46, 0.9, 0.35 }, k.trim, -0.36, 0.1)
		p:poly({ 0.34, 0.3, 0.84, -0.24, 0.8, 0.35 }, k.coat, -0.28, 0.1)
	end)
	-- Syal dan ujungnya yang berkibar
	Paper.block(model, Vector3.new(1.15, 0.36, 1), cf * CFrame.new(0, -0.08, 0), k.scarf)
	pen:poly({ -0.12, 0.05, 0.42, 0.1, 0.62, 1.1, 0.1, 1.3 }, k.scarf, -0.78, 0.08)
	pen:poly({ -0.45, 0.1, 0.1, 0.1, -0.5, 1 }, k.scarf, -0.84, 0.08)
	pen:poly({ -0.24, 0.1, 0.24, 0.1, 0.34, 0.95, -0.2, 0.8 }, k.scarf, 0.5, 0.08)
end

-- Rakitan lengkap untuk bot. Titik asal di pusat badan (Config.ROOT_Y dari lantai).
function Badan.build(look)
	local k = Kepala.LOOK[look]
	local m = Instance.new("Model")
	m.Name = "Pencuri"
	local root = Paper.block(m, Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), C.ink)
	root.Name, root.Transparency = "Pusat", 1
	m.PrimaryPart = root

	local light = if k.coat == C.paper then C.paper else C.coal
	local torso = Instance.new("Model")
	torso.Name = "Tubuh"
	local chest = Paper.block(torso, Vector3.new(1.3, 1.35, 0.8), CFrame.new(0, 1.72, 0), k.coat)
	chest.Name = "Dada"
	torso.PrimaryPart = chest
	local front = Paper.pen(torso, CFrame.new(0, 2.4, 0), 1)
	front:poly({ -0.62, 0.05, -0.1, 0.05, 0.02, 1.15, -0.4, 1.32 }, k.trim, 0.43, 0.05)
	front:poly({ -0.66, 1.2, 0, 1.2, -0.92, 1.85 }, k.coat, 0.3, 0.12)
	front:poly({ 0, 1.2, 0.66, 1.2, 0.92, 1.85 }, k.coat, 0.3, 0.12)
	front:circle(0.18, 0.75, 0.08, C.gold, 0.44)
	front:circle(0.2, 1.1, 0.08, C.gold, 0.44)
	cloak(torso, k, CFrame.new(0, 2.42, 0))
	local head = Kepala.build(look)
	head:PivotTo(CFrame.new(0, 3.72, -0.05))
	head.Parent = torso
	torso.Parent = m
	Paper.weld(chest, torso)

	local joints = {}
	local function limb(name, x, y, size, color, foot, footColor)
		local arm = Paper.block(m, size, CFrame.new(x, y - size.Y / 2, 0), color)
		arm.Name = name
		local tip = Paper.block(m, foot, arm.CFrame * CFrame.new(0, -size.Y / 2 + (if name:find("Kaki") then foot.Y / 2 else 0), if name:find("Kaki") then -0.12 else 0), footColor)
		tip.Name = name .. "Ujung"
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = arm, tip, arm.CFrame:ToObjectSpace(tip.CFrame)
		w.Parent = tip
		local j = Instance.new("Motor6D")
		j.Name = name
		j.Part0, j.Part1 = chest, arm
		j.C0 = chest.CFrame:ToObjectSpace(CFrame.new(x, y, 0))
		j.C1 = CFrame.new(0, size.Y / 2, 0)
		j.Parent = chest
		arm.Anchored, tip.Anchored, arm.Massless, tip.Massless = false, false, true, true
		joints[name] = { j = j, c0 = j.C0 }
	end
	local leg = if look == 6 then C.deep else C.mid
	limb("KakiKiri", -0.36, 1.12, Vector3.new(0.42, 1.12, 0.42), leg, Vector3.new(0.5, 0.3, 0.8), C.red)
	limb("KakiKanan", 0.36, 1.12, Vector3.new(0.42, 1.12, 0.42), leg, Vector3.new(0.5, 0.3, 0.8), C.red)
	limb("TanganKiri", -0.86, 2.3, Vector3.new(0.4, 1.1, 0.42), light, Vector3.new(0.42, 0.34, 0.44), C.skin)
	limb("TanganKanan", 0.86, 2.3, Vector3.new(0.4, 1.1, 0.42), light, Vector3.new(0.42, 0.34, 0.44), C.skin)

	local j = Instance.new("Motor6D")
	j.Name = "Badan"
	j.Part0, j.Part1 = root, chest
	j.C0 = root.CFrame:ToObjectSpace(chest.CFrame)
	j.Parent = root
	chest.Anchored, chest.Massless = false, true
	joints.Badan = { j = j, c0 = j.C0 }
	return m, joints
end

-- Pose dihitung dari kode: lari, diam, memukul, membawa, dan tersungkur.
function Badan.pose(joints, phase, run, st)
	local s, c = math.sin(phase), math.cos(phase * 2)
	local A = CFrame.Angles
	local function set(name, cf)
		joints[name].j.C0 = joints[name].c0 * cf
	end
	if st.down then
		set("Badan", CFrame.new(0, -1.2, 0) * A(math.rad(82), 0, 0))
		set("KakiKiri", A(0.4, 0, -0.3))
		set("KakiKanan", A(-0.2, 0, 0.3))
		set("TanganKiri", A(2.4, 0, -0.5))
		set("TanganKanan", A(2.6, 0, 0.5))
		return
	end
	set("Badan", CFrame.new(0, math.abs(s) * 0.16 * run + (if run < 0.1 then c * 0.02 else 0), 0) * A(-0.16 * run, 0, s * 0.05 * run))
	set("KakiKiri", A(s * 0.95 * run, 0, 0))
	set("KakiKanan", A(-s * 0.95 * run, 0, 0))
	if st.carry then
		set("TanganKiri", A(2.75, 0, 0.18))
		set("TanganKanan", A(2.75, 0, -0.18))
	else
		set("TanganKiri", A(-s * 1.05 * run, 0, -0.12))
		set("TanganKanan", if st.swing then A(1.7, 0, -0.35) else A(s * 1.05 * run, 0, 0.12))
	end
end

-- Kostum untuk avatar pemain: kepala kertas menutup kepala asli, jubah menempel di punggung.
local HEAD_ATTACH = { HatAttachment = true, HairAttachment = true, FaceFrontAttachment = true, FaceCenterAttachment = true }
function Badan.wear(char, look)
	local old = char:FindFirstChild("KostumKertas")
	if old then
		old:Destroy()
	end
	local head = char:FindFirstChild("Head")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not head or not torso then
		return nil
	end
	local suit = Instance.new("Model")
	suit.Name = "KostumKertas"

	local face = Kepala.build(look, 0.86)
	face:PivotTo(head.CFrame * CFrame.new(0, 0.18, 0))
	face.Parent = suit
	Paper.weld(head, face)

	local cape = Instance.new("Model")
	cape.Name = "Jubah"
	cloak(cape, Kepala.LOOK[look], torso.CFrame * CFrame.new(0, torso.Size.Y / 2, 0))
	cape.Parent = suit
	Paper.weld(torso, cape)

	head.Transparency = 1
	for _, d in ipairs(head:GetChildren()) do
		if d:IsA("Decal") then
			d.Transparency = 1
		end
	end
	for _, a in ipairs(char:GetChildren()) do
		if a:IsA("Accessory") then
			local h = a:FindFirstChild("Handle")
			if h then
				for _, at in ipairs(h:GetChildren()) do
					if at:IsA("Attachment") and HEAD_ATTACH[at.Name] then
						h.Transparency = 1
					end
				end
			end
		end
	end
	suit:SetAttribute("Look", look)
	suit.Parent = char
	return suit
end

return Badan
