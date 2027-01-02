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
local Anime = require(script.Parent:WaitForChild("Anime"))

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
-- Roblox goes on looking in the direction the camera has now. So turn it first:
-- behind the player, a little from above, never from the floor up.
local function giveBack(me)
	local camera, root = Workspace.CurrentCamera, body()
	local look = me.Face or me.Home.LookVector
	local flat = V(look.X, 0, look.Z)
	if root and flat.Magnitude > 0.05 then
		local eye = root.Position + V(0, 1.5, 0)
		camera.CFrame = CFrame.lookAt(eye - (flat.Unit + V(0, -0.34, 0)).Unit * 14, eye)
	else
		camera.CFrame = me.Home
	end
	camera.CameraType = Enum.CameraType.Custom
end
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
			me.Home = camera.CFrame -- how the player looked before; it comes back at the end
			if film then
				me.Home = film.Home
				film.Next = true
				film.Stop()
			end
			film = me
			me.Was = camera.CFrame
			me.LookAt = os.clock()
			camera.CameraType = Enum.CameraType.Scriptable
		end
		camera.CFrame = me.Was:Lerp(view, soft((os.clock() - me.LookAt) / (quick or 0.4))) * Fx.Jitter()
		Anime.Focus() -- a little darker at the sides, so that everybody looks at the middle
		Anime.Bars()
	end
	function me.Stop()
		if me.Over then
			return
		end
		me.Over = true
		loop:Disconnect()
		if film == me then
			film = nil
			if not me.Next then
				giveBack(me)
			end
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
	local band = Ui.Frame({ Name = "Band", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 200, 0, 116), Rotation = -2, BackgroundColor3 = C(20, 14, 46), BackgroundTransparency = 0.12, ZIndex = 61 })
	local edge = Ui.Frame({ Name = "Edge", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 200, 0, 8), Rotation = -2, BackgroundColor3 = color, ZIndex = 62 })
	local big = Ui.Text({ Name = "Big", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Size = O(1000, 84), Text = text, TextSize = 72, FontFace = Ui.Wild, TextColor3 = color:Lerp(WHITE, 0.35), Outline = true, ZIndex = 63 })
	local small = Ui.Text({ Name = "Small", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Size = O(1000, 34), Text = sub, TextSize = 28, Outline = true, ZIndex = 63 })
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
	local cover = Ui.New("Frame", { Name = "Tunnel", Parent = root, Position = O(-40, -120), Size = UDim2.new(1, 80, 1, 160), BackgroundColor3 = color:Lerp(C(10, 6, 34), 0.82), ZIndex = 70 })
	local me = { Start = os.clock(), LandAt = nil }
	local rings, rays = {}, {}
	local hue, strong, bright = color:ToHSV()
	local other = Color3.fromHSV((hue + 0.12) % 1, math.max(0.5, strong), bright) -- two colours that fit together
	for i = 1, 9 do
		local line = Ui.Stroke(color, 10)
		rings[i] = { Line = line, Frame = Ui.New("Frame", { Name = "Ring", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 71 }, { Ui.New("UICorner", { CornerRadius = UDim.new(if i % 3 == 0 then 1 else 0.3, 0) }), line }) }
	end
	for i = 1, 46 do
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
			ring.Line.Color = (if i % 2 == 0 then color else other):Lerp(WHITE, 1 - p)
			ring.Line.Transparency = out(1 - p * 5)
		end
		for i, ray in rays do
			local p = (i * 0.618 + t * 1.5) % 1
			local angle, far = i * 2.4 + t * 0.7, 40 * 24 ^ p
			ray.Position = UDim2.new(0.5, math.cos(angle) * far, 0.5, math.sin(angle) * far)
			ray.Rotation = math.deg(angle)
			ray.Size = O(20 + p * 420, 2 + p * 9)
			ray.Visible = k <= 1
		end
		local size = if k > 0 then 60 + 2600 * out(k) ^ 2 else 60 + 14 * math.sin(t * 16)
		light.Size = O(size, size)
		light.BackgroundColor3 = WHITE:Lerp(cover.BackgroundColor3, out(k * 1.6)) -- no white flash: you arrive in the dark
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
		Scene.Sound("Slam")
		Fx.Shake(0.8)
		Show.Title(name, sub, color, 2)
		local hero = body() -- lands like a hero
		if hero then
			local floor = hero.Position - V(0, 2.8, 0)
			Anime.Punch(14)
			for i = 0, 1 do
				Anime.Ring(CFrame.new(floor + V(0, 0.3, 0)), 1, 13 + i * 9, color, 0.55, 1, i * 0.1)
			end
		end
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
	Scene.Sound("Jump", 0.8)
	local floor = CFrame.new(from.Position - V(0, 2.7, 0))
	Anime.Circle(function()
		return floor
	end, 5.5, color, 1.3)
	Anime.Charge(function()
		return middle
	end, 20, color, 1.6, 34)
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
		Anime.Fov(36 * pull)
		Anime.Lines(0.25 + pull * 0.75, color, 0.42 - pull * 0.3)
		Fx.Shake(0.25 + pull * 1.3)
		if once(this, "Fast", k, 0.45) then
			Scene.Sound("Jump", 1.3)
			Scene.Sound("Slam")
			Anime.Impact(color)
			Anime.Needles(me.Position, 10, color:Lerp(WHITE, 0.4), 16, 0.35)
			Anime.Ring(floor, 1, 14, color, 0.5, 1)
			Anime.Pillar(floor.Position, 1.6, 26, color, 0.5)
		end
		if k > 0.3 and t >= (this.NextBolt or 0) then -- lightning holds on to the edge of the portal
			this.NextBolt = t + 0.11
			local a = t * 31
			local edge, goal2 = middle + (side * math.cos(a) + V(0, math.sin(a), 0)) * 9 + out * 9, middle
			local bow = (side * -math.sin(a) + V(0, math.cos(a), 0)) * 5
			Anime.Stream(function(s) -- light is pulled into the portal
				return edge:Lerp(goal2, s) + bow * math.sin(s * math.pi)
			end, 0.45, color:Lerp(WHITE, 0.15), 0.45, 0.6)
			Anime.Ghost(player.Character, color, 0.25)
		end
	end, function()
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
-- how long the pet jumps out: the rarer, the longer
function Show.PopSeconds(rarity)
	return 1.3 + (table.find(Balance.RarityOrder, rarity) or 1) * 0.13
