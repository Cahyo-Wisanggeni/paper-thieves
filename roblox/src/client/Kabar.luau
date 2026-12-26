-- Menerjemahkan kejadian dari server menjadi suara, efek, dan tulisan.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("PaperThieves")
local D = require(Shared:WaitForChild("Data"))
local Config = require(Shared:WaitForChild("Config"))
local Theme = require(Shared:WaitForChild("Theme"))
local K = require(script.Parent:WaitForChild("Keadaan"))
local Efek = require(script.Parent:WaitForChild("Efek"))
local Dunia = require(script.Parent:WaitForChild("Dunia"))
local Layar = require(script.Parent:WaitForChild("Layar"))
local Suara = require(script.Parent:WaitForChild("Suara"))
local Kendali = require(script.Parent:WaitForChild("Kendali"))
local C = Theme.C
local rp = Theme.rp

local Kabar = { earned = 0 }
local feed = Layar.feed

local NO = {
	hands = "Skill tiruannya tidak bisa dipakai sambil membawa karya.",
	hack = "Tidak ada galeri lawan di dekat sini yang bisa diretas sekarang.",
	home = "Kamu sudah di rumah, dan tidak ada pencuri yang kabur.",
	far = "Tidak ada lawan yang cukup dekat untuk skill ini.",
	cash = "Uangmu belum cukup.",
	full = "Pajanganmu penuh dengan karya yang lebih mahal.",
	seal = "Galeri ini sedang disegel.",
	prep = "Tunggu hitungan kartumu selesai.",
	trap = "Maksimal 3 perangkap sejenis.",
}
local HITS = { "PLAK!", "SOBEK!", "BUK!", "KREK!" }
-- {teriakan, warna serpihan, suara}
local CRY = {
	tukar = { "TUKAR!", { C.red, C.white } },
	senyap = { "SSST", { C.ink } },
	terbang = { "WUSH!", { C.ink, C.mid } },
	ngebut = { "NGENG!", { C.rose, C.white } },
	auman = { "AUUU!", { C.grey }, "roar" },
	hilang = { "POOF!", { C.white } },
	seruduk = { "GRUDUK!", { C.gold }, "roar" },
	api = { "FWOOSH!", { C.red, C.gold }, "roar" },
	perisai = { "TING!", { C.white } },
	hipnotis = { "DIAM!", { Color3.fromHex("8E2C6E"), C.gold } },
	pisang = { "HAP!", { C.gold } },
	terkam = { "GRAAA!", { C.orange, C.ink }, "roar" },
	retas = { "BIP BIP!", { C.teal, C.ink } },
	hantam = { "DUAR!", { C.ink, C.red }, "roar" },
	bom = { "AWAS!", { C.rose } },
	setrum = { "BZZZT!", { C.gold, C.white }, "roar" },
	cambuk = { "CTAR!", { Color3.fromHex("12857F"), C.gold } },
	salto = { "HOP!", { C.white, C.red } },
	sergap = { "NAH!", { Color3.fromHex("D9A05B"), C.ink } },
}
local QUIET = { senyap = true, hilang = true, pisang = true }
local VICTIM = {
	sergap = "{n} menyergapmu!",
	cambuk = "{n} menarikmu dengan cambuk!",
	tukar = "{n} bertukar tempat denganmu!",
	hipnotis = "{n} menghipnotismu!",
	terkam = "{n} menerkammu!",
}

local function pos(x, y, h)
	return Config.toWorld(x, y, h or 0)
end
-- Seberapa dekat kejadian dengan pemain, 0 sampai 1.
local function closeness(p)
	local me = K.pos[K.focus()]
	if not me then
		return 0.4
	end
	return math.max(0, 1 - (p - pos(me.x, me.y)).Magnitude / 90)
end
local function squad()
	if not K.view or K.view.team == 0 or K.me == 0 then
		return
	end
	local list = {}
	for i = 1, D.SEATS do
		if K.ally(i) then
			table.insert(list, K.name(i))
		end
	end
	feed(`Mode tim {K.view.team}v{K.view.team}. Timmu: {table.concat(list, ", ")}.`, "g")
end

