--!nonstrict
-- Everything that moves on screen only: enemies, pets, swings, numbers, day and night, tutorial arrow.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Visuals = require(Shared.Visuals)
local Balance = require(Shared.Config.Balance)
local Gems = require(Shared.Config.Gems)
local Pets = require(Shared.Config.Pets)
local Formulas = require(Shared.Util.Formulas)
local Weather = require(Shared.Config.Weather)
local Sounds = require(Shared.Config.Sounds)
local SoundService = game:GetService("SoundService")

local Scene = { Settings = { ReducedEffects = false, Sound = true, Music = true }, Theme = nil :: string? }
local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "ClientVisuals"
folder.Parent = Workspace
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
	t.Font = Enum.Font.FredokaOne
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
	if not sound then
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
function Scene.Sound(name)
	local sound = Scene.Settings.Sound and soundOf(name)
	if sound then
		sound.TimePosition = 0
		sound:Play()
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
local function collectSpinning()
	for _, model in Workspace:WaitForChild("WorldHub"):GetDescendants() do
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
	name.Font = Enum.Font.FredokaOne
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
	local data = { Root = root, Visual = visual, Frame = root.CFrame, Born = os.clock(), StateAt = os.clock(), State = "Spawn", Radius = radius, MaxHealth = root:GetAttribute("MaxHealth"), Defeated = false, Phase = math.random() * 6 }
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
local function removeEnemy(root)
	local data = enemies[root]
	if data then
		enemies[root] = nil
		data.Visual.Model:Destroy()
		if data.Defeated then
			burst(data.Frame.Position + Vector3.new(0, 1.5, 0), C(110, 240, 140), 10)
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
	for _ = 1, 3 do
		burst(center + Vector3.new(math.random() * 2 - 1, 0.2, math.random() * 2 - 1) * reach, C(255, 150, 90), 4)
	end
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
	local rise = math.min(1, (t - data.Born) / 0.7) -- grows out of the ground
	if data.HitAt and t - data.HitAt < 0.15 then
		squash = 0.25
	end
	Visuals.Pose(data.Visual, data.Frame * CFrame.new(0, lift - (1 - rise) * radius * 3, squash) * CFrame.Angles(lean, 0, 0), pose)
end

-------------------------------------------------------------- farm pets and companions
local function petVisual(id, size, mutation, scale)
	local kind = Weather.ByMutation[mutation or ""]
	return Visuals.Create(id, folder, (Balance.SizeScale[size or "Normal"] or 1) * (scale or 1), if kind then kind.Color else nil)