end
-- Step(t): egg and portal. Pop(t, petId): the pet jumps out. Close(): camera back.
function Show.Hatch(egg, spot)
	local order = Balance.RarityOrder
	local goal = table.find(order, egg.Rarity) or 1
	local me = body()
	local out = if me then V(me.Position.X - spot.X, 0, me.Position.Z - spot.Z) else V(0, 0, 1)
	out = if out.Magnitude > 0.5 then out.Unit else V(0, 0, 1)
	local view = CFrame.Angles(0, 0.85, 0):VectorToWorldSpace(out)
	local stage = { Step = nil, Over = false, Seen = {} }
	local hole, shell, pet = whirl(), Visuals.Create(egg.Model, Fx.Folder, 1.7), nil
	local camera = Workspace.CurrentCamera
	local was, color, level = camera.CFrame, WHITE, 0
	camera.CameraType = Enum.CameraType.Scriptable
	local floor = CFrame.new(spot + V(0, 0.5, 0))
	-- the fence next to the nest is invisible as long as the camera flies around
	local fence = {}
	local hub = Workspace:FindFirstChild("WorldHub")
	for _, plot in if hub then hub.FarmPlots:GetChildren() else {} do
		local base = plot:FindFirstChild("Base")
		for _, each in if base and (base.Position - spot).Magnitude < 32 then plot:GetChildren() else {} do
			if each:IsA("BasePart") and (each.Name == "Rail" or string.sub(each.Name, 1, 5) == "Fence") then
				fence[each] = each.Transparency
				each.Transparency = 1
			end
		end
	end
	local glow = if egg.Rarity == "Secret" then C(160, 80, 255) else rarityColor(egg.Rarity)
	local function shine(t) -- colour of the portal
		return if egg.Rarity == "Eternal" then Color3.fromHSV(t * 0.35 % 1, 0.5, 1) else glow
	end
	local center = spot + V(0, 3.4, 0)
	local function beat(name, t, at) -- one clear step: sound, one ring, the camera comes a little closer
		if once(stage.Seen, name, t, at) then
			level += 1
			Scene.Sound("Drop", 0.7 + level * 0.16)
			Anime.Ring(floor, 2, 5 + level, glow:Lerp(WHITE, 0.25), 0.55, 0.5)
			Anime.Punch(-2 - level)
		end
	end
	-- One calm movement without cuts: the egg rises, shakes three times, silence, falls into the portal.
	function stage.Step(t)
		if once(stage.Seen, "Swirl", t, 0.5) then -- thin ribbons of light wind around the egg
			Anime.Swirl(spot, 4, 7, if egg.Rarity == "Eternal" then { C(255, 150, 200), C(120, 255, 240), C(255, 226, 110) } else glow, 3, 1.5, 1.2)
		end
		beat("One", t, 0.6)
		beat("Two", t, 1)
		beat("Three", t, 1.4)
		color = WHITE:Lerp(shine(t), soft((t - 0.5) / 1.1))
		local charged = soft((t - 2.3) / 0.9) -- after the egg fell in
		hole.Set(floor, (3.6 + charged * 0.9) * back(t / 0.5), color, t * (1 + charged * 0.5), 0, 6)
		if shell then
			if t < 2.25 then
				local up, down = soft(t / 0.55), math.clamp((t - 1.9) / 0.35, 0, 1) ^ 2
				local shake = 0
				for i, at in { 0.6, 1, 1.4 } do
					local age = t - at
					if age > 0 and age < 0.32 then
						shake = math.sin(age * 44) * (1 - age / 0.32) * (0.12 + i * 0.07)
					end
				end
				local swell = 1 + 0.16 * soft((t - 1.55) / 0.3) * (1 - down) -- takes a deep breath
				pose(shell, CFrame.new(spot + V(0, 3.6 * up * (1 - down) + 0.1, 0)) * CFrame.Angles(0, t * 1.4 + down * 7, shake), swell * (1 - down * 0.92))
				Anime.Fov(-9 * soft((t - 1.5) / 0.4) * (1 - down))
			else
				shell.Model:Destroy()
				shell = nil
				Scene.Sound("Jump", 1.1)
				Scene.Sound("Slam", 1)
				Fx.Shake(0.5)
				Anime.Punch(9)
				Anime.Ring(floor, 2, 8.5, glow, 0.5, 0.6)
				Anime.Pillar(spot, 1.1, 30, glow, 0.7)
			end
		end
		local k = soft(t / Show.HatchSeconds)
		local way = CFrame.Angles(0, 1.05 - 0.5 * k, 0):VectorToWorldSpace(out) -- from the side, so that the player is not in the way
		camera.CFrame = was:Lerp(CFrame.lookAt(spot + way * (14 - 3 * k) + V(0, 7.5 - 2.2 * k, 0), center), soft(t / 0.55)) * Fx.Jitter()
		Anime.Focus()
		Anime.Bars()
	end
	local seconds, big = Show.PopSeconds(egg.Rarity), 1.35 + goal * 0.09
	function stage.Pop(t, petId)
		if not pet then
			pet = Visuals.Create(petId, Fx.Folder, big)
			Scene.Sound("Hatch")
			Scene.Sound("Slam", 0.8)
			Fx.Shake(0.5 + goal * 0.1)
			Anime.Impact(glow, 0.4)
			Anime.Punch(8 + goal)
			Anime.Signature(egg.Rarity, spot + V(0, 0.2, 0), view) -- every rarity has its own
		end
		if egg.Rarity == "Secret" then
			Anime.Mood(0.8 * (1 - soft((t - seconds + 0.5) / 0.4)), C(120, 70, 220))
		end
		local k = math.clamp(t / 0.75, 0, 1)
		local land = spot + view * 4
		local at = spot:Lerp(land, k) + V(0, math.sin(k * math.pi) * 8 + (1 - k) * 0.5, 0)
		local flat = if k >= 1 then 1 - 0.28 * math.max(0, 1 - (t - 0.75) / 0.2) else 1 -- soft landing
		pose(pet, CFrame.lookAt(at, at + view) * CFrame.Angles(-soft(k) * math.pi * 2, 0, 0), (0.25 + 0.75 * k) * flat)
		if k >= 1 and once(stage.Seen, "Land", t, 0.75) then
			Scene.Sound("Slam", 1.1)
			Fx.Shake(0.3 + goal * 0.07)
			Anime.Punch(-4)
			Anime.Ring(CFrame.new(land + V(0, 0.3, 0)), 1, 7 + goal * 0.7, glow:Lerp(WHITE, 0.3), 0.5, 0.6)
		end
		hole.Set(floor, 4.5 * (1 - soft((t - 0.5) / 0.5)), shine(t), t * 2 + 9, 0)
		-- low in front of the pet, turning slowly around it
		local way = CFrame.Angles(0, 0.5 - t * 0.28, 0):VectorToWorldSpace(view)
		local eye = spot + way * (15.5 + goal * 0.7 - 3 * soft(t / seconds)) + V(0, 2.4 + 2 * (1 - k), 0)
		camera.CFrame = CFrame.lookAt(eye, spot + view * 3 * k + V(0, 2.9 + goal * 0.16 + math.sin(k * math.pi) * 2.4, 0)) * Fx.Jitter()
		Anime.Focus()
		Anime.Bars()
	end
	function stage.Close()
		if stage.Over then
			return
		end
		stage.Over = true
		for each, clear in fence do
			each.Transparency = clear
		end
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
	local color = rarityColor(egg.Rarity)
	local rank = table.find(Balance.RarityOrder, egg.Rarity) or 1
	local view = CFrame.lookAt((cf * CFrame.new(0, 7.4, -22)).Position, float - V(0, 0.4, 0))
	local visual = Visuals.Create(egg.Model, Fx.Folder, 1.5)
	local sign
	Scene.ThrowAt = os.clock()
	local show = run(2.5, function(t, this)
		if t < 0.5 then -- first close to Otto, then a hard cut
			this.Look(CFrame.lookAt((cf * CFrame.new(5.5, 4.6, -8)).Position, (cf * CFrame.new(0.6, 4.4, 2)).Position) * CFrame.Angles(0, 0, 0.12), 0.18)
			Anime.Fov(-14)
		elseif t < 1.95 then
			if once(this, "Cut", t, 0.5) then
				this.LookAt = -9
				Anime.Punch(18)
			end
			this.Look(view * CFrame.new(0, 0, -math.clamp(t - 0.95, 0, 1) * 3.5), 0.3)
		elseif film == this then -- the camera is free again while the egg flies to the player
			film = nil
			giveBack(this)
		end
		if t < 0.25 then
			pose(visual, CFrame.new(hand) * CFrame.Angles(0, 0, math.sin(t * 40) * 0.2), 0.6)
		elseif t < 0.95 then
			local k = (t - 0.25) / 0.7
			pose(visual, CFrame.new(hand:Lerp(float, k) + V(0, math.sin(k * math.pi) * 3.2, 0)) * CFrame.Angles(k * 13, 0, 0), 0.6 + 0.4 * k)
			if once(this, "Throw", t, 0.25) then
				Scene.Sound("Jump", 1.2)
				Anime.Needles(hand, 5, WHITE, 10, 0.25)
			end
			Anime.Lines(0.75, color, 0.4)
			if t >= (this.NextGhost or 0) then -- rings where the egg flew through
				this.NextGhost = t + 0.09
				local now = hand:Lerp(float, k) + V(0, math.sin(k * math.pi) * 3.2, 0)
				Anime.Ring(CFrame.lookAt(now, float + V(0, 0.01, 0)) * CFrame.Angles(math.pi / 2, 0, 0), 0.6, 2.6, color:Lerp(WHITE, 0.4), 0.3, 0.3)
			end
		elseif t < 1.95 then
			if once(this, "Shine", t, 0.95) then
				Scene.Sound("Hatch")
				Fx.Star(float, 7 + rank * 0.5, color:Lerp(WHITE, 0.35))
				Fx.Burst(float, color, 8 + rank * 2)
				Anime.Impact(Anime.Colors[egg.Rarity] or color, 0.5 + rank * 0.06)
				Anime.Punch(10 + rank)
				Anime.Needles(float, 8 + rank, color:Lerp(WHITE, 0.3), 14 + rank, 0.4)
				Anime.Element(egg.Rarity, (cf * CFrame.new(0, -2, -9)).Position, 0.45 + rank * 0.03)
				Anime.Shout(string.upper(egg.Id) .. "!", color:Lerp(WHITE, 0.25), 70 + rank * 4, 0.85, 0.8)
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
			Anime.Needles(me.Position, 6, color:Lerp(WHITE, 0.3), 12, 0.3)
			Anime.Ring(CFrame.new(me.Position - V(0, 2.6, 0)), 1, 8, color, 0.4)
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
		-- every hit has its own picture: front, from the left, low from the right
		local shot = if t < 1.35 then view * CFrame.new(0, 0, -math.clamp(t - 0.4, 0, 2) * 1.6)
			elseif t < 1.85 then CFrame.lookAt((cf * CFrame.new(-7.5, 7, -7)).Position, spot + V(0, 1, 0)) * CFrame.Angles(0, 0, -0.18)
			elseif t < 2.5 then CFrame.lookAt((cf * CFrame.new(4.4, 3.6, -6.4)).Position, spot + V(0, 1.4, 0)) * CFrame.Angles(0, 0, 0.2)
			else view * CFrame.new(0, 0, -1.5)
		if once(this, "Cut1", t, 1.35) or once(this, "Cut2", t, 1.85) or once(this, "Cut3", t, 2.5) then
			this.LookAt = -9
			Anime.Punch(9)
		end
		this.Look(shot, 0.35)
		if t > 1.85 and t < 2.1 then -- the last hit: everything waits
			Anime.Lines(0.8, gem.Color, 0.3)
			Anime.Fov(-10)
		end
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
				Anime.Needles(spot, 4 + i * 2.4, if i == 3 then gem.Color:Lerp(WHITE, 0.3) else C(255, 214, 110), 10 + i * 4, 0.28, true)
				Anime.Ring(CFrame.new(spot), 0.5, 3 + i * 2.4, C(255, 190, 80), 0.35, 0.5)
				Anime.Cut(spot + V(0, 0.4, 0), 8 + i * 5, C(255, 236, 170), 0.2)
				Anime.Shout(({ "BAM!", "BAM!!", "CLAAANG!!!" })[i], ({ C(255, 226, 74), C(255, 170, 50), gem.Color:Lerp(WHITE, 0.4) })[i], 60 + i * 16, 0.4, 0.26)
				if i == 3 then
					Anime.Impact(gem.Color)
					Anime.Punch(18)
				end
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
				Anime.Pillar(spot, 0.9, 24, gem.Color, 0.75)
				Anime.Element(gem.Rarity, (cf * CFrame.new(-0.55, -2.4, -4)).Position, 0.5)
				Anime.Charge(function()
					return spot + V(0, 1.6, 0)
				end, 7, gem.Color, 0.7, 24)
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
		local here = body()
		this.Face = if here then at - here.Position else -away -- afterwards you look at the boss
		if not data.Root.Parent then
			this.Stop()
			return
		end
		local far = high * (1.45 - 0.4 * soft((t - 0.45) / 0.9)) + 5
		local turn = CFrame.Angles(0, 0.35 - t * 0.25, 0):VectorToWorldSpace(away)
		if t < 0.95 then
			this.Look(CFrame.lookAt(at + turn * far + V(0, high * 0.3, 0), at + V(0, high * 0.45 + math.max(0, 0.45 - t) * 30, 0)), 0.18)
		else -- hard cut: from below into the face, while it roars
			if once(this, "Cut", t, 0.95) then
				this.LookAt = -9
				Anime.Punch(-12)
				Scene.Sound("Hurt", 0.5)
				for i = 0, 2 do
					Anime.Ring(data.Face * CFrame.new(0, high * 0.75, -data.Radius) * CFrame.Angles(math.pi / 2, 0, 0), 1, 9 + high * 0.6, if i == 1 then WHITE else color, 0.5, 0.35, i * 0.12)
				end
			end
			this.Look(CFrame.lookAt(at + turn * (data.Radius + high * 0.72 - (t - 0.95) * 1.5) + V(0, high * 0.22, 0), at + V(0, high * 0.68, 0)) * CFrame.Angles(0, 0, 0.16), 0.2)
			Anime.Lines(0.85, color, 0.4)
			Fx.Shake(0.9)
		end
		if t < 0.45 then
			Anime.Lines(0.9, color, 0.3)
			Anime.Mood(1, color)
			if once(this, "Warn", t, 0.02) then
				Anime.Circle(function()
					return CFrame.new(at + V(0, 0.2, 0))
				end, data.Radius + 5, color, 0.7)
			end
		end
		if once(this, "Land", t, 0.45) then
			Scene.Sound("Slam")
			Fx.Shake(2.2)
			for i = 1, 3 do
				Fx.Wave(at + V(0, 0.1 * i, 0), (data.Radius + 4) * 2 * (i + 1), if i == 2 then WHITE else C(255, 170, 90))
			end
			Fx.Debris(at, C(190, 170, 160), 26, 26, 1)
			Anime.Impact(color)
			Anime.Punch(20)
			Anime.Heavy(at, C(255, 120, 40), 1.2)
			Anime.Swirl(at, data.Radius + 5, high * 1.2, { C(255, 120, 40), C(255, 70, 50) }, 3, 1.1, 1.1)
			for i = 1, 4 do
				local a = i * 1.57 + 0.4
				local foot = at + V(math.cos(a), 0, math.sin(a)) * (data.Radius + 5)
				Anime.Bolt(foot + V(0, 26, 0), foot, color, 0.7, 0.35, i * 0.07)
			end
			Show.Title(string.upper(data.Root:GetAttribute("DisplayName") or "BOSS"), "BOSS FIGHT!", color, 1.5)
		end
	end)
