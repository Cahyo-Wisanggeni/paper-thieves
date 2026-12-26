-- Musik dan efek suara. Semuanya memakai suara bawaan Roblox (rbxasset) yang diatur nadanya,
-- jadi tidak ada berkas yang perlu diunggah. Ganti daftar FX untuk memakai suaramu sendiri.
local SoundService = game:GetService("SoundService")

local Suara = { on = true }
local A = "rbxasset://sounds/"
local PING, SLASH, LUNGE, SPLAT, BOOM, CLICK, SNAP, PAGE =
	A .. "electronicpingshort.wav", A .. "swordslash.wav", A .. "swordlunge.wav", A .. "splat.wav", A .. "impact_explosion_03.mp3", A .. "clickfast.wav", A .. "snap.mp3", A .. "pageturn.wav"

local group = Instance.new("SoundGroup")
group.Name = "PaperThieves"
group.Volume = 1
group.Parent = SoundService

local pool = {}
local function play(id, speed, vol)
	if not Suara.on or vol <= 0.01 then
		return
	end
	local list = pool[id]
	if not list then
		list = { at = 0 }
		for i = 1, 5 do
			local s = Instance.new("Sound")
			s.SoundId = id
			s.SoundGroup = group
			s.Parent = group
			list[i] = s
		end
		pool[id] = list
	end
	list.at = list.at % 5 + 1
	local s = list[list.at]
	s.PlaybackSpeed, s.Volume = speed, vol
	s.TimePosition = 0
	s:Play()
end
local function semi(n)
	return 2 ^ (n / 12)
end

-- {suara, nada (setengah nada), volume, jeda}
local FX = {
	click = { { CLICK, 0, 0.5, 0 } },
	buy = { { PING, 0, 0.35, 0 }, { PING, 4, 0.35, 0.06 }, { PING, 7, 0.35, 0.12 }, { PING, 12, 0.35, 0.18 } },
	swing = { { LUNGE, 2, 0.4, 0 } },
	hit = { { SLASH, -4, 0.7, 0 }, { SNAP, -6, 0.6, 0.02 } },
	dash = { { LUNGE, 7, 0.5, 0 } },
	lift = { { PAGE, 0, 0.7, 0 }, { PING, -8, 0.35, 0.02 }, { PING, -1, 0.35, 0.1 } },
	card = { { PAGE, -3, 0.9, 0 }, { PING, -22, 0.6, 0.05 }, { PING, -15, 0.5, 0.08 }, { PING, -10, 0.5, 0.11 } },
	steal = { { PING, -10, 0.45, 0 }, { PING, -7, 0.45, 0.07 }, { PING, -3, 0.45, 0.14 }, { PING, 2, 0.45, 0.21 }, { PING, 5, 0.45, 0.28 }, { PING, 9, 0.5, 0.35 } },
	alarm = { { PING, 9, 0.45, 0 }, { PING, 4, 0.45, 0.12 }, { PING, 9, 0.45, 0.24 }, { PING, 4, 0.45, 0.36 } },
	no = { { PING, -20, 0.5, 0 }, { PING, -25, 0.5, 0.1 } },
	ink = { { SPLAT, -3, 0.8, 0 } },
	magic = { { PING, 2, 0.3, 0 }, { PING, 9, 0.3, 0.05 }, { PING, 14, 0.3, 0.1 }, { PING, 21, 0.3, 0.15 } },
	roar = { { BOOM, 5, 0.35, 0 }, { SLASH, -9, 0.5, 0 } },
	boom = { { BOOM, 0, 0.6, 0 } },
	tick = { { CLICK, 7, 0.5, 0 } },
	finish = { { PING, -22, 0.6, 0 }, { PING, -15, 0.5, 0 }, { PING, -10, 0.5, 0 }, { PING, -6, 0.5, 0 }, { PING, 2, 0.4, 0.05 } },
}
function Suara.fx(name, vol)
	vol = vol or 1
	if vol <= 0.02 then
		return
	end
	for _, n in ipairs(FX[name]) do
		if n[4] > 0 then
			task.delay(n[4], play, n[1], semi(n[2]), n[3] * vol)
		else
			play(n[1], semi(n[2]), n[3] * vol)
		end
	end
end

-- ---------- Musik ----------
-- Pola bas dan melodi sama dengan public/js/audio.js, dimainkan not demi not.
local BASS = { 38, 0, 41, 45, 0, 48, 45, 41, 34, 0, 38, 41, 0, 45, 41, 38, 31, 0, 34, 38, 0, 41, 38, 34, 33, 0, 37, 40, 0, 43, 40, 37 }
local LEAD = { 74, 0, 0, 77, 0, 76, 0, 72, 0, 0, 74, 0, 69, 0, 0, 0, 70, 0, 0, 74, 0, 72, 0, 70, 69, 0, 73, 0, 76, 0, 79, 0 }
local ROOT = 72 -- nada dasar suara ping
local music, step, wait, heat = false, 0, 0, false
function Suara.music(on)
	if on ~= music then
		music, step, wait = on, 0, 0
	end
end
function Suara.heat(on)
	heat = on
end
function Suara.frame(dt)
	if not music or not Suara.on then
		return
	end
	wait -= dt
	if wait > 0 then
		return
	end
	wait += 30 / (if heat then 138 else 112)
	local i = step % 32 + 1
	if BASS[i] > 0 then
		play(PING, semi(BASS[i] - ROOT + 12), 0.22)
	end
	if step % 4 == 2 then
		play(CLICK, 1.4, 0.12)
	end
	if ((step // 32) % 2 == 1 or heat) and LEAD[i] > 0 then
		play(PING, semi(LEAD[i] - ROOT), 0.09)
	end
	step += 1
end
function Suara.toggle()
	Suara.on = not Suara.on
	group.Volume = if Suara.on then 1 else 0
	return Suara.on
end

return Suara
