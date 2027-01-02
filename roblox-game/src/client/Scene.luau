--!nonstrict
-- Everything that moves on screen only: enemies, pets, swings, numbers, day and night, tutorial arrow.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Visuals = require(Shared.Visuals)
local Balance = require(Shared.Config.Balance)
local Gems = require(Shared.Config.Gems)
local Pets = require(Shared.Config.Pets)
local Formulas = require(Shared.Util.Formulas)
local Weather = require(Shared.Config.Weather)
local Eggs = require(Shared.Config.Eggs)
local Sounds = require(Shared.Config.Sounds)
local OwnSounds = require(Shared.Config.OwnSounds)
local SoundService = game:GetService("SoundService")
local Fonts = require(Shared.Config.Fonts)
local Anime = require(script.Parent:WaitForChild("Anime"))

local Scene = { Settings = { ReducedEffects = false, Sound = true, Music = true }, Theme = nil :: string? }
local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "ClientVisuals"
folder.Parent = Workspace
Anime.Folder = folder
Anime.Calm = function()
	return Scene.Settings.ReducedEffects == true
end
local C = Color3.fromRGB

local function label(parent, text, size, offset, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffsetWorldSpace = offset
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	gui.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.FontFace = Fonts.Big
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.1
	t.Parent = gui
	return gui, t
end

-------------------------------------------------------------- sounds
-- SoundService.LevelUpAudio holds one Sound object per name, so sounds can be changed in Studio by hand.
local players = {}
local function soundOf(name)
	local sound = players[name]
	if not sound and (OwnSounds[name] or 0) > 0 then
		sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = "rbxassetid://" .. OwnSounds[name]
		sound.Volume = 0.5 -- the files themselves are already mixed
		sound.Parent = SoundService
		players[name] = sound
	elseif not sound then
		local audio = SoundService:FindFirstChild("LevelUpAudio")
		sound = audio and audio:FindFirstChild(name)
		local def = Sounds[name]
		if not sound and def then
			sound = Instance.new("Sound")
			sound.Name = name
			sound.SoundId = def[1]
			sound.Volume = def[2]
			sound.PlaybackSpeed = def[3]
			sound.Looped = def[4] == true
			sound.Parent = SoundService
		end
		players[name] = sound
	end
	return sound
end
-- little melodies and mixed sounds: { sound, seconds later, speed }
local MIX = {
	LevelUp = { { "Ping", 0, 1 }, { "Ping", 0.1, 1.26 }, { "Ping", 0.2, 1.5 }, { "Ping", 0.32, 2 }, { "Victory", 0.32, 1 } },
	Victory = { { "Victory", 0, 1 }, { "Ping", 0.18, 1.5 } },
	Hatch = { { "Ping", 0, 1 }, { "Ping", 0.12, 1.26 }, { "Ping", 0.24, 1.5 }, { "Ping", 0.38, 2 } },
	Craft = { { "Craft", 0, 1 }, { "Ping", 0.12, 1.5 } },
	Coin = { { "Coin", 0, 1 }, { "Coin", 0.07, 1.34 } },
	Drop = { { "Ping", 0, 1.26 }, { "Ping", 0.08, 1.6 } },
	Jump = { { "Jump", 0, 1 }, { "Air", 0.03, 1.2 } },
	Slam = { { "Slam", 0, 1 }, { "Hit", 0.02, 0.7 } },
}
local VARY = { Swing = true, Staff = true, Hit = true, Hurt = true, Slam = true, Click = true }
-- Everything runs through one group: it takes the sharp high tones away and never lets many sounds together get loud.
Scene.Loud = { 0.45, 1, 1.7 } -- quiet, normal, loud (More > Settings > Sound volume)
local MOST_VOICES, GAP = 7, 0.06 -- at most this many at once, and never the same one twice in the same moment
local group, voices, lastPlayed = nil, 0, {}
local function effects()
	if not group then
		group = Instance.new("SoundGroup")
		group.Name = "Effects"
		local soften, limit = Instance.new("EqualizerSoundEffect"), Instance.new("CompressorSoundEffect")
		soften.LowGain, soften.MidGain, soften.HighGain, soften.Priority = 1, 0, -9, 1
		limit.Threshold, limit.Ratio, limit.Attack, limit.Release, limit.GainMakeup, limit.Priority = -22, 12, 0.005, 0.12, 0, 2
		soften.Parent, limit.Parent, group.Parent = group, group, SoundService
	end
	group.Volume = Scene.Loud[Scene.Settings.Volume or 2] or 1
	return group
end
local function playOne(name, speed)
	local sound, now = soundOf(name), os.clock()
	if not sound or voices >= MOST_VOICES or now - (lastPlayed[name] or -9) < GAP then
		return
	end
	lastPlayed[name] = now
	voices += 1
	local copy = sound:Clone() -- a copy, so that quick sounds do not cut each other off
	copy.PlaybackSpeed = sound.PlaybackSpeed * speed
	copy.SoundGroup = effects()
	copy.Parent = SoundService
	copy:Play()
	task.delay(1.2, function()
		voices -= 1
	end)
	task.delay(4, copy.Destroy, copy)
end
function Scene.Sound(name, speed)
	if Scene.Settings.Sound == false then
		return
	end
	speed = (speed or 1) * (if VARY[name] then 0.94 + math.random() * 0.12 else 1)
	for _, each in (OwnSounds[name] or 0) == 0 and MIX[name] or { { name, 0, 1 } } do
		if each[2] == 0 then
			playOne(each[1], each[3] * speed)
		else
			task.delay(each[2], playOne, each[1], each[3] * speed)
		end
	end
end
-- soft change from one song to the next
local song, loud = nil, {}
function Scene.PlayMusic(name)
	song = name
end
local function fadeMusic(dt)
	for _, name in { "Music_Hub", "Music_Dungeon", "Music_Boss" } do
		local sound = soundOf(name)
		if sound then
			loud[name] = loud[name] or { Full = sound.Volume, Now = 0 }
			local each = loud[name]
			local goal = if song == name and Scene.Settings.Music ~= false then 1 else 0
			if goal == 1 and not sound.IsPlaying then
				sound:Play()
			elseif goal == 0 and each.Now == 0 and sound.IsPlaying then
				sound:Stop()
			end
			each.Now = if goal == 1 then math.min(1, each.Now + dt / 1.5) else math.max(0, each.Now - dt / 1.2)
			sound.Volume = each.Full * each.Now
		end
	end
end

-------------------------------------------------------------- big signs over the shops turn slowly
local spinning = {}
local keepers = {}
local function waitForHub()
	local hub = Workspace:WaitForChild("WorldHub")
	local start = os.clock()
	for _, name in { "Portals", "Shops", "Bouncers" } do
		local group = hub:WaitForChild(name)
		while #group:GetDescendants() < (hub:GetAttribute(name) or 0) and os.clock() - start < 20 do
			task.wait(0.1)
		end
	end
	return hub
end
-- one broken effect must never stop the others (and the tutorial arrow)
local warned = {}
local function safe(name, run, ...)
	local ok, problem = pcall(run, ...)
	if not ok and not warned[name] then
		warned[name] = true
		warn(`[LEVEL UP] {name}: {problem}`)
	end
end
Scene.Safe = safe
local function collectSpinning(hub)
	for _, model in hub:GetDescendants() do
		if model:IsA("Model") and model:GetAttribute("Keeper") then
			local torso = model:FindFirstChild("Keeper")
			if torso then
				local each = { Kind = model:GetAttribute("Keeper"), Base = torso.CFrame, Shoulder = model:GetAttribute("Shoulder"), Parts = {}, Frames = {}, Arms = {}, At = #keepers }
				for _, part in model:GetDescendants() do
					if part:IsA("BasePart") then
						table.insert(each.Parts, part)
						table.insert(each.Frames, torso.CFrame:Inverse() * part.CFrame)
						table.insert(each.Arms, part:GetAttribute("Arm") == true)
					end
				end
				table.insert(keepers, each)
			end
		end
		if model:IsA("Model") and model:GetAttribute("Spin") then
			local center, parts, count = Vector3.zero, {}, 0
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					table.insert(parts, part)
					center += part.CFrame.Position
					count += 1
				end
			end
			if count > 0 then
				local middle, frames = CFrame.new(center / count), {}
				for i, part in parts do
					frames[i] = middle:Inverse() * part.CFrame
				end
				table.insert(spinning, { Middle = middle, Parts = parts, Frames = frames })
			end
		end
	end
end
-- three big hits on the anvil at 1.1, 1.6 and 2.1 seconds (see Show.Forge)
local function hammer(t)
	if t < 0.6 or t > 2.1 then
		return if t < 0.6 then t / 0.6 * 0.3 else -0.6 * (2.3 - t) / 0.2
	end
	local k = (t - 0.6) % 0.5 / 0.5
	return if k < 0.65 then -0.6 + 2.2 * math.sin(k / 0.65 * math.pi / 2) else 1.6 - 2.2 * ((k - 0.65) / 0.35) ^ 2
end
-- the people at the stands breathe, sway and move one arm
local function moveKeepers(now)
	if Scene.Theme or Scene.Settings.ReducedEffects then
		return
	end
	for _, each in keepers do
		local t = now + each.At * 1.7
		local body = each.Base * CFrame.new(0, math.abs(math.sin(t * 1.5)) * 0.14, 0) * CFrame.Angles(0, math.sin(t * 0.7) * 0.16, math.sin(t * 1.5) * 0.03)
		local forge, throw = now - (Scene.ForgeAt or -99), now - (Scene.ThrowAt or -99)
		local angle = if each.Kind == "Smith" and forge < 2.3 then hammer(forge)
			elseif each.Kind == "Opa" and throw < 0.8 then math.sin(math.min(1, throw / 0.35) * math.pi / 2) * 2.2 * math.min(1, (0.8 - throw) / 0.3)
			elseif each.Kind == "Smith" then math.max(0, math.sin(t * 4)) * 0.9 -- hammering
			elseif each.Kind == "Opa" then math.sin(t * 2) * 0.1
			else 0.9 + math.sin(t * 6) * 0.3 * math.max(0, math.sin(t * 0.9)) -- waving
		local arm = body * CFrame.new(each.Shoulder) * CFrame.Angles(angle, 0, 0) * CFrame.new(-each.Shoulder)
		local frames = {}
		for i, frame in each.Frames do
			frames[i] = (if each.Arms[i] then arm else body) * frame
		end
		Workspace:BulkMoveTo(each.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
local function spin(now)
	if Scene.Theme or Scene.Settings.ReducedEffects then
		return
	end
	for _, each in spinning do
		local middle, frames = each.Middle * CFrame.new(0, math.sin(now * 1.6) * 0.5, 0) * CFrame.Angles(0, now * 0.8, 0), {}
		for i, frame in each.Frames do
			frames[i] = middle * frame
		end
		Workspace:BulkMoveTo(each.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-------------------------------------------------------------- flying cubes, star flash, camera shake
local bits, spare = {}, {}
local function debris(position, color, amount, power, size)
	if Scene.Settings.ReducedEffects then
		return
	end
	for _ = 1, math.min(amount, 160 - #bits) do
		local p = table.remove(spare)
		if not p then
			p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.SmoothPlastic
			p.Parent = folder
		end
		p.Size = Vector3.one * (size or 0.5) * (0.6 + math.random() * 0.9)
		p.Color = color:Lerp(C(255, 255, 255), math.random() * 0.3)
		local angle, speed = math.random() * math.pi * 2, (power or 12) * (0.5 + math.random() * 0.7)
		table.insert(bits, { Part = p, At = position, Speed = Vector3.new(math.cos(angle) * speed * 0.7, speed, math.sin(angle) * speed * 0.7), Turn = math.random() * 12 - 6, Age = 0, Life = 0.6 + math.random() * 0.4 })
	end
end
local AWAY = CFrame.new(0, -300, 0) -- hidden; Roblox deletes things below -500
local function moveBits(dt)
	if not bits[1] then
		return
	end
	local parts, frames = {}, {}
	for i = #bits, 1, -1 do
		local bit = bits[i]
		bit.Age += dt
		bit.Speed -= Vector3.new(0, 42 * dt, 0)
		bit.At += bit.Speed * dt
		table.insert(parts, bit.Part)
		if bit.Age > bit.Life then
			table.insert(frames, AWAY)
			table.insert(spare, bit.Part)
			bits[i] = bits[#bits]
			bits[#bits] = nil
		else
			table.insert(frames, CFrame.new(bit.At) * CFrame.Angles(bit.Age * bit.Turn, bit.Age * bit.Turn * 1.3, 0))
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end
-- white star where something was hit
local function star(position, size, color)
	local anchor = Instance.new("Attachment")
	anchor.Parent = Workspace.Terrain
	anchor.WorldPosition = position
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size, size)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 140
	gui.Parent = anchor
	for i = 0, 3 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(if i % 2 == 0 then 0.2 else 0.14, 0.2)
		ray.Rotation = i * 45 + math.random(0, 30)
		ray.BackgroundColor3 = color or C(255, 255, 255)
		ray.BorderSizePixel = 0
		ray.Parent = gui
		TweenService:Create(ray, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(if i % 2 == 0 then 0.09 else 0.05, if i % 2 == 0 then 1 else 0.7) }):Play()
		TweenService:Create(ray, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.14), { Size = UDim2.fromScale(0, 0.5) }):Play()
	end
	task.delay(0.28, anchor.Destroy, anchor)
end
local shake, shaken = 0, false
local function shakeCamera(dt)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and (shake > 0 or shaken) then
		shake = math.max(0, shake - dt * 2.4)
		shaken = shake > 0
		humanoid.CameraOffset = if shaken then Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * shake else Vector3.zero
	end
end
local function shakeBy(amount)
	if not Scene.Settings.ReducedEffects then
		shake = math.max(shake, amount)
	end
end
-- the same for animations that hold the camera themselves
local function jitter()
	return if shake > 0 then CFrame.new((math.random() - 0.5) * shake * 0.5, (math.random() - 0.5) * shake * 0.5, 0) else CFrame.new()
end
-- a flat ring that grows on the floor
local function wave(position, size, color)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.15, 2, 2)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.35
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Parent = folder
	TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, size, size), Transparency = 1 }):Play()
	task.delay(0.52, ring.Destroy, ring)
