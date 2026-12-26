-- Jalankan semua tes secara bersamaan: lune run tests/run
local process = require("@lune/process")
local task = require("@lune/task")
local names = { "aturan", "ronde", "solo", "ramai" }
local left, bad = #names, 0
for _, name in ipairs(names) do
	task.spawn(function()
		local r = process.exec("lune", { "run", "tests/" .. name .. ".spec" })
		print(r.stdout .. r.stderr)
		if not r.ok or not r.stdout:find(" 0 gagal") then
			bad += 1
		end
		left -= 1
	end)
end
while left > 0 do
	task.wait(0.1)
end
print(if bad == 0 then "SEMUA TES LOLOS" else bad .. " berkas tes gagal")
process.exit(if bad == 0 then 0 else 1)