-- Dipanggil saat layar ronde baru aktif. Kabar "night" sendiri bisa tiba sebelum itu, jadi tidak diandalkan.
function Kabar.enter()
	Kabar.earned = 0
	if K.me > 0 and K.view.t < 5 then
		feed("Malam dimulai. Semua galeri disegel sebentar.", "w")
	end
	squad()
end

local ON = {}
function ON.join(e, me)
	if e.p ~= me then
		feed(K.name(e.p) .. " masuk ke kota.", "w")
	end
end
function ON.leave(e)
	feed(K.name(e.p) .. " pergi, bot menggantikan.", "w")
end
function ON.away(e)
	feed(K.name(e.p) .. " terputus. Bot menjaga kursinya.", "w")
end
function ON.back(e, me)
	feed(if e.p == me then "Tersambung lagi. Kursimu aman." else K.name(e.p) .. " kembali.", "w")
end
function ON.event(e)
	local E = D.EVENTS[e.k]
	Suara.fx(if e.k == D.EV_SALE then "steal" else "alarm")
	Layar.cutin(nil, E.n:upper(), E.d, { gold = e.k == D.EV_SALE, time = 2.1 })
end
function ON.eventend(e)
	feed(({ "Listrik menyala lagi.", "Lelang kilat selesai.", "Truk seni sudah pergi." })[e.k], "w")
end
function ON.wanted(e, me)
	if e.p == me then
		Suara.fx("alarm", 0.6)
		feed("Kamu buronan! Semua orang mengincar galerimu.")
	elseif me > 0 and K.ally(e.p) then
		feed(`{K.name(e.p)} dari timmu jadi buronan. Bantu jaga!`)
	else
		feed(`{K.name(e.p)} buronan. Mencuri darinya dapat bonus.`, "g")
	end
end
function ON.loot(e, me)
	if e.p == me then
		Suara.fx("lift")
		feed(`{D.ART[e.k].n} di tanganmu. Bawa pulang!`, "g")
	else
		feed(`{K.name(e.p)} mengambil {D.ART[e.k].n} dari truk!`)
	end
end
function ON.lootdrop()
	feed("Karya dari truk jatuh. Rebut!", "g")
end
function ON.lootgone()
	feed("Karya dari truk tidak ada yang ambil.", "w")
end
function ON.lootwin(e, me)
	Efek.scraps(Dunia.at(e.p, 6), 22, { C.gold, C.white, C.ink }, 30)
	if e.p == me then
		Kabar.earned += e.r
		Suara.fx("steal")
		Layar.cutin(K.city.p[me].look, "DAPAT!", `{D.ART[e.k].n} jadi milikmu. +{e.r} reputasi`, { gold = true, sm = true })
	else
		feed(`{K.name(e.p)} mengamankan {D.ART[e.k].n} dari truk.`)
	end
end
function ON.buy(e, me)
	local x, y = D.lotPos(e.l, K.t or 0)
	local g = D.GALLERIES[e.p]
	Efek.fly(e.k, pos(x, y), pos(g.x, g.y))
	if e.p == me then
		Suara.fx("buy")
		Efek.scraps(pos(x, y, 5), 10, { C.gold, C.white })
		feed(`{D.ART[e.k].n} dikirim ke galerimu. +{rp(D.incomeOf(e.k))}/dtk`, "g")
	end
end
function ON.sold(e, me)
	if e.p == me then
		feed(`{D.ART[e.k].n} dijual {rp(D.priceOf(e.k) / 2)} untuk memberi tempat.`, "w")
	end
end
ON["no"] = function(e, me)
	if e.p == me then
		Suara.fx("no")
		feed(NO[e.m])
	end
end
function ON.swing(e, me)
	Suara.fx("swing", if e.p == me then 1 else closeness(Dunia.at(e.p)) * 0.5)
	if e.p == me then
		local o = K.pos[me]
		Efek.ring(Dunia.at(me) + Vector3.new(o.fx, 0, o.fy) * 3, 3.4, C.white, 0.2)
	end
end
function ON.dash(e, me)
	Suara.fx("dash", if e.p == me then 1 else closeness(Dunia.at(e.p)) * 0.4)
	Efek.scraps(Dunia.at(e.p, 2), 5, { C.white, C.rose }, 8)
