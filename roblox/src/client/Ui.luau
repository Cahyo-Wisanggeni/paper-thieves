-- Perkakas antarmuka: potongan kertas miring, tulisan guntingan majalah, dan potret kepala.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = RS:WaitForChild("PaperThieves")
local Theme = require(Shared:WaitForChild("Theme"))
local Kepala = require(Shared:WaitForChild("Kepala"))
local C = Theme.C

local Ui = { k = 1 }
Ui.C = C

function Ui.new(class, props, kids)
	local o = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			o[k] = v
		end
	end
	if o:IsA("GuiObject") and props.BorderSizePixel == nil then
		o.BorderSizePixel = 0
	end
	for _, c in ipairs(kids or {}) do
		c.Parent = o
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local new = Ui.new

function Ui.screen(name, order)
	local g = new("ScreenGui", { Name = name, ResetOnSpawn = false, DisplayOrder = order or 1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = false })
	local scale = new("UIScale", { Name = "Skala" })
	local root = new("Frame", { Name = "Isi", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = g }, { scale })
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return g, root, scale
end
-- Ukuran layar dipetakan ke rancangan 1280 x 720. HP mendapat tombol yang relatif lebih besar.
function Ui.fit(size, touch)
	local k = math.min(size.X / 1280, size.Y / 720)
	if touch then
		k = math.max(k, size.Y / 560)
	end
	Ui.k = math.clamp(k, 0.58, 1.6)
	return Ui.k
end
-- Label di dunia memakai skala yang sama dengan antarmuka, supaya tidak kebesaran di HP.
function Ui.world(props, w, h)
	props.Size = UDim2.fromOffset(w * Ui.k, h * Ui.k)
	props.LightInfluence = 0
	local g = Ui.new("BillboardGui", props)
	local f = Ui.new("Frame", { Name = "Isi", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), Parent = g })
	Ui.new("UIScale", { Scale = Ui.k, Parent = f })
	return g, f
end

function Ui.text(props)
	local base = { BackgroundTransparency = 1, FontFace = Theme.BOLD, TextColor3 = C.paper, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center }
	for k, v in pairs(props) do
		base[k] = v
	end
	return new("TextLabel", base)
end
-- Lembar kertas: kotak berwarna dengan garis tepi tebal dan sedikit miring.
function Ui.sheet(props, edge, w)
	local f = new("Frame", props)
	new("UIStroke", { Color = edge or C.ink, Thickness = w or 3, LineJoinMode = Enum.LineJoinMode.Miter, Parent = f })
	return f
end
function Ui.button(props, edge, w, onPress)
	local base = { AutoButtonColor = false, FontFace = Theme.BOLD, TextSize = 24, TextColor3 = C.ink, BackgroundColor3 = C.gold, Text = "" }
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = new("TextButton", base)
	new("UIStroke", { Color = edge or C.ink, Thickness = w or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter, Parent = b })
	local scale = new("UIScale", { Name = "Tekan", Parent = b })
	local function to(v)
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.04)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.94)
	end)
	b.MouseButton1Up:Connect(function()
		to(1)
	end)
	if onPress then
		b.Activated:Connect(onPress)
	end
	return b
end
function Ui.tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Back, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Huruf guntingan majalah.
local FONTS = { Theme.TITLE, Theme.SERIF, Theme.TITLE, Theme.BOLD }
local TINT = { { C.ink, C.white }, { C.white, C.ink }, { C.gold, C.ink }, { C.white, C.red }, { C.ink, C.gold }, { C.rose, C.ink } }
function Ui.ransom(props, text, size, seed)
	seed = seed or #text
	local holder = new("Frame", props)
	holder.BackgroundTransparency = 1
	holder.AutomaticSize = Enum.AutomaticSize.XY
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, math.floor(size * 0.02)), SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
	local i = 0
	for ch in text:gmatch(utf8.charpattern) do
		i += 1
		if ch == " " then
			new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(size * 0.3, size), LayoutOrder = i, Parent = holder })
			continue
		end
		local n = i * 7 + seed * 13
		local font, tint = FONTS[(n * 5 + n // 4) % 4 + 1], TINT[(n * 3 + i // 2) % 6 + 1]
		local narrow = ch == "I" or ch == "!" or ch == "1" or ch == "."
		local w = size * (if narrow then 0.55 else 0.86)
		local cell = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(w, size * 1.12), LayoutOrder = i, Parent = holder })
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5 + ((n * 37 + 106) % 11 - 5) * 0.012),
			Size = UDim2.fromScale(1.02, 0.96),
			Rotation = ((n * 37 + 53) % 11 - 5) * 1.6,
			BackgroundColor3 = tint[1],
			TextColor3 = tint[2],
			FontFace = font,
			TextSize = size * (if font == Theme.BOLD then 0.86 else 0.8),
			Text = ch,
			Parent = cell,
		})
	end
	return holder
end

-- Kepala kertas di layar.
local heads = {}
function Ui.head(props, look, fine)
	local v = new("ViewportFrame", props)
	v.BackgroundTransparency = props.BackgroundTransparency or 1
	v.Ambient, v.LightColor, v.LightDirection = Color3.fromRGB(205, 200, 205), Color3.fromRGB(120, 115, 115), Vector3.new(0.4, -0.7, 1)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 22
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.42, -10.6), Vector3.new(0, 0.42, 0))
	cam.Parent = v
	v.CurrentCamera = cam
	Ui.setHead(v, look, fine)
	return v
end
function Ui.setHead(v, look, fine)
	if v:GetAttribute("Look") == look then
		return
	end
	v:SetAttribute("Look", look)
	local old = v:FindFirstChild("Kepala")
	if old then
		old:Destroy()
	end
	local key = look * 2 + (if fine then 1 else 0)
	heads[key] = heads[key] or Kepala.build(look, 1, fine)
	heads[key]:Clone().Parent = v
end

return Ui
