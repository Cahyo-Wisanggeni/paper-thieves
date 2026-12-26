-- Rakit PaperThieves.rbxl dari folder src/ tanpa Rojo: lune run tools/build
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Place = require("./place")

local out = process.args[1] or "PaperThieves.rbxl"
local game, info = Place.make()
fs.writeFile(out, roblox.serializePlace(game, string.sub(out, -6) == ".rbxlx"))
print(`{out}: {info.scripts} skrip, {info.parts} part peta, {#fs.readFile(out) // 1024} KB`)
