-- Setelan khusus versi Roblox. Keseimbangan permainan ada di Data.
local Config = {}

-- 10 satuan mesin = 1 stud. Pusat arena ada di titik (0, 0, 0).
Config.SKALA = 10
Config.ROOT_Y = 3 -- tinggi pusat badan dari lantai

-- ---------- Lobby ----------
Config.LOBBY = Vector3.new(0, 0, 520) -- letak pulau lobby
Config.LOBBY_TIME = 30 -- hitung mundur sebelum ronde dimulai
Config.LOBBY_READY = 5 -- sisa waktu bila semua pemain sudah menekan Siap
Config.MIN_PLAYERS = 1 -- kursi kosong diisi bot, jadi satu orang pun bisa main
Config.EMPTY_TIME = 6 -- ronde dihentikan bila tidak ada pemain manusia selama ini

-- ---------- Jaringan ----------
Config.STEP = 1 / 30 -- langkah mesin
Config.SNAP = 1 / 20 -- pengiriman posisi ke layar

-- ---------- Penyimpanan ----------
Config.STORE = "PaperThieves_v1"
Config.BOARD = "PaperThieves_Reputasi_v1"
Config.AUTOSAVE = 120
Config.BOARD_EVERY = 90

function Config.toWorld(x, y, h)
	return Vector3.new(x / Config.SKALA, h or 0, y / Config.SKALA)
end
function Config.toSim(v)
	return v.X * Config.SKALA, v.Z * Config.SKALA
end

return Config
