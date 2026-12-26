-- Kerangka tes kecil.
local T = { ok = 0, bad = 0 }
function T.test(name, fn)
	local good, err = xpcall(fn, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end)
	if good then
		T.ok += 1
		print("  ok    " .. name)
	else
		T.bad += 1
		print("  GAGAL " .. name .. "\n" .. err)
	end
end
function T.eq(a, b, msg)
	if a ~= b then
		error(`{msg or "tidak sama"}: dapat {tostring(a)}, seharusnya {tostring(b)}`, 2)
	end
end
function T.done()
	print(`{T.ok} lolos, {T.bad} gagal`)
	return T.bad
end
return T