end
local pets = {}
local function addPet(marker)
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
local swings = {}
function Scene.Feedback(kind, data)
	if kind == "Swing" then
		swings[data.UserId] = { At = os.clock(), Kind = data.Kind }
		local who = Players:GetPlayerByUserId(data.UserId)
		local hand = who and who.Character and who.Character:FindFirstChild("RightHand")
		local root = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		if who == player and root and data.Target then -- look at the target
			local aim = Vector3.new(data.Target.Position.X, root.Position.Y, data.Target.Position.Z)
			if (aim - root.Position).Magnitude > 0.5 then
				root.CFrame = CFrame.lookAt(root.Position, aim)
			end
		end
		if who == player then
			Scene.Sound(if data.Kind == "Staff" then "Staff" else "Swing")
		end
		local worn = who and who.Character and who.Character:FindFirstChild("WeaponVisual")
		local trail = worn and worn:FindFirstChild("SwingTrail")
		local gem = Gems.ById[data.Gem or ""]
		if trail and data.Kind == "Sword" then
			local special = who.Character:GetAttribute("SwordEffect") == true
			trail.Lifetime = if special then 0.4 else 0.18
			trail.Transparency = NumberSequence.new(if special then 0.1 else 0.5, 1)
			trail.Enabled = true
			task.delay(0.36, function()
				trail.Enabled = false
			end)
			if special and hand then
				burst(hand.Position, if gem then gem.Color else C(255, 255, 255), 4)
			end
		end
		if data.Kind == "Staff" and hand and data.Target then
			local bolt = Instance.new("Part")
			bolt.Shape = Enum.PartType.Ball
			bolt.Size = Vector3.one * 1.3
			bolt.Color = if gem then gem.Color else C(150, 120, 255)
			bolt.Material = Enum.Material.Neon
			bolt.Anchored = true
			bolt.CanCollide = false
			bolt.CanQuery = false
			bolt.CFrame = hand.CFrame
			bolt.Parent = folder
			local goal = data.Target.Position + Vector3.new(0, 1.5, 0)
			local seconds = math.max(0.05, (goal - hand.Position).Magnitude / Balance.ProjectileSpeed)
			TweenService:Create(bolt, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Position = goal }):Play()
			task.delay(seconds, bolt.Destroy, bolt)
		end
	elseif kind == "Hit" then
		local anchor = Instance.new("Attachment")
		Scene.Sound("Hit")
		anchor.Parent = Workspace.Terrain
		anchor.WorldPosition = data.Position + Vector3.new(math.random() * 2 - 1, (data.Height or 3) * 0.8, 0)
		label(anchor, tostring(data.Amount), UDim2.fromScale(3, 2), Vector3.zero, C(255, 236, 120))
		TweenService:Create(anchor, TweenInfo.new(0.7), { WorldPosition = anchor.WorldPosition + Vector3.new(0, 3, 0) }):Play()
		task.delay(0.7, anchor.Destroy, anchor)
	elseif kind == "Hurt" then
		Scene.Sound("Hurt")
	elseif kind == "Drop" then
		Scene.Sound("Drop")
		for i, id in data.Gems do
			local gem = Gems.ById[id]
			local p = Instance.new("Part")
			p.Size = Vector3.new(0.9, 1.2, 0.9)
			p.Color = gem.Color
			p.Material = Enum.Material.Neon
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CFrame = CFrame.new(data.Position + Vector3.new(0, 2, 0))
			p.Parent = folder
			label(p, `+1 {gem.Name}`, UDim2.fromScale(6, 1.4), Vector3.new(0, 1.6, 0), Balance.RarityColor[gem.Rarity])
			task.spawn(function()
				local start, from = os.clock(), p.Position
				local out = from + Vector3.new(math.cos(i * 1.6) * 3, 1, math.sin(i * 1.6) * 3)
				while os.clock() - start < 1.7 do
					local t = os.clock() - start
					local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					local position = from:Lerp(out, math.min(1, t * 3))
					if t > 1 and root then
						position = out:Lerp(root.Position, math.min(1, (t - 1) / 0.6) ^ 2)
					end
					p.CFrame = CFrame.new(position) * CFrame.Angles(0, t * 5, 0)
					RunService.Heartbeat:Wait()
				end
				p:Destroy()
			end)
		end
	end
end

-- Visible sword / staff swing on top of the normal Roblox animation (only the right shoulder moves).
local function shoulderOf(character)
	local arm = character:FindFirstChild("RightUpperArm")
	local joint = arm and (arm:FindFirstChild("RightShoulder") or arm:FindFirstChildWhichIsA("Motor6D"))
	if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
		return joint
	end
	return nil
end
RunService.PreSimulation:Connect(function()
	local t = os.clock()
	for userId, swing in swings do
		local k = (t - swing.At) / 0.38
		local who = Players:GetPlayerByUserId(userId)
		if k >= 1 or not who or not who.Character then
			swings[userId] = nil
			continue
		end
		local joint = shoulderOf(who.Character)
		if joint then
			if swing.Kind == "Staff" then
				joint.Transform = CFrame.Angles(math.sin(k * math.pi) * 1.5, 0, 0)
			else
				local lift = if k < 0.3 then k / 0.3 else 1 - (k - 0.3) / 0.7
				joint.Transform = CFrame.Angles(0.4 + lift * 2.3, 0, lift * 0.5 - 0.3)
			end
		end
	end
end)

