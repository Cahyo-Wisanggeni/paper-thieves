-- Metode Roblox yang dibutuhkan perakit peta tetapi belum ada di Lune.
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame

local function pivotOf(m)
	if m:IsA("BasePart") then
		return m.CFrame
	end
	return if m.PrimaryPart then m.PrimaryPart.CFrame else CFrame.new()
end
roblox.implementMethod("Instance", "WaitForChild", function(i, name)
	return i:FindFirstChild(name) or error(`{i:GetFullName()} tidak punya {name}`)
end)
roblox.implementMethod("PVInstance", "GetPivot", pivotOf)
roblox.implementMethod("PVInstance", "PivotTo", function(m, cf)
	local d = cf * pivotOf(m):Inverse()
	if m:IsA("BasePart") then
		m.CFrame = cf
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CFrame = d * p.CFrame
		end
	end
end)
roblox.implementMethod("Model", "ScaleTo", function(m, s)
	local f, o = s / (m:GetAttribute("__skala") or 1), pivotOf(m)
	m:SetAttribute("__skala", s)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local r = o:Inverse() * p.CFrame
			p.Size *= f
			p.CFrame = o * (CFrame.new(r.Position * f) * (r - r.Position))
		elseif p:IsA("JointInstance") then
			p.C0 = CFrame.new(p.C0.Position * f) * (p.C0 - p.C0.Position)
			p.C1 = CFrame.new(p.C1.Position * f) * (p.C1 - p.C1.Position)
		end
	end
end)
return true