end
local function short(n)
	return if n >= 1e6 then string.format("%.1fM", n / 1e6) elseif n >= 1e4 then string.format("%.1fK", n / 1e3) else tostring(n)
end

-- toy studs on the grass and the plaza: one small carpet of bricks that follows the player
local studs, cell = nil, nil
local function carpet()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local off = Scene.Theme ~= nil or Scene.Settings.ReducedEffects == true
	local x = if off or not root then -999 else math.floor(root.Position.X / 6)
	local z = if off or not root then -999 else math.floor(root.Position.Z / 6)
	local key = `{x}/{z}`
	if key == cell or (off and not studs) then
		return
	end
	cell = key
	if not studs then
		studs = {}
		for i = 1, 18 * 18 do
			local p = Instance.new("Part")
			p.Name = "Stud"
			p.Size = Vector3.new(2.6, 0.2, 2.6)
			p.Material = Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Parent = folder
			studs[i] = p
		end
	end
	local frames = {}
	for i, p in studs do
		local px, pz = (x + (i - 1) % 18 - 8.5) * 6, (z + (i - 1) // 18 - 8.5) * 6
		local plaza = px * px + pz * pz < 73 * 73
		frames[i] = if off or not root or math.abs(px) > 216 or math.abs(pz) > 196 then AWAY else CFrame.new(px, if plaza then 0.38 else 0.1, pz)
		p.Color = if plaza then C(255, 240, 200) else C(124, 226, 96)
	end
	Workspace:BulkMoveTo(studs, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-------------------------------------------------------------- enemies
local enemies = {}
local function addEnemy(root)
	if enemies[root] or not root:GetAttribute("EnemyId") then
		return
	end
	local radius = root:GetAttribute("Radius")
	local visual = Visuals.Create(root:GetAttribute("EnemyId"), folder, root:GetAttribute("Scale") or 1)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(math.max(4.5, radius * 2.4), 1.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, (root:GetAttribute("Height") or radius * 2) + 1.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 0.55)
	name.BackgroundTransparency = 1
	name.Text = root:GetAttribute("DisplayName")
	name.TextScaled = true
	name.FontFace = Fonts.Big
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.2
	name.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0, 0.6)
	back.Size = UDim2.fromScale(1, 0.36)
	back.BackgroundColor3 = C(40, 20, 24)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = C(226, 66, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Parent = root
	local data = { Root = root, Visual = visual, Frame = root.CFrame, Born = os.clock(), StateAt = os.clock(), State = "Spawn", Radius = radius, Floor = root.Position.Y, Height = root:GetAttribute("Height"), MaxHealth = root:GetAttribute("MaxHealth"), Defeated = false, Phase = math.random() * 6 }
	root:GetAttributeChangedSignal("Health"):Connect(function()
		local health = root:GetAttribute("Health") or 0
		fill.Size = UDim2.fromScale(math.clamp(health / data.MaxHealth, 0, 1), 1)
		data.HitAt = os.clock()
		data.Defeated = health <= 0
	end)
	root:GetAttributeChangedSignal("State"):Connect(function()
		data.State = root:GetAttribute("State")
		data.StateAt = os.clock()
	end)
	enemies[root] = data
	if root:GetAttribute("Boss") and root:GetAttribute("State") == "Spawn" and Scene.OnBoss then
		safe("boss", Scene.OnBoss, data)
	end
end
local function burst(position, color, amount)
	amount = if Scene.Settings.ReducedEffects then math.ceil(amount / 3) else amount
	for _ = 1, amount do
		local p = Instance.new("Part")
		p.Size = Vector3.one * (0.3 + math.random() * 0.4)
		p.CFrame = CFrame.new(position) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Parent = folder
		local goal = position + Vector3.new(math.random() * 8 - 4, 2 + math.random() * 4, math.random() * 8 - 4)
		TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = goal, Size = Vector3.one * 0.05, Transparency = 0.4 }):Play()
		task.delay(0.65, p.Destroy, p)
	end
end
Scene.Fx = { Folder = folder, Label = label, Debris = debris, Star = star, Wave = wave, Burst = burst, Shake = shakeBy, Jitter = jitter }
local last = nil -- own last attack: { Kind, Step, Power, Color, Gem }
local goalPart = nil -- where the yellow arrows point to
local function removeEnemy(root)
	local data = enemies[root]
	if goalPart == root then
		goalPart = nil
	end
	if data then
		enemies[root] = nil
		if not data.Defeated then -- the last hit and the removal can arrive together
			local ok, health = pcall(root.GetAttribute, root, "Health")
			data.Defeated = ok and (health or 1) <= 0
		end
		local sample = data.Visual.Model:FindFirstChildWhichIsA("BasePart", true)
		data.Visual.Color = if sample then sample.Color else C(190, 190, 210)
		-- the end of a boss is a small film: it keeps the model and deletes it later
		if data.Defeated and data.Radius > 2.5 and Scene.OnFinale and not Scene.Settings.ReducedEffects and Scene.OnFinale(data, last) then
			return
		end
		data.Visual.Model:Destroy()
		if data.Defeated then
			local middle = data.Frame.Position + Vector3.new(0, data.Radius, 0)
			local piece = data.Visual.Color
			burst(middle, C(110, 240, 140), 8)
			debris(middle, piece, 12 + math.floor(data.Radius * 4), 18, 0.5 + data.Radius * 0.15)
			star(middle, 5 + data.Radius * 3, C(255, 236, 120))
			wave(data.Frame.Position + Vector3.new(0, 0.5 - data.Frame.Position.Y % 1, 0), 8 + data.Radius * 6, C(255, 236, 120))
			Anime.Needles(middle, 4 + data.Radius * 2.2, piece:Lerp(C(255, 255, 255), 0.3), 12, 0.3)
			Anime.Smoke(middle - Vector3.new(0, data.Radius * 0.6, 0), 3 + data.Radius * 1.6, piece, 7, 0.6)
			if data.Radius > 2.5 then -- a boss breaks apart in light
				shakeBy(1.6)
				local floor = middle - Vector3.new(0, data.Radius, 0)
				Anime.Impact(C(255, 226, 120))
				Anime.Punch(14)
				for i = 0, 2 do
					Anime.Ring(CFrame.new(floor + Vector3.new(0, 0.4 + i * 2, 0)), 2, 24 + i * 7, if i == 1 then C(255, 255, 255) else C(255, 200, 70), 0.6, 1.2, i * 0.08)
				end
				Anime.Pillar(floor, 3, 60, C(255, 214, 90), 1)
				for i = 1, 4 do
					Anime.Cut(middle, 24, C(255, 236, 150), i * 0.8, i * 0.06)
				end
			end
		end
	end
