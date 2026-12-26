-- Roblox tiruan yang ketat, untuk menjalankan skrip server dan klien tanpa Studio.
-- Nama dan tipe properti diperiksa ke basis data API Roblox bawaan Lune, jadi salah ketik langsung ketahuan.
local rbx = require("@lune/roblox")
local luau = require("@lune/luau")
local db = rbx.getReflectionDatabase()
local R = { now = 0, errors = {}, warns = {}, side = "server" }

-- ---------- Penjadwal waktu virtual ----------
local timers = {}
local function report(co, ok, err)
	if not ok then
		table.insert(R.errors, `[{R.side}] {err}\n{debug.traceback(co)}`)
	end
end
local sideOf = setmetatable({}, { __mode = "k" })
local function resume(co, ...)
	local old = R.side
	R.side = sideOf[co] or old
	report(co, coroutine.resume(co, ...))
	R.side = old
end
local function spawn(fn, ...)
	local co = if type(fn) == "thread" then fn else coroutine.create(fn)
	sideOf[co] = sideOf[co] or R.side
	resume(co, ...)
	return co
end
local function after(t, co, ...)
	sideOf[co] = sideOf[co] or R.side
	table.insert(timers, { at = R.now + t, co = co, args = table.pack(...) })
end
local task = {
	spawn = spawn,
	defer = function(fn, ...)
		local co = if type(fn) == "thread" then fn else coroutine.create(fn)
		after(0, co, ...)
		return co
	end,
	delay = function(t, fn, ...)
		local co = if type(fn) == "thread" then fn else coroutine.create(fn)
		after(t, co, ...)
		return co
	end,
	wait = function(t)
		local t0 = R.now
		after(math.max(t or 0, 1 / 60), coroutine.running())
		coroutine.yield()
		return R.now - t0
	end,
	cancel = function(co)
		for i, q in ipairs(timers) do
			if q.co == co then
				table.remove(timers, i)
				return
			end
		end
	end,
}
function R.advance(dt)
	R.now += dt
	local due = {}
	for i = #timers, 1, -1 do
		if timers[i].at <= R.now + 1e-9 then
			table.insert(due, 1, table.remove(timers, i))
		end
	end
	for _, q in ipairs(due) do
		resume(q.co, table.unpack(q.args, 1, q.args.n))
	end
end

-- ---------- Sinyal ----------
local Signal = {}
Signal.__index = Signal
function Signal:Connect(fn)
	local c = { Connected = true, fn = fn, side = R.side }
	c.Disconnect = function()
		c.Connected = false
		local i = table.find(self.list, c)
		if i then
			table.remove(self.list, i)
		end
	end
	table.insert(self.list, c)
	return c
end
function Signal:Once(fn)
	local c
	c = self:Connect(function(...)
		c.Disconnect()
		fn(...)
	end)
	return c
end
function Signal:Wait()
	local co = coroutine.running()
	self:Once(function(...)
		task.spawn(co, ...)
	end)
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, c in ipairs(table.clone(self.list)) do
		if c.Connected then
			local old = R.side
			R.side = c.side
			spawn(c.fn, ...)
			R.side = old
		end
	end
end
local function signal()
	return setmetatable({ list = {} }, Signal)
end

-- ---------- Kelas ----------
local function chain(class)
	local out = {}
	while class do
		local c = db:FindClass(class)
		if not c then
			break
		end
		table.insert(out, c)
		class = c.Superclass
	end
	return out
