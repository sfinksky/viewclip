--!nonstrict
-- Small celebrations on the screen: flying coins, counting gold, confetti, level up, hatching and crafting.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Formulas = require(Shared.Util.Formulas)
local Ui = require(script.Parent:WaitForChild("Ui"))
local Icon = require(script.Parent:WaitForChild("Icon"))
local Scene = require(script.Parent:WaitForChild("Scene"))

local Juice = {}
local C, O = Color3.fromRGB, UDim2.fromOffset
local COLORS = { C(255, 84, 120), C(255, 200, 48), C(72, 208, 62), C(64, 180, 255), C(190, 100, 255), C(255, 255, 255) }
local root = Ui.Root
local function calm()
	return Scene.Settings.ReducedEffects == true
end
local function tween(what, seconds, goal, style, direction, delay, times, back)
	TweenService:Create(what, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, times or 0, back or false, delay or 0), goal):Play()
end
-- a short "bump": bigger and back
function Juice.Bump(thing, size)
	local zoom = thing:FindFirstChild("Bump") or Ui.New("UIScale", { Name = "Bump", Parent = thing })
	zoom.Scale = size or 1.2
	tween(zoom, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

-------------------------------------------------------------- gold
local box, label, shown, goal = nil, nil, nil, 0
function Juice.Init(goldBox, goldLabel)
	box, label = goldBox, goldLabel
	RunService.RenderStepped:Connect(function(dt)
		if shown and shown ~= goal then
			shown += (goal - shown) * math.min(1, dt * 7)
			if math.abs(goal - shown) < 1 then
				shown = goal
			end
			label.Text = Formulas.Comma(math.floor(shown + 0.5))
		end
	end)
end
local function floating(text, color, big)
	local words = Ui.Text({ Parent = root, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -210, 0, 14), Size = O(190, 36), Text = text, TextSize = if big then 30 else 20, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, Outline = true, ZIndex = 46 })
	Juice.Bump(words, 1.5)
	tween(words, 1.2, { Position = UDim2.new(1, -210, 0, if big then 40 else 30) })
	tween(words, 0.35, { TextTransparency = 1 }, nil, nil, 0.85)
	task.delay(1.25, words.Destroy, words)