end
local function pulseMarker(marker)
	local seconds = marker:GetAttribute("Seconds") or 1.5
	TweenService:Create(marker, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Transparency = if marker:GetAttribute("Safe") then 0.4 else 0.15 }):Play()
end
-- a marked zone just hit: stones and light where it was
local function strike(marker)
	if not marker:GetAttribute("Strike") or marker:GetAttribute("Safe") then
		return
	end
	Scene.Sound("Slam")
	local size, center = marker.Size, marker.Position
	local flash = marker:Clone()
	flash.Transparency = 0.2
	flash.Parent = folder
	TweenService:Create(flash, TweenInfo.new(0.35), { Transparency = 1 }):Play()
	task.delay(0.36, flash.Destroy, flash)
	local reach = math.min(size.Y, size.Z) * 0.35
	if not Scene.Settings.ReducedEffects then
		Anime.Heavy(center, C(255, 140, 50), math.clamp(reach / 5, 0.6, 1.9))
	end
	for _ = 1, 3 do
		local at = center + Vector3.new(math.random() * 2 - 1, 0.2, math.random() * 2 - 1) * reach
		burst(at, C(255, 150, 90), 3)
		debris(at, C(255, 190, 110), 6, 16, 0.8)
	end
	shakeBy(0.7)
end

local function animateEnemy(data, t, dt)
	data.Frame = data.Frame:Lerp(data.Root.CFrame, math.min(1, dt * 12))
	local since, state = t - data.StateAt, data.State
	local radius = data.Radius
	local pose, lift, lean, squash = {}, 0, 0, 0
	local humanoid = data.Visual.Joints.LeftLeg ~= nil
	if state == "Walk" then
		local swing = math.sin(t * 7 + data.Phase)
		if humanoid then
			pose.LeftLeg, pose.RightLeg = CFrame.Angles(swing * 0.5, 0, 0), CFrame.Angles(-swing * 0.5, 0, 0)
			pose.LeftArm, pose.RightArm = CFrame.Angles(-swing * 0.35, 0, 0), CFrame.Angles(swing * 0.35, 0, 0)
			lift = math.abs(swing) * 0.1
		else
			lift = math.abs(math.sin(t * 5 + data.Phase)) * 1.1
		end
	elseif state == "Windup" then
		local k = math.min(1, since / 0.6)
		if humanoid then
			pose.LeftArm, pose.RightArm = CFrame.Angles(k * 2.7, 0, 0), CFrame.Angles(k * 2.7, 0, 0)
			lean = k * 0.12
		else
			lean = k * 0.3
			lift = math.sin(since * 30) * 0.06
		end
	elseif state == "Strike" then
		local k = math.max(0, 1 - since / 0.45)
		if humanoid then
			pose.LeftArm, pose.RightArm = CFrame.Angles(k * 0.9, 0, 0), CFrame.Angles(k * 0.9, 0, 0)
			lean = -k * 0.3
		else
			lean = -k * 0.5
			lift = k * 0.5
		end
	else
		lift = math.sin(t * 2 + data.Phase) * 0.05
	end
	local age = t - data.Born
	local rise = math.min(1, age / 0.7) -- grows out of the ground
	if data.Fall then -- a boss: falls from the sky (0.45 s), lands, roars
		rise = 1
		if age < 0.45 then
			lift = 46 * (1 - (age / 0.45) ^ 2)
		elseif age < 1.7 then
			local roar = math.sin(math.clamp((age - 0.65) / 0.95, 0, 1) * math.pi)
			lift = math.abs(math.sin(age * 34)) * roar * 0.25
			lean = roar * 0.22
			if humanoid then
				pose.LeftArm, pose.RightArm = CFrame.Angles(roar * 2.5, 0, -roar * 0.4), CFrame.Angles(roar * 2.5, 0, roar * 0.4)
			end
		end
	end
	if data.HitAt and t - data.HitAt < 0.15 then
		squash = 0.25
	end
	local frame = if data.Face and age < 2 then data.Face else data.Frame
	Visuals.Pose(data.Visual, frame * CFrame.new(0, lift - (1 - rise) * radius * 3, squash) * CFrame.Angles(lean, 0, 0), pose)
end

-------------------------------------------------------------- farm pets and companions
local function petVisual(id, size, mutation, scale)
	local kind = Weather.ByMutation[mutation or ""]
	return Visuals.Create(id, folder, (Balance.SizeScale[size or "Normal"] or 1) * (scale or 1), if kind then kind.Color else nil)
end
local pets, eggs, seenEggs = {}, {}, {}
-- an egg in a nest: a clock above it, and it shakes when it is ready
local function addEgg(marker)
	local egg = Eggs.ById[marker:GetAttribute("EggId") or ""]
	if eggs[marker] or not egg then
		return
	end
	local gui, words = label(marker, egg.Name, UDim2.fromScale(7, 2.4), Vector3.new(0, 4.6, 0), if egg.Id == "Secret" then Color3.new(1, 1, 1) else Balance.RarityColor[egg.Id])
	gui.MaxDistance = 60
	-- a new egg falls into the nest; the server makes new markers now and then, they must not fall again
	local key = `{marker:GetAttribute("Start")}/{math.floor(marker.Position.X)}/{math.floor(marker.Position.Z)}`
	local born = if seenEggs[key] then 0 else os.clock()
	seenEggs[key] = true
	eggs[marker] = { Born = born, Marker = marker, Egg = egg, Words = words, Visual = Visuals.Create(egg.Model, folder, 1.7), NextText = 0 }
end
local function animateEgg(data, t)
	if t >= data.NextText then
		data.NextText = t + 0.25
		local left = Balance.HatchSeconds[data.Egg.Id] - Formulas.HatchProgress(data.Marker:GetAttribute("Start") or 0, Workspace:GetServerTimeNow())
		data.Ready = left <= 0
		data.Words.Text = data.Egg.Name .. "\n" .. (if left <= 0 then "READY! Come and open it" elseif left >= 3600 then `{math.floor(left / 3600)} h {math.floor(left % 3600 / 60)} min` elseif left >= 60 then `{math.floor(left / 60)}:{string.format("%02d", math.floor(left % 60))}` else `{math.ceil(left)} s`)
	end
	local wobble = if data.Ready then math.sin(t * 9) * 0.22 else 0 -- ready: it wobbles and never stops; before that it stands still
	local age, high = t - data.Born, 0
	if age < 0.45 then
		high = 16 * (1 - (age / 0.45) ^ 2)
	elseif age < 1.3 then -- two small jumps
		if not data.Landed then
			data.Landed = true
			wave(data.Marker.Position, 9, C(255, 255, 255))
			debris(data.Marker.Position, C(255, 222, 130), 9, 13, 0.4)
		end
		local hop = (age - 0.45) / 0.85
		high = math.abs(math.sin(hop * math.pi * 2)) * 2.2 * (1 - hop)
	elseif data.Ready then
		high = math.abs(math.sin(t * 9)) * 0.25
	end
	Visuals.Pose(data.Visual, CFrame.new(data.Marker.Position + Vector3.new(0, high, 0)) * CFrame.Angles(0, if age < 1.3 then (1.3 - age) * 5 else 0, 0) * CFrame.Angles(0, 0, wobble), {})
end
local function addPet(marker)
	if marker:GetAttribute("EggId") then
		addEgg(marker)
		return
	end
	local info = Pets.ById[marker:GetAttribute("PetId") or ""]
	if pets[marker] or not info then
		return
	end
	local owner = Players:GetPlayerByUserId(marker:GetAttribute("Owner") or 0)
	local size, mutation = marker:GetAttribute("Size"), marker:GetAttribute("Mutation")
	local words = (if size then size .. " " else "") .. (if mutation then mutation .. " " else "") .. info.Name
	label(marker, `{words}\n{info.Rarity} - {string.format("%g", marker:GetAttribute("Rate") or info.GoldPerSecond)} gold/s{if owner then "\n" .. owner.DisplayName else ""}`, UDim2.fromScale(8, 2.6), Vector3.new(0, 2 + 3 * (Balance.SizeScale[size or "Normal"] or 1), 0), if info.Rarity == "Secret" then Color3.new(1, 1, 1) else Balance.RarityColor[info.Rarity]).MaxDistance = 40
	pets[marker] = { Marker = marker, Visual = petVisual(info.Id, size, mutation), Sparkle = marker:GetAttribute("Sparkle"), NextSparkle = 0, Phase = marker.Position.X * 0.7 + marker.Position.Z, Frame = nil }
end
local function removePet(marker)
	if eggs[marker] then
		eggs[marker].Visual.Model:Destroy()
		eggs[marker] = nil
	end
	if pets[marker] then
		pets[marker].Visual.Model:Destroy()
		pets[marker] = nil
	end
end
local function animatePet(data, t)
	-- small walk around its own spot: walk, rest, walk
	local phase = t * 0.35 + data.Phase
	local angle = phase + math.sin(phase * 2) * 0.5
	local speed = 1 + math.cos(phase * 2)
	local home = data.Marker.Position
	local position = home + Vector3.new(math.cos(angle) * 2, if speed > 0.25 then math.abs(math.sin(t * 7)) * 0.25 else 0, math.sin(angle) * 2)
	if data.Jump and t - data.Jump < 0.5 then
		position += Vector3.new(0, math.sin((t - data.Jump) * math.pi * 2) * 1.8, 0)
	end
	local ahead = Vector3.new(-math.sin(angle), 0, math.cos(angle))
	Visuals.Pose(data.Visual, CFrame.lookAt(position, position + ahead), {})
end

-- one pet follows each player who chose a companion
local companions = {}
local function updateCompanions(t, dt)
	for _, who in Players:GetPlayers() do
		local character = who.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local id = root and character:GetAttribute("Pet")
		local look = if id then `{id}/{character:GetAttribute("PetSize")}/{character:GetAttribute("PetMutation")}` else nil
		local data = companions[who]
		if data and data.Look ~= look then
			data.Visual.Model:Destroy()
			companions[who] = nil
			data = nil
		end
		if look and not data then
			data = { Look = look, Visual = petVisual(id, character:GetAttribute("PetSize"), character:GetAttribute("PetMutation"), 0.7), At = root.Position }
			companions[who] = data
		end
		if data then
			local goal = (root.CFrame * CFrame.new(3.4, -3, 3)).Position
			local way = goal - data.At
			if way.Magnitude > 40 then
				data.At = goal
			end
			data.At = data.At:Lerp(goal, math.min(1, dt * 5))
			local flatWay = Vector3.new(way.X, 0, way.Z)
			local forward = if flatWay.Magnitude > 0.6 then flatWay.Unit else Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if forward.Magnitude < 0.01 then
				forward = Vector3.new(0, 0, -1)
			end
			data.Forward = if data.Forward and (data.Forward + forward).Magnitude > 0.05 then data.Forward:Lerp(forward, math.min(1, dt * 8)) else forward
			local hop = if flatWay.Magnitude > 0.6 then math.abs(math.sin(t * 10)) * 0.5 else math.abs(math.sin(t * 2)) * 0.08
			local at = data.At + Vector3.new(0, hop, 0)
			Visuals.Pose(data.Visual, CFrame.lookAt(at, at + data.Forward), {})
		end
	end
	for who, data in companions do
		if who.Parent == nil then
			data.Visual.Model:Destroy()
			companions[who] = nil
		end
	end