end
function ON.hit(e, me)
	local at = Dunia.at(e.p)
	local n = closeness(at)
	Efek.boom(at, HITS[math.random(#HITS)])
	Efek.scraps(at + Vector3.new(0, 4, 0), 12, { C.white, C.ink, C.red })
	Suara.fx("hit", n)
	if me > 0 and (e.p == me or e.by == me) then
		Efek.shake = 1
	end
end
function ON.ink(e, me)
	Efek.boom(pos(e.x, e.y), "CPROT!", C.ink, C.white)
	Efek.scraps(pos(e.x, e.y, 2), 18, { C.ink }, 28)
	Suara.fx("ink", closeness(pos(e.x, e.y)))
	if e.g == me then
		feed(`{K.name(e.p)} menginjak bom tintamu!`, "g")
	end
end
function ON.bomb(e)
	local at = pos(e.x, e.y)
	Efek.boom(at, "BOOM!", C.red, C.white)
	Efek.ring(at, D.BOMB_R / Config.SKALA + 1.4, C.gold, 0.45)
	Efek.scraps(at + Vector3.new(0, 2, 0), 22, { C.red, C.gold, C.ink }, 32)
	local n = closeness(at)
	Suara.fx("boom", n)
	if n > 0.6 then
		Efek.shake = 1
	end
end
function ON.slip(e, me)
	Efek.boom(pos(e.x, e.y), "SLIP!", C.gold)
	if e.o == me then
		feed(`{K.name(e.p)} terpeleset pisangmu!`, "g")
	end
end
function ON.skill(e, me)
	local cry, at = CRY[e.id], pos(e.x, e.y)
	local n = if e.p == me then 1 else closeness(at)
	if e.w and e.p == me then
		feed(`Kartu Liar meniru {D.SKILL[e.id].n}!`, "g")
	end
	if e.p == me or not QUIET[e.id] then
		Efek.boom(at + Vector3.new(0, 3, 0), cry[1], if e.id == "hilang" then C.paper else C.rose, C.ink)
	end
	Efek.scraps(at + Vector3.new(0, 4, 0), 12, cry[2])
	if n > 0.1 then
		Suara.fx(cry[3] or "magic", n)
	end
	if e.id == "tukar" or e.id == "sergap" then
		Efek.scraps(pos(e.x1, e.y1, 4), 12, cry[2])
	elseif e.id == "auman" then
		Efek.ring(at, 25, C.paper, 0.6)
	elseif e.id == "hipnotis" then
		Efek.ring(pos(e.x1, e.y1), 8, cry[2][1], 0.6)
	elseif e.id == "hantam" then
		Efek.ring(at, 13.5, C.red, 0.5)
	elseif e.id == "perisai" then
		Efek.ring(at, 6, C.teal, 0.6)
	elseif e.id == "api" then
		Efek.fire(at, Vector3.new(e.dx, 0, e.dy))
	elseif e.id == "retas" then
		local g = D.GALLERIES[e.g]
		Efek.ring(pos(g.x, g.y), 26, C.teal, 0.8)
		Efek.float(pos(g.x, g.y, 6), "DIRETAS!", C.teal)
		if e.g == me then
			Suara.fx("alarm", 0.6)
			feed(`{K.name(e.p)} meretas galerimu! Segel dan perangkapmu hilang.`)
		elseif e.p == me then
			feed(`Galeri {K.name(e.g)} terbuka. Mencuri lebih cepat 8 detik.`, "g")
		end
	elseif e.id == "setrum" then
		local pts = {}
		for i = 1, #e.pts, 2 do
			table.insert(pts, pos(e.pts[i], e.pts[i + 1], 3))
		end
		Efek.bolt(pts, C.gold, true)
		if table.find(e.hs, me) then
			feed(`{K.name(e.p)} menyetrummu!`)
		end
	elseif e.id == "cambuk" then
		Efek.bolt({ pos(e.x, e.y, 3), pos(e.x1, e.y1, 3) }, C.teal, false)
	end
	if e.v == me and VICTIM[e.id] then
		feed((VICTIM[e.id]:gsub("{n}", K.name(e.p))))
	end
end
function ON.trap(e, me)
	if e.p == me then
		Suara.fx("lift")
		feed(if e.kind == 1 then "Bom tinta terpasang. Lawan sulit melihatnya." else "Lem terpasang selama 70 detik.", "w")
	end
end
function ON.expand(e, me)
	if e.p == me then
		Suara.fx("buy")
		feed("Dua slot pajangan baru terbuka.", "g")
	end
end
function ON.card(e, me)
	if e.g == me then
		Suara.fx("card")
		Efek.shake = 0.8
		Layar.cutin(K.city.p[e.p].look, "KARTU!", `{D.CARDS[e.m]} — {K.name(e.p)}`, { time = 2 })
	elseif e.p == me then
		Suara.fx("card", 0.8)
		Layar.cutin(K.city.p[me].look, "TERKIRIM", D.CARDS[e.m], { sm = true, time = 1.2 })
	else
		feed(`{K.name(e.p)} menantang {K.name(e.g)}.`)
	end
end
function ON.show(e, me)
	if e.p == me then
		Suara.fx("alarm", 0.7)
		feed("Pertunjukan dimulai. Ambil karyanya!", "g")
	end
end
function ON.cardfail(e, me)
	if e.p == me then
		Suara.fx("no")
		feed("Kartumu hangus.")
	elseif e.g == me then
		feed(`Kartu {K.name(e.p)} gagal.`, "g")
	end
end
function ON.lift(e, me)
	if e.p == me then
		Suara.fx("lift")
		feed(`{D.ART[e.k].n} di tanganmu. Bawa pulang!`, "g")
	elseif K.view.ev == D.EV_BLACKOUT then
		-- Alarm mati saat listrik padam.
		if e.g == me then
			feed("Ada karya yang hilang dari galerimu...")
		end
	elseif e.g == me then
		Suara.fx("alarm")
		Efek.shake = 0.5
		feed(`{K.name(e.p)} mengambil {D.ART[e.k].n}. Kejar!`)
	elseif me > 0 and K.ally(e.g) then
		Suara.fx("alarm", 0.5)
		feed(`{K.name(e.p)} mencuri dari {K.name(e.g)}, teman setimmu!`)
	end
end
function ON.save(e, me)
	if e.p == me then
		Kabar.earned += e.r
		Suara.fx("buy")
		Efek.float(pos(e.x, e.y), `+{e.r} reputasi` .. (if e.cash > 0 then ` +{rp(e.cash)}` else ""))
		feed(if e.g == me then `{D.ART[e.k].n} selamat!` else `Kamu menghentikan {K.name(e.v)}.`, "g")
	elseif e.v == me then
		feed(`Kena! {D.ART[e.k].n} kembali ke pemiliknya.`)
	elseif e.g == me then
		feed(`{K.name(e.p)} menyelamatkan {D.ART[e.k].n} milikmu.`, "g")
	end
end
function ON.steal(e, me)
	Efek.scraps(Dunia.at(e.p, 6), 24, { C.gold, C.white, C.ink }, 30)
	if e.p == me then
		Kabar.earned += e.r
		Suara.fx("steal")
		Efek.shake = 0.5
		local extra = (if e.wt then " (buronan)" else "") .. (if e.cash > 0 then `, +{rp(e.cash)}` else "")
		Layar.cutin(K.city.p[me].look, "TERCURI!", `{D.ART[e.k].n} jadi milik{if K.view.team > 0 then " timmu" else "mu"}. +{e.r} reputasi{extra}`, { gold = true, sm = not e.card, time = 1.6 })
		Layar.learned()
	elseif e.g == me then
		Suara.fx("no")
		feed(`{K.name(e.p)} lolos dengan {D.ART[e.k].n}. Asuransi +{rp(e.ins)}, balas dia!`)
	else
		feed(`{K.name(e.p)} mencuri {D.ART[e.k].n} dari {K.name(e.g)}.`)
	end
end
ON["end"] = function(e, me)
	Suara.fx("finish")
	local earned = Kabar.earned
	task.delay(0.7, function()
		if K.view and K.view.phase == "end" then
			Layar.results(e.paper, me, earned)
		end
	end)
end

function Kabar.play(list)
	if not K.view or not K.city then
		return
	end
	for _, e in ipairs(list) do
		Kendali.event(e)
		if ON[e.e] then
			ON[e.e](e, K.me)
		end
	end
end

return Kabar