end
local classes = {}
local function info(class)
	local i = classes[class]
	if not i then
		local list = chain(class)
		assert(#list > 0, `Kelas {class} tidak ada di Roblox`)
		i = { props = {}, defaults = {}, isa = {}, methods = {}, events = {} }
		for n = #list, 1, -1 do
			local c = list[n]
			i.isa[c.Name] = true
			for name, p in pairs(c.Properties) do
				i.props[name] = p
			end
			for name, v in pairs(c.DefaultProperties) do
				i.defaults[name] = v
			end
			for name, m in pairs(R.METHODS[c.Name] or {}) do
				i.methods[name] = m
			end
			for _, e in ipairs(R.EVENTS[c.Name] or {}) do
				i.events[e] = true
			end
		end
		classes[class] = i
	end
	return i
end

local ZERO = {
	Vector3 = rbx.Vector3.zero,
	Vector2 = rbx.Vector2.new(),
	CFrame = rbx.CFrame.new(),
	Color3 = rbx.Color3.new(),
	UDim2 = rbx.UDim2.new(),
	UDim = rbx.UDim.new(),
	Float32 = 0,
	Float64 = 0,
	Int32 = 0,
	Int64 = 0,
	Bool = false,
	String = "",
	ContentId = "",
	Content = "",
}
-- Nilai bawaan enum yang tidak ada di basis data Lune.
local ENUM0 = {
	AutomaticSize = "None",
	FillDirection = "Vertical",
	ApplyStrokeMode = "Contextual",
	Material = "Plastic",
	Shape = "Block",
	RigType = "R6",
	HorizontalAlignment = "Left",
	VerticalAlignment = "Top",
	TextXAlignment = "Center",
	TextYAlignment = "Center",
	TextTruncate = "None",
}
local NUM = { Float32 = true, Float64 = true, Int32 = true, Int64 = true }
local function datatype(p)
	local e = p.Datatype:match("^Enum%.(.+)$")
	return e or p.Datatype, e ~= nil
end
local function kindOf(v)
	if type(v) == "table" and rawget(v, "__fake") then
		return "Instance"
	end
	return typeof(v)
end
local function check(class, k, p, v)
	local want, isEnum = datatype(p)
	local got = kindOf(v)
	local bad
	if isEnum then
		bad = got ~= "EnumItem" or tostring(v.EnumType):match("([%w]+)$") ~= want
	elseif NUM[want] then
		bad = got ~= "number" or v ~= v
	elseif want == "Bool" then
		bad = got ~= "boolean"
	elseif want == "String" or want == "ContentId" or want == "Content" then
		bad = got ~= "string"
	elseif want == "Ref" then
		bad = v ~= nil and got ~= "Instance"
	elseif ZERO[want] ~= nil or want == "Font" then
		bad = got ~= want
	end
	if bad then
		error(`{class}.{k} butuh {want}, diberi {got} ({tostring(v)})`, 3)
	end
end

local Inst = {}
local function isFake(v)
	return type(v) == "table" and rawget(v, "__fake") == true
end
R.isFake = isFake
local function sig(o, name)
	local e = rawget(o, "__ev")
	e[name] = e[name] or signal()
	return e[name]
end
R.signal = sig

function Inst.__index(o, k)
	local class = rawget(o, "__class")
	if k == "Parent" then
		return rawget(o, "__parent")
	elseif k == "ClassName" then
		return class
	elseif k == "Name" then
		return rawget(o, "__name")
	end
	local i = info(class)
	if i.methods[k] then
		return i.methods[k]
	elseif i.events[k] then
		return sig(o, k)
	end
	local special = R.GETTERS[class .. "." .. tostring(k)]
	if special then
		return special(o)
	end
	local v = rawget(o, "__props")[k]
	if v ~= nil then
		return v
	end
	local p = i.props[k]
	if p then
		if i.defaults[k] ~= nil then
			return i.defaults[k]
		end
		local want, isEnum = datatype(p)
		if isEnum then
			local e = (rbx.Enum :: any)[want]
			return if ENUM0[k] then e[ENUM0[k]] else e:GetEnumItems()[1]
		end
		return ZERO[want]
	end
	for _, c in ipairs(rawget(o, "__kids")) do
		if rawget(c, "__name") == k then
			return c
		end
	end
	error(`{tostring(k)} bukan anggota sah dari {class} "{o:GetFullName()}"`, 2)
end
local function detach(o)
	local p = rawget(o, "__parent")
	if p then
		local kids = rawget(p, "__kids")
		local i = table.find(kids, o)
		if i then
			table.remove(kids, i)
		end
	end
end
function Inst.__newindex(o, k, v)
	local class = rawget(o, "__class")
	if rawget(o, "__dead") then
		error(`{class} "{rawget(o, "__name")}" sudah dihancurkan ({k})`, 2)
	end
	if k == "Parent" then
		detach(o)
		rawset(o, "__parent", v)
		if v then
			assert(isFake(v), "Parent harus Instance")
			table.insert(rawget(v, "__kids"), o)
		end
		return
	elseif k == "Name" then
		assert(type(v) == "string", "Name harus teks")
		rawset(o, "__name", v)
		return
	end
	local p = info(class).props[k]
	if not p then
		error(`{tostring(k)} bukan properti sah dari {class}`, 2)
	end
	if v ~= nil or datatype(p) ~= "Ref" then
		check(class, k, p, v)
	end
	if p.Scriptability == "Read" or p.Scriptability == "None" then
		error(`{class}.{k} hanya bisa dibaca`, 2)
	end
	rawget(o, "__props")[k] = v
	local e = rawget(o, "__ev")
	if e["prop:" .. k] then
		e["prop:" .. k]:Fire()
	end
end
Inst.__tostring = function(o)
	return rawget(o, "__name")
end

function R.create(class)
	local i = info(class)
	return setmetatable({ __fake = true, __class = class, __name = class, __props = {}, __kids = {}, __attr = {}, __ev = {}, __i = i }, Inst)
end
local Instance = {
	new = function(class, parent)
		assert(not table.find(db:GetClass(class).Tags or {}, "NotCreatable") or class == "DataModel", `{class} tidak bisa dibuat dengan Instance.new`)
		local o = R.create(class)
		if parent then
			o.Parent = parent
		end
		return o
	end,
}
R.Instance = Instance

-- ---------- Metode ----------
local function each(o, fn)
	for _, c in ipairs(rawget(o, "__kids")) do
		fn(c)
		each(c, fn)
	end
end
local function pivotOf(m)
	if m:IsA("BasePart") then
		return m.CFrame
	end
	return if m.PrimaryPart then m.PrimaryPart.CFrame else (rawget(m, "__pivot") or rbx.CFrame.new())
end
R.METHODS = {
	Instance = {
		IsA = function(o, c)
			return rawget(o, "__i").isa[c] == true
		end,
		GetChildren = function(o)
			return table.clone(rawget(o, "__kids"))
		end,
		GetDescendants = function(o)
			local out = {}
			each(o, function(c)
				table.insert(out, c)
			end)
			return out
		end,
		FindFirstChild = function(o, n, deep)
			for _, c in ipairs(if deep then o:GetDescendants() else rawget(o, "__kids")) do
				if rawget(c, "__name") == n then
					return c
				end
			end
			return nil
		end,
		FindFirstChildOfClass = function(o, n)
			for _, c in ipairs(rawget(o, "__kids")) do
				if rawget(c, "__class") == n then
					return c
				end
			end
			return nil
		end,
		FindFirstChildWhichIsA = function(o, n, deep)
			for _, c in ipairs(if deep then o:GetDescendants() else rawget(o, "__kids")) do
				if c:IsA(n) then
					return c
				end
			end
			return nil
		end,
		WaitForChild = function(o, n, t)
			local till = R.now + (t or 60)
			while R.now < till do
				local c = o:FindFirstChild(n)
				if c then
					return c
				end
				task.wait()
			end
			if not t then
				error(`Infinite yield: {o:GetFullName()}:WaitForChild("{n}")`)
			end
			return nil
		end,
		Clone = function(o)
			local map = {}
			local function copy(s)
				local n = R.create(rawget(s, "__class"))
				map[s] = n
				rawset(n, "__name", rawget(s, "__name"))
				rawset(n, "__props", table.clone(rawget(s, "__props")))
				rawset(n, "__attr", table.clone(rawget(s, "__attr")))
				rawset(n, "__scale", rawget(s, "__scale"))
				for _, c in ipairs(rawget(s, "__kids")) do
					copy(c).Parent = n
				end
				return n
			end
			local n = copy(o)
			for _, c in pairs(map) do
				local p = rawget(c, "__props")
				for k, v in pairs(p) do
					if isFake(v) and map[v] then
						p[k] = map[v]
					end
				end
			end
			return n
		end,
		Destroy = function(o)
			detach(o)
			rawset(o, "__parent", nil)
			for _, c in ipairs(table.clone(rawget(o, "__kids"))) do
				c:Destroy()
			end
			rawset(o, "__dead", true)
		end,
		ClearAllChildren = function(o)
			for _, c in ipairs(table.clone(rawget(o, "__kids"))) do
				c:Destroy()
			end
		end,
		GetFullName = function(o)
			local p = rawget(o, "__parent")
			return if p and rawget(p, "__class") ~= "DataModel" then p:GetFullName() .. "." .. rawget(o, "__name") else rawget(o, "__name")
		end,
		SetAttribute = function(o, k, v)
			assert(#k <= 100 and k:match("^[%w_]+$"), "nama atribut tidak sah: " .. k)
			local t = kindOf(v)
			assert(t == "number" or t == "string" or t == "boolean" or t == "nil" or t == "Color3" or t == "Vector3", "atribut tidak mendukung " .. t)
			if rawget(o, "__attr")[k] ~= v then
				rawget(o, "__attr")[k] = v
				sig(o, "AttributeChanged"):Fire(k)
			end
		end,
		GetAttribute = function(o, k)
			return rawget(o, "__attr")[k]
		end,
		GetPropertyChangedSignal = function(o, k)
			assert(info(rawget(o, "__class")).props[k], k .. " bukan properti")
			return sig(o, "prop:" .. k)
		end,
	},
	PVInstance = {
		GetPivot = pivotOf,
		PivotTo = function(m, cf)
			check("Model", "PivotTo", { Datatype = "CFrame" }, cf)
			local d = cf * pivotOf(m):Inverse()
			if m:IsA("BasePart") then
				m.CFrame = cf
			elseif not m.PrimaryPart then
				rawset(m, "__pivot", cf)
			end
			each(m, function(p)
				if p:IsA("BasePart") then
					rawget(p, "__props").CFrame = d * p.CFrame
				end
			end)
		end,
	},
	Model = {
		ScaleTo = function(m, s)
			local f, o = s / (rawget(m, "__scale") or 1), pivotOf(m)
			rawset(m, "__scale", s)
			each(m, function(p)
				if p:IsA("BasePart") then
					local r = o:Inverse() * p.CFrame
					p.Size *= f
					p.CFrame = o * (rbx.CFrame.new(r.Position * f) * (r - r.Position))
				elseif p:IsA("JointInstance") then
					p.C0 = rbx.CFrame.new(p.C0.Position * f) * (p.C0 - p.C0.Position)
					p.C1 = rbx.CFrame.new(p.C1.Position * f) * (p.C1 - p.C1.Position)
				end
			end)
		end,
	},
	Sound = {
		Play = function(o)
			R.played = (R.played or 0) + 1
			assert(o.SoundId ~= "")
		end,
	},
	DataModel = {
		GetService = function(g, name)
			return g:FindFirstChildOfClass(name) or (function()
				local s = R.create(name)
				s.Parent = g
				if name == "StarterPlayer" then
					R.create("StarterPlayerScripts").Parent = s
				end
				return s
			end)()
		end,
		BindToClose = function(_, fn)
			R.onClose = fn
		end,
	},
	RemoteEvent = {
		FireServer = function(o, ...)
			sig(o, "OnServerEvent"):Fire(R.me, ...)
		end,
		FireClient = function(o, player, ...)
			assert(player.ClassName == "Player")
			if player == R.me then
				sig(o, "OnClientEvent"):Fire(...)
			end
		end,
		FireAllClients = function(o, ...)
			sig(o, "OnClientEvent"):Fire(...)
		end,
	},
	Players = {
		GetPlayers = function(o)
			local out = {}
			for _, c in ipairs(o:GetChildren()) do
				if c.ClassName == "Player" then
					table.insert(out, c)
				end
			end
			return out
		end,
		GetPlayerByUserId = function(o, id)
			for _, p in ipairs(o:GetPlayers()) do
				if p.UserId == id then
					return p
				end
			end
			return nil
		end,
		GetNameFromUserIdAsync = function(_, id)
			return "Pemain" .. id
		end,
	},
	RunService = {
		BindToRenderStep = function(o, _, _, fn)
			sig(o, "Render"):Connect(fn)
		end,
		IsStudio = function()
			return true
		end,
	},
	PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end },
	TweenService = {
		Create = function(_, o, ti, props)
			for k, v in pairs(props) do
				check(o.ClassName, k, info(o.ClassName).props[k] or error("tween " .. k), v)
			end
			return {
				Play = function()
					task.delay(ti.Time, function()
						if not rawget(o, "__dead") then
							for k, v in pairs(props) do
								o[k] = v
							end
						end
					end)
				end,
			}
		end,
	},
	ContextActionService = {
		BindActionAtPriority = function(_, name, fn, _, _, ...)
			R.actions = R.actions or {}
			for _, key in ipairs({ ... }) do
				assert(kindOf(key) == "EnumItem")
			end
			R.actions[name] = fn
		end,
		UnbindAction = function(_, name)
			R.actions[name] = nil
		end,
	},
	StarterGui = { SetCoreGuiEnabled = function() end, SetCore = function() end },
	DataStoreService = {
		GetDataStore = function(_, n)
			return R.store(n)
		end,
		GetOrderedDataStore = function(_, n)
			return R.store(n)
		end,
	},
}
R.EVENTS = {
	Instance = { "ChildAdded", "ChildRemoved", "DescendantAdded", "AttributeChanged", "Destroying" },
	GuiButton = { "Activated", "MouseButton1Down", "MouseButton1Up", "MouseButton1Click" },
	GuiObject = { "MouseEnter", "MouseLeave", "InputBegan" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	Players = { "PlayerAdded", "PlayerRemoving" },
	Player = { "CharacterAdded", "CharacterAppearanceLoaded" },
	RunService = { "Heartbeat", "RenderStepped", "Render" },
	ProximityPrompt = { "Triggered" },
	UserInputService = { "InputBegan", "InputEnded", "LastInputTypeChanged" },
}
R.METHODS.UnreliableRemoteEvent = table.clone(R.METHODS.RemoteEvent)
R.METHODS.UnreliableRemoteEvent.FireAllClients = function(o, ...)
	local size = 0
	for _, v in ipairs({ ... }) do
		size += if type(v) == "buffer" then buffer.len(v) else 100
	end
	R.biggest = math.max(R.biggest or 0, size)
	assert(size <= 900, `Pesan tak terjamin terlalu besar: {size} byte`)
	sig(o, "OnClientEvent"):Fire(...)
end
R.EVENTS.UnreliableRemoteEvent = R.EVENTS.RemoteEvent
R.GETTERS = {
	["Players.LocalPlayer"] = function()
		return if R.side == "client" then R.me else nil
	end,
	["Workspace.CurrentCamera"] = function(o)
		return o:FindFirstChildOfClass("Camera")
	end,
	["Workspace.Terrain"] = function(o)
		return o:FindFirstChildOfClass("Terrain")
	end,
	["Camera.ViewportSize"] = function()
		return R.viewport or rbx.Vector2.new(1280, 720)
	end,
	["UserInputService.TouchEnabled"] = function()
		return R.touch == true
	end,
	["UserInputService.KeyboardEnabled"] = function()
		return R.touch ~= true
	end,
}
for _, c in ipairs({ "Part", "WedgePart" }) do
	R.GETTERS[c .. ".Position"] = function(o)
		return o.CFrame.Position
	end
end

-- ---------- DataStore di memori ----------
local stores = {}
function R.store(n)
	if stores[n] then
		return stores[n]
	end
	local s = { data = {} }
	function s:GetAsync(k)
		if R.storeDown then
			error("DataStore mati")
		end
		return s.data[k]
	end
	function s:SetAsync(k, v)
		s.data[k] = v
	end
	function s:UpdateAsync(k, fn)
		if R.storeDown then
			error("DataStore mati")
		end
		s.data[k] = fn(s.data[k])
	end
	function s:GetSortedAsync()
		local rows = {}
		for k, v in pairs(s.data) do
			table.insert(rows, { key = k, value = v })
		end
		table.sort(rows, function(a, b)
			return a.value > b.value
		end)
		return {
			GetCurrentPage = function()
				return rows
			end,
		}
	end
	stores[n] = s
	return s
end

-- ---------- Lingkungan skrip ----------
local modules = {}
function R.env(scr)
	local env = { game = R.game, workspace = R.game:GetService("Workspace"), script = scr, task = task, Instance = Instance }
	for _, k in ipairs({ "Vector3", "Vector2", "CFrame", "Color3", "UDim2", "UDim", "Enum", "Font" }) do
		env[k] = (rbx :: any)[k]
	end
	env.TweenInfo = {
		new = function(t, style, dir)
			assert(style == nil or tostring(style):find("EasingStyle"), "EasingStyle salah")
			assert(dir == nil or tostring(dir):find("EasingDirection"), "EasingDirection salah")
			return { Time = t or 1 }
		end,
	}
	env.typeof = kindOf
	env.time = function()
		return R.now
	end
	env.tick = env.time
	env.os = setmetatable({ clock = env.time }, { __index = os })
	env.warn = function(...)
		local t = {}
		for i, v in ipairs({ ... }) do
			t[i] = tostring(v)
		end
		table.insert(R.warns, table.concat(t, " "))
	end
	env.require = function(m)
		assert(isFake(m) and m.ClassName == "ModuleScript", "require butuh ModuleScript")
		local key = R.side .. ":" .. m:GetFullName()
		if modules[key] == nil then
			modules[key] = R.run(m)
		end
		return modules[key]
	end
	return env
end
function R.run(scr)
	return luau.load(luau.compile(scr.Source, { optimizationLevel = 1, debugLevel = 2 }), { debugName = scr:GetFullName(), environment = R.env(scr), injectGlobals = true, codegenEnabled = true })()
end
function R.boot(scr, side)
	R.side = side
	spawn(function()
		R.run(scr)
	end)
	R.side = "server"
end
R.task = task

return R