end

-------------------------------------------------------------- feedback from the server
-- Sword: three different hits one after the other, the third is a spin. Staff: magic circle, flying magic, explosion.
-- The rarer the gem, the bigger the picture; the damage is decided by the server and never changes with it.
local swings = {}
local function gemPower(gem)
	return if gem then table.find(Balance.RarityOrder, gem.Rarity) or 1 else 0
end
local function slashes(who, root, step, power, color)
	local r = 5.6 + power * 0.3
	local base = CFrame.new(root.Position + root.CFrame.LookVector * 0.6) * root.CFrame.Rotation
	local wide, white = 1.9 + power * 0.22, color:Lerp(C(255, 255, 255), 0.5)
	if step == 1 then -- from the right shoulder down
		Anime.Slash(base * CFrame.Angles(0.1, 0, 0.75), r, color, 2.1, -1.9, wide, 0.42, 0.1)
	elseif step == 2 then -- back up again from the left
		Anime.Slash(base * CFrame.Angles(0.1, 0, -0.6), r, color, -2.1, 1.9, wide, 0.42, 0.09)
	else -- somersault, then straight down into the floor
		local front = root.Position + root.CFrame.LookVector * 4 - Vector3.new(0, 2.8, 0)
		Anime.Slash(base * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2), r * 1.05, color, 2.9, -0.75, wide * 1.3, 0.42, 0.2)
		Anime.Heavy(front, color:Lerp(C(255, 190, 90), 0.25), 0.62 + power * 0.07, 0.28)
	end
	if power >= 4 and step < 3 then -- a second, smaller cut
		Anime.Slash(base * CFrame.Angles(0.1, 0, if step == 1 then 0.4 else -0.25), r * 0.72, white, if step == 2 then -1.5 else 1.5, if step == 2 then 1.3 else -1.3, wide * 0.6, 0.3, 0.15)
	end
	if step < 3 then
		Anime.Sparks(root.Position + root.CFrame.LookVector * 3.4 - Vector3.new(0, 1, 0), color, 5 + power, 11, 0.14)
	elseif power >= 3 then
		Anime.Ghost(who.Character, color, 0.28)
	end
	if power >= 6 then
		Anime.Bolt(root.Position + Vector3.new(0, 9, 0), root.Position + root.CFrame.LookVector * r, color, 0.4, 0.22, 0.1)
	end
end
function Scene.Feedback(kind, data)
	if kind == "Swing" then
		local now, before = os.clock(), swings[data.UserId]
		local step = if before and before.Kind == data.Kind and now - before.At < 1.7 then before.Step % 3 + 1 else 1
		swings[data.UserId] = { At = now, Kind = data.Kind, Step = step }
		local who = Players:GetPlayerByUserId(data.UserId)
		local hand = who and who.Character and who.Character:FindFirstChild("RightHand")
		local root = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		if who == player and root and data.Target then -- look at the target
			local aim = Vector3.new(data.Target.Position.X, root.Position.Y, data.Target.Position.Z)
			if (aim - root.Position).Magnitude > 0.5 then
				root.CFrame = CFrame.lookAt(root.Position, aim)
			end
		end
		local gem = Gems.ById[data.Gem or ""]
		local power = gemPower(gem)
		local color = if gem then gem.Color else C(255, 236, 190)
		if who == player then
			last = { Kind = data.Kind, Step = step, Power = power, Color = color, Gem = gem and gem.Id }
			Scene.Sound(if data.Kind == "Staff" then "Staff" else "Swing", if step == 3 then 0.8 else 1 + step * 0.08)
		end
		-- far away fights of other players need no big picture
		local near = root and (who == player or (root.Position - Workspace.CurrentCamera.CFrame.Position).Magnitude < 90)
		local full = near and not Scene.Settings.ReducedEffects
		local worn = who and who.Character and who.Character:FindFirstChild("WeaponVisual")
		local trail = worn and worn:FindFirstChild("SwingTrail")
		if data.Kind == "Sword" then
			local special = who and who.Character and who.Character:GetAttribute("SwordEffect") == true
			if trail then
				trail.Lifetime = if special then 0.4 else 0.18
				trail.Transparency = NumberSequence.new(if special then 0.1 else 0.5, 1)
				trail.Enabled = true
				task.delay(0.36, function()
					trail.Enabled = false
				end)
			end
			if special and hand then
				burst(hand.Position, color, 4)
			end
			if full then
				slashes(who, root, step, math.min(8, power + (if special then 2 else 0)), color)
				if step == 3 and who == player then
					task.delay(0.28, function() -- the sword hits the floor
						Anime.Punch(-9)
						Anime.Smear(9)
						shakeBy(0.9)
						Scene.Sound("Slam", 1.25)
					end)
				end
			end
		elseif hand and data.Target then
			local goal = data.Target.Position + Vector3.new(0, 1.5, 0)
			local from = hand.Position
			local seconds = math.max(0.05, (goal - from).Magnitude / Balance.ProjectileSpeed)
			color = if gem then gem.Color else C(150, 120, 255)
			if full then
				local function front() -- a circle in the air before the player
					local look = root.CFrame.LookVector
					local at = root.Position + look * 2.6 + Vector3.new(0, 0.8, 0)
					return CFrame.lookAt(at, at + look) * CFrame.Angles(math.pi / 2, 0, 0)
				end
				Anime.Circle(front, 1.7 + power * 0.2, color, 0.5)
				if power >= 4 then
					Anime.Circle(function()
						return CFrame.new(root.Position - Vector3.new(0, 2.8, 0))
					end, 3 + power * 0.35, color, 0.65)
				end
				Anime.Charge(function()
					return root.Position + root.CFrame.LookVector * 2.6 + Vector3.new(0, 0.8, 0)
				end, 3.5 + power * 0.3, color, 0.3, 8 + power * 2)
				Anime.Missile(from, goal, color, 1.7 + power * 0.14 + (if step == 3 then 0.4 else 0), seconds, if power >= 5 then 3 elseif power >= 3 then 2 else 1, power >= 5 or step == 3)
				if who == player and step == 3 then
					Anime.Punch(8)
				end
			else
				Anime.Missile(from, goal, color, 1.3, seconds, 1, false)
			end
		end
	elseif kind == "Hit" then
		if last and last.Kind == "Sword" and not data.Late and not Scene.Settings.ReducedEffects then
			data.Late = true -- the picture of the hit waits until the blade is there
			task.delay(({ 0.1, 0.09, 0.27 })[last.Step], Scene.Feedback, kind, data)
			return
		end
		Scene.Sound("Hit")
		local anchor = Instance.new("Attachment")
		anchor.Parent = Workspace.Terrain
		anchor.WorldPosition = data.Position + Vector3.new(math.random() * 3 - 1.5, (data.Height or 3) * 0.9, 0)
		local gui, words = label(anchor, "-" .. short(data.Amount), UDim2.fromScale(7.5, 4.2), Vector3.zero, C(255, 255, 255))
		words.TextStrokeTransparency = 1
		local line = Instance.new("UIStroke")
		line.Thickness = 3.5
		line.Color = C(20, 15, 34)
		line.Parent = words
		TweenService:Create(gui, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = UDim2.fromScale(4.6, 2.5) }):Play()
		TweenService:Create(words, TweenInfo.new(0.3), { TextColor3 = C(255, 226, 74) }):Play()
		TweenService:Create(anchor, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { WorldPosition = anchor.WorldPosition + Vector3.new(math.random() * 2 - 1, 3.6, 0) }):Play()
		task.delay(0.8, anchor.Destroy, anchor)
		local at = data.Position + Vector3.new(0, (data.Height or 3) * 0.5, 0)
		star(at, 6)
		if last and not Scene.Settings.ReducedEffects then
			local tone, big = last.Color:Lerp(C(255, 255, 255), 0.25), last.Step == 3
			if last.Kind == "Sword" then
				Anime.Cut(at, 9 + last.Power + (if big then 6 else 0), tone, ({ 0.8, -0.7, 0.1 })[last.Step])
				Anime.Needles(at, (if big then 7 else 4.5) + last.Power * 0.4, tone, if big then 16 else 9, 0.24)
				if big then
					Anime.Cut(at, 13 + last.Power, C(255, 255, 255), 1.3, 0.05)
				end
			end
			if big and last.Kind == "Staff" then -- the third spell breaks the floor
				shakeBy(0.7)
				Anime.Smear(6)
				Anime.Heavy(data.Position - Vector3.new(0, if data.Training then 2.5 else 0, 0), tone, 0.6 + last.Power * 0.08)
			end
		end
		local color, near = C(255, 200, 120), 8
		for root, enemy in enemies do
			local far = (root.Position - data.Position).Magnitude
			if far < near then
				local sample = enemy.Visual.Model:FindFirstChildWhichIsA("BasePart", true)
				near, color = far, if sample then sample.Color else color
			end
		end
		debris(at, color, 7, 14, 0.55)
	elseif kind == "Hurt" then
		Scene.Sound("Hurt")
		shakeBy(0.8)
	elseif kind == "Drop" and not data.Late then
		data.Late = true
		Scene.After(Scene.Feedback, kind, data)
	elseif kind == "Drop" then
		Scene.Sound("Drop")
		for i, id in data.Gems do
			local gem = Gems.ById[id]
			local visual = Visuals.Create("gem_" .. id, folder, 0.9)
			local from = data.Position + Vector3.new(0, 2, 0)
			local name = Instance.new("Attachment")
			name.Parent = Workspace.Terrain
			name.WorldPosition = from
			label(name, `+1 {gem.Name}`, UDim2.fromScale(7, 1.7), Vector3.new(0, 1.9, 0), Balance.RarityColor[gem.Rarity])
			debris(from, gem.Color, 8, 14, 0.4)
			task.spawn(function()
				local start = os.clock()
				local out = from + Vector3.new(math.cos(i * 1.6) * 3, 1, math.sin(i * 1.6) * 3)
				while os.clock() - start < 1.7 do
					local t = os.clock() - start
					local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					local position = from:Lerp(out, math.min(1, t * 3))
					if t > 1 and root then
						position = out:Lerp(root.Position, math.min(1, (t - 1) / 0.6) ^ 2)
					end
					position += Vector3.new(0, math.abs(math.sin(math.min(1, t * 1.6) * math.pi * 2)) * 1.6 * math.max(0, 1 - t), 0)
					Visuals.Pose(visual, CFrame.new(position) * CFrame.Angles(0, t * 5, 0), {})
					name.WorldPosition = position
					RunService.Heartbeat:Wait()
				end
				visual.Model:Destroy()
				star(name.WorldPosition, 4, gem.Color)
				name:Destroy()
			end)
		end
	end