-------------------------------------------------------------- tutorial arrow
local beam, from, to
function Scene.PointTo(target)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if beam and (not target or not root or to.Parent ~= target or from.Parent ~= root) then
		beam:Destroy()
		from:Destroy()
		to:Destroy()
		beam = nil
	end
	if target and root and not beam then
		from, to, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		from.Position = Vector3.new(0, -1.5, 0)
		from.Parent = root
		to.Parent = target
		beam.Attachment0 = from
		beam.Attachment1 = to
		beam.Color = ColorSequence.new(C(255, 226, 90))
		beam.Width0 = 1.6
		beam.Width1 = 0.4
		beam.LightEmission = 0.6
		beam.FaceCamera = true
		beam.Transparency = NumberSequence.new(0.15)
		beam.Parent = root
	end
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
	collectSpinning()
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
		fadeMusic(dt)
		spin(t)
		for _, data in enemies do
			animateEnemy(data, t, dt)
		end
		local camera = Workspace.CurrentCamera.CFrame.Position
		for _, data in pets do
			if (data.Marker.Position - camera).Magnitude < 160 then
				animatePet(data, t)
				if data.Sparkle and t >= data.NextSparkle then
					data.NextSparkle = t + 1.2 + math.random()
					burst(data.Marker.Position + Vector3.new(0, 2, 0), C(255, 236, 150), 3)
				end
			end
		end
		updateCompanions(t, dt)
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
	Mine = { Clock = 14, Bright = 2.3, Ambient = C(156, 142, 132), Outdoor = C(156, 146, 138), Fog = C(150, 104, 78), Far = 520 },
	Crypt = { Clock = 20, Bright = 1.2, Ambient = C(128, 112, 160), Outdoor = C(104, 92, 140), Fog = C(40, 30, 60), Far = 320 },
	Ice = { Clock = 11, Bright = 2.2, Ambient = C(140, 156, 176), Outdoor = C(140, 160, 186), Fog = C(206, 230, 250), Far = 420 },
	Fire = { Clock = 19, Bright = 1.3, Ambient = C(168, 118, 100), Outdoor = C(150, 100, 84), Fog = C(90, 40, 24), Far = 380 },
	Celestial = { Clock = 13, Bright = 2.2, Ambient = C(160, 150, 136), Outdoor = C(166, 158, 146), Fog = C(190, 222, 255), Far = 900 },
	Void = { Clock = 0, Bright = 1, Ambient = C(138, 112, 172), Outdoor = C(112, 90, 150), Fog = C(16, 8, 30), Far = 700 },
	World = { Clock = 17, Bright = 1.7, Ambient = C(130, 140, 164), Outdoor = C(124, 134, 164), Fog = C(70, 90, 120), Far = 600 },
}
local LOOKS = { -- colour, strength of the tint, darker sky
	Rain = { C(150, 168, 200), 0.35, 0.25 }, Snow = { C(214, 232, 255), 0.4, 0.1 }, Storm = { C(120, 124, 160), 0.5, 0.45 }, Meteor = { C(170, 130, 220), 0.45, 0.6 }, Eclipse = { C(230, 150, 110), 0.5, 0.7 },
}
local mix, shown = 0, nil -- soft fade between two kinds of weather
local cloud, emitter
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
	local rain = kind == "Rain" or kind == "Storm"
	if rain or kind == "Snow" then
		emitter.Color = ColorSequence.new(if rain then C(170, 205, 255) else C(255, 255, 255))
		emitter.Size = NumberSequence.new(if rain then 0.5 else 0.45)
		emitter.Squash = NumberSequence.new(if rain then 2.4 else 0)
		emitter.Speed = if rain then NumberRange.new(60, 70) else NumberRange.new(7, 10)
		emitter.Lifetime = if rain then NumberRange.new(0.8) else NumberRange.new(5)
		emitter.Transparency = NumberSequence.new(0.35)
		emitter.SpreadAngle = if rain then Vector2.zero else Vector2.new(20, 20)
		emitter.Rate = (if rain then 260 else 110) * mix * (if Scene.Settings.ReducedEffects then 0.3 else 1)
		cloud.CFrame = CFrame.new(Workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 34, 0))
	else
		emitter.Rate = 0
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
function Scene.Sky()
	local now = Workspace:GetServerTimeNow()
	local theme = THEMES[Scene.Theme or ""]
	if theme then
		Lighting.ClockTime, Lighting.Brightness = theme.Clock, theme.Bright
		Lighting.Ambient, Lighting.OutdoorAmbient = theme.Ambient, theme.Outdoor
		Lighting.FogColor, Lighting.FogEnd = theme.Fog, theme.Far
		rainfall(nil)
		return
	end
	-- 270 s day, 30 s night, same clock as the server's egg timers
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
	Lighting.ClockTime = 18.6 - 5.1 * day * (if look then 1 - look[3] * mix * 0.9 else 1)
	Lighting.Brightness = (1 + 1.6 * day) * (1 - strength * 0.5)
	Lighting.Ambient = C(96, 96, 130):Lerp(C(140, 136, 140), day):Lerp(tint, strength * 0.4)
	Lighting.OutdoorAmbient = C(86, 90, 140):Lerp(C(150, 150, 156), day):Lerp(tint, strength * 0.4)
	Lighting.FogColor = C(190, 210, 235):Lerp(tint, strength)
	Lighting.FogEnd = 1600 - 900 * strength
	rainfall(shown)
	if shown == "Meteor" and mix > 0.5 then
		meteor()
	end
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