end
-- call with every new amount; small = the steady income of the farm
function Juice.Gold(amount, small)
	if Juice.Hold then -- the wheel is still turning: do not give away the prize
		Juice.Late = amount
		return
	end
	local before = goal
	goal = amount
	if not shown then
		shown = amount
		label.Text = Formulas.Comma(amount)
		return
	end
	local gain = amount - before
	if gain == 0 then
		return
	elseif gain < 0 then
		shown = amount
		label.Text = Formulas.Comma(amount)
		floating("-" .. Formulas.Comma(-gain), C(255, 110, 110), false)
		return
	end
	floating("+" .. Formulas.Comma(gain), C(255, 226, 74), not small)
	if small or calm() then
		Juice.Bump(box, 1.06)
		return
	end
	local count = math.clamp(math.floor(4 + math.log10(gain) * 4), 5, 18)
	for i = 1, count do
		local coin = Ui.Frame({ Name = "FlyingCoin", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = O(34, 34), BackgroundColor3 = C(255, 196, 40), ZIndex = 47 }, { Ui.New("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.Stroke(Ui.Line, 2), Ui.Shine() })
		Ui.Text({ Parent = coin, Size = UDim2.fromScale(1, 1), Text = "$", TextSize = 20, ZIndex = 48 })
		local angle, far = math.random() * math.pi * 2, 50 + math.random() * 110
		tween(coin, 0.28, { Position = UDim2.new(0.5, math.cos(angle) * far, 0.55, math.sin(angle) * far) })
		local wait = 0.3 + i * 0.035
		tween(coin, 0.45, { Position = UDim2.new(1, -184, 0, 34), Size = O(24, 24) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, wait)
		task.delay(wait + 0.45, function()
			coin:Destroy()
			Juice.Bump(box, 1.14)
			if i == 1 then
				Scene.Sound("Coin")
			end
		end)
	end
end

-------------------------------------------------------------- confetti, banner
function Juice.Confetti(x, y, count)
	if calm() then
		return
	end
	for i = 1, count or 26 do
		local bit = Ui.Frame({ Name = "Confetti", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x or 0.5, y or 0.4), Size = O(10 + math.random(0, 8), 8 + math.random(0, 6)), Rotation = math.random(0, 180), BackgroundColor3 = COLORS[i % #COLORS + 1], ZIndex = 58 }, { Ui.Corner(3) })
		local angle, far = math.random() * math.pi * 2, 90 + math.random() * 260
		local dx, dy = math.cos(angle) * far, math.sin(angle) * far * 0.7 - 60
		tween(bit, 0.5, { Position = UDim2.new(x or 0.5, dx, y or 0.4, dy), Rotation = math.random(-300, 300) })
		tween(bit, 0.9, { Position = UDim2.new(x or 0.5, dx * 1.15, y or 0.4, dy + 260), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.5)
		task.delay(1.45, bit.Destroy, bit)
	end
end
-- hits quickly one after another: 2, 3, 4 ... COMBO
local combo, lastHit = 0, 0
function Juice.Combo()
	local t = os.clock()
	combo = if t - lastHit < 4 then combo + 1 else 1
	lastHit = t
	local sign = root:FindFirstChild("Combo")
	if combo < 3 then
		return
	end
	if not sign then
		sign = Ui.Text({ Name = "Combo", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.78, 0.5), Size = O(260, 60), TextSize = 40, Rotation = -8, Outline = true, ZIndex = 4 })
	end
	sign.Text = if combo >= 30 then `{combo}x SUPER!!!` elseif combo >= 15 then `{combo}x WOW!!` else `{combo}x COMBO!`
	sign.TextColor3 = if combo >= 30 then C(255, 90, 200) elseif combo >= 15 then C(255, 150, 40) else C(255, 226, 74)
	if not calm() then
		Juice.Bump(sign, 1.35)
	end
	task.delay(4.1, function()
		if os.clock() - lastHit >= 4 and sign.Parent then
			sign:Destroy()
		end
	end)
end
function Juice.Banner(text, sub, color)
	local old = root:FindFirstChild("Banner")
	if old then
		old:Destroy()
	end
	local banner = Ui.New("Frame", { Name = "Banner", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = O(600, 120), BackgroundTransparency = 1, ZIndex = 56 })
	Ui.Text({ Parent = banner, Size = UDim2.new(1, 0, 0, 74), Text = text, TextSize = 62, TextColor3 = color, Outline = true, ZIndex = 57 })
	Ui.Text({ Parent = banner, Position = O(0, 72), Size = UDim2.new(1, 0, 0, 34), Text = sub, TextSize = 26, Outline = true, ZIndex = 57 })
	Juice.Bump(banner, if calm() then 1 else 0.2)
	Juice.Confetti(0.5, 0.27, 30)
	task.delay(2.3, banner.Destroy, banner)
end

-------------------------------------------------------------- something new: hatched pet or crafted gear. A tap skips it.
function Juice.Reveal(words, name, rarity, id, slot)
	local old = root:FindFirstChild("Reveal")
	if old then
		old:Destroy()
	end
	local color = if rarity == "Secret" then C(255, 255, 255) else Balance.RarityColor[rarity] or C(255, 255, 255)
	local cover = Ui.New("TextButton", { Name = "Reveal", Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(20, 14, 46), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, ZIndex = 52 })
	local middle = Ui.New("Frame", { Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = O(300, 300), BackgroundTransparency = 1, ZIndex = 53 })
	cover.Activated:Connect(function()
		cover:Destroy()
	end)
	local rays = Ui.New("Frame", { Parent = middle, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(300, 300), BackgroundTransparency = 1, Visible = false, ZIndex = 53 })
	for i = 0, 7 do -- turning sun rays
		Ui.Frame({ Parent = rays, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(30, 560), Rotation = i * 22.5, BackgroundColor3 = color, BackgroundTransparency = 0.62, ZIndex = 53 })
	end
	local function show()
		if cover.Parent == nil then
			return
		end
		if not calm() then
			-- white flash, then rings of light; the rarer, the more
			local flash = Ui.Frame({ Parent = cover, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 255, 255), ZIndex = 59 })
			tween(flash, 0.5, { BackgroundTransparency = 1 })
			task.delay(0.55, flash.Destroy, flash)
			for i = 1, math.clamp((table.find(Balance.RarityOrder, rarity) or 1), 2, 6) do
				local line = Ui.Stroke(color:Lerp(C(255, 255, 255), 0.3), 14)
				local ring = Ui.New("Frame", { Parent = middle, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(60, 60), BackgroundTransparency = 1, ZIndex = 54 }, { Ui.New("UICorner", { CornerRadius = UDim.new(1, 0) }), line })
				tween(ring, 0.8, { Size = O(900, 900) }, nil, nil, (i - 1) * 0.16)
				tween(line, 0.8, { Transparency = 1, Thickness = 2 }, nil, nil, (i - 1) * 0.16)
			end
		end
		rays.Visible = true
		if not calm() then
			tween(rays, 12, { Rotation = 360 }, Enum.EasingStyle.Linear)
		end
		local picture = Icon.Single(id, slot, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(230, 230), ZIndex = 55 })
		if picture then
			picture.Parent = middle
			Juice.Bump(picture, 0.1)
			if not calm() then -- turns in, then floats up and down
				picture.Rotation = -30
				tween(picture, 0.5, { Rotation = 0 }, Enum.EasingStyle.Back)
				tween(picture, 0.7, { Position = UDim2.new(0.5, 0, 0.5, -12) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0.5, -1, true)
			end
		end
		Ui.Text({ Parent = middle, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -66), Size = O(560, 56), Text = words, TextSize = 46, TextColor3 = C(255, 226, 74), Outline = true, ZIndex = 56 })
		Ui.Text({ Parent = middle, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = O(560, 40), Text = name, TextSize = 34, Outline = true, ZIndex = 56 })
		Ui.Text({ Parent = middle, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 42), Size = O(560, 30), Text = rarity, TextSize = 24, TextColor3 = color, Outline = true, ZIndex = 56 })
		Juice.Confetti(0.5, 0.45, 34)
		task.delay(2.2, cover.Destroy, cover)
	end
	show()
end

-------------------------------------------------------------- opening an egg: it flies into space, then a long row of pets runs by and stops at yours
local TILE, GAP = 132, 8
local function cover(name)
	local old = root:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	return Ui.New("TextButton", { Name = name, Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(20, 14, 46), BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false, ZIndex = 52 })
end
-- The egg shakes, jumps and flies past the moon and the planets. Everything is a function of the time.
local FLIGHT = 3.4
local DAY, DUSK, SPACE = C(112, 200, 255), C(122, 84, 220), C(18, 12, 48)
local function flight(back, egg)
	local stars, planets, flames = {}, {}, {}
	for i = 1, 44 do
		local size = 2 + i % 4
		stars[i] = { Size = size, X = math.random(), Y = math.random(), Frame = Ui.Frame({ Name = "Star", Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Size = O(size, size), BackgroundColor3 = if i % 5 == 0 then C(255, 226, 150) else C(255, 255, 255), BackgroundTransparency = 1, ZIndex = 52 }, { Ui.Corner(4) }) }
	end
	for i, def in { { "Earth", 0.5, 1.15, 420 }, { "Moon", 0.2, 1.75, 150 }, { "Planet", 0.8, 2.3, 230 } } do -- picture, where, when, how big
		planets[i] = { Def = def, Picture = Ui.Sheet(def[1], { Name = "Planet", Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(def[2], -1), Size = O(def[4], def[4]), ZIndex = 53 }) }
	end
	for i, color in { C(255, 120, 40), C(255, 190, 50), C(255, 246, 180) } do
		flames[i] = Ui.Frame({ Name = "Flame", Parent = back, AnchorPoint = Vector2.new(0.5, 0), Visible = false, BackgroundColor3 = color, ZIndex = 53 + i }, { Ui.New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	local shell = Icon.Single(egg.Model, nil, { Name = "Egg", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 58 })
	if shell then
		shell.Parent = back
	end
	local high = Ui.Text({ Name = "High", Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.14), Size = O(600, 60), Text = "", TextSize = 44, Outline = true, ZIndex = 58 })
	local started = false
	return function(t)
		local go = math.clamp((t - 1.1) / (FLIGHT - 1.1), 0, 1) -- 0 on the ground, 1 in space
		back.BackgroundColor3 = if go < 0.4 then DAY:Lerp(DUSK, go / 0.4) else DUSK:Lerp(SPACE, (go - 0.4) / 0.6)
		local speed = math.sin(math.clamp(go, 0, 1) * math.pi) -- fast in the middle
		local way = go * go * (3 - 2 * go) * 7 + math.max(0, t - FLIGHT) * 0.02
		for _, each in stars do
			each.Frame.Position = UDim2.fromScale(each.X, (each.Y + way * (0.3 + each.Size * 0.16)) % 1)
			each.Frame.Size = O(each.Size, each.Size * (1 + speed * 16))
			each.Frame.BackgroundTransparency = 1 - math.clamp(go * 2.4 - 0.5, 0, 1)
		end
		for _, each in planets do
			if each.Picture then
				each.Picture.Position = UDim2.fromScale(each.Def[2], -0.4 + (t - each.Def[3]) * 1.5)
				each.Picture.Rotation = t * 14
			end
		end
		if t >= 1.1 and not started then
			started = true
			Scene.Sound("Jump")
		end
		local flying = go > 0 and go < 1
		for i, flame in flames do
			local long = (210 - i * 50) * (0.85 + 0.15 * math.sin(t * 50 + i * 2))
			flame.Visible = flying
			flame.Size = O(108 - i * 24, long)
			flame.Position = UDim2.new(0.5, math.sin(t * 43) * 3, 0.5, 60)
		end
		if shell then
			shell.Visible = t < FLIGHT
			local y, wide, tall, turn = 0.6, 1, 1, 0
			if t < 0.8 then -- shakes more and more
				turn = math.sin(t * 46) * 13 * t
			elseif t < 1.1 then -- gets ready to jump
				local k = math.sin((t - 0.8) / 0.3 * math.pi / 2)
				y, wide, tall = 0.6 + 0.06 * k, 1 + 0.2 * k, 1 - 0.28 * k
			else
				local k = math.min(1, (t - 1.1) / 0.35)
				y, wide, tall = 0.66 - 0.18 * k, 1.2 - 0.34 * k + 0.14 * go, 0.72 + 0.5 * k - 0.22 * go
				turn = math.sin(t * 30) * 3 * (1 - go) + go * go * 360
			end
			shell.Position = UDim2.fromScale(0.5, y)
			shell.Rotation = turn
			shell.Size = O(250 * wide, 250 * tall)
		end
		high.Visible = t < FLIGHT
		high.Text = if go > 0 then `{Formulas.Comma(math.floor(384400 * go ^ 3))} km` else "3, 2, 1 ..."
	end
end
-- egg: from Config.Eggs, petId: what the server has already decided
function Juice.Reel(egg, petId)
	local pool, won = {}, nil
	for _, entry in egg.Pool do
		table.insert(pool, math.random(1, #pool + 1), entry.Pet)
		won = if entry.Pet.Id == petId then entry.Pet else won
	end
	if not won then
		return
	end
	local function finish()
		Scene.Sound("Hatch")
		Juice.Reveal("IT HATCHED!", won.Name, won.Rarity, won.Id)
	end
	if calm() then
		finish()
		return
	end
	local color = if egg.Id == "Secret" then C(255, 255, 255) else Balance.RarityColor[egg.Id]
	local back = cover("Reel")
	back.BackgroundTransparency = 0
	local sky = flight(back, egg)
	local name = Ui.Text({ Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -136), Size = O(600, 60), Text = egg.Name, TextSize = 46, TextColor3 = color, Visible = false, Outline = true, ZIndex = 54 })
	Ui.Text({ Parent = back, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = O(600, 30), Text = "Tap to skip", TextSize = 20, Outline = true, ZIndex = 54 })
	local case = Ui.Frame({ Name = "Case", Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(700, 172), BackgroundColor3 = C(74, 56, 150), BackgroundTransparency = 0.25, Visible = false, ClipsDescendants = true, ZIndex = 53 }, { Ui.Corner(20), Ui.Stroke(color, 4) })
	local pointer, pointers = nil, {} -- a red mark above and below the winner
	for _, side in { -1, 1 } do
		pointer = Ui.Frame({ Name = "Pointer", Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, side * 88), Size = O(30, 30), Rotation = 45, BackgroundColor3 = C(255, 62, 74), Visible = false, ZIndex = 57 }, { Ui.Corner(5), Ui.Stroke(Ui.Line, 3) })
		table.insert(pointers, pointer)
	end
	-- only a few tiles exist; they come back on the right side when they leave on the left
	local count = #pool
	while count < 7 do
		count += #pool
	end
	local step, tiles, target = TILE + GAP, {}, 1
	for i = 1, count do
		local pet = pool[(i - 1) % #pool + 1]
		local tile = Ui.Frame({ Name = "Tile", Parent = case, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - 1) * step, 0.5, 0), Size = O(TILE, 150), BackgroundColor3 = C(255, 255, 255):Lerp(color, 0.35), ZIndex = 54 }, { Ui.Corner(14), Ui.Stroke(Ui.Line, 3) })
		local picture = Icon.Single(pet.Id, nil, { Position = O(10, 4), Size = O(TILE - 20, 110), ZIndex = 55 })
		if picture then
			picture.Parent = tile
		end
		Ui.Text({ Parent = tile, Position = UDim2.new(0, 2, 1, -36), Size = UDim2.new(1, -4, 0, 32), Text = pet.Name, TextSize = 16, Outline = true, ZIndex = 56 })
		tiles[i] = tile
		target = if pet == won then i else target
	end
	local all = count * step
	local rounds = math.ceil(38 / count)
	local way = rounds * all + (target - 1) * step + (math.random() - 0.5) * TILE * 0.6
	local start, last, done, loop = os.clock(), 0, false, nil
	local function stop()
		if not done then
			done = true
			loop:Disconnect()
			back:Destroy()
			finish()
		end
	end
	loop = RunService.RenderStepped:Connect(function()
		if back.Parent == nil then
			loop:Disconnect()
			return
		end
		local age = os.clock() - start
		sky(age)
		if age < FLIGHT then
			return
		elseif not case.Visible then
			case.Visible, name.Visible, pointers[1].Visible, pointers[2].Visible = true, true, true, true
			Juice.Bump(case, 0.2)
			Scene.Sound("Hatch")
		end
		local t = (age - FLIGHT) / 5
		if t >= 1.12 then -- a short moment to look at the winner
			stop()
			return
		end
		local at = way * (1 - (1 - math.min(1, t)) ^ 4)
		for i, tile in tiles do
			local x = ((i - 1) * step - at + all / 2) % all - all / 2
			tile.Position = UDim2.new(0.5, x, 0.5, 0)
		end
		local now = math.floor(at / step + 0.5)
		if now ~= last then
			last = now
			Scene.Sound("Tick")
			Juice.Bump(pointer, 1.12)
		end
	end)
	back.Activated:Connect(stop)
end

-------------------------------------------------------------- the Lucky Wheel
-- it stands in the village (Scene turns it); here is only what happens when it stops
function Juice.Wheel(list, index, text, turnSeconds)
	local prize = list[index]
	local function finish()
		Juice.Hold = nil
		if Juice.Late then
			Juice.Gold(Juice.Late)
			Juice.Late = nil
		end
		Scene.Sound(if prize.Chance <= 1 then "Victory" else "Hatch")
		Juice.Banner(if prize.Chance <= 1 then "WOW! 1%!!!" else prize.Name .. "!", text, C(255, 226, 74))
		if prize.Chance <= 1 then
			for i = 1, 3 do
				Juice.Confetti(0.25 * i, 0.4, 40)
			end
		end
	end
	Scene.TurnWheel(index, #list, if calm() then 0 else turnSeconds - 0.7, finish)
end
-- the logo of the game, for a moment when you join
function Juice.Logo(id)
	if id == 0 then
		return
	end
	local logo = Ui.New("ImageLabel", { Name = "Logo", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = O(470, 312), BackgroundTransparency = 1, Image = "rbxassetid://" .. id, ScaleType = Enum.ScaleType.Fit, ZIndex = 70 })
	Juice.Bump(logo, 1.3)
	task.spawn(function()
		task.wait(3)
		tween(logo, 0.6, { ImageTransparency = 1, Position = UDim2.fromScale(0.5, 0.26) })
		task.wait(0.7)
		logo:Destroy()
	end)
end
return Juice