end
-- double jump, mushrooms as jump pads, and a glider for the way down
local GLIDE = { Up = 185, Speed = 44, Fall = 13 } -- studs per second
local jumped, lastPress, lastBounce = false, 0, 0
local glider, canGlide, gliding, opened = nil, false, false, false
Scene.OnGlide = nil :: any -- set by Main: shows the hint
local function jumper()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root, humanoid
end
local function push(root, speed)
	root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, speed, root.AssemblyLinearVelocity.Z)
	wave(root.Position - Vector3.new(0, 2.8, 0), if speed > 100 then 22 else 9, C(255, 255, 255))
	debris(root.Position - Vector3.new(0, 2.5, 0), C(255, 255, 255), if speed > 100 then 16 else 6, 12, 0.5)
	Scene.Sound(if speed > 100 then "Jump" else "Swing")
end
-- rainbow wing: eleven stripes in an arch, a bar and two ropes
local function buildGlider()
	local made = { Parts = {}, Offsets = {} }
	local function add(size, offset, color)
		local p = Instance.new("Part")
		p.Name = "Glider"
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.CFrame = AWAY
		p.Parent = folder
		table.insert(made.Parts, p)
		table.insert(made.Offsets, offset)
	end
	local colors = { C(255, 84, 120), C(255, 160, 50), C(255, 226, 74), C(96, 220, 90), C(64, 180, 255), C(176, 96, 255) }
	for i = -5, 5 do
		local a = i * 0.17
		add(Vector3.new(1.35, 0.3, 5.4 - math.abs(i) * 0.42), CFrame.new(math.sin(a) * 7.4, 5.6 + (math.cos(a) - 1) * 5, math.abs(i) * 0.2) * CFrame.Angles(0, 0, -a * 0.8), colors[math.abs(i) + 1])
	end
	add(Vector3.new(4, 0.25, 0.25), CFrame.new(0, 2.7, -0.3), C(255, 255, 255))
	for _, x in { -1, 1 } do
		add(Vector3.new(0.15, 3.3, 0.15), CFrame.new(x * 2.5, 4.1, -0.1) * CFrame.Angles(0, 0, -x * 0.35), C(255, 255, 255))
	end
	return made
end
local function showGlider(root, t)
	if not glider then
		if not gliding then
			return
		end
		glider = buildGlider()
	end
	if not gliding and not glider.On then
		return
	end
	glider.On = gliding
	local frames = {}
	for i, offset in glider.Offsets do
		frames[i] = if gliding then root.CFrame * CFrame.Angles(0, 0, math.sin(t * 2) * 0.07) * offset else AWAY
	end
	Workspace:BulkMoveTo(glider.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end
UserInputService.JumpRequest:Connect(function()
	local now = os.clock()
	local fresh = now - lastPress > 0.12 -- the event repeats while the key is held
	lastPress = now
	local root, humanoid = jumper()
	if not fresh or not root or not humanoid or humanoid.Health <= 0 or humanoid.FloorMaterial ~= Enum.Material.Air then
		return
	end
	if canGlide then -- close the glider, or open it again
		if root.AssemblyLinearVelocity.Y < 5 then
			gliding = not gliding
		end
	elseif not jumped then
		jumped = true
		push(root, 56)
	end
end)
local bouncers = {}
local function bounce(t)
	local root, humanoid = jumper()
	if not root or not humanoid then
		gliding, canGlide = false, false
		return
	end
	local speed = root.AssemblyLinearVelocity
	local onFloor = humanoid.FloorMaterial ~= Enum.Material.Air
	if onFloor then
		jumped = false
	end
	if Scene.Theme or humanoid.Health <= 0 or onFloor and t - lastBounce > 0.6 then
		gliding, canGlide = false, false
	end
	if canGlide and not opened and speed.Y < 2 and t - lastBounce > 0.3 then -- opens by itself at the top
		opened, gliding = true, true
		if Scene.OnGlide then
			Scene.OnGlide()
		end
	end
	if not Scene.Theme and t - lastBounce > 0.6 then
		for _, top in bouncers do
			local away = root.Position - top.Position
			-- standing on it or just walking into it
			if away.Y > -6.5 and away.Y < 4 and Vector3.new(away.X, 0, away.Z).Magnitude < 6.5 then
				lastBounce, jumped, canGlide, gliding, opened = t, true, true, false, false
				push(root, GLIDE.Up)
				break
			end
		end
	end
	showGlider(root, t)
end
RunService.PreSimulation:Connect(function()
	if not gliding then
		return
	end
	local root, humanoid = jumper()
	if root and humanoid then
		for _, side in { "Left", "Right" } do -- both hands hold the bar
			local arm = player.Character:FindFirstChild(side .. "UpperArm")
			local joint = arm and arm:FindFirstChild(side .. "Shoulder")
			if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
				joint.Transform = CFrame.Angles(math.rad(165), 0, 0)
			end
		end
		local way = humanoid.MoveDirection
		if way.Magnitude < 0.1 then
			way = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) * 0.6
		end
		root.AssemblyLinearVelocity = Vector3.new(way.X * GLIDE.Speed, -GLIDE.Fall, way.Z * GLIDE.Speed)
	end
end)
-- every few seconds the own pets jump and throw their gold into the air
function Scene.FarmGold(amount)
	if Scene.Theme or Scene.Settings.ReducedEffects then
		return
	end
	local mine = {}
	for _, data in pets do
		if data.Marker:GetAttribute("Owner") == player.UserId then
			table.insert(mine, data)
		end
	end
	for _, data in mine do
		data.Jump = os.clock()
		local at = data.Marker.Position + Vector3.new(0, 3, 0)
		debris(at, C(255, 204, 50), 4, 13, 0.55)
		local anchor = Instance.new("Attachment")
		anchor.Parent = Workspace.Terrain
		anchor.WorldPosition = at
		label(anchor, `+{math.max(1, math.floor(amount / #mine + 0.5))}`, UDim2.fromScale(3.4, 2), Vector3.zero, C(255, 226, 74))
		TweenService:Create(anchor, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { WorldPosition = at + Vector3.new(0, 3, 0) }):Play()
		task.delay(0.9, anchor.Destroy, anchor)
	end
end
function Scene.LevelUp()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		Scene.Sound("LevelUp")
		wave(root.Position - Vector3.new(0, 2.6, 0), 26, C(255, 226, 74))
		star(root.Position, 12, C(255, 226, 74))
		if not Scene.Settings.ReducedEffects then
			local floor = root.Position - Vector3.new(0, 2.8, 0)
			Anime.Impact(C(255, 226, 74), 0.7)
			Anime.Punch(12)
			Anime.Pillar(floor, 2.6, 50, C(255, 214, 70), 1)
			Anime.Swirl(floor, 6, 12, { C(255, 214, 60), C(255, 150, 40), C(255, 240, 150) }, 3, 1.3, 1.6)
			Anime.Crack(floor, 9, C(255, 190, 50), 8, 1.7)
			Anime.Sparks(floor, C(255, 200, 70), 24, 20)
			Anime.Circle(function()
				return CFrame.new(floor)
			end, 7, C(255, 200, 60), 1.3)
			for i = 0, 2 do
				Anime.Ring(CFrame.new(floor + Vector3.new(0, 0.3 + i * 2.2, 0)), 1.5, 15 - i * 3, C(255, 226, 74), 0.55, 0.8, i * 0.1)
			end
		end
		for _, color in { C(255, 84, 120), C(72, 208, 62), C(64, 180, 255), C(255, 200, 48) } do
			debris(root.Position, color, 9, 22, 0.5)
		end
	end
end

-- Visible sword / staff attack on top of the normal Roblox animation: shoulders, waist and, for the spin, the whole body.
local JOINTS = { RightUpperArm = "RightShoulder", LeftUpperArm = "LeftShoulder", UpperTorso = "Waist", LowerTorso = "Root", RightUpperLeg = "RightHip", LeftUpperLeg = "LeftHip", RightLowerLeg = "RightKnee", LeftLowerLeg = "LeftKnee" }
local function jointOf(character, limb)
	local part = character:FindFirstChild(limb)
	local joint = part and (part:FindFirstChild(JOINTS[limb]) or part:FindFirstChildWhichIsA("Motor6D"))
	if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
		return joint
	end
	return nil
end
-- Key frames like in a cartoon: swing back, explode forward, hold the picture for a moment, relax.
-- { time, way to get there, right arm, left arm, waist, body position, body turn, { right hip, left hip, right knee, left knee } }
local N0 = Vector3.zero
local A3 = Vector3.new
local START = { 0, "soft", N0, N0, N0, N0, N0, { 0, 0, 0, 0 } }
local function finish(turn)
	return { 1, "soft", N0, N0, N0, N0, turn or N0, { 0, 0, 0, 0 } }
