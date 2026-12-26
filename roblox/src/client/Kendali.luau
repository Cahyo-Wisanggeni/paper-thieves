-- Tombol, dan gerakan khusus karakter sendiri: lesat, seruduk, terpental, dan terbang.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Config = require(Shared:WaitForChild("Config"))
local K = require(script.Parent:WaitForChild("Keadaan"))

local Kendali = { blocked = false }
local player = Players.LocalPlayer
local net
local push -- {vx, vz, left, decay}
local flight -- {from, to, t, T, arc}
local dashAt = -10
local pusher

local function body()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return root, hum
end
-- LinearVelocity mendorong karakter mendatar tanpa mengganggu gravitasi.
local function motor(root)
	if pusher and pusher.Parent == root then
		return pusher
	end
	local at = Instance.new("Attachment")
	at.Name = "TitikDorong"
	at.Parent = root
	pusher = Instance.new("LinearVelocity")
	pusher.Name = "Dorong"
	pusher.Attachment0 = at
	pusher.RelativeTo = Enum.ActuatorRelativeTo.World
	pusher.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	pusher.PrimaryTangentAxis, pusher.SecondaryTangentAxis = Vector3.new(1, 0, 0), Vector3.new(0, 0, 1)
	pusher.MaxForce = 1e6
	pusher.Enabled = false
	pusher.Parent = root
	return pusher
end

-- Arah yang dituju: arah lari, atau arah hadap bila diam.
function Kendali.aim()
	local root, hum = body()
	if not root then
		return 0, 0
	end
	local m = hum and hum.MoveDirection or Vector3.zero
	if m.Magnitude < 0.1 then
		m = root.CFrame.LookVector
	end
	local flat = Vector3.new(m.X, 0, m.Z)
	if flat.Magnitude < 0.01 then
		return 0, 0
	end
	flat = flat.Unit
	return flat.X, flat.Z
end

local function shove(x, z, speed, time, decay)
	push = { x = x * speed / Config.SKALA, z = z * speed / Config.SKALA, left = time, decay = decay }
end

function Kendali.act(code)
	local v = K.view
	if Kendali.blocked or K.me == 0 or not v or v.phase ~= "main" then
		return
	end
	local p = v.p[K.me]
	local x, y = Kendali.aim()
	if code == "d" then
		-- Lesat langsung terasa di layar sendiri, lalu disahkan server.
		local cd = if K.has(K.me, "flow") then 0.4 else D.DASH_CD
		if p.stun > 0 or p.leap > 0 or K.has(K.me, "root") or K.has(K.me, "charge") or p.dashCd > 0.12 or os.clock() - dashAt < cd - 0.1 then
			return
		end
		dashAt = os.clock()
		shove(x, y, D.DASH_SPEED, if p.carry > 0 then D.DASH_TIME * 0.6 else D.DASH_TIME)
	end
	net.Aksi:FireServer(code, x, y)
end

-- Kabar dari server tentang badan sendiri.
function Kendali.event(e)
	if e.p ~= K.me then
		return
	end
	if e.e == "hit" then
		flight = nil
		shove(e.nx, e.ny, D.KNOCK, 0.5, D.KNOCK_DECAY)
	elseif e.e == "skill" and e.id == "seruduk" then
		shove(e.dx, e.dy, D.DASH_SPEED, 0.42)
	elseif e.e == "skill" and (e.id == "tukar" or e.id == "sergap") then
		push = nil
	elseif e.e == "leap" then
		local root = body()
		if root then
			push = nil
			local to = Config.toWorld(e.x, e.y, root.Position.Y)
			flight = { from = root.Position, to = to, t = 0, T = e.T, arc = e.arc or 6, rot = root.CFrame.Rotation }
			local flat = (to - root.Position) * Vector3.new(1, 0, 1)
			if flat.Magnitude > 1 then
				flight.rot = CFrame.lookAt(Vector3.zero, flat).Rotation
			end
		end
	end
end

function Kendali.frame(dt)
	local root = body()
	if not root then
		return
	end
	if flight then
		local f = flight
		f.t += dt
		local k = math.min(1, f.t / f.T)
		root.CFrame = CFrame.new(f.from:Lerp(f.to, k) + Vector3.new(0, math.sin(k * math.pi) * f.arc, 0)) * f.rot
		root.AssemblyLinearVelocity = Vector3.zero
		if k >= 1 then
			flight = nil
		end
		return
	end
	local m = motor(root)
	if push then
		push.left -= dt
		if push.left <= 0 or K.me == 0 then
			push = nil
			m.Enabled = false
		else
			m.PlaneVelocity = Vector2.new(push.x, push.z)
			m.Enabled = true
			if push.decay then
				local f = math.exp(-dt * push.decay)
				push.x *= f
				push.z *= f
			end
		end
	elseif m.Enabled then
		m.Enabled = false
	end
end

local KEYS = {
	{ "a", Enum.KeyCode.E, Enum.KeyCode.ButtonX },
	{ "h", Enum.KeyCode.F, Enum.KeyCode.ButtonB },
	{ "d", Enum.KeyCode.Space, Enum.KeyCode.ButtonA },
	{ "c", Enum.KeyCode.Q, Enum.KeyCode.ButtonY },
	{ "s", Enum.KeyCode.R, Enum.KeyCode.ButtonR1 },
	{ "g", Enum.KeyCode.One, Enum.KeyCode.DPadLeft },
	{ "i", Enum.KeyCode.Two, Enum.KeyCode.DPadUp },
	{ "u", Enum.KeyCode.Three, Enum.KeyCode.DPadRight },
}
local bound = false
-- Tombol permainan hanya diambil alih selama ronde. Di lobby, Spasi tetap untuk melompat.
function Kendali.bind(on)
	if on == bound then
		return
	end
	bound = on
	for _, k in ipairs(KEYS) do
		local name = "PaperThieves_" .. k[1]
		if on then
			ContextActionService:BindActionAtPriority(name, function(_, state)
				if state == Enum.UserInputState.Begin then
					Kendali.act(k[1])
				end
				return Enum.ContextActionResult.Sink
			end, false, 3000, k[2], k[3])
		else
			ContextActionService:UnbindAction(name)
		end
	end
	if not on then
		push, flight = nil, nil
	end
end
function Kendali.start(remotes)
	net = remotes
	UserInputService.InputBegan:Connect(function(input, taken)
		if not taken and bound and input.UserInputType == Enum.UserInputType.MouseButton1 then
			Kendali.act("h")
		end
	end)
end

return Kendali
