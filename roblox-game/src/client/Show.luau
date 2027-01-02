--!nonstrict
-- The big animations: sucked into the portal, hatching, buying an egg, forging, boss entrance, Server Luck.
-- Only the picture. The server has already decided everything (or decides it right after the portal).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Visuals = require(Shared.Visuals)
local Ui = require(script.Parent:WaitForChild("Ui"))
local Scene = require(script.Parent:WaitForChild("Scene"))

local Show = {}
local Fx = Scene.Fx
local C, O, V = Color3.fromRGB, UDim2.fromOffset, Vector3.new
local WHITE, GOLD = C(255, 255, 255), C(255, 226, 74)
local player = Players.LocalPlayer
local root = Ui.Root
local function calm()
	return Scene.Settings.ReducedEffects == true
end
local function rarityColor(rarity)
	return if rarity == "Secret" then C(70, 50, 110) else Balance.RarityColor[rarity] or WHITE
end
local function back(k) -- 0 to 1, a little too far and back
	k = math.clamp(k, 0, 1) - 1
	return 1 + 2.7 * k ^ 3 + 1.7 * k ^ 2
end
local function soft(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function body()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-------------------------------------------------------------- one animation: runs every frame, always ends, always gives the camera back
local film = nil -- the one that holds the camera
local function run(seconds, step, done)
	local me = { Things = {}, Start = os.clock(), Over = false }
	local theme, loop = Scene.Theme, nil
	function me.Keep(visual) -- deleted at the end
		table.insert(me.Things, visual)
		return visual
	end
	function me.Look(view, quick)
		local camera = Workspace.CurrentCamera
		if film ~= me then
			if film then
				film.Stop()
			end
			film = me
			me.Was = camera.CFrame
			me.LookAt = os.clock()
			camera.CameraType = Enum.CameraType.Scriptable
		end
		camera.CFrame = me.Was:Lerp(view, soft((os.clock() - me.LookAt) / (quick or 0.4))) * Fx.Jitter()
	end
	function me.Stop()
		if me.Over then
			return
		end
		me.Over = true
		loop:Disconnect()
		if film == me then
			film = nil
			Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		end
		for _, each in me.Things do
			if typeof(each) == "table" and each.Model then
				each.Model:Destroy()
			else
				each:Destroy()
			end
		end
		if done then
			done()
		end
	end
	loop = RunService.RenderStepped:Connect(function()
		local t = os.clock() - me.Start
		if t >= seconds or Scene.Theme ~= theme then
			me.Stop()
			return
		end
		local ok, problem = pcall(step, t, me)
		if not ok then
			warn("[LEVEL UP] animation: " .. tostring(problem))
			me.Stop()
		end
	end)
	return me
end
-- true once, when t passes this moment
local function once(me, name, t, at)
	if t >= at and not me[name] then
		me[name] = true
		return true
	end
	return false
end

-------------------------------------------------------------- building blocks
local function piece(parent, shape, color, neon)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = CFrame.new(0, -300, 0)
	p.Parent = parent
	return p
end
local function group()
	local m = Instance.new("Model")
	m.Name = "Show"
	m.Parent = Fx.Folder
	return m
end
-- moves a model built by Visuals, bigger or smaller
local function pose(visual, base, scale)
	visual.Sizes = visual.Sizes or {}
	for i, entry in visual.Entries do
		visual.Sizes[i] = visual.Sizes[i] or entry.Part.Size
		if visual.Scale ~= scale then
			entry.Part.Size = visual.Sizes[i] * math.max(0.02, scale)
		end
		visual.Frames[i] = base * CFrame.new(entry.Offset.Position * scale) * entry.Offset.Rotation
	end
	visual.Scale = scale
	Workspace:BulkMoveTo(visual.Parts, visual.Frames, Enum.BulkMoveMode.FireCFrameChanged)
end
-- a turning whirl. cf: the middle, its Y axis looks out of the portal
local RIM, ARMS, LONG, STREAM = 18, 4, 7, 20
local function whirl()
	local w = { Model = group(), Parts = {}, Frames = {} }
	local function add(shape, neon)
		local p = piece(w.Model, shape, WHITE, neon)
		table.insert(w.Parts, p)
		return p
	end
	local disc, core = add(Enum.PartType.Cylinder, false), add(Enum.PartType.Cylinder, true)
	local rim, arms, stream = {}, {}, {}
	for i = 1, RIM do
		rim[i] = add(Enum.PartType.Block, i % 2 == 0)
	end
	for i = 1, ARMS * LONG do
		arms[i] = add(Enum.PartType.Block, true)
	end
	for i = 1, STREAM do
		stream[i] = add(Enum.PartType.Block, true)
	end
	-- pull: 0 to 1, how strongly things fly in; reach: from how far away
	function w.Set(cf, r, color, t, pull, reach)
		local f, n = w.Frames, 2
		r = math.max(0.05, r)
		disc.Size, disc.Color = V(0.2, r * 2, r * 2), color:Lerp(C(14, 8, 40), 0.72)
		f[1] = cf * CFrame.Angles(0, 0, math.pi / 2)
		local glow = r * (0.42 + 0.08 * math.sin(t * 9))
		core.Size, core.Color = V(0.3, glow, glow), color:Lerp(WHITE, 0.75)
		f[2] = f[1] * CFrame.new(0.1, 0, 0)
		for i, p in rim do
			n += 1
			local bump = 1 + 0.16 * math.sin(t * 8 + i * 1.9)
			p.Size, p.Color = V(r * 0.2, r * 0.22 * bump, r * 0.34), color:Lerp(WHITE, if i % 2 == 0 then 0.45 else 0.05)
			f[n] = cf * CFrame.Angles(0, i / RIM * math.pi * 2 + t * 1.3, 0) * CFrame.new(r, 0, 0)
		end
		for i, p in arms do
			n += 1
			local k = ((i - 1) % LONG + 1) / (LONG + 1)
			p.Size, p.Color = V(r * 0.1, r * 0.06, r * (0.16 + k * 0.3)), color:Lerp(WHITE, 1 - k)
			f[n] = cf * CFrame.Angles(0, (i - 1) // LONG / ARMS * math.pi * 2 - k * 2.6 + t * 6, 0) * CFrame.new(r * k, r * 0.05, 0) * CFrame.Angles(0, 0.45, 0)
		end
		for i, p in stream do
			n += 1
			local k = 1 - (t * 0.9 + i * 0.618) % 1 -- far away to the middle
			local size = if (pull or 0) > 0 then 0.14 + k * 0.3 * pull else 0.02
			p.Size, p.Color = V(size, size, size * 4), color:Lerp(WHITE, i % 4 * 0.25)
			f[n] = cf * CFrame.Angles(0, i * 2.4 + (1 - k) * 5, 0) * CFrame.new(k * (reach or 8), k * k * (reach or 8) * 0.6, 0) * CFrame.Angles(0, 0.5, 0)
		end
		Workspace:BulkMoveTo(w.Parts, f, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return w
end

-------------------------------------------------------------- big words with two dark stripes, like in the cinema
function Show.Title(text, sub, color, seconds)
	local old = root:FindFirstChild("Title")
	if old then
		old:Destroy()
	end
	local cover = Ui.New("Frame", { Name = "Title", Parent = root, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 61 })
	local function slide(what, from, to, wait, hard)
		what.Position = from
		TweenService:Create(what, TweenInfo.new(0.3, if hard then Enum.EasingStyle.Back else Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, wait), { Position = to }):Play()
	end
	local band = Ui.Frame({ Name = "Band", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 200, 0, 116), Rotation = -2, BackgroundColor3 = C(20, 14, 46), BackgroundTransparency = 0.25, ZIndex = 61 })
	local edge = Ui.Frame({ Name = "Edge", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 200, 0, 8), Rotation = -2, BackgroundColor3 = color, ZIndex = 62 })
	local big = Ui.Text({ Name = "Big", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Size = O(1000, 76), Text = text, TextSize = 64, TextColor3 = color:Lerp(WHITE, 0.35), Outline = true, ZIndex = 63 })
	local small = Ui.Text({ Name = "Small", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Size = O(1000, 34), Text = sub, TextSize = 26, Outline = true, ZIndex = 63 })
	slide(band, UDim2.fromScale(-1, 0.8), UDim2.fromScale(0.5, 0.8), 0)
	slide(edge, UDim2.new(2, 0, 0.8, 58), UDim2.new(0.5, 0, 0.8, 58), 0)
	slide(big, UDim2.new(-0.6, 0, 0.8, -14), UDim2.new(0.5, 0, 0.8, -14), 0.08, true)
	slide(small, UDim2.new(1.6, 0, 0.8, 34), UDim2.new(0.5, 0, 0.8, 34), 0.14, true)
	task.delay(seconds or 1.8, cover.Destroy, cover)
end

-------------------------------------------------------------- into the dungeon
-- a tunnel of light over the whole screen. It waits until Show.Land says that we are there.
local tunnel = nil
local function startTunnel(color)
	if tunnel then
		tunnel.Close()
	end
	local cover = Ui.New("Frame", { Name = "Tunnel", Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = color:Lerp(C(10, 6, 34), 0.82), ZIndex = 70 })
	local me = { Start = os.clock(), LandAt = nil }
	local rings, rays = {}, {}
	for i = 1, 9 do
		local line = Ui.Stroke(color, 10)
		rings[i] = { Line = line, Frame = Ui.New("Frame", { Name = "Ring", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 71 }, { Ui.New("UICorner", { CornerRadius = UDim.new(if i % 3 == 0 then 1 else 0.3, 0) }), line }) }
	end
	for i = 1, 26 do
		rays[i] = Ui.Frame({ Name = "Ray", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color:Lerp(WHITE, i % 4 * 0.25), ZIndex = 72 }, { Ui.Corner(6) })
	end
	local light = Ui.Frame({ Name = "Light", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = WHITE, ZIndex = 73 }, { Ui.New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local loop
	function me.Close()
		if tunnel == me then
			tunnel = nil
		end
		loop:Disconnect()
		cover:Destroy()
	end
	local function draw()
		local now = os.clock()
		local t = now - me.Start
		local k = if me.LandAt then (now - me.LandAt) / 0.35 else 0 -- the light at the end comes closer
		if t > 7 or k > 2.2 then
			me.Close()
			return
		end
		local function out(n)
			return math.clamp(n, 0, 1)
		end
		local gone = out(k - 1.2) -- at last everything fades away
		cover.BackgroundTransparency = if k > 1 then 1 else 0
		for i, ring in rings do
			local p = (i / 9 + t * 0.85) % 1
			local size = 50 * 42 ^ p
			ring.Frame.Size = O(size, size)
			ring.Frame.Rotation = t * 130 + i * 24
			ring.Frame.Visible = k <= 1
			ring.Line.Thickness = 3 + p * 30
			ring.Line.Color = color:Lerp(WHITE, 1 - p)
			ring.Line.Transparency = out(1 - p * 5)
		end
		for i, ray in rays do
			local p = (i * 0.618 + t * 1.5) % 1
			local angle, far = i * 2.4 + t * 0.7, 40 * 24 ^ p
			ray.Position = UDim2.new(0.5, math.cos(angle) * far, 0.5, math.sin(angle) * far)
			ray.Rotation = math.deg(angle)
			ray.Size = O(12 + p * 190, 3 + p * 8)
			ray.Visible = k <= 1
		end
		local size = if k > 0 then 60 + 2600 * out(k) ^ 2 else 60 + 14 * math.sin(t * 16)
		light.Size = O(size, size)
		light.BackgroundTransparency = gone
	end
	loop = RunService.RenderStepped:Connect(draw)
	draw()
	tunnel = me
	return me
end
-- we are in the dungeon now (also for friends who were pulled in by the party leader)
function Show.Land(name, sub, color)
	if calm() then
		return
	end
	local me = tunnel or startTunnel(color)
	me.LandAt = math.max(os.clock(), me.Start + 0.9)
	Scene.Sound("Jump")
	task.delay(math.max(0.01, me.LandAt - os.clock() + 0.4), function()
		Scene.Sound("Hatch")
		Fx.Shake(1)
		Show.Title(name, sub, color, 2)
	end)
end
-- The player lifts off, spins faster and faster into the portal. go() asks the server at the end; it returns false if that failed.
function Show.Enter(surface, pad, color, go)
	local me = body()
	local humanoid = me and player.Character:FindFirstChildOfClass("Humanoid")
	if calm() or not me or not surface or not pad or humanoid.Health <= 0 then
		go()
		return
	end
	local out = V(pad.Position.X - surface.Position.X, 0, pad.Position.Z - surface.Position.Z).Unit
	local middle = V(surface.Position.X, math.min(surface.Position.Y, pad.Position.Y + 6.6), surface.Position.Z) + out * 0.6
	local from, turn = me.CFrame, me.CFrame.Rotation
	local gate = CFrame.lookAt(middle, middle + out) * CFrame.Angles(-math.pi / 2, 0, 0)
	local hole = whirl()
	local side = out:Cross(V(0, 1, 0))
	local camera = Workspace.CurrentCamera
	local wide = camera.FieldOfView
	Scene.Sound("Jump", 0.8)
	local SECONDS = 1.7
	local show = run(SECONDS, function(t, this)
		if me.Parent == nil then
			this.Stop()
			return
		end
		local k = t / SECONDS
		local lift, pull = soft(k / 0.45), math.clamp((k - 0.3) / 0.7, 0, 1) ^ 2.2
		hole.Set(gate, 5.6 * back(k / 0.3), color, t * (1 + k * 1.6), 1, 15)
		local angle = (k * k) * 15
		local round = 2.6 * lift * (1 - pull)
		local at = (from.Position + V(0, 3.4 * lift, 0)):Lerp(middle, pull) + (side * math.cos(angle) + V(0, math.sin(angle), 0)) * round
		me.CFrame = CFrame.new(at) * turn * CFrame.Angles(pull * 1.4, k * k * 16, 0)
		me.AssemblyLinearVelocity = Vector3.zero
		-- the camera stands behind the player and then falls into the portal as well
		local far = 19 - 15.5 * pull
		local eye = middle + out * far + side * (5 * (1 - pull)) + V(0, 2.4 * (1 - pull), 0)
		this.Look(CFrame.lookAt(eye, middle) * CFrame.Angles(0, 0, pull * 0.7), 0.35)
		camera.FieldOfView = wide + 32 * pull
		Fx.Shake(0.25 + pull)
		if once(this, "Fast", k, 0.45) then
			Scene.Sound("Jump", 1.3)
		end
	end, function()
		camera.FieldOfView = wide
		if Scene.Theme then -- somebody else was faster (party)
			return
		end
		local cover = startTunnel(color)
		task.spawn(function()
			if not go() then
				cover.Close()
				if me.Parent then
					me.CFrame = from
				end
			end
		end)
	end)
	show.Keep(hole)
end

-------------------------------------------------------------- hatching: the nest opens a portal, the egg is pulled in, the pet comes out
Show.HatchSeconds = 3.2
Show.PopSeconds = 1.1
-- Step(t): egg and portal. Pop(t, petId): the pet jumps out. Close(): camera back.
function Show.Hatch(egg, spot)
	local order = Balance.RarityOrder
	local goal = table.find(order, egg.Id) or 1
	local me = body()
	local out = if me then V(me.Position.X - spot.X, 0, me.Position.Z - spot.Z) else V(0, 0, 1)
	out = if out.Magnitude > 0.5 then out.Unit else V(0, 0, 1)
	local view = CFrame.Angles(0, 0.85, 0):VectorToWorldSpace(out)
	local stage = { Step = nil, Over = false }
	local hole, shell, pet = whirl(), Visuals.Create(egg.Model, Fx.Folder, 1.7), nil
	local camera = Workspace.CurrentCamera
	local was, color, level = camera.CFrame, rarityColor(order[1]), 1
	camera.CameraType = Enum.CameraType.Scriptable
	local floor = CFrame.new(spot + V(0, 0.5, 0))
	local function look(t, near)
		local eye = spot + view * (14 - near * 4) + V(0, 10 - near * 1.5, 0) -- from the side, so that the player is not in the way
		camera.CFrame = was:Lerp(CFrame.lookAt(eye, spot + V(0, 2.6, 0)), soft(t / 0.4)) * Fx.Jitter()
	end
	function stage.Step(t)
		local size = 3.4 * back(t / 0.5) + (level - 1) * 0.28
		local speed = 1 + level * 0.12
		if t < 2.9 then -- the colour climbs up to the rarity of the egg
			local now = 1 + math.floor(math.clamp((t - 1.5) / 1.3, 0, 0.999) * goal)
			if now ~= level then
				level = now
				color = rarityColor(order[level])
				Scene.Sound("Drop", 0.8 + level * 0.12)
				Fx.Wave(spot + V(0, 0.6, 0), 12 + level * 3, color)
				Fx.Debris(spot + V(0, 1, 0), color, 5 + level * 2, 16 + level * 2, 0.45)
				if level >= 5 then
					Fx.Shake(0.5 + level * 0.1)
				end
			end
		end
		local beat = if t > 1.5 then 1 + 0.07 * math.sin(t * 26) else 1
		hole.Set(floor, size * beat, if egg.Id == "Eternal" and level == goal then Color3.fromHSV(t * 0.8 % 1, 0.55, 1) else color, t * speed, if t > 0.4 then 1 else 0, 9 + level * 0.5)
		if shell then
			if t < 1.5 then
				local up, down = back((t - 0.25) / 0.4), math.clamp((t - 0.8) / 0.7, 0, 1) ^ 2
				local angle = t * 7
				local high = 4.2 * up * (1 - down)
				local round = 2 * up * (1 - down) * math.clamp((t - 0.6) / 0.3, 0, 1)
				pose(shell, CFrame.new(spot + V(math.cos(angle) * round, high, math.sin(angle) * round)) * CFrame.Angles(down * 2, angle * (1 + down * 2), if t < 0.3 then math.sin(t * 50) * 0.25 else down), 1 - down * 0.9)
			else
				shell.Model:Destroy()
				shell = nil
				Scene.Sound("Jump", 1.2)
				Fx.Star(spot + V(0, 1.5, 0), 6, WHITE)
			end
		end
		look(t, soft((t - 1.2) / 1.6))
	end
	function stage.Pop(t, petId)
		if not pet then
			pet = Visuals.Create(petId, Fx.Folder, 1.35)
			Scene.Sound("Hatch")
			Fx.Shake(0.4 + goal * 0.15)
			Fx.Star(spot + V(0, 2, 0), 7 + goal, rarityColor(egg.Id):Lerp(WHITE, 0.4))
			for i = 1, math.ceil(goal / 2) do
				Fx.Wave(spot + V(0, 0.3 + i * 0.3, 0), 14 + i * 9, rarityColor(egg.Id))
			end
			Fx.Debris(spot + V(0, 1, 0), rarityColor(egg.Id), 10 + goal * 4, 24, 0.55)
			Fx.Debris(spot + V(0, 1, 0), GOLD, 6 + goal * 2, 20, 0.45)
		end
		local k = math.clamp(t / 0.75, 0, 1)
		local land = spot + view * 4
		local at = spot:Lerp(land, k) + V(0, math.sin(k * math.pi) * 7 + (1 - k) * 0.5, 0)
		local flat = if k >= 1 then 1 - 0.2 * math.max(0, 1 - (t - 0.75) / 0.2) else 1 -- soft landing
		pose(pet, CFrame.lookAt(at, at + view) * CFrame.Angles(-k * math.pi * 2, 0, 0), (0.25 + 0.75 * k) * flat)
		hole.Set(floor, (3.4 + goal * 0.28) * (1 - soft((t - 0.5) / 0.5)), rarityColor(egg.Id), t * 2 + 9, 0)
		look(1, 1)
	end
	function stage.Close()
		if stage.Over then
			return
		end
		stage.Over = true
		hole.Model:Destroy()
		if shell then
			shell.Model:Destroy()
		end
		if pet then
			pet.Model:Destroy()
		end
		camera.CameraType = Enum.CameraType.Custom
	end
	return stage
end

-------------------------------------------------------------- Grandpa Otto throws the new egg
function Show.Buy(egg)
	local hub = Workspace:FindFirstChild("WorldHub")
	local shop = hub and hub.Shops:FindFirstChild("EggShop")
	local counter = shop and shop:FindFirstChild("Counter")
	local me = body()
	if calm() or not counter or not me then
		return
	end
	local cf = counter.CFrame
	local hand, float = (cf * CFrame.new(2.2, 2.6, 1.4)).Position, (cf * CFrame.new(0, 6.6, -9)).Position
	local color = rarityColor(egg.Id)
	local rank = table.find(Balance.RarityOrder, egg.Id) or 1
	local view = CFrame.lookAt((cf * CFrame.new(0, 7.4, -22)).Position, float - V(0, 0.4, 0))
	local visual = Visuals.Create(egg.Model, Fx.Folder, 1.5)
	local sign
	Scene.ThrowAt = os.clock()
	local show = run(2.5, function(t, this)
		if t < 1.95 then
			this.Look(view, 0.3)
		elseif film == this then -- the camera is free again while the egg flies to the player
			film = nil
			Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		end
		if t < 0.25 then
			pose(visual, CFrame.new(hand) * CFrame.Angles(0, 0, math.sin(t * 40) * 0.2), 0.6)
		elseif t < 0.95 then
			local k = (t - 0.25) / 0.7
			pose(visual, CFrame.new(hand:Lerp(float, k) + V(0, math.sin(k * math.pi) * 3.2, 0)) * CFrame.Angles(k * 13, 0, 0), 0.6 + 0.4 * k)
			if once(this, "Throw", t, 0.25) then
				Scene.Sound("Jump", 1.2)
			end
		elseif t < 1.95 then
			if once(this, "Shine", t, 0.95) then
				Scene.Sound("Hatch")
				Fx.Star(float, 7 + rank * 0.5, color:Lerp(WHITE, 0.35))
				Fx.Burst(float, color, 8 + rank * 2)
				Fx.Debris(float, color, 6 + rank * 2, 15, 0.45)
				local anchor = this.Keep(piece(Fx.Folder, Enum.PartType.Block, WHITE))
				anchor.Transparency, anchor.Size = 1, V(0.2, 0.2, 0.2)
				anchor.CFrame = CFrame.new(float)
				sign = anchor
				Fx.Label(anchor, `{egg.Name}!`, UDim2.fromScale(11, 2.2), V(0, 3.4, 0), color:Lerp(WHITE, 0.3))
				if rank >= 5 then
					Fx.Shake(1)
				end
			end
			if rank >= 4 and t >= (this.Next or 0) then
				this.Next = t + 0.2
				Fx.Burst(float, color:Lerp(WHITE, 0.3), rank)
			end
			pose(visual, CFrame.new(float + V(0, math.sin(t * 6) * 0.25, 0)) * CFrame.Angles(0, t * 7, 0), 1.25 * back((t - 0.95) / 0.25) * 0.35 + 0.9)
		else
			if sign then
				sign:Destroy()
				sign = nil
			end
			local k = math.clamp((t - 1.95) / 0.5, 0, 1) ^ 2
			local goal = if me.Parent then me.Position else float
			pose(visual, CFrame.new(float:Lerp(goal, k) + V(0, math.sin(k * math.pi) * 2, 0)) * CFrame.Angles(k * 9, t * 9, 0), 1.25 - k)
		end
	end, function()
		if me.Parent and not Scene.Theme then
			Scene.Sound("Coin")
			Fx.Star(me.Position, 6, color:Lerp(WHITE, 0.35))
		end
	end)
	show.Keep(visual)
end

-------------------------------------------------------------- Big Bruno makes something: gem in, three hits, steam, then done() shows it
function Show.Forge(gem, done)
	local hub = Workspace:FindFirstChild("WorldHub")
	local smith = hub and hub.Shops:FindFirstChild("Blacksmith")
	local counter = smith and smith:FindFirstChild("Counter")
	local me = body()
	if calm() or not counter or not me then
		done()
		return
	end
	local cf = counter.CFrame
	local spot = (cf * CFrame.new(-0.55, 3.15, -0.2)).Position
	local view = CFrame.lookAt((cf * CFrame.new(2.4, 6.6, -14.5)).Position, (cf * CFrame.new(-1.2, 4, 0)).Position)
	local anvil, from = group(), me.Position + V(0, 1, 0)
	for _, def in { { 2.2, 0.4, 1.4, 2.25 }, { 1.1, 0.4, 0.9, 2.5 }, { 3, 0.5, 1.5, 2.8 } } do
		local p = piece(anvil, Enum.PartType.Block, C(98, 96, 128))
		p.Size = V(def[1], def[2], def[3])
		p.CFrame = cf * CFrame.new(-0.55, def[4], -0.2)
	end
	local stone = Visuals.Create("gem_" .. gem.Id, Fx.Folder, 1)
	local lump, steam = piece(anvil, Enum.PartType.Block, C(255, 150, 40), true), {}
	for i = 1, 16 do
		steam[i] = piece(anvil, Enum.PartType.Ball, C(244, 248, 255))
		steam[i].Transparency = 0.25
	end
	Scene.ForgeAt = os.clock()
	local hits, last = { 1.1, 1.6, 2.1 }, 0
	local show = run(3.1, function(t, this)
		this.Look(view * CFrame.new(0, 0, -math.clamp(t - 0.4, 0, 2) * 1.6), 0.35)
		if stone then
			local k = math.clamp(t / 0.7, 0, 1)
			if k < 1 then
				pose(stone, CFrame.new(from:Lerp(spot, k) + V(0, math.sin(k * math.pi) * 5, 0)) * CFrame.Angles(0, t * 12, t * 5), 1 - k * 0.45)
			else
				stone.Model:Destroy()
				stone = nil
				Scene.Sound("Drop", 0.8)
				Fx.Star(spot, 3.5, gem.Color:Lerp(WHITE, 0.4))
				Fx.Burst(spot, gem.Color, 10)
			end
		end
		for i, at in hits do
			if t >= at and last < i then
				last = i
				Scene.Sound("Craft", 0.9 + i * 0.15)
				Fx.Shake(0.5 + i * 0.25)
				Fx.Star(spot + V(0, 0.3, 0), 2.6 + i * 0.9, C(255, 236, 150))
				Fx.Debris(spot, C(255, 190, 60), 8 + i * 5, 15 + i * 3, 0.28)
				Fx.Debris(spot, gem.Color, 4 + i * 3, 14 + i * 3, 0.3)
			end
		end
		if t >= 0.7 then -- glowing metal gets longer with every hit
			local pulse = 0.5 + 0.5 * math.sin(t * 14)
			local rise = soft((t - 2.45) / 0.6) * 2.6
			lump.Size = V(0.9 + last * 0.75, 0.9 - last * 0.18, 0.9 - last * 0.1)
			lump.Color = C(255, 120, 30):Lerp(gem.Color:Lerp(WHITE, 0.45), math.clamp(last * 0.3 + pulse * 0.1, 0, 1))
			lump.CFrame = (cf * CFrame.new(-0.55, 3.15 + lump.Size.Y / 2 - 0.1 + rise, -0.2)) * CFrame.Angles(0, rise * 2.4, 0)
		end
		if t >= 2.35 then
			if once(this, "Steam", t, 2.35) then
				Scene.Sound("Jump", 1.6)
			end
			for i, p in steam do
				local k = math.clamp((t - 2.35 - i % 4 * 0.05) / 0.75, 0, 1)
				local size = 0.4 + 3.4 * math.sqrt(k)
				p.Size = V(size, size, size)
				p.Transparency = 0.2 + 0.5 * k
				p.CFrame = CFrame.new(spot + V(math.cos(i * 2.4) * k * (1.5 + i % 3), k * (1 + i % 5), math.sin(i * 2.4) * k * (1.5 + i % 2)))
			end
		end
	end, function()
		if Scene.Theme == nil then
			done()
		end
	end)
	show.Keep(anvil)
	show.Keep({ Destroy = function()
		if stone then
			stone.Model:Destroy()
		end
	end })
end

-------------------------------------------------------------- the boss falls from the sky. Short: 1.7 seconds
function Show.Boss(data)
	local me = body()
	local at = data.Root.Position
	if calm() or not me or (me.Position - at).Magnitude > 170 then
		return
	end
	data.Fall = true -- Scene lets the model fall and roar
	local high = data.Root:GetAttribute("Height") or data.Radius * 2
	local away = V(me.Position.X - at.X, 0, me.Position.Z - at.Z)
	away = if away.Magnitude > 1 then away.Unit else V(0, 0, 1)
	data.Face = CFrame.lookAt(at, at + away)
	local color = C(255, 84, 84)
	run(1.7, function(t, this)
		if not data.Root.Parent then
			this.Stop()
			return
		end
		local far = high * (1.45 - 0.4 * soft((t - 0.45) / 0.9)) + 5
		local turn = CFrame.Angles(0, 0.35 - t * 0.25, 0):VectorToWorldSpace(away)
		this.Look(CFrame.lookAt(at + turn * far + V(0, high * 0.3, 0), at + V(0, high * 0.45, 0)), 0.25)
		if once(this, "Land", t, 0.45) then
			Scene.Sound("Slam")
			Fx.Shake(2.2)
			for i = 1, 3 do
				Fx.Wave(at + V(0, 0.1 * i, 0), (data.Radius + 4) * 2 * (i + 1), if i == 2 then WHITE else C(255, 170, 90))
			end
			Fx.Debris(at, C(190, 170, 160), 26, 26, 1)
			Show.Title(string.upper(data.Root:GetAttribute("DisplayName") or "BOSS"), "BOSS FIGHT!", color, 1.5)
		end
	end)
end

-------------------------------------------------------------- Server Luck: a huge clover turns, bursts, and it rains clovers
local LEAF = { { -0.25, 0.86, 0.66 }, { 0.25, 0.86, 0.66 }, { 0, 0.48, 0.74 } } -- x, y, size
local function clover(parent, leaf)
	local parts, offsets = {}, {}
	for i = 0, 3 do
		for k, at in LEAF do -- three round pieces make a heart
			table.insert(parts, piece(parent, Enum.PartType.Ball, leaf:Lerp(WHITE, if k == 3 then 0.12 else 0)))
			table.insert(offsets, CFrame.Angles(0, 0, math.rad(45 + i * 90)) * CFrame.new(at[1], at[2], 0))
		end
	end
	return parts, offsets
end
local LUCK = { [2] = C(72, 214, 92), [3] = C(140, 240, 60), [4] = C(255, 210, 60), [5] = C(255, 140, 60) }
function Show.Luck(factor, by)
	local main = LUCK[factor] or LUCK[2]
	Show.Title(`SERVER LUCK x{factor}!`, if by then `Thank you, {by}! 15 minutes of luck for everybody` else "15 minutes of luck for everybody", main, 3)
	Scene.Sound("Victory")
	local me = body()
	if calm() or not me then
		return
	end
	local green = Ui.Frame({ Name = "LuckLight", Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = main, BackgroundTransparency = 0.55, ZIndex = 3 })
	TweenService:Create(green, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
	task.delay(1.2, green.Destroy, green)
	local look = Workspace.CurrentCamera.CFrame.LookVector
	local flat = V(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.1 then flat.Unit else V(0, 0, -1)
	local middle = me.Position + flat * 30 + V(0, 13, 0)
	local holder = group()
	local big, offsets = clover(holder, main)
	local stem = piece(holder, Enum.PartType.Block, main:Lerp(C(20, 90, 40), 0.5))
	local rain = {}
	for i = 1, 26 do
		local parts, places = clover(holder, if factor >= 5 then Color3.fromHSV(i / 26, 0.6, 1) elseif factor == 4 and i % 2 == 0 then C(255, 214, 70) else main:Lerp(WHITE, i % 3 * 0.15))
		local angle, far = i * 2.4, 4 + i * 1.05
		rain[i] = { Parts = parts, Offsets = places, From = V(math.cos(angle) * far, 20 + i * 7 % 9, math.sin(angle) * far), Size = 0.5 + i % 3 * 0.14 }
	end
	local spread = nil
	run(5.2, function(t, this)
		local all, frames = {}, {}
		if t < 1.3 then
			local size = (4.4 + factor * 0.5) * back(t / 0.5) * (1 + 0.3 * math.clamp((t - 1.1) / 0.2, 0, 1))
			local cf = CFrame.lookAt(middle, middle - flat) * CFrame.Angles(0, t * t * 5, 0)
			for i, p in big do
				local wide = LEAF[(i - 1) % 3 + 1][3] * size
				p.Size = V(wide, wide, wide)
				if factor >= 5 then
					p.Color = Color3.fromHSV((t * 0.6 + (i - 1) // 3 / 4) % 1, 0.6, 1)
				end
				table.insert(all, p)
				table.insert(frames, cf * CFrame.new(offsets[i].Position * size))
			end
			stem.Size = V(0.18, 1.5, 0.18) * size
			table.insert(all, stem)
			table.insert(frames, cf * CFrame.new(0, -0.8 * size, 0) * CFrame.Angles(0, 0, 0.25))
		else
			if once(this, "Pop", t, 1.3) then
				Scene.Sound("Hatch")
				for _, p in big do
					p:Destroy()
				end
				stem:Destroy()
				Fx.Star(middle, 15, main:Lerp(WHITE, 0.4))
				Fx.Debris(middle, main, 40, 34, 1.1)
				Fx.Shake(0.8)
				spread = if me.Parent then me.Position else middle
				for _, each in rain do
					for k, p in each.Parts do
						local wide = LEAF[(k - 1) % 3 + 1][3] * each.Size * 1.3
						p.Size = V(wide, wide, wide)
					end
				end
			end
			for i, each in rain do
				local age = t - 1.3 - i % 7 * 0.12
				local at = spread + each.From - V(math.sin(age * 2 + i) * -1.4, math.max(0, age) * 9, 0)
				local cf = if at.Y < spread.Y - 2.6 then CFrame.new(0, -300, 0) else CFrame.new(at) * CFrame.Angles(age * 1.3, age * 2 + i, 0)
				for k, p in each.Parts do
					table.insert(all, p)
					table.insert(frames, cf * CFrame.new(each.Offsets[k].Position * each.Size * 1.3))
				end
			end
		end
		Workspace:BulkMoveTo(all, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end).Keep(holder)
end
-- a few sparkles on everybody while the luck is on
local nextGlitter = 0
function Show.Lucky(factor)
	if calm() or os.clock() < nextGlitter then
		return
	end
	nextGlitter = os.clock() + 1.6
	for _, who in Players:GetPlayers() do
		local part = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		if part then
			Fx.Burst(part.Position, LUCK[factor] or LUCK[2], 3)
		end
	end
end

-------------------------------------------------------------- upgrade: a hammer hits, the number jumps. The menu stays open.
function Show.Plus(plus)
	Scene.Sound("Craft", 0.9 + plus * 0.1)
	if calm() then
		return
	end
	local old = root:FindFirstChild("Plus")
	if old then
		old:Destroy()
	end
	local best = plus >= Balance.MaxUpgrade
	local cover = Ui.New("Frame", { Name = "Plus", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = O(300, 220), BackgroundTransparency = 1, ZIndex = 54 })
	local hammer = Ui.Text({ Parent = cover, AnchorPoint = Vector2.new(0.8, 0.9), Position = UDim2.fromScale(0.72, 0.55), Size = O(120, 120), Text = "🔨", TextSize = 96, Rotation = 60, ZIndex = 56 })
	TweenService:Create(hammer, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Rotation = -35 }):Play()
	task.delay(0.16, function()
		if cover.Parent == nil then
			return
		end
		local words = Ui.Text({ Name = "Words", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.66), Size = O(300, 110), Text = if best then `+{plus} MAX!` else `+{plus}`, TextSize = if best then 84 else 74, TextColor3 = if best then GOLD else C(120, 240, 130), Outline = true, ZIndex = 57 })
		local zoom = Ui.New("UIScale", { Parent = words, Scale = 2.2 })
		TweenService:Create(zoom, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		for i = 1, if best then 26 else 14 do
			local spark = Ui.Frame({ Name = "Spark", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.62), Size = O(22, 5), Rotation = i * 47, BackgroundColor3 = if i % 3 == 0 then WHITE else C(255, 196, 60), ZIndex = 55 }, { Ui.Corner(3) })
			local angle, far = math.rad(i * 47), 90 + i * 31 % 120
			TweenService:Create(spark, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.42, math.cos(angle) * far, 0.62, math.sin(angle) * far), BackgroundTransparency = 1 }):Play()
		end
	end)
	task.delay(0.95, cover.Destroy, cover)
end

return Show