end
local MOVES = {
	Sword = {
		{ -- from the right shoulder down, with a big step
			START,
			{ 0.22, "out", A3(2.9, 0, 0.9), A3(0.9, 0, -0.5), A3(0.2, -0.95, 0), A3(0, 0.1, 0.35), A3(0.08, -0.35, 0), { -0.35, 0.5, -0.5, -0.6 } },
			{ 0.38, "snap", A3(0.35, 0, -1.25), A3(-0.9, 0, -0.7), A3(-0.4, 0.95, 0), A3(0, -0.35, -0.9), A3(-0.18, 0.4, 0), { -0.7, 0.9, -0.35, -0.85 } },
			{ 0.66, "line", A3(0.25, 0, -1.4), A3(-1, 0, -0.8), A3(-0.45, 1.05, 0), A3(0, -0.4, -1), A3(-0.2, 0.45, 0), { -0.75, 0.95, -0.35, -0.9 } },
			finish(),
		},
		{ -- from the left up, standing tall
			START,
			{ 0.2, "out", A3(0.3, 0, -1.5), A3(0.5, 0, -0.9), A3(-0.3, 1.05, 0), A3(0, -0.45, -0.3), A3(-0.15, 0.4, 0), { -0.5, 0.8, -0.5, -0.9 } },
			{ 0.36, "snap", A3(2.6, 0, 1.1), A3(0.2, 0, -1.3), A3(0.3, -0.85, 0), A3(0, 0.3, -0.9), A3(0.1, -0.4, 0), { 0.6, -0.6, -0.7, -0.3 } },
			{ 0.64, "line", A3(2.75, 0, 1.25), A3(0.15, 0, -1.4), A3(0.35, -0.95, 0), A3(0, 0.35, -1), A3(0.12, -0.45, 0), { 0.65, -0.65, -0.75, -0.3 } },
			finish(),
		},
		{ -- jump, somersault, both hands smash the sword into the floor
			START,
			{ 0.14, "out", A3(-0.7, 0, 0.4), A3(-0.7, 0, -0.4), A3(-0.5, 0, 0), A3(0, -0.7, 0.2), N0, { 0.9, 0.9, -1.6, -1.6 } },
			{ 0.44, "out", A3(3, 0, -0.15), A3(3, 0, 0.15), A3(0.35, 0, 0), A3(0, 3.4, -0.4), A3(-4.6, 0, 0), { 1.2, 1.2, -1.8, -1.8 } },
			{ 0.54, "snap", A3(0.7, 0, -0.25), A3(0.7, 0, 0.25), A3(-0.55, 0, 0), A3(0, -0.8, -1), A3(-math.pi * 2, 0, 0), { 1.1, -0.5, -1.3, -0.7 } },
			{ 0.8, "line", A3(0.65, 0, -0.25), A3(0.65, 0, 0.25), A3(-0.6, 0, 0), A3(0, -0.85, -1), A3(-math.pi * 2, 0, 0), { 1.1, -0.5, -1.35, -0.7 } },
			finish(A3(-math.pi * 2, 0, 0)),
		},
	},
	Staff = {
		{ -- throw it forward
			START,
			{ 0.24, "out", A3(2.6, 0, 0.5), A3(1.2, 0, -0.9), A3(0.3, -0.6, 0), A3(0, 0.15, 0.4), A3(0.12, -0.25, 0), { -0.3, 0.4, -0.5, -0.4 } },
			{ 0.38, "snap", A3(1.55, 0, -0.15), A3(-0.6, 0, -0.7), A3(-0.3, 0.6, 0), A3(0, -0.25, -0.8), A3(-0.12, 0.3, 0), { -0.6, 0.75, -0.3, -0.7 } },
			{ 0.68, "line", A3(1.5, 0, -0.2), A3(-0.7, 0, -0.8), A3(-0.35, 0.68, 0), A3(0, -0.3, -0.9), A3(-0.14, 0.35, 0), { -0.65, 0.8, -0.3, -0.75 } },
			finish(),
		},
		{ -- from the other side
			START,
			{ 0.22, "out", A3(1.2, 0, -1.3), A3(0.9, 0, -0.9), A3(0, 0.95, 0), A3(0, -0.2, 0.2), A3(0, 0.35, 0), { 0.3, -0.4, -0.5, -0.3 } },
			{ 0.38, "snap", A3(1.7, 0, 0.55), A3(0.4, 0, -1.4), A3(0.05, -0.7, 0), A3(0, 0.1, -0.7), A3(0, -0.3, 0), { 0.6, -0.5, -0.6, -0.3 } },
			{ 0.68, "line", A3(1.7, 0, 0.65), A3(0.35, 0, -1.5), A3(0.05, -0.78, 0), A3(0, 0.12, -0.75), A3(0, -0.34, 0), { 0.6, -0.5, -0.6, -0.3 } },
			finish(),
		},
		{ -- float up, then everything at once
			START,
			{ 0.3, "out", A3(3, 0, 0.3), A3(2.6, 0, -0.6), A3(0.35, 0, 0), A3(0, 2.3, 0.3), A3(0.2, 0, 0), { 0.3, -0.4, -0.9, -0.5 } },
			{ 0.42, "snap", A3(1.6, 0, 0), A3(1.5, 0, 0), A3(-0.35, 0, 0), A3(0, 1.9, -0.6), A3(-0.25, 0, 0), { -0.5, -0.8, -0.4, -0.8 } },
			{ 0.72, "line", A3(1.55, 0, 0), A3(1.45, 0, 0), A3(-0.4, 0, 0), A3(0, 1.5, -0.7), A3(-0.28, 0, 0), { -0.5, -0.8, -0.4, -0.8 } },
			finish(),
		},
	},
}
local EASE = {
	soft = function(k) return k * k * (3 - 2 * k) end,
	out = function(k) return 1 - (1 - k) ^ 3 end,
	snap = function(k) return 1 - 2 ^ (-9 * k) * (1 - k) end,
	line = function(k) return k end,
}
-- k from 0 to 1: right arm, left arm, waist, body, { hips and knees }
function Scene.AttackPose(kind, step, k)
	local keys = MOVES[kind][step]
	local i = 1
	while i < #keys - 1 and k >= keys[i + 1][1] do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local f = EASE[b[2]](math.clamp((k - a[1]) / (b[1] - a[1]), 0, 1))
	local function turn(n)
		local v = a[n]:Lerp(b[n], f)
		return CFrame.Angles(v.X, v.Y, v.Z)
	end
	local legs = {}
	for n = 1, 4 do
		legs[n] = CFrame.Angles(a[8][n] + (b[8][n] - a[8][n]) * f, 0, 0)
	end
	return turn(3), turn(4), turn(5), CFrame.new(a[6]:Lerp(b[6], f)) * turn(7), legs
end
Scene.AttackSeconds = 0.56
RunService.PreSimulation:Connect(function()
	local t = os.clock()
	for userId, swing in swings do
		local k = (t - swing.At) / Scene.AttackSeconds
		local who = Players:GetPlayerByUserId(userId)
		if not who or not who.Character then
			swings[userId] = nil
			continue
		elseif k >= 1 then -- the entry stays a moment, so that the next hit knows its number
			swings[userId] = if k < 5 then swing else nil
			continue
		end
		local right, left, waist, whole, legs = Scene.AttackPose(swing.Kind, swing.Step, k)
		local root = who.Character:FindFirstChild("HumanoidRootPart")
		local speed = if root then root.AssemblyLinearVelocity else Vector3.zero
		local still = Vector3.new(speed.X, 0, speed.Z).Magnitude < 3 -- while running, the legs keep running
		for limb, frame in { RightUpperArm = right, LeftUpperArm = left, UpperTorso = waist, LowerTorso = whole, RightUpperLeg = legs[1], LeftUpperLeg = legs[2], RightLowerLeg = legs[3], LeftLowerLeg = legs[4] } do
			local joint = jointOf(who.Character, limb)
			if joint and (still or swing.Step == 3 or string.find(limb, "Arm") or limb == "UpperTorso") then
				joint.Transform = frame
			end
		end
	end
end)

-------------------------------------------------------------- tutorial arrow
-- A big bouncing arrow and a column of light over the goal, and a row of arrows on the floor.
local guide = nil
function Scene.PointTo(target)
	goalPart = target
end
function Scene.NearestEnemy()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local best, near = nil, math.huge
	for each, data in enemies do
		local far = if root and not data.Defeated then (each.Position - root.Position).Magnitude else math.huge
		if far < near then
			best, near = each, far
		end
	end
	return best
end
local function guidePart(size, color, round)
	local p = Instance.new("Part")
	p.Name = "Guide"
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Neon
	if round then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = AWAY
	p.Parent = folder
	return p
