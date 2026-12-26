-- Memuat ModuleScript dari src/ di luar Roblox, supaya aturan permainan bisa dites dengan Lune.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local ROOT = "src/"
local cache = {}

local function module(path)
	local node = { __path = path }
	return setmetatable(node, {
		__index = function(_, k)
			if k == "Parent" then
				return module((string.gsub(path, "/?[^/]+$", "")))
			end
			return module(if path == "" then k else path .. "/" .. k)
		end,
	})
end

local function load(path)
	if cache[path] ~= nil then
		return cache[path]
	end
	local file = ROOT .. path .. ".luau"
	local env = {
		script = module(path),
		require = function(m)
			return load(m.__path)
		end,
	}
	local fn = luau.load(luau.compile(fs.readFile(file), { optimizationLevel = 2, debugLevel = 1 }), {
		debugName = file,
		environment = env,
		injectGlobals = true,
		codegenEnabled = true,
	})
	cache[path] = fn()
	return cache[path]
end

return load
