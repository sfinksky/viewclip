--!nonstrict
-- Anime toolbox: speed lines, dark edges, impact frames, sword arcs, magic circles, lightning, pillars of light.
-- Only pictures, no rules. Everything is made of pooled parts and frames, so nothing has to be downloaded.
-- Focus, Lines and Bars are called every frame while they should be seen; they fade out alone when nobody calls them.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Ui = require(script.Parent:WaitForChild("Ui"))

local Anime = { Folder = nil, Calm = function() return false end }
local C, V, O = Color3.fromRGB, Vector3.new, UDim2.fromOffset
local WHITE, INK = C(255, 255, 255), C(14, 8, 34)
local under = Ui.Under -- full screen, behind the menus
local AWAY = CFrame.new(0, -300, 0)
local function soft(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function out(k) -- fast, then slow
	return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
end
local function bump(k) -- 0, 1, 0
	return math.sin(math.clamp(k, 0, 1) * math.pi)
end
Anime.Out, Anime.Soft = out, soft

-------------------------------------------------------------- dark edges
local edges = {}
for i, def in { { 0, 0, 0.3, 1, 0 }, { 0.7, 0, 0.3, 1, 180 }, { 0, 0, 1, 0.3, 90 }, { 0, 0.7, 1, 0.3, 270 } } do
	edges[i] = Ui.New("Frame", { Name = "Edge", Parent = under, Position = UDim2.fromScale(def[1], def[2]), Size = UDim2.fromScale(def[3], def[4]), BackgroundColor3 = INK, BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, {
		Ui.New("UIGradient", { Rotation = def[5], Transparency = NumberSequence.new(0, 1) }),
	})
end
local focus, focusAt, focusPower = 0, -9, 1
function Anime.Focus(power)
	focusAt, focusPower = os.clock(), power or 1
end

-------------------------------------------------------------- speed lines
local LINES = 46
local lines, lineAt, linePower, lineColor, lineHole, lineNow, lineNext = {}, -9, 0, WHITE, 0.3, 0, 0
for i = 1, LINES do
	lines[i] = Ui.New("Frame", { Name = "Line", Parent = under, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, Visible = false, ZIndex = 3 }, {
		Ui.New("UIGradient", { Transparency = NumberSequence.new(1, 0) }),
	})
end
-- power 0 to 1; hole: how much of the middle stays free
function Anime.Lines(power, color, hole)
	if not Anime.Calm() then
		lineAt, linePower, lineColor, lineHole = os.clock(), power, color or WHITE, hole or 0.34
	end
end
local function drawLines(now)
	local goal = if now - lineAt < 0.06 then linePower else 0
	lineNow += (goal - lineNow) * 0.35
	if lineNow < 0.03 then
		if lines[1].Visible or lines[2].Visible or lines[3].Visible then
			for _, line in lines do
				line.Visible = false
			end
		end
		return
	elseif now < lineNext then
		return
	end
	lineNext = now + 0.045 -- drawn again about 20 times a second, like by hand
	local size = under.Size
	local w, h = size.X.Offset, size.Y.Offset
	local far, thick = math.sqrt(w * w + h * h) / 2, h / 680
	for i, line in lines do
		line.Visible = i <= LINES * (0.35 + 0.65 * lineNow)
		local angle = (i + math.random() * 0.9) / LINES * math.pi * 2
		local ca, sa = math.cos(angle), math.sin(angle)
		local edge = 1 / math.sqrt((ca / w * 2) ^ 2 + (sa / h * 2) ^ 2) -- an oval hole that fits the screen
		local from = edge * (lineHole + 0.3 * (1 - lineNow) + math.random() * 0.34)
		local long = math.max(20, far - from + 30)
		line.Position = UDim2.new(0.5, ca * (from + long / 2), 0.5, sa * (from + long / 2))
		line.Size = O(long, (2 + math.random() ^ 2 * 15) * (0.5 + lineNow * 0.6) * thick)
		line.Rotation = math.deg(angle)
		line.BackgroundColor3 = if i % 3 == 0 then lineColor else WHITE
		line.BackgroundTransparency = 1 - math.min(1, lineNow) * 0.85
	end
end

-------------------------------------------------------------- cinema bars
-------------------------------------------------------------- mood: the whole world gets another light. Called every frame.
local moodAt, moodPower, moodColor, moodNow = -9, 0, WHITE, 0
function Anime.Mood(power, color)
	if not Anime.Calm() then
		moodAt, moodPower, moodColor = os.clock(), power, color
	end
end
-------------------------------------------------------------- lens: Fov is called every frame, Punch is one kick that fades away
local LENS = 70 -- normal field of view in Roblox
local fovAt, fovNow, punch, bent = -9, 0, 0, false
function Anime.Fov(more)
	fovAt, fovNow = os.clock(), more
end
function Anime.Punch(more)
	if not Anime.Calm() then
		punch = more
	end
end

local bars, barAt, barNow = {}, -9, 0
for i = 1, 2 do
	bars[i] = Ui.New("Frame", { Name = "Bar", Parent = under, AnchorPoint = Vector2.new(0, i - 1), Position = UDim2.fromScale(0, i - 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = INK, Visible = false, ZIndex = 4 })
end
function Anime.Bars()
	barAt = os.clock()
end

-------------------------------------------------------------- impact frame: one dark picture with white rays, then light. Never more than one in half a second.
local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "AnimeTint"
tint.Parent = Lighting
local flash = Ui.New("Frame", { Name = "Flash", Parent = under, Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Visible = false, ZIndex = 1 })
local hitAt, hitColor, hitPower = -9, WHITE, 1
function Anime.Impact(color, power)
	local now = os.clock()
	if not Anime.Calm() and now - hitAt > 0.5 then
		hitAt, hitColor, hitPower = now, color or WHITE, power or 1
	end
end
local function drawImpact(now)
	local t = now - hitAt
	moodNow += ((if now - moodAt < 0.08 then moodPower else 0) - moodNow) * 0.2
	if t > 0.5 then
		flash.Visible = false
		if moodNow > 0.01 then
			tint.Saturation, tint.Contrast, tint.Brightness, tint.TintColor = -0.25 * moodNow, 0.3 * moodNow, -0.16 * moodNow, WHITE:Lerp(moodColor, 0.55 * moodNow)
		elseif tint.Contrast ~= 0 then
			tint.Saturation, tint.Contrast, tint.Brightness, tint.TintColor = 0, 0, 0, WHITE
		end
		return
	end
	flash.Visible = true
	if t < 0.075 then -- black and white drawing
		flash.BackgroundColor3, flash.BackgroundTransparency = INK, 1 - 0.62 * hitPower
		tint.Saturation, tint.Contrast, tint.Brightness, tint.TintColor = -hitPower, 0.9 * hitPower, 0, WHITE
		Anime.Lines(1, WHITE, 0.16)
	else
		local k = (t - 0.075) / 0.425
		flash.BackgroundColor3, flash.BackgroundTransparency = hitColor:Lerp(WHITE, 0.7), 1 - 0.75 * hitPower * (1 - out(k))
		tint.Saturation, tint.Contrast, tint.Brightness = 0.35 * (1 - k), 0.25 * (1 - k), 0.1 * (1 - k)
		tint.TintColor = WHITE:Lerp(hitColor, 0.25 * (1 - k))
		Anime.Lines(0.9 * (1 - k), hitColor, 0.3)
	end
end

-------------------------------------------------------------- soft light around everything that glows, and a short blur for very fast moves
local blur, blurNow = Instance.new("BlurEffect"), 0
local bloom = Lighting:FindFirstChild("Glow") or Instance.new("BloomEffect") -- the village already has one; it only gets stronger
bloom.Name, bloom.Parent = "Glow", Lighting
local GLOW = 0.45
Anime.Cave = 0 -- lights glow more in a dungeon
blur.Name, blur.Size, blur.Parent = "AnimeBlur", 0, Lighting
function Anime.Smear(size)
	if not Anime.Calm() then
		blurNow = size
	end
end

-------------------------------------------------------------- manga words on the screen
local shout = nil
function Anime.Shout(text, color, size, seconds, y)
	if shout then
		shout:Destroy()
	end
	shout = Ui.Text({ Name = "Shout", Parent = Ui.Root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y or 0.24), Size = O(900, 130), Text = text, FontFace = Ui.Wild, TextSize = size or 84, TextColor3 = color, Rotation = math.random(-7, -3), ZIndex = 56 })
	local me = shout
	Ui.Stroke(INK, 7, true).Parent = me
	local zoom = Ui.New("UIScale", { Parent = me, Scale = 1.9 })
	TweenService:Create(zoom, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
	task.delay(seconds or 0.7, function()
		if shout == me then
			shout = nil
		end
		me:Destroy()
	end)
	return me
end

-------------------------------------------------------------- pool of parts and the list of running effects
local spare, effects, count = {}, {}, 0
local MOST = 420
local BLOCK, BALL = Enum.PartType.Block, Enum.PartType.Ball
local function take(shape, color, dull)
	local p = table.remove(spare)
	if not p then
		if count >= MOST then
			return nil
		end
		count += 1
		p = Instance.new("Part")
		p.Name = "Fx"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = Anime.Folder
	end
	p.Shape = shape
	p.Material = if dull then Enum.Material.SmoothPlastic else Enum.Material.Neon
	p.Color = color
	p.Transparency = 0
	return p
end
-- n parts that live for some seconds. draw(t, k, parts, frames): k runs from 0 to 1
local function play(seconds, n, shape, color, draw, dull, wait)
	local me = { Parts = {}, Frames = {}, Start = os.clock() + (wait or 0), Seconds = seconds, Draw = draw }
	for i = 1, n do
		local p = take(shape, color, dull)
		if not p then
			break
		end
		p.CFrame = AWAY
		me.Parts[i], me.Frames[i] = p, AWAY
	end
	if me.Parts[1] then
		table.insert(effects, me)
	end
	return me
end
local function drop(me)
	for i, p in me.Parts do
		me.Frames[i] = AWAY
		table.insert(spare, p)
	end
	Workspace:BulkMoveTo(me.Parts, me.Frames, Enum.BulkMoveMode.FireCFrameChanged)
end
local function aim(from, to) -- a CFrame in the middle that looks from one point to the other
	local way = to - from
	return CFrame.lookAt(from:Lerp(to, 0.5), to, if math.abs(way.Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0))
end

-------------------------------------------------------------- ribbons of light: smooth curves that glow (Beams, no pictures needed)
local lights, spareBeams, beams = {}, {}, 0
local MOST_BEAMS = 220
local function takeBeam()
	local b = table.remove(spareBeams)
	if not b then
		beams += 1
		local a0, a1, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		beam.Name, a0.Name, a1.Name = "FxBeam", "FxPoint", "FxPoint"
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Segments, beam.Enabled = true, 0.45, 0, 14, false
		a0.Parent, a1.Parent, beam.Parent = Workspace.Terrain, Workspace.Terrain, Workspace.Terrain
		b = { Beam = beam, A0 = a0, A1 = a1 }
	end
	return b
end
-- n beams that live for some seconds. draw(t, k, list): k runs from 0 to 1
local function shine(seconds, n, draw, wait)
	if Anime.Calm() or beams - #spareBeams + n > MOST_BEAMS then
		return
	end
	local me = { List = {}, Start = os.clock() + (wait or 0), Seconds = seconds, Draw = draw }
	for i = 1, n do
		me.List[i] = takeBeam()
	end
	table.insert(lights, me)
end
local function dropBeams(me)
	for _, b in me.List do
		b.Beam.Enabled = false
		table.insert(spareBeams, b)
	end
end
-- from the soft light outside to the white heart: width, transparency, how white
local LAYERS = { { 2.6, 0.9, 0 }, { 1.5, 0.66, 0 }, { 1, 0.2, 0.12 }, { 0.34, 0, 1 } }
-- points: { Position, Direction, Width, Clear }; uses (#points - 1) * layers beams, starting behind "from"
local function ribbon(list, from, points, color, layers, clear)
	local first = #LAYERS - layers
	for n = 1, #points - 1 do
		local a, b = points[n], points[n + 1]
		local way = b[1] - a[1]
		local long = way.Magnitude
		for l = 1, layers do
			local me = list[from + (n - 1) * layers + l]
			local def = LAYERS[first + l]
			local beam = me.Beam
			if long < 0.02 or a[3] + b[3] < 0.01 then
				beam.Enabled = false
				continue
			end
			local function at(point) -- X of the attachment is the direction of the curve
				local dir = if point[2].Magnitude > 0.001 then point[2].Unit else way.Unit
				return CFrame.lookAt(point[1], point[1] + dir, if math.abs(dir.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)) * CFrame.Angles(0, math.pi / 2, 0)
			end
			me.A0.CFrame, me.A1.CFrame = at(a), at(b)
			beam.CurveSize0, beam.CurveSize1 = long * 0.36, long * 0.36
			beam.Width0, beam.Width1 = a[3] * def[1], b[3] * def[1]
			beam.ZOffset = l * 0.06
			beam.Color = ColorSequence.new(color:Lerp(WHITE, def[3]))
			local function hidden(point)
				return 1 - (1 - def[2]) * (1 - math.clamp((clear or 0) + (point[4] or 0), 0, 1))
			end
			beam.Transparency = NumberSequence.new(hidden(a), hidden(b))
			beam.Enabled = true
		end
	end
end
-- light runs along a path. path(s): position for s from 0 to 1; long: length of the light compared to the path
function Anime.Stream(path, seconds, color, width, long, wait)
	local PIECES, LAYER = 4, 3
	long = long or 0.5
	shine(seconds, PIECES * LAYER, function(_, k, list)
		local head, points = k * (1 + long), {}
		for i = 0, PIECES do
			local s = math.clamp(head - long * (1 - i / PIECES), 0, 1)
			local here = path(s)
			local way = path(math.min(1, s + 0.02)) - path(math.max(0, s - 0.02))
			points[i + 1] = { here, way, width * ({ 0, 0.65, 1, 0.85, 0.12 })[i + 1], if i == 0 then 0.7 else 0 }
		end
		ribbon(list, 0, points, color, LAYER, soft((k - 0.7) / 0.3) * 0.7)
	end, wait)
end
-- n streams that wind around something and rise
function Anime.Swirl(position, r, high, colors, n, seconds, turns, wait)
	for i = 1, n do
		local start = i / n * math.pi * 2
		Anime.Stream(function(s)
			local a = start + s * (turns or 1.3) * math.pi * 2
			local far = r * (1 - 0.55 * s)
			return position + V(math.cos(a) * far, 0.2 + high * s ^ 1.3, math.sin(a) * far)
		end, seconds, if type(colors) == "table" then colors[(i - 1) % #colors + 1] else colors, 0.32 + r * 0.03, 0.55, (wait or 0) + i * 0.05)
	end
end
-- bright sparks that fly away and fall down again
function Anime.Sparks(position, color, n, power, wait)
	local each = {}
	for i = 1, n do
		local a, up = i * 2.4 + math.random(), 0.35 + math.random() * 0.9
		each[i] = { V(math.cos(a), up, math.sin(a)) * power * (0.5 + math.random() * 0.7), 0.55 + math.random() * 0.45 }
	end
	play(0.8, n, BLOCK, color, function(t, _, parts, frames)
		for i, p in parts do
			local speed, life = each[i][1], each[i][2] * 0.8
			local left = 1 - t / life
			if left <= 0 then
				frames[i] = AWAY
				continue
			end
			local now = speed + V(0, -34 * t, 0)
			local at = position + speed * t + V(0, -17 * t * t, 0)
			local thick = 0.13 * left + 0.02
			p.Size = V(thick, thick, 0.25 + now.Magnitude * 0.045 * left)
			p.Color = WHITE:Lerp(color, math.min(1, t * 3))
			frames[i] = CFrame.lookAt(at, at + now)
		end
	end, false, wait)
end
-- glowing cracks in the floor: they shoot out, burn and cool down
function Anime.Crack(position, r, color, n, seconds, wait)
	local PIECES, lines = 4, {}
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.5
		local long, at = r * (0.6 + math.random() * 0.5) / PIECES, V(0, 0, 0)
		lines[i] = { Wide = 0.36 + r * 0.034 }
		for k = 1, PIECES do
			a += (math.random() - 0.5) * 0.9
			local to = at + V(math.cos(a), 0, math.sin(a)) * long
			lines[i][k] = { at, to }
			at = to
		end
	end
	for layer = 1, 2 do -- burnt floor below, light above
		play(seconds, n * PIECES, BLOCK, color, function(_, k, parts, frames)
			local head = out(k / 0.16) * PIECES
			local heat = 1 - soft((k - 0.35) / 0.5)
			for i, p in parts do
				local line, piece = lines[(i - 1) // PIECES + 1], (i - 1) % PIECES + 1
				local grown = math.clamp(head - piece + 1, 0, 1)
				if grown <= 0 then
					frames[i] = AWAY
					continue
				end
				local a, b = line[piece][1], line[piece][2]
				b = a:Lerp(b, grown)
				local wide = line.Wide * (1.15 - piece * 0.24) * (if layer == 1 then 2.3 else 1)
				p.Size = V(math.max(0.04, wide * (if layer == 1 then 1 else 0.35 + 0.65 * heat)), 0.06, (b - a).Magnitude + wide * 0.5)
				if layer == 1 then
					p.Color = color:Lerp(INK, 0.86)
					p.Transparency = 0.3 + 0.7 * soft((k - 0.5) / 0.3)
				else
					p.Color = color:Lerp(WHITE, 0.3 + 0.55 * math.max(0, 1 - k * 3))
					p.Transparency = soft((k - 0.55) / 0.4)
				end
				frames[i] = aim(position + a + V(0, 0.04 + layer * 0.05, 0), position + b + V(0, 0.04 + layer * 0.05, 0))
			end
		end, layer == 1, wait)
	end
end
-- pieces of the floor jump up, float for a moment and fall down
function Anime.Rocks(position, r, n, color, seconds, wait)
	local each = {}
	for i = 1, n do
		local a = i * 2.4 + math.random()
		each[i] = { At = V(math.cos(a), 0, math.sin(a)) * r * (0.35 + math.random() * 0.75), High = (1.5 + math.random() * 3.6) * (0.6 + r * 0.06), Size = V(0.5 + math.random(), 0.4 + math.random() * 0.6, 0.5 + math.random() * 0.8) * (0.45 + r * 0.045), Late = math.random() * 0.1, Turn = math.random() * 5 - 2.5 }
	end
	play(seconds, n, BLOCK, color, function(t, k, parts, frames)
		for i, p in parts do
			local e = each[i]
			local now = math.clamp((k - e.Late) / (1 - e.Late), 0, 1)
			local up = if now < 0.6 then out(now / 0.45) else 1 - math.clamp((now - 0.6) / 0.34, 0, 1) ^ 2
			p.Size = e.Size * (1 - soft((now - 0.92) / 0.08) * 0.95)
			p.Color = color:Lerp(INK, 0.15 + i % 3 * 0.14)
			frames[i] = CFrame.new(position + e.At * (1 + 0.25 * up) + V(0, e.High * up - 0.2, 0)) * CFrame.Angles(i + t * e.Turn, i * 2 + t * e.Turn * 0.7, i * 3)
		end
	end, true, wait)
end
-- the heavy hit: cracks, rocks, sparks, one ring and streams of light over the floor
function Anime.Heavy(position, color, size, wait, floorColor)
	size = size or 1
	wait = wait or 0
	Anime.Crack(position, 8 * size, color, 7, 1.15, wait)
	Anime.Rocks(position, 6 * size, math.floor(9 + 4 * size), floorColor or C(150, 120, 100), 1.1, wait)
	Anime.Sparks(position + V(0, 0.4, 0), color, math.floor(14 + 8 * size), 15 + 7 * size, wait)
	Anime.Ring(CFrame.new(position + V(0, 0.3, 0)), 1, 10 * size, color, 0.45, 0.7 * size, wait)
	local spin = math.random() * 6
	for i = 0, 2 do
		local a, bend = spin + i * 2.1, if i % 2 == 0 then 1.5 else -1.5
		Anime.Stream(function(s)
			local now, far = a + s * bend, 0.6 + 9.5 * size * s
			return position + V(math.cos(now) * far, 0.35 + math.sin(s * math.pi) * 0.9 * size, math.sin(now) * far)
		end, 0.55, color, 0.5 * size, 0.6, wait + i * 0.03)
	end
end

-- sword arc. cf: middle, the arc lies flat in it and -Z is its front. from, to: angles; negative way = other direction
function Anime.Slash(cf, r, color, from, to, width, seconds, wait)
	local PIECES = 4
	width = width or 1
	local turn = if to > from then 1 else -1
	local function arc(list, first, layers, far, tail, head, wide, clear)
		local points = {}
		for i = 0, PIECES do
			local a = from + (to - from) * (tail + (head - tail) * i / PIECES)
			local here = cf * CFrame.Angles(0, -a, 0)
			points[i + 1] = { (here * CFrame.new(0, 0, -far)).Position, here:VectorToWorldSpace(V(turn, 0, 0)), wide * ({ 0, 0.5, 0.95, 1, 0 })[i + 1], if i == 0 then 0.5 else 0 }
		end
		ribbon(list, first, points, color, layers, clear)
	end
	shine(seconds or 0.3, PIECES * 4 + PIECES * 2, function(_, k, list)
		local head, tail = out(k / 0.42), soft((k - 0.3) / 0.7)
		local big = r * (1 + 0.1 * k)
		arc(list, 0, 4, big, tail * 0.96, math.max(head, tail * 0.96), width * 0.4 * (1 - 0.45 * k), k * k * 0.5)
		-- a thin second line that comes a little later: the wind of the blade
		arc(list, PIECES * 4, 2, big * 1.13, tail * 0.9, math.max(head * 0.94, tail * 0.9), width * 0.1, 0.2 + k * 0.5)
	end, wait)
end
-- a quick bright cut across something
function Anime.Cut(position, long, color, turn, wait)
	local camera = Workspace.CurrentCamera.CFrame
	local flat = CFrame.new(position) * camera.Rotation * CFrame.Angles(0, 0, turn or math.random() * math.pi)
	play(0.24, 2, BLOCK, color, function(_, k, parts, frames)
		local size = out(k / 0.35) * long
		local thin = (1 - soft((k - 0.3) / 0.7))
		for i, p in parts do
			p.Size = V(size * (if i == 1 then 1 else 0.8), math.max(0.02, (if i == 1 then 0.34 else 0.14) * thin), 0.05)
			p.Color = if i == 1 then color else WHITE
			p.Transparency = if i == 1 then 0.3 else 0
			frames[i] = flat * CFrame.new(0, 0, if i == 1 then 0.6 else 0.9)
		end
	end, false, wait)
end
-- long needles in all directions: the classic anime hit
function Anime.Needles(position, r, color, n, seconds, half, thin)
	local ways = {}
	for i = 1, n or 14 do
		local y = 1 - (i - 0.5) / (n or 14) * (if half then 0.9 else 2)
		local a, ring = i * 2.4 + math.random(), math.sqrt(math.max(0, 1 - y * y))
		ways[i] = { V(math.cos(a) * ring, y, math.sin(a) * ring), 0.55 + math.random() * 0.6 }
	end
	play(seconds or 0.28, #ways, BLOCK, color, function(_, k, parts, frames)
		for i, p in parts do
			local way, size = ways[i][1], ways[i][2] * r
			local near, far = size * (0.12 + 0.88 * soft((k - 0.25) / 0.75)), size * (0.2 + 0.95 * out(k / 0.5))
			local thick = math.max(0.03, (thin or r * 0.05) * (1 - k))
			p.Size = V(thick, thick, math.max(0.05, far - near))
			p.Color = if i % 2 == 0 then WHITE else color
			frames[i] = aim(position + way * near, position + way * far)
		end
	end)
end
-- ring of blocks that grows; cf: Y axis is the normal
function Anime.Ring(cf, from, to, color, seconds, thick, wait)
	local ARCS = 6
	shine(seconds or 0.45, ARCS * 3, function(t, k, list)
		local r = from + (to - from) * out(k)
		local wide = (thick or 0.7) * 0.75 * (1 - k) ^ 0.8
		local points = {}
		for i = 0, ARCS do
			local here = cf * CFrame.Angles(0, i / ARCS * math.pi * 2 + t, 0)
			points[i + 1] = { (here * CFrame.new(r, 0, 0)).Position, here:VectorToWorldSpace(V(0, 0, -1)), wide, 0 }
		end
		ribbon(list, 0, points, color, 3, k * k * 0.8)
	end, wait)
end
-- column of light
function Anime.Pillar(position, r, high, color, seconds, wait)
	shine(seconds or 0.7, 4, function(t, k, list)
		local up, thin = out(k / 0.2), 1 - soft((k - 0.4) / 0.6)
		local wide = r * 0.95 * thin * (1 + 0.06 * math.sin(t * 50))
		local way = V(0, 1, 0)
		ribbon(list, 0, { { position, way, wide * 1.25, 0 }, { position + way * math.max(0.1, high * up), way, wide * 0.5, 1 } }, color, 4, 0)
	end, wait)
end
-- sharp pieces shoot out of the ground (ice, rock, crystals) and sink again
-- front: a direction that stays free, so that they never hide what is in the middle
function Anime.Spikes(position, r, high, color, n, seconds, dull, front)
	local each = {}
	for i = 1, n or 10 do
		local a = i / (n or 10) * math.pi * 2
		if front and V(-math.sin(a), 0, -math.cos(a)):Dot(front) > 0.25 then
			continue
		end
		each[#each + 1] = { Angle = i / (n or 10) * math.pi * 2 + math.random() * 0.3, Far = r * (0.75 + math.random() * 0.45), High = high * (0.5 + math.random() * 0.7), Late = math.random() * 0.12 }
	end
	play(seconds or 1, #each, BLOCK, color, function(_, k, parts, frames)
		for i, p in parts do
			local e = each[i]
			local up = out((k - e.Late) / 0.14) * (1 - soft((k - 0.72) / 0.28))
			local wide = e.High * 0.24
			p.Size = V(wide, e.High, wide)
			p.Color = color:Lerp(WHITE, i % 3 * 0.25)
			frames[i] = CFrame.new(position) * CFrame.Angles(0, e.Angle, 0) * CFrame.new(0, e.High * (up - 0.55), -e.Far) * CFrame.Angles(-0.55, 0, 0) * CFrame.Angles(0, math.pi / 4, 0)
		end
	end, dull)
end
-- lightning
function Anime.Bolt(from, to, color, wide, seconds, wait)
	local N, points, nextDraw = 9, {}, 0
	local way = to - from
	play(seconds or 0.3, N * 2, BLOCK, color, function(t, k, parts, frames)
		if t >= nextDraw then
			nextDraw = t + 0.045
			for i = 0, N do
				local loose = math.sin(i / N * math.pi) * way.Magnitude * 0.11
				points[i] = from + way * (i / N) + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * loose
			end
		end
		for i, p in parts do
			local n = (i - 1) % N + 1
			local a, b = points[n - 1], points[n]
			local thick = (wide or 0.5) * (if i > N then 0.45 else 1) * (1 - k * 0.8)
			p.Size = V(thick, thick, (b - a).Magnitude + thick * 0.6)
			p.Color = if i > N then WHITE else color
			p.Transparency = if i > N then 0 else 0.4
			frames[i] = aim(a, b)
		end
	end, false, wait)
end
-- light flies into the middle: something big is coming. where(): the middle, because it may move
function Anime.Charge(where, r, color, seconds, n)
	play(seconds, n or 26, BLOCK, color, function(t, k, parts, frames)
		local middle = where()
		for i, p in parts do
			local far = 1 - (t * 1.9 + i * 0.618) % 1
			local a, b = i * 2.4 + t * 1.5, (i * 1.7) % math.pi - math.pi / 2
			local way = V(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b))
			local at = middle + way * (0.8 + far * r)
			local size = 0.07 + 0.16 * (1 - far) * (0.5 + k)
			p.Size = V(size, size, size * 3 + far * r * 0.16)
			p.Color = if i % 3 == 0 then WHITE else color
			p.Transparency = far * 0.5
			frames[i] = aim(at, middle)
		end
	end)
end
-- magic circle: two rings, a star inside, signs that turn. where(): the CFrame, Y is the normal
function Anime.Circle(where, r, color, seconds)
	local N = 20
	play(seconds, N + N // 2 + 6 + 6, BLOCK, color, function(t, k, parts, frames)
		local cf = where()
		local size = r * out(k / 0.2) * (1 - soft((k - 0.82) / 0.18))
		for i, p in parts do
			p.Color = color:Lerp(WHITE, if i <= N then 0.15 else 0.45)
			p.Transparency = 0.1
			if i <= N then
				p.Size = V(r * 0.05, 0.08, size * 0.33)
				frames[i] = cf * CFrame.Angles(0, i / N * math.pi * 2 + t, 0) * CFrame.new(size, 0, 0)
			elseif i <= N + N // 2 then
				p.Size = V(r * 0.035, 0.08, size * 0.44)
				frames[i] = cf * CFrame.Angles(0, i / (N // 2) * math.pi * 2 - t * 1.6, 0) * CFrame.new(size * 0.66, 0, 0)
			elseif i <= N + N // 2 + 6 then -- two triangles
				p.Size = V(r * 0.035, 0.08, size * 1.5)
				frames[i] = cf * CFrame.Angles(0, i * math.pi / 3 + t * 1.3, 0) * CFrame.new(size * 0.43, 0, 0)
			else
				p.Size = V(r * 0.13, 0.1, r * 0.13)
				frames[i] = cf * CFrame.Angles(0, i * math.pi / 3 - t * 2.2, 0) * CFrame.new(size * 0.83, 0, 0) * CFrame.Angles(0, t * 5, 0)
			end
		end
	end)
end
-- round cartoon clouds
function Anime.Smoke(position, r, color, n, seconds, up)
	local each = {}
	for i = 1, n or 9 do
		each[i] = { i * 2.4 + math.random(), 0.5 + math.random() * 0.5, math.random() * 0.2 }
	end
	play(seconds or 0.7, #each, BALL, color, function(_, k, parts, frames)
		for i, p in parts do
			local e = each[i]
			local now = math.clamp((k - e[3]) / (1 - e[3]), 0, 1)
			local size = math.max(0.05, r * 0.5 * e[2] * (if now < 0.3 then out(now / 0.3) else 1 - soft((now - 0.3) / 0.7)))
			p.Size = V(size, size, size)
			p.Color = color:Lerp(WHITE, i % 3 * 0.3)
			frames[i] = CFrame.new(position + V(math.cos(e[1]) * out(now) * r * e[2], (up or 0.25) * r * now + size * 0.3, math.sin(e[1]) * out(now) * r * e[2]))
		end
	end, true)
end
-- flames (or leaves, petals, light) that turn upwards
function Anime.Tornado(position, r, high, colors, seconds, n, flat)
	play(seconds, n or 40, BLOCK, colors[1], function(t, k, parts, frames)
		local power = out(k / 0.2) * (1 - soft((k - 0.75) / 0.25))
		for i, p in parts do
			local up = (t * 0.9 + i * 0.618) % 1
			local angle, far = i * 2.4 + t * 9 - up * 3, r * (0.25 + up * 0.85) * power
			local size = (if flat then 0.55 else 0.9) * math.sin(up * math.pi) ^ 0.6 * power + 0.03
			p.Size = if flat then V(size, 0.08, size * 1.5) else V(size, size, size)
			p.Color = colors[i % #colors + 1]
			frames[i] = CFrame.new(position + V(math.cos(angle) * far, up * high, math.sin(angle) * far)) * CFrame.Angles(t * 6 + i, angle, t * 4)
		end
	end)
end
-- things that fall down diagonally like meteors and hit the floor
function Anime.Meteors(position, r, color, n, seconds)
	for i = 1, n do
		local a = i * 2.4
		local goal = position + V(math.cos(a) * r * (0.5 + i % 3 * 0.3), 0, math.sin(a) * r * (0.5 + i % 3 * 0.3))
		local from = goal + V(14, 34, -6)
		local hit = false
		play(0.5, 7, BLOCK, color, function(t, k, parts, frames)
			local head = from:Lerp(goal, math.min(1, k / 0.8))
			for j, p in parts do
				local size = math.max(0.05, (1.5 - j * 0.18) * (1 - soft((k - 0.8) / 0.2)))
				p.Size = V(size, size, size * (if j == 1 then 1 else 2))
				p.Color = color:Lerp(WHITE, math.max(0, 1 - j * 0.3))
				frames[j] = CFrame.lookAt(head + (from - goal).Unit * (j - 1) * 1.3, goal + V(0, 0.01, 0)) * CFrame.Angles(0, 0, t * 20)
			end
			if k >= 0.8 and not hit then
				hit = true
				Anime.Needles(goal, 5, color, 9, 0.25, true)
				Anime.Smoke(goal, 2.6, color, 4, 0.5)
			end
		end, false, (i - 1) * seconds / n)
	end
end
-- glowing copies of a character that stay behind and fade away
function Anime.Ghost(character, color, seconds)
	local found = {}
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
			table.insert(found, { part.CFrame, part.Size })
		end
	end
	play(seconds or 0.3, #found, BLOCK, color, function(_, k, parts, frames)
		for i, p in parts do
			p.Size = found[i][2] * (1 - k * 0.3)
			p.Transparency = 0.45 + k * 0.5
			frames[i] = found[i][1]
		end
	end)
end
-- a magic ball with a tail that flies and explodes. style 1: straight, 2: two turn around each other, 3: three from the sides
function Anime.Missile(from, goal, color, size, seconds, style, strong)
	local side = (goal - from):Cross(V(0, 1, 0))
	side = if side.Magnitude > 0.1 then side.Unit else V(1, 0, 0)
	local heads = if style == 1 then 1 else style
	local TAIL = 2
	local function path(k, h, t)
		local at = from:Lerp(goal, k)
		if style == 2 then
			local a = k * 11 + h * math.pi
			at += (side * math.cos(a) + V(0, math.sin(a), 0)) * 1.1 * bump(k)
		elseif style == 3 then
			at += (side * (h - 2) * 4.5 + V(0, if h == 2 then 3.4 else 0.8, 0)) * bump(k)
		end
		return at
	end
	play(seconds, heads * TAIL, BALL, color, function(t, k, parts, frames)
		for i, p in parts do
			local h, n = (i - 1) // TAIL + 1, (i - 1) % TAIL
			local big = size * (if n == 0 then 0.75 elseif n == 1 then 1.2 else 1.15 - n * 0.15) * (if heads > 1 then 0.75 else 1)
			p.Size = V(big, big, big)
			p.Color = if n == 0 then WHITE else color:Lerp(WHITE, math.max(0, 0.3 - n * 0.1))
			p.Transparency = if n == 0 then 0 else n * 0.1
			frames[i] = CFrame.new(path(math.max(0, k - math.max(0, n - 1) * 0.055), h, t) + (if n == 0 then V(0, 0.01, 0) else Vector3.zero))
		end
	end)
	for h = 1, heads do -- a long tail of light
		Anime.Stream(function(k)
			return path(k, h, 0)
		end, seconds * 1.45, color, size * (if heads > 1 then 0.5 else 0.72), 0.45)
	end
	task.delay(seconds, function()
		Anime.Needles(goal, size * (if strong then 5 else 3.4), color, if strong then 14 else 9, 0.26)
		Anime.Sparks(goal, color, if strong then 20 else 9, if strong then 19 else 12)
		Anime.Ring(CFrame.new(goal) * CFrame.Angles(0.5, 0, 0.3), 0.5, size * 3.4, color, 0.35, 0.6)
	end)
end

-------------------------------------------------------------- every rarity has its own element. power 1: full show, 0.5: small
Anime.Colors = {
	Common = C(235, 240, 255), Uncommon = C(96, 224, 96), Rare = C(80, 180, 255), Epic = C(186, 92, 255),
	Legendary = C(255, 186, 40), Mythical = C(255, 70, 130), Secret = C(30, 16, 60), Eternal = C(120, 255, 240),
}
function Anime.Element(rarity, at, power, front)
	if Anime.Calm() then
		return
	end
	local p = power or 1
	local color = Anime.Colors[rarity] or WHITE
	local floor = CFrame.new(at + V(0, 0.15, 0))
	if rarity == "Common" then -- clouds
		Anime.Smoke(at, 7 * p, WHITE, 12, 0.8)
		Anime.Ring(floor, 1, 9 * p, color, 0.5)
	elseif rarity == "Uncommon" then -- wind and leaves
		Anime.Tornado(at, 6 * p, 11 * p, { C(96, 224, 96), C(170, 250, 110), C(40, 170, 90) }, 1.3, 46, true)
		Anime.Ring(floor, 1, 12 * p, color, 0.5)
	elseif rarity == "Rare" then -- ice
		Anime.Spikes(at, 5.5 * p, 6.5 * p, C(110, 200, 255), 18, 1.3, false, front)
		Anime.Spikes(at, 9 * p, 4 * p, C(190, 236, 255), 16, 1.15, false, front)
		Anime.Ring(floor, 1, 16 * p, color, 0.55)
		Anime.Needles(at + V(0, 2, 0), 9 * p, C(200, 240, 255), 16, 0.35, true)
	elseif rarity == "Epic" then -- lightning
		for i = 1, 6 do
			local a = i * math.pi / 3
			local spot = at + V(math.cos(a), 0, math.sin(a)) * 7 * p
			Anime.Bolt(spot + V(math.cos(a) * 4, 26, math.sin(a) * 4), spot, color, 0.7, 0.3, i * 0.11)
		end
		Anime.Circle(function() return floor end, 8 * p, color, 1.2)
		Anime.Pillar(at, 1.6 * p, 34, color, 0.8)
	elseif rarity == "Legendary" then -- fire and sun
		Anime.Tornado(at, 7 * p, 15 * p, { C(255, 226, 80), C(255, 150, 30), C(255, 84, 30), C(255, 244, 190) }, 1.4, 60)
		Anime.Pillar(at, 2.4 * p, 46, color, 1)
		Anime.Ring(floor, 2, 20 * p, color, 0.6, 1.2)
		Anime.Needles(at + V(0, 3, 0), 15 * p, C(255, 220, 110), 20, 0.45, true)
	elseif rarity == "Mythical" then -- meteors and petals
		Anime.Meteors(at, 11 * p, color, 7, 0.8)
		Anime.Tornado(at, 8 * p, 12 * p, { C(255, 120, 170), C(255, 200, 220), C(255, 60, 110) }, 1.5, 50, true)
		Anime.Circle(function() return floor end, 10 * p, color, 1.4)
		Anime.Pillar(at, 2.4 * p, 50, color, 1.1)
	elseif rarity == "Secret" then -- darkness breaks open
		for i = 1, 5 do
			Anime.Cut(at + V(0, 3, 0), 26 * p, if i % 2 == 0 then C(190, 90, 255) else C(40, 20, 80), i * 0.63, i * 0.07)
		end
		Anime.Spikes(at, 7 * p, 9 * p, C(36, 18, 70), 20, 1.5, true, front)
		Anime.Tornado(at, 9 * p, 14 * p, { C(24, 12, 50), C(120, 50, 220), C(60, 24, 120) }, 1.6, 56)
		Anime.Pillar(at, 2.8 * p, 56, C(140, 60, 255), 1.1)
	else -- Eternal: everything, in all colours
		for i = 0, 5 do
			local tone = Color3.fromHSV(i / 6, 0.6, 1)
			local a = i * math.pi / 3
			Anime.Pillar(at + V(math.cos(a), 0, math.sin(a)) * 8 * p, 1, 50, tone, 1, i * 0.08)
			Anime.Ring(floor * CFrame.new(0, i * 1.6, 0), 2, (22 - i * 2) * p, tone, 0.7, 1, i * 0.07)
		end
		Anime.Pillar(at, 3.2 * p, 70, C(255, 250, 220), 1.4)
		Anime.Circle(function() return floor * CFrame.new(0, 0.1, 0) end, 13 * p, color, 1.8)
		Anime.Meteors(at, 13 * p, C(255, 240, 160), 8, 0.9)
		Anime.Needles(at + V(0, 4, 0), 22 * p, WHITE, 26, 0.6, true)
	end
end

-- the clean version for hatching: one beam, one ring and ONE thing that only this rarity has
function Anime.Signature(rarity, at, front)
	if Anime.Calm() then
		return
	end
	local color = if rarity == "Secret" then C(160, 80, 255) else Anime.Colors[rarity] or WHITE
	local floor = CFrame.new(at + V(0, 0.15, 0))
	Anime.Ring(floor, 2, 15, color, 0.6, 0.8)
	if rarity ~= "Common" then
		Anime.Pillar(at, 1.5, 44, color, 0.8)
	end
	if rarity == "Common" then -- a soft cloud
		Anime.Smoke(at, 5, WHITE, 8, 0.6, 0.2)
	elseif rarity == "Uncommon" then -- a few leaves
		Anime.Tornado(at, 6, 11, { C(96, 224, 96), C(170, 250, 110) }, 1.2, 10, true)
		Anime.Swirl(at, 5, 9, { C(96, 224, 96), C(190, 255, 120) }, 2, 1.1)
	elseif rarity == "Rare" then -- a crown of ice
		Anime.Spikes(at, 6.5, 5, C(130, 214, 255), 12, 1.2, false, front)
	elseif rarity == "Epic" then -- three lightnings, one after the other
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			local spot = at + V(math.cos(a), 0, math.sin(a)) * 6.5
			Anime.Bolt(spot + V(0, 30, 0), spot, color, 0.7, 0.26, i * 0.13)
		end
	elseif rarity == "Legendary" then -- three ribbons of fire
		Anime.Swirl(at, 7, 13, { C(255, 190, 40), C(255, 110, 30), C(255, 226, 90) }, 3, 1.2, 1.4)
		Anime.Crack(at, 8, C(255, 150, 30), 7, 1.6)
		Anime.Sparks(at, C(255, 180, 50), 22, 20)
	elseif rarity == "Mythical" then -- falling stars
		Anime.Meteors(at, 11, color, 4, 0.8)
		Anime.Swirl(at, 6, 10, { color, C(255, 170, 210) }, 2, 1.2)
	elseif rarity == "Secret" then -- the darkness breaks open
		Anime.Crack(at, 11, color, 8, 1.7)
		Anime.Cut(at + V(0, 4, 0), 26, color, 0.7, 0)
		Anime.Cut(at + V(0, 4, 0), 26, WHITE, 2.3, 0.1)
		Anime.Spikes(at, 7, 6, C(36, 18, 70), 12, 1.3, true, front)
	else -- Eternal: a staircase of all colours
		for i = 0, 5 do
			Anime.Ring(floor * CFrame.new(0, i * 2, 0), 2, 17 - i * 2, Color3.fromHSV(i / 6, 0.6, 1), 0.9, 0.9, i * 0.09)
		end
	end
end

-------------------------------------------------------------- one loop draws everything
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local goal = if now - focusAt < 0.12 then focusPower else 0
	focus += (goal - focus) * 0.14
	for _, edge in edges do
		edge.Visible = focus > 0.02
		edge.BackgroundTransparency = 1 - 0.5 * math.min(1, focus)
	end
	barNow += ((if now - barAt < 0.08 then 1 else 0) - barNow) * 0.25
	for _, bar in bars do
		bar.Visible = barNow > 0.02
		bar.Size = UDim2.fromScale(1, 0.085 * barNow)
	end
	drawImpact(now)
	drawLines(now)
	local lens = if now - fovAt < 0.08 then fovNow else 0
	punch = if math.abs(punch) < 0.2 then 0 else punch * 0.86
	if lens ~= 0 or punch ~= 0 or bent then
		bent = lens ~= 0 or punch ~= 0
		Workspace.CurrentCamera.FieldOfView = math.clamp(LENS + lens + punch, 20, 115)
	end
	for i = #lights, 1, -1 do
		local me = lights[i]
		local t = now - me.Start
		local ok, problem = true, nil
		if t >= 0 and t < me.Seconds then
			ok, problem = pcall(me.Draw, t, t / me.Seconds, me.List)
			if not ok then
				warn("[LEVEL UP] anime: " .. tostring(problem))
			end
		end
		if t >= me.Seconds or not ok then
			lights[i] = lights[#lights]
			lights[#lights] = nil
			dropBeams(me)
		end
	end
	blurNow *= 0.84
	blur.Size = if blurNow < 0.3 then 0 else blurNow
	bloom.Intensity += (GLOW + Anime.Cave + math.min(0.35, #lights * 0.05) - bloom.Intensity) * 0.2
	for i = #effects, 1, -1 do
		local me = effects[i]
		local t = now - me.Start
		local ok, problem = true, nil
		if t >= 0 and t < me.Seconds then
			ok, problem = pcall(me.Draw, t, t / me.Seconds, me.Parts, me.Frames)
			if ok then
				Workspace:BulkMoveTo(me.Parts, me.Frames, Enum.BulkMoveMode.FireCFrameChanged)
			else
				warn("[LEVEL UP] anime: " .. tostring(problem))
			end
		end
		if t >= me.Seconds or not ok then
			effects[i] = effects[#effects]
			effects[#effects] = nil
			drop(me)
		end
	end
end)
-- how many parts are out at the moment (for the tests)
function Anime.Busy()
	return count - #spare, beams - #spareBeams
end
return Anime
