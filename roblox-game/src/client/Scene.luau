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

local Scene = {}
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

-------------------------------------------------------------- enemies
local enemies = {}
local function addEnemy(root)
	if enemies[root] or not root:GetAttribute("EnemyId") then
		return
	end
	local radius = root:GetAttribute("Radius")
	local visual = Visuals.Create(root:GetAttribute("EnemyId"), folder)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(math.max(4, radius * 2.2), 1.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, radius * 2.1 + 2, 0)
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
	TweenService:Create(marker, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Transparency = 0.15 }):Play()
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

-------------------------------------------------------------- farm pets
local pets = {}
local function addPet(marker)
	local info = Pets.ById[marker:GetAttribute("PetId") or ""]
	if pets[marker] or not info then
		return
	end
	local owner = Players:GetPlayerByUserId(marker:GetAttribute("Owner") or 0)
	label(marker, `{info.Name}\n{info.Rarity} - {info.GoldPerSecond} gold/s{if owner then "\n" .. owner.DisplayName else ""}`, UDim2.fromScale(7, 2.6), Vector3.new(0, 5, 0), if info.Rarity == "Secret" then Color3.new(1, 1, 1) else Balance.RarityColor[info.Rarity]).MaxDistance = 40
	pets[marker] = { Marker = marker, Visual = Visuals.Create(info.Id, folder), Phase = marker.Position.X * 0.7 + marker.Position.Z, Frame = nil }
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
		if data.Kind == "Staff" and hand and data.Target then
			local bolt = Instance.new("Part")
			bolt.Shape = Enum.PartType.Ball
			bolt.Size = Vector3.one * 1.3
			bolt.Color = C(150, 120, 255)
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
		anchor.Parent = Workspace.Terrain
		anchor.WorldPosition = data.Position + Vector3.new(math.random() * 2 - 1, data.Radius * 2, 0)
		label(anchor, tostring(data.Amount), UDim2.fromScale(3, 2), Vector3.zero, C(255, 236, 120))
		TweenService:Create(anchor, TweenInfo.new(0.7), { WorldPosition = anchor.WorldPosition + Vector3.new(0, 3, 0) }):Play()
		task.delay(0.7, anchor.Destroy, anchor)
	elseif kind == "Drop" then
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
			arena.Destroying:Connect(function()
				for _, child in list:GetChildren() do
					removeEnemy(child)
				end
			end)
		end
	end, function() end)
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for _, data in enemies do
			animateEnemy(data, t, dt)
		end
		local camera = Workspace.CurrentCamera.CFrame.Position
		for _, data in pets do
			if (data.Marker.Position - camera).Magnitude < 160 then
				animatePet(data, t)
			end
		end
	end)
	-- 270 s day, 30 s night, same clock as the server's egg timers
	local cycle = Balance.DaySeconds + Balance.NightSeconds
	local function sky()
		local p = Workspace:GetServerTimeNow() % cycle
		local target = if Formulas.IsNight(p) then 0 else 1
		local edge = math.min(math.abs(p - Balance.DaySeconds), p, cycle - p) / 6 -- 6 s soft fade
		local day = if edge < 1 then (if target == 1 then 0.5 + edge / 2 else 0.5 - edge / 2) else target
		Lighting.ClockTime = 18.6 - 5.1 * day
		Lighting.Brightness = 1 + 1.6 * day
		Lighting.Ambient = C(96, 96, 130):Lerp(C(140, 136, 140), day)
		Lighting.OutdoorAmbient = C(86, 90, 140):Lerp(C(150, 150, 156), day)
	end
	task.spawn(function()
		while true do
			sky()
			task.wait(0.25)
		end
	end)
end

return Scene
