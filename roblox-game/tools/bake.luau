-- lune run tools/bake <in.rbxlx> <out.rbxlx> [parts.json]
-- Builds the hub once and stores it in the place file, so it is visible in Studio right away.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local serde = require("@lune/serde")
local Env = require("./env")
local input, output, json = process.args[1], process.args[2], process.args[3]
roblox.implementMethod("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name) or error("missing " .. name)
end)
local env = Env.Open(input)
local game = env.game
local World = env.require(game:GetService("ServerScriptService"):FindFirstChild("Services"):FindFirstChild("World"))
local hub = World.BuildHub()
hub.Parent = game:GetService("Workspace")
-- one Sound object per name, easy to find and change in Studio
local audio = roblox.Instance.new("Folder")
audio.Name = "LevelUpAudio"
for name, def in env.require(game:GetService("ReplicatedStorage").Shared.Config.Sounds) do
	local sound = roblox.Instance.new("Sound")
	sound.Name, sound.SoundId, sound.Volume, sound.PlaybackSpeed, sound.Looped = name, def[1], def[2], def[3], def[4] == true
	sound.Parent = audio
end
audio.Parent = game:GetService("SoundService")
local camera = game:GetService("Workspace"):FindFirstChildOfClass("Camera")
if not camera then
	camera = roblox.Instance.new("Camera")
	camera.Parent = game:GetService("Workspace")
end
camera.CFrame = roblox.CFrame.lookAt(roblox.Vector3.new(0, 75, 175), roblox.Vector3.new(0, 0, 0))
fs.writeFile(output, roblox.serializePlace(game, string.sub(output, -1) == "x"))
if json then
	local out = {}
	local models = { Hub = hub }
	for _, theme in { "Mine", "Crypt", "Ice", "Fire", "Celestial", "Void", "World" } do
		models[theme] = World.BuildArena(theme, 1)
	end
	-- put the enemies of each dungeon into its picture
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Dungeons, Models = env.require(Shared.Config.Dungeons), env.require(Shared.Models)
	local function show(def)
		for i, wave in def.Waves do
			local boss = wave.Count == 1
			for k = 1, if boss then 1 else 2 do
				local at = if boss then Vector3.new(0, 0.5, -14) else Vector3.new((if i == 1 then 9 else 19) * (if k == 1 then -1 else 1), 0.5, if i == 1 then 8 else 0)
				local p = World.ArenaOrigin(1) + at
				local m = Models.Build(wave.Id, roblox.CFrame.lookAt(p, p + Vector3.new(0, 0, 1)), wave.Scale)
				m.Parent = models[def.Theme]
			end
		end
	end
	for _, def in Dungeons.List do
		show(def)
	end
	show(Dungeons.WorldBoss)
	for name, model in models do
		local list = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.9 then
				local shape = if d:IsA("WedgePart") then "Wedge" elseif d:FindFirstChildOfClass("SpecialMesh") then "Ball" elseif d:IsA("Part") then d.Shape.Name else "Block"
				table.insert(list, { s = { d.Size.X, d.Size.Y, d.Size.Z }, c = { d.CFrame:GetComponents() }, k = { d.Color.R, d.Color.G, d.Color.B }, n = d.Material.Name == "Neon", t = d.Transparency, h = shape })
			end
		end
		out[name] = list
		print(name, #list, "visible parts")
	end
	fs.writeFile(json, serde.encode("json", out))
end
