-- Menyusun DataModel dari src/, termasuk peta yang sudah jadi supaya langsung terlihat di Studio.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local Place = {}

local function put(Instance, parent, dir)
	local n = 0
	for _, f in ipairs(fs.readDir(dir)) do
		if fs.isDir(dir .. "/" .. f) then
			local folder = Instance.new("Folder")
			folder.Name = f
			folder.Parent = parent
			n += put(Instance, folder, dir .. "/" .. f)
			continue
		end
		local name, kind = f:match("^(.-)%.?(%a*)%.luau$")
		local class = "ModuleScript"
		if kind == "server" then
			class = "Script"
		elseif kind == "client" then
			class = "LocalScript"
		else
			name = f:match("^(.-)%.luau$")
		end
		local s = Instance.new(class)
		s.Name = name
		s.Source = fs.readFile(dir .. "/" .. f)
		s.Parent = parent
		n += 1
	end
	return n
end

-- api boleh diganti Roblox tiruan (tests/roblox) supaya tes memakai susunan yang sama persis.
function Place.make(api)
	if not api then
		require("./shim")
	end
	local Instance = if api then api.Instance else roblox.Instance
	local game = Instance.new("DataModel")
	local function service(name)
		return game:GetService(name)
	end
	local ws = service("Workspace")
	ws.StreamingEnabled = false
	ws.FallenPartsDestroyHeight = -120
	ws.Gravity = 196.2

	local shared = Instance.new("Folder")
	shared.Name = "PaperThieves"
	shared.Parent = service("ReplicatedStorage")
	local n = put(Instance, shared, "src/shared")
	local server = Instance.new("Folder")
	server.Name = "PaperThieves"
	server.Parent = service("ServerScriptService")
	n += put(Instance, server, "src/server")
	local client = Instance.new("Folder")
	client.Name = "PaperThieves"
	client.Parent = service("StarterPlayer"):FindFirstChild("StarterPlayerScripts") or (function()
		local s = Instance.new("StarterPlayerScripts")
		s.Parent = service("StarterPlayer")
		return s
	end)()
	n += put(Instance, client, "src/client")

	local SP = service("StarterPlayer")
	SP.CameraMaxZoomDistance = 48
	SP.CameraMinZoomDistance = 6
	service("Players").CharacterAutoLoads = true
	service("StarterGui").ScreenOrientation = roblox.Enum.ScreenOrientation.LandscapeSensor

	local info = { scripts = n, parts = 0 }
	if not api then
		-- Peta dirakit oleh kode yang sama dengan yang dipakai server.
		local cache = {}
		local function req(m)
			local key = m:GetFullName()
			if cache[key] == nil then
				local env = { script = m, require = req, game = game, workspace = ws }
				for _, k in ipairs({ "Instance", "Vector3", "Vector2", "CFrame", "Color3", "UDim2", "UDim", "Enum", "Font" }) do
					env[k] = (roblox :: any)[k]
				end
				cache[key] = luau.load(luau.compile(m.Source, { optimizationLevel = 2 }), { debugName = key, environment = env, injectGlobals = true })() or true
			end
			return cache[key]
		end
		req(server:FindFirstChild("Peta")).build(ws)
		for _, p in ipairs(ws:GetDescendants()) do
			if p:IsA("BasePart") then
				info.parts += 1
			end
		end
	end
	return game, info
end

return Place