end
local STEPS = 14
local function moveGuide(t)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local show = goalPart ~= nil and goalPart.Parent ~= nil and root ~= nil
	if not guide then
		if not show then
			return
		end
		guide = { Parts = {}, Frames = {}, On = false }
		guide.Arrow = Instance.new("Model")
		guide.Arrow.Name = "GuideArrow"
		guide.Arrow.Parent = folder
		local glow = Instance.new("Highlight") -- can be seen through houses
		glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		glow.FillColor = C(255, 214, 40)
		glow.FillTransparency = 0.1
		glow.OutlineColor = C(20, 15, 34)
		glow.Parent = guide.Arrow
		for k = 1, 9 do -- arrow pointing down: a stick and a round tip
			table.insert(guide.Parts, guidePart(if k <= 2 then Vector3.new(2, 2.2, 2.2) else Vector3.new(0.6, 6 - (k - 3) * 0.95, 6 - (k - 3) * 0.95), C(255, 214, 40), true))
			guide.Parts[k].Parent = guide.Arrow
		end
		for _ = 1, STEPS * 2 do
			table.insert(guide.Parts, guidePart(Vector3.new(1.2, 0.3, 3.4), C(255, 200, 20)))
		end
		local light = guidePart(Vector3.new(120, 5, 5), C(255, 226, 90), true) -- tall column of light over the goal
		light.Transparency = 0.65
		table.insert(guide.Parts, light)
	end
	if not show then
		if guide.On then
			guide.On = false
			for i in guide.Parts do
				guide.Frames[i] = AWAY
			end
			Workspace:BulkMoveTo(guide.Parts, guide.Frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		return
	end
	guide.On = true
	local goal, from = goalPart.Position, root.Position
	local way = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	local far = way.Magnitude
	local top = goal + Vector3.new(0, goalPart.Size.Y / 2 + 7 + math.sin(t * 5) * 1.1, 0)
	local upright = CFrame.Angles(0, t * 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	for k = 1, 9 do
		guide.Frames[k] = CFrame.new(top + Vector3.new(0, if k <= 2 then 1.1 + (k - 1) * 2 else -(k - 3) * 0.6, 0)) * upright
	end
	guide.Frames[#guide.Parts] = CFrame.new(goal + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	-- arrows run from the feet to the goal
	local forward = if far > 0.1 then way.Unit else Vector3.new(0, 0, -1)
	local floor = from.Y - 2.35
	local gap = 5
	for k = 1, STEPS do
		local along = 3 + (k - 1) * gap + t * 9 % gap
		local i = 9 + k * 2
		if along > far - 3 then
			guide.Frames[i - 1], guide.Frames[i] = AWAY, AWAY
		else
			local spot = CFrame.lookAt(Vector3.new(from.X, floor, from.Z) + forward * along, Vector3.new(from.X, floor, from.Z) + forward * (along + 1))
			guide.Frames[i - 1] = spot * CFrame.new(-1.05, 0, 0) * CFrame.Angles(0, math.rad(-42), 0)
			guide.Frames[i] = spot * CFrame.new(1.05, 0, 0) * CFrame.Angles(0, math.rad(42), 0)
		end
	end
	Workspace:BulkMoveTo(guide.Parts, guide.Frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-------------------------------------------------------------- start
local function watch(container, add, remove)
	container.ChildAdded:Connect(add)
	container.ChildRemoved:Connect(remove)
	for _, child in container:GetChildren() do
		task.spawn(add, child)
	end
end
function Scene.Start()
	RunService.RenderStepped:Connect(function(dt) -- first of all: these must work even if something else is late or broken
		local t = os.clock()
		safe("guide", moveGuide, t)
		safe("jump pad", bounce, t)
		safe("music", fadeMusic, dt)
	end)
	local hub = waitForHub()
	safe("people and signs", collectSpinning, hub)
	local nextStep, nextSpark, lastStep, portals = 0, 0, Vector3.zero, {}
	for _, each in hub.Portals:GetChildren() do
		table.insert(portals, each:FindFirstChild("Surface"))
	end
	for _, top in hub.Bouncers:GetChildren() do
		if top:GetAttribute("Bounce") then
			table.insert(bouncers, top)
		end
	end
	watch(Workspace:WaitForChild("FarmPets"), addPet, removePet)
	watch(Workspace:WaitForChild("ActiveDungeons"), function(arena)
		local list = arena:WaitForChild("Enemies", 20)
		if list then
			watch(list, addEnemy, removeEnemy)
			arena.ChildAdded:Connect(function(child)
				if child.Name == "SlamMarker" then
					pulseMarker(child)
				end
			end)
			arena.ChildRemoved:Connect(function(child)
				if child.Name == "SlamMarker" then
					strike(child)
				end
			end)
			arena.Destroying:Connect(function()
				for _, child in list:GetChildren() do
					removeEnemy(child)
				end
			end)
		end
	end, function() end)
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		safe("signs", spin, t)
		safe("people", moveKeepers, t)
		for _, data in enemies do
			safe("enemy", animateEnemy, data, t, dt)
		end
		local camera = Workspace.CurrentCamera.CFrame.Position
		for _, data in eggs do
			if (data.Marker.Position - camera).Magnitude < 160 then
				safe("egg", animateEgg, data, t)
			end
		end
		for _, data in pets do
			if (data.Marker.Position - camera).Magnitude < 160 then
				animatePet(data, t)
				if data.Sparkle and t >= data.NextSparkle then
					data.NextSparkle = t + 1.2 + math.random()
					burst(data.Marker.Position + Vector3.new(0, 2, 0), C(255, 236, 150), 3)
				end
			end
		end
		safe("companions", updateCompanions, t, dt)
		safe("cubes", moveBits, dt)
		safe("shake", shakeCamera, dt)
		safe("floor", carpet)
		-- small cubes behind the feet, sparkles from the portals
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and t >= nextStep then
			nextStep = t + 0.15
			local way = root.Position - lastStep
			if Vector3.new(way.X, 0, way.Z).Magnitude > 1.2 and math.abs(way.Y) < 0.4 and way.Magnitude < 20 then
				debris(root.Position - Vector3.new(0, 2.7, 0), if Scene.Theme then C(255, 255, 255) else C(170, 236, 130), 1, 5, 0.45)
			end
			lastStep = root.Position
		end
		if t >= nextSpark and not Scene.Theme and portals[1] then
			nextSpark = t + 0.2
			local surface = portals[math.random(#portals)]
			if (surface.Position - camera).Magnitude < 130 then
				burst(surface.Position - Vector3.new(0, 3, 0), surface.Color, 2)
			end
		end
	end)
	task.spawn(function()
		while true do
			Scene.Sky()
			for _, who in Players:GetPlayers() do -- Name Tag Effect pass
				local head = who.Character and who.Character:FindFirstChild("Head")
				local tag = head and head:FindFirstChild("PlayerTag")
				if tag and tag:GetAttribute("Rainbow") then
					tag.Title.TextColor3 = Color3.fromHSV(os.clock() * 0.1 % 1, 0.5, 1)
				end
			end
			task.wait(0.25)
		end
	end)
end

-------------------------------------------------------------- light, day and night, weather
-- every dungeon has its own light; the hub follows the clock and the weather
local THEMES = {
	Mine = { Clock = 14, Bright = 2.4, Ambient = C(160, 148, 140), Outdoor = C(160, 150, 144), Fog = C(255, 190, 150), Far = 700 },
	Crypt = { Clock = 14, Bright = 2, Ambient = C(160, 140, 190), Outdoor = C(156, 138, 186), Fog = C(150, 110, 226), Far = 620 },
	Ice = { Clock = 13, Bright = 2.3, Ambient = C(146, 160, 180), Outdoor = C(146, 164, 186), Fog = C(206, 236, 255), Far = 700 },
	Fire = { Clock = 14, Bright = 2.1, Ambient = C(180, 140, 140), Outdoor = C(176, 134, 136), Fog = C(255, 140, 90), Far = 560 },
	Celestial = { Clock = 13, Bright = 2.3, Ambient = C(164, 156, 160), Outdoor = C(166, 160, 168), Fog = C(190, 226, 255), Far = 1100 },
	Void = { Clock = 0, Bright = 1.8, Ambient = C(176, 156, 216), Outdoor = C(160, 140, 206), Fog = C(60, 34, 130), Far = 1000 },
	World = { Clock = 14, Bright = 2.4, Ambient = C(150, 150, 150), Outdoor = C(152, 154, 156), Fog = C(180, 226, 255), Far = 900 },
}
local LOOKS = { -- colour, strength of the tint, darker sky
	Rain = { C(150, 168, 200), 0.35, 0.25 }, Snow = { C(214, 232, 255), 0.4, 0.1 }, Storm = { C(120, 124, 160), 0.5, 0.45 }, Meteor = { C(170, 130, 220), 0.45, 0.6 }, Eclipse = { C(230, 150, 110), 0.5, 0.7 },
	Blossom = { C(255, 206, 228), 0.3, 0 }, Sand = { C(236, 200, 140), 0.65, 0.15 }, Rainbow = { C(206, 232, 255), 0.12, 0 }, Aurora = { C(104, 160, 176), 0.5, 0.8 }, Ember = { C(255, 130, 84), 0.5, 0.55 },
}
local mix, shown = 0, nil -- soft fade between two kinds of weather
local cloud, emitter
local FALL = { -- what falls from the sky
	Rain = { Color = C(170, 205, 255), Size = 0.5, Squash = 2.4, Speed = 70, Life = 0.8, Rate = 260 },
	Storm = { Color = C(170, 205, 255), Size = 0.5, Squash = 2.4, Speed = 70, Life = 0.8, Rate = 320 },
	Snow = { Color = C(255, 255, 255), Size = 0.45, Speed = 10, Life = 5, Spread = 20, Rate = 110 },
	Blossom = { Color = C(255, 150, 200), Color2 = C(255, 220, 236), Size = 0.6, Speed = 9, Life = 5, Spread = 30, Rate = 90, Clear = 0.1, Wind = Vector3.new(1.5, 0, 0.5) },
	Sand = { Color = C(240, 204, 140), Size = 0.8, Squash = -1, Speed = 24, Life = 1.8, Spread = 25, Rate = 230, Clear = 0.45, Wind = Vector3.new(22, 0, 6) },
	Rainbow = { Color = C(255, 244, 170), Size = 0.35, Speed = 8, Life = 5, Spread = 30, Rate = 30, Glow = 1 },
	Aurora = { Color = C(120, 255, 210), Color2 = C(200, 140, 255), Size = 0.35, Speed = 7, Life = 5, Spread = 30, Rate = 40, Glow = 1 },
	Ember = { Color = C(255, 220, 90), Color2 = C(255, 60, 20), Size = 0.6, Squash = 1, Speed = 26, Life = 1.7, Spread = 12, Rate = 130, Glow = 1, Clear = 0.1 },
}
local function rainfall(kind)
	if not cloud then
		cloud = Instance.new("Part")
		cloud.Name = "WeatherCloud"
		cloud.Size = Vector3.new(90, 1, 90)
		cloud.Transparency = 1
		cloud.Anchored = true
		cloud.CanCollide = false
		cloud.CanQuery = false
		cloud.CanTouch = false
		emitter = Instance.new("ParticleEmitter")
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Rate = 0
		emitter.Parent = cloud
		cloud.Parent = folder
	end
	local fall = FALL[kind or ""]
	if fall then
		emitter.Color = ColorSequence.new(fall.Color, fall.Color2 or fall.Color)
		emitter.Size = NumberSequence.new(fall.Size)
		emitter.Squash = NumberSequence.new(fall.Squash or 0)
		emitter.Speed = NumberRange.new(fall.Speed * 0.85, fall.Speed)
		emitter.Lifetime = NumberRange.new(fall.Life)
		emitter.LightEmission = fall.Glow or 0
		emitter.Acceleration = fall.Wind or Vector3.zero
		emitter.Transparency = NumberSequence.new(fall.Clear or 0.35)
		emitter.SpreadAngle = Vector2.new(fall.Spread or 0, fall.Spread or 0)
		emitter.Rate = fall.Rate * mix * (if Scene.Settings.ReducedEffects then 0.3 else 1)
		cloud.CFrame = CFrame.new(Workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 34, 0) - (fall.Wind or Vector3.zero) * fall.Life)
	else
		emitter.Rate = 0
	end
end
-- big things in the sky behind the village: a rainbow, or green and purple northern lights
local signs = {}
local function skyPart(list, size, cf, color, clear)
	local p = Instance.new("Part")
	p.Name = "SkySign"
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = Enum.Material.Neon
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	table.insert(list, { Part = p, Clear = clear })
end
local MAKE = {
	Rainbow = function(list)
		for i, color in { C(255, 84, 100), C(255, 160, 50), C(255, 226, 74), C(96, 220, 90), C(64, 180, 255), C(176, 96, 255) } do
			local radius = 232 - i * 8
			for k = 0, 23 do
				local a = math.rad((k + 0.5) * 7.5)
				skyPart(list, Vector3.new(radius * 0.133, 8, 1), CFrame.new(math.cos(a) * radius, 20 + math.sin(a) * radius, -330) * CFrame.Angles(0, 0, a + math.pi / 2), color, 0.3)
			end
		end
	end,
	Aurora = function(list)
		for band, color in { C(70, 240, 180), C(96, 200, 255), C(190, 110, 255) } do
			for k = -20, 20 do
				local a = k * 0.34 + band * 1.7
				local turn = math.atan(math.cos(a) * 30 * 0.34 / 15)
				local high = 50 + math.sin(k * 0.7 + band) * 14
				skyPart(list, Vector3.new(15.5 / math.cos(turn), high, 1), CFrame.new(k * 15, 118 + band * 20 + high / 2, -310 + band * 30 + math.sin(a) * 30) * CFrame.Angles(0, -turn, 0), color, 0.55)
			end
		end
	end,
}
local function skySigns(kind)
	for name, make in MAKE do
		local on = name == kind and mix > 0
		if on and not signs[name] then
			signs[name] = {}
			make(signs[name])
		end
		if signs[name] and not on then
			for _, each in signs[name] do
				each.Part:Destroy()
			end
			signs[name] = nil
		elseif on then
			for i, each in signs[name] do
				local wave = if name == "Aurora" then math.sin(os.clock() * 0.9 + i * 0.5) * 0.14 else 0
				each.Part.Transparency = 1 - (1 - each.Clear + wave) * mix
			end
		end
	end
end
local nextMeteor = 0
local function meteor()
	if os.clock() < nextMeteor then
		return
	end
	nextMeteor = os.clock() + (if Scene.Settings.ReducedEffects then 6 else 1.6)
	local p = Instance.new("Part")
	p.Size = Vector3.new(1.6, 1.6, 9)
	p.Color = C(255, 190, 120)
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	local start = Vector3.new(math.random(-260, 200), 190, math.random(-420, -200))
	local goal = start + Vector3.new(140, -120, 40)
	p.CFrame = CFrame.lookAt(start, goal)
	p.Parent = folder
	TweenService:Create(p, TweenInfo.new(2.4, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(goal, goal + (goal - start)), Transparency = 1 }):Play()
	task.delay(2.4, p.Destroy, p)
end
local BLACK = C(10, 6, 24)
Scene.CaveLight = 0.66 -- 1 = as bright as before, smaller = darker
Scene.FinaleEnd = -9
function Scene.After(fn, ...) -- rewards and windows wait until the film of a finished boss is over
	local all = table.pack(...)
	task.delay(0.12, function()
		task.delay(math.max(0, Scene.FinaleEnd - os.clock()), fn, table.unpack(all, 1, all.n))
	end)
end
Scene.Dark = 0 -- 1 = the cave is almost black (only for a moment, when a boss is finished)
Scene.OnCave = function(_theme, _color) end -- set by Main: the shining floor
function Scene.Sky()
	local now = Workspace:GetServerTimeNow()
	local theme = THEMES[Scene.Theme or ""]
	if theme then
		-- caves are darker than the village; crystals, torches and lava shine much better that way
		local light = Scene.CaveLight * (1 - 0.88 * Scene.Dark)
		Lighting.ClockTime, Lighting.Brightness = theme.Clock, theme.Bright * light
		Lighting.Ambient, Lighting.OutdoorAmbient = BLACK:Lerp(theme.Ambient, light), BLACK:Lerp(theme.Outdoor, light)
		Lighting.FogColor, Lighting.FogEnd = BLACK:Lerp(theme.Fog, light):Lerp(C(120, 44, 14), Scene.Dark * 0.5), theme.Far
		rainfall(nil)
		skySigns(nil)
		Scene.OnCave(Scene.Theme, theme.Fog)
		return
	end
	Scene.OnCave(nil)
	-- 270 s day, 30 s evening (warm light, never really dark), same clock as the server's egg timers
	local cycle = Balance.DaySeconds + Balance.NightSeconds
	local p = now % cycle
	local target = if Formulas.IsNight(p) then 0 else 1
	local edge = math.min(math.abs(p - Balance.DaySeconds), p, cycle - p) / 6 -- 6 s soft fade
	local day = if edge < 1 then (if target == 1 then 0.5 + edge / 2 else 0.5 - edge / 2) else target
	local weather = Weather.At(now)
	if weather ~= shown then
		mix -= 0.08
		if mix <= 0 then
			mix, shown = 0, weather
		end
	else
		mix = math.min(1, mix + 0.06)
	end
	local look = LOOKS[shown or ""]
	local strength = if look then look[2] * mix else 0
	local tint = if look then look[1] else C(255, 255, 255)
	Lighting.ClockTime = 17.5 - 4 * day * (if look then 1 - look[3] * mix * 0.9 else 1)
	Lighting.Brightness = (1.9 + 0.7 * day) * (1 - strength * 0.5)
	Lighting.Ambient = C(142, 128, 150):Lerp(C(146, 142, 146), day):Lerp(tint, strength * 0.4)
	Lighting.OutdoorAmbient = C(146, 128, 150):Lerp(C(152, 152, 158), day):Lerp(tint, strength * 0.4)
	Lighting.FogColor = C(255, 206, 190):Lerp(C(190, 216, 244), day):Lerp(tint, strength)
	Lighting.FogEnd = 1600 - 900 * strength
	rainfall(shown)
	skySigns(shown)
	if shown == "Meteor" and mix > 0.5 then
		meteor()
	end
end

-- the Lucky Wheel in the village turns until the prize is under the red pointer; the camera looks at it
local wheelAngle, wheelParts = 0, nil
function Scene.TurnWheel(index, count, seconds, done)
	local hub = Workspace:FindFirstChild("WorldHub")
	local wheel = hub and hub:FindFirstChild("LuckyWheel")
	local middle = wheel and wheel:FindFirstChild("Hub")
	if not middle then
		done()
		return
	end
	if not wheelParts then
		wheelParts = { Parts = {}, Offsets = {}, Lights = {}, Pointer = wheel:FindFirstChild("Pointer") }
		wheelParts.Rest = wheelParts.Pointer and wheelParts.Pointer.CFrame
		for _, each in wheel:GetChildren() do
			if each.Name == "Slice" or each.Name == "Light" or each.Name == "Prize" then
				table.insert(wheelParts.Parts, each)
				if each.Name == "Light" then
					table.insert(wheelParts.Lights, each)
				end
				table.insert(wheelParts.Offsets, middle.CFrame:ToObjectSpace(each.CFrame))
			end
		end
	end
	local from = wheelAngle % 360
	local part = 360 / count
	local goal = 360 * 6 - (index - 0.5) * part + (math.random() - 0.5) * part * 0.6
	local function turn(angle)
		wheelAngle = angle
		local frames, now = {}, middle.CFrame * CFrame.Angles(0, 0, math.rad(angle))
		for i, offset in wheelParts.Offsets do
			frames[i] = now * offset
		end
		Workspace:BulkMoveTo(wheelParts.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if seconds <= 0 then
		turn(goal)
		done()
		return
	end
	local camera = Workspace.CurrentCamera
	local was = camera.CFrame
	local view = CFrame.lookAt((middle.CFrame * CFrame.new(0, 1, -21)).Position, (middle.CFrame * CFrame.new(0, 1, 0)).Position)
	camera.CameraType = Enum.CameraType.Scriptable
	local start, last, loop = os.clock(), 0, nil
	loop = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) / seconds
		if t >= 1.1 or Scene.Theme then
			loop:Disconnect()
			turn(goal)
			for _, lamp in wheelParts.Lights do
				lamp.Color = C(255, 255, 255)
			end
			if wheelParts.Pointer then
				wheelParts.Pointer.CFrame = wheelParts.Rest
			end
			camera.CameraType = Enum.CameraType.Custom
			if not Scene.Theme then
				local out = (middle.CFrame * CFrame.new(0, 4, -1.5)).Position
				star(out, 16, C(255, 226, 74))
				Anime.Impact(C(255, 226, 74), 0.8)
				Anime.Punch(-12)
				Anime.Needles(out, 15, C(255, 226, 74), 22, 0.45)
				for i = 0, 2 do -- rings that stand up like the wheel
					Anime.Ring(middle.CFrame * CFrame.new(0, 0, -1) * CFrame.Angles(math.pi / 2, 0, 0), 6, 14 + i * 6, Color3.fromHSV(i / 3, 0.6, 1), 0.6, 1, i * 0.09)
				end
				shakeBy(1)
				for _, color in { C(255, 84, 120), C(72, 208, 62), C(64, 180, 255), C(255, 200, 48) } do
					debris(out, color, 9, 20, 0.5)
				end
			end
			done()
			return
		end
		Anime.Focus()
		Anime.Bars()
		if t > 0.09 and t < 1 then -- wind while it is fast, then tension
			Anime.Lines(if t < 0.5 then 0.75 * (1 - t) else math.max(0, t - 0.8) * 2, C(255, 226, 120), 0.5)
			Anime.Fov(if t < 0.5 then 12 * (1 - t * 2) else 0)
		end
		local near = math.clamp((t - 0.55) / 0.4, 0, 1) -- closer and closer to the pointer at the end
		camera.CFrame = was:Lerp(view * CFrame.new(0, 2.6 * near, -7 * near), math.min(1, t * 8)) * jitter()
		local angle
		if t < 0.09 then -- first a little back
			angle = from - 24 * math.sin(t / 0.09 * math.pi / 2)
		else
			angle = from - 24 + (goal - from + 24) * (1 - (1 - math.min(1, (t - 0.09) / 0.91)) ^ 4)
		end
		local step = math.floor((os.clock() - start) * 14)
		for i, lamp in wheelParts.Lights do
			lamp.Color = if t >= 1 then (if step % 2 == 0 then C(255, 255, 255) else C(255, 200, 40)) elseif (i + step) % 3 == 0 then C(255, 255, 255) else C(255, 120, 60)
		end
		if wheelParts.Pointer and t < 1 then -- every step bumps against it
			wheelParts.Pointer.CFrame = wheelParts.Rest * CFrame.Angles(0, 0, (angle % 18 / 18 - 0.5) * 0.35)
		end
		turn(angle)
		local now = math.floor(angle / 18)
		if now ~= last then
			last = now
			Scene.Sound("Click")
		end
	end)
end

-- light column of the Portal Animation pass
function Scene.PortalColumn()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		for i = 1, 5 do
			burst(root.Position + Vector3.new(0, i * 1.6 - 2, 0), C(170, 130, 255), 6)
		end
	end
end

return Scene