end

-------------------------------------------------------------- the last hit on a boss: it gets dark, a giant sword made of your gem falls from the sky
local FALL = 1.12 -- when the sword hits the floor
-- true = this film takes care of the model of the boss
function Show.Finale(data, last)
	local me = body()
	local floor = V(data.Frame.Position.X, data.Floor, data.Frame.Position.Z)
	if calm() or not me or (me.Position - floor).Magnitude > 170 then
		return false
	end
	local high = data.Height or data.Radius * 2
	local color = if last then last.Color else C(255, 214, 90)
	local away = V(me.Position.X - floor.X, 0, me.Position.Z - floor.Z)
	away = if away.Magnitude > 1 then away.Unit else V(0, 0, 1)
	local side = V(away.Z, 0, -away.X)
	local middle = floor + V(0, high * 0.5, 0)
	local sword = Visuals.Create("sword_" .. (last and last.Gem or "common_jade"), group(), 1)
	local low, top = math.huge, -math.huge
	for _, entry in sword.Entries do
		low, top = math.min(low, entry.Offset.Position.Y - entry.Part.Size.Y / 2), math.max(top, entry.Offset.Position.Y + entry.Part.Size.Y / 2)
	end
	local long = high * 0.9 + 8
	local scale = long / math.max(1, top - low)
	local sizes, starts = {}, {}
	for i, entry in sword.Entries do
		-- made of light: the whole sword shines in the colour of the gem
		entry.Part.Material = Enum.Material.Neon
		entry.Part.Color = entry.Part.Color:Lerp(color, 0.65):Lerp(WHITE, if i % 3 == 0 then 0.35 else 0.08)
		local a = i * 2.4
		sizes[i] = entry.Part.Size * scale
		starts[i] = { V(math.cos(a), math.sin(i * 1.7) * 0.5, math.sin(a)) * (16 + i % 5 * 3), i % 6 * 0.045 }
	end
	local pieces = {}
	for i, entry in data.Visual.Entries do
		local part = entry.Part
		local way = part.Position - middle
		way = if way.Magnitude > 0.3 then way.Unit else V(math.cos(i), 0.5, math.sin(i))
		pieces[i] = { part.CFrame, part.Size, V(way.X, math.abs(way.Y) + 0.5, way.Z) * (15 + i % 4 * 5), i % 5 - 2, i % 3 + 1 }
	end
	Scene.FinaleEnd = os.clock() + 2.25
	Scene.Sound("Charge", 0.8)
	local film = run(2.2, function(t, this)
		-- darkness comes quickly and leaves slowly
		Scene.Dark = if t < 1.3 then soft(t / 0.22) else 1 - soft((t - 1.3) / 0.8)
		Scene.Sky()
		local pull = if t < FALL then high * 0.25 * soft(t / FALL) else -high * 0.5 * Anime.Out((t - FALL) / 0.8)
		local far = high * 1.1 + 13 - pull
		local eye = floor + away * far + side * (far * 0.34 - t * 1.4) + V(0, 1.6 + high * 0.1, 0)
		local goal = if t < FALL then floor + V(0, high * 0.62 + 6.5 * (1 - soft((t - 0.9) / 0.2)), 0) else floor + V(0, high * 0.62, 0)
		this.Look(CFrame.lookAt(eye, goal) * CFrame.Angles(0, 0, 0.05), 0.16)

		-- the sword: shards fly together, one moment of silence, then it falls
		local up = high + 2.5 + 2 * soft((t - 0.8) / 0.25) -- it lifts a little before it falls
		local drop = math.clamp((t - FALL + 0.1) / 0.1, 0, 1) ^ 2
		local tip = floor + V(0, up * (1 - drop) - 1.5 * drop, 0)
		local gone = soft((t - 1.8) / 0.35)
		local base = CFrame.lookAt(tip, tip + away) * CFrame.Angles(0, (1 - soft(t / 0.95)) * 2.4, 0) * CFrame.new(0, top * scale, 0) * CFrame.Angles(math.pi, 0, 0)
		for i, entry in sword.Entries do
			local k = soft((t - 0.1 - starts[i][2]) / 0.5)
			local there = base * CFrame.new(entry.Offset.Position * scale) * entry.Offset.Rotation
			entry.Part.Size = sizes[i] * math.max(0.02, (0.25 + 0.75 * k) * (1 - gone))
			entry.Part.Transparency = if t < 0.1 then 1 else 0
			sword.Frames[i] = (there + starts[i][1] * (1 - k)) * CFrame.Angles((1 - k) * 5, (1 - k) * 3, 0)
		end
		Workspace:BulkMoveTo(sword.Parts, sword.Frames, Enum.BulkMoveMode.FireCFrameChanged)

		-- the boss trembles, then it breaks into pieces
		local after = t - FALL
		for i, entry in data.Visual.Entries do
			local p, part = pieces[i], entry.Part
			if after < 0 then
				part.CFrame = p[1] + V(math.random() - 0.5, 0, math.random() - 0.5) * 0.35 * t
			else
				local small = 1 - soft((after - 0.35) / 0.75)
				local at = p[1].Position + p[3] * after + V(0, -24 * after * after, 0)
				part.Size = p[2] * math.max(0.02, small)
				part.CFrame = CFrame.new(at.X, math.max(floor.Y + 0.3, at.Y), at.Z) * CFrame.Angles(after * p[4] * 2, after * p[5] * 2, 0) * p[1].Rotation
			end
		end

		if once(this, "Rise", t, 0.05) then
			Anime.Smear(8)
			Anime.Swirl(floor, data.Radius + 7, up + long * 0.7, { color, color:Lerp(WHITE, 0.4) }, 4, 0.95, 1.2)
			Anime.Circle(function()
				return CFrame.new(floor + V(0, 0.25, 0))
			end, data.Radius + 6, color, 1.05)
			Anime.Rocks(floor, data.Radius + 4, 14, C(120, 96, 90), 1.5)
			Anime.Pillar(floor, 0.35, 90, color, 1.05)
		end
		if t > 0.3 and t < 0.85 then
			Fx.Shake(0.25)
		end
		if once(this, "Hit", t, FALL) then
			Scene.Sound("Slam", 0.8)
			Fx.Shake(2.6)
			Anime.Smear(20)
			Anime.Impact(color)
			Anime.Punch(22)
			Anime.Heavy(floor, color, 2.3)
			Anime.Pillar(floor, data.Radius * 0.9, 95, color, 0.9)
			Anime.Swirl(floor, data.Radius + 9, 24, { color, WHITE }, 3, 1, 0.9)
			Anime.Needles(floor + V(0, high * 0.4, 0), high + 12, color:Lerp(WHITE, 0.4), 22, 0.35, true)
		end
		if t < FALL then
			Anime.Lines(0.25 + 0.4 * soft(t / FALL), color, 0.5)
		elseif after > 0.1 and after < 0.5 then
			Fx.Shake(0.9 * (1 - after * 2))
		end
	end, function()
		Scene.Dark = 0
		Scene.Sky()
	end)
	film.Keep(sword)
	film.Keep(data.Visual)
	return true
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
	local under = me.Position - V(0, 2.8, 0)
	Anime.Circle(function()
		return CFrame.lookAt(middle - flat * -2, middle) * CFrame.Angles(math.pi / 2, 0, 0)
	end, 11, main, 1.35)
	Anime.Charge(function()
		return middle
	end, 22, main, 1.25, 36)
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
			Anime.Focus()
			Anime.Lines(0.2 + t * 0.55, main, 0.42)
			Anime.Fov(-t * 9)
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
				Anime.Impact(main)
				Anime.Punch(20 + factor * 2)
				Anime.Needles(middle, 20 + factor * 2, main:Lerp(WHITE, 0.3), 26, 0.5)
				for i = 0, factor - 1 do -- one ring for every step of luck
					Anime.Ring(CFrame.lookAt(middle, middle - flat) * CFrame.Angles(math.pi / 2, 0, 0), 3, 14 + i * 6, if factor >= 5 then Color3.fromHSV(i / 5, 0.6, 1) else main:Lerp(WHITE, i % 2 * 0.5), 0.6, 1.4, i * 0.08)
				end
				Anime.Tornado(under, 8, 15, { main, main:Lerp(WHITE, 0.5), GOLD }, 1.8, 60, true)
				Anime.Pillar(under, 2.6, 60, main, 1)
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
		local zoom = Ui.New("UIScale", { Parent = words, Scale = 2.8 })
		local shine = Ui.Frame({ Name = "Shine", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.62), Size = O(760, 10), Rotation = -24, BackgroundColor3 = WHITE, ZIndex = 56 })
		TweenService:Create(shine, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = O(1100, 0) }):Play()
		for i = 1, if best then 3 else 2 do
			local line = Ui.Stroke(if i % 2 == 0 then WHITE else C(255, 196, 60), 12)
			local ring = Ui.New("Frame", { Name = "Ring", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.62), Size = O(40, 40), BackgroundTransparency = 1, ZIndex = 55 }, { Ui.New("UICorner", { CornerRadius = UDim.new(1, 0) }), line })
			TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, i * 0.06), { Size = O(330 + i * 90, 330 + i * 90) }):Play()
			TweenService:Create(line, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, i * 0.06), { Transparency = 1, Thickness = 1 }):Play()
		end
		Anime.Impact(if best then GOLD else C(120, 240, 130), 0.6)
		TweenService:Create(zoom, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		for i = 1, if best then 26 else 14 do
			local spark = Ui.Frame({ Name = "Spark", Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.62), Size = O(22, 5), Rotation = i * 47, BackgroundColor3 = if i % 3 == 0 then WHITE else C(255, 196, 60), ZIndex = 55 }, { Ui.Corner(3) })
			local angle, far = math.rad(i * 47), 90 + i * 31 % 120
			TweenService:Create(spark, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.42, math.cos(angle) * far * 1.5, 0.62, math.sin(angle) * far * 1.5), Size = O(60, 2), BackgroundTransparency = 1 }):Play()
		end
	end)
	task.delay(0.95, cover.Destroy, cover)
end

return Show
