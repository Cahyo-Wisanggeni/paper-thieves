-- Reputasi, topeng, dan catatan pemain. Disimpan di DataStore.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Config = require(Shared:WaitForChild("Config"))

local Profil = {}
local store, board
local ok = pcall(function()
	store = DataStoreService:GetDataStore(Config.STORE)
	board = DataStoreService:GetOrderedDataStore(Config.BOARD)
end)
if not ok then
	warn("[PaperThieves] DataStore belum aktif. Kemajuan hanya tersimpan selama server ini hidup.")
end

local FIELDS = { rep = 0, look = 1, adj = 1, steals = 0, stops = 0, wins = 0, rounds = 0, taught = 0 }
local all = {}

local function clean(raw)
	local p = {}
	for k, d in pairs(FIELDS) do
		local v = if type(raw) == "table" then raw[k] else nil
		p[k] = if type(v) == "number" and v == v and v >= 0 then math.floor(v) else d
	end
	if not D.LOOKS[p.look] or p.rep < D.LOOKS[p.look].rep then
		p.look = 1
	end
	if not D.ADJ[p.adj] then
		p.adj = 1
	end
	return p
end
Profil.clean = clean

local function show(player, p)
	player:SetAttribute("Rep", p.rep)
	player:SetAttribute("Look", p.look)
	player:SetAttribute("Adj", p.adj)
	player:SetAttribute("Taught", p.taught)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Reputasi.Value, ls.Curian.Value = p.rep, p.steals
	end
end

function Profil.load(player)
	local raw, loaded = nil, false
	if store then
		for try = 1, 3 do
			local good, res = pcall(function()
				return store:GetAsync("u_" .. player.UserId)
			end)
			if good then
				raw, loaded = res, true
				break
			end
			warn("[PaperThieves] Gagal memuat data " .. player.Name .. ": " .. tostring(res))
			task.wait(try)
		end
	end
	if not player.Parent then
		return nil
	end
	local p = clean(raw)
	if raw == nil then
		p.adj = math.random(#D.ADJ)
	end
	-- Bila pemuatan gagal, data lama tidak boleh tertimpa data kosong.
	all[player] = { data = p, loaded = loaded, dirty = false }
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in ipairs({ "Reputasi", "Curian" }) do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player
	show(player, p)
	return p
end

function Profil.get(player)
	return all[player] and all[player].data
end
function Profil.add(player, key, n)
	local rec = all[player]
	if rec then
		rec.data[key] += n
		rec.dirty = true
		show(player, rec.data)
	end
end
function Profil.set(player, key, v)
	local rec = all[player]
	if rec and rec.data[key] ~= v then
		rec.data[key] = v
		rec.dirty = true
		show(player, rec.data)
	end
end

function Profil.save(player)
	local rec = all[player]
	if not rec or not rec.dirty or not rec.loaded or not store then
		return
	end
	rec.dirty = false
	local p = table.clone(rec.data)
	local good, err = pcall(function()
		store:UpdateAsync("u_" .. player.UserId, function(old)
			-- Reputasi tidak pernah turun, termasuk bila dua server menyimpan hampir bersamaan.
			local prev = clean(old)
			for _, k in ipairs({ "rep", "steals", "stops", "wins", "rounds", "taught" }) do
				p[k] = math.max(p[k], prev[k])
			end
			return p
		end)
		if p.rep > 0 then
			board:SetAsync("u_" .. player.UserId, p.rep)
		end
	end)
	if not good then
		rec.dirty = true
		warn("[PaperThieves] Gagal menyimpan " .. player.Name .. ": " .. tostring(err))
	end
end
function Profil.release(player)
	Profil.save(player)
	all[player] = nil
end
function Profil.saveAll()
	for player in pairs(table.clone(all)) do
		task.spawn(Profil.save, player)
	end
end

local names = {}
-- Sepuluh reputasi tertinggi dari semua server.
function Profil.top()
	if not board then
		return {}
	end
	local out = {}
	local good, pages = pcall(function()
		return board:GetSortedAsync(false, 10)
	end)
	if not good then
		return {}
	end
	for i, row in ipairs(pages:GetCurrentPage()) do
		local id = tonumber((row.key:gsub("u_", ""))) or 0
		if not names[id] then
			local g, n = pcall(function()
				return Players:GetNameFromUserIdAsync(id)
			end)
			names[id] = if g then n else nil
		end
		out[i] = { n = names[id] or "Pencuri", rep = row.value }
	end
	return out
end

return Profil
