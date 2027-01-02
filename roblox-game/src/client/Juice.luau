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
local Show = require(script.Parent:WaitForChild("Show"))
local Anime = require(script.Parent:WaitForChild("Anime"))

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
		sign = Ui.Text({ Name = "Combo", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.78, 0.5), Size = O(330, 80), TextSize = 52, FontFace = Ui.Wild, Rotation = -8, Outline = true, ZIndex = 4 })
	end
	sign.Text = if combo >= 30 then `{combo}x SUPER!!!` elseif combo >= 15 then `{combo}x WOW!!` else `{combo}x COMBO!`
	sign.TextColor3 = if combo >= 30 then C(255, 90, 200) elseif combo >= 15 then C(255, 150, 40) else C(255, 226, 74)
	if not calm() then
		Juice.Bump(sign, if combo % 5 == 0 then 2 else 1.45)
		sign.Rotation = -8 + math.random(-5, 5)
		if combo == 15 or combo == 30 or combo == 50 then
			Anime.Lines(0.8, sign.TextColor3, 0.4)
			Anime.Punch(8)
		end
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
	Ui.Text({ Parent = banner, Size = UDim2.new(1, 0, 0, 74), Text = text, TextSize = 72, FontFace = Ui.Wild, TextColor3 = color, Outline = true, ZIndex = 57 })
	Ui.Text({ Parent = banner, Position = O(0, 72), Size = UDim2.new(1, 0, 0, 34), Text = sub, TextSize = 26, Outline = true, ZIndex = 57 })
	Juice.Bump(banner, if calm() then 1 else 2)
	Juice.Confetti(0.5, 0.27, 30)
	task.delay(2.3, banner.Destroy, banner)
end

-------------------------------------------------------------- something new: hatched pet or crafted gear. A tap skips it.
local WIDTH = { I = 0.36, [" "] = 0.4, M = 0.86, W = 0.9 } -- of a letter, compared to its height
-- the letters of a word jump in one after the other
local function letters(parent, text, y, size, color, rainbow, wait)
	local all = 0
	for i = 1, #text do
		all += (WIDTH[string.sub(text, i, i)] or 0.64) * size
	end
	local x = -all / 2
	for i = 1, #text do
		local w = (WIDTH[string.sub(text, i, i)] or 0.64) * size
		local letter = Ui.Text({ Name = "Letter", Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x + w / 2, 1, y), Size = O(size * 1.4, size * 1.3), Text = string.sub(text, i, i), TextWrapped = false, TextSize = size, TextColor3 = if rainbow then Color3.fromHSV((i - 1) / #text, 0.55, 1) else color, ZIndex = 57 })
		Ui.Stroke(Ui.Line, 4, true).Parent = letter
		x += w
		if not calm() then
			local zoom = Ui.New("UIScale", { Parent = letter, Scale = 0.01 })
			task.delay(wait + i * 0.045, function()
				zoom.Scale = 2.4
				tween(zoom, 0.16, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		end
	end
end
-- chance: how likely this pet was inside its egg (0 to 1)
function Juice.Reveal(words, name, rarity, id, slot, chance)
	local old = root:FindFirstChild("Reveal")
	if old then
		old:Destroy()
	end
	local color = if rarity == "Secret" then C(190, 120, 255) else Balance.RarityColor[rarity] or C(255, 255, 255)
	local level = table.find(Balance.RarityOrder, rarity) or 1
	local WHITE, seconds = C(255, 255, 255), 2.2 + level * 0.12
	local cover = Ui.New("TextButton", { Name = "Reveal", Parent = root, Position = O(-40, -120), Size = UDim2.new(1, 80, 1, 160), BackgroundColor3 = color:Lerp(C(16, 10, 40), 0.86), BackgroundTransparency = 0.3, Text = "", AutoButtonColor = false, ZIndex = 52 })
	local middle = Ui.New("Frame", { Parent = cover, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.46, 56), Size = O(300, 300), BackgroundTransparency = 1, ZIndex = 53 })
	cover.Activated:Connect(function()
		cover:Destroy()
	end)
	-- two layers of sun rays that turn against each other
	local layers = {}
	for layer = 1, if level >= 4 then 2 else 1 do
		local rays = Ui.New("Frame", { Name = "Rays", Parent = middle, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(300, 300), BackgroundTransparency = 1, ZIndex = 53 })
		for i = 0, 7 do
			Ui.Frame({ Parent = rays, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(if layer == 1 then 46 else 20, 1700), Rotation = i * 22.5, BackgroundColor3 = if rarity == "Eternal" then Color3.fromHSV(i / 8, 0.55, 1) elseif layer == 1 then color else color:Lerp(WHITE, 0.5), ZIndex = 53 }, {
				Ui.New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }) }),
			})
		end
		layers[layer] = rays
	end
	if not calm() then
		-- white flash, then rings of light; the rarer, the more
		local flash = Ui.Frame({ Parent = cover, Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 59 })
		tween(flash, 0.5, { BackgroundTransparency = 1 })
		task.delay(0.55, flash.Destroy, flash)
		for i = 1, math.clamp(level, 2, 6) do
			local line = Ui.Stroke(color:Lerp(WHITE, i % 2 * 0.5), 22)
			local ring = Ui.New("Frame", { Parent = middle, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(60, 60), BackgroundTransparency = 1, ZIndex = 54 }, { Ui.New("UICorner", { CornerRadius = UDim.new(1, 0) }), line })
			tween(ring, 0.7, { Size = O(1100, 1100) }, nil, nil, (i - 1) * 0.12)
			tween(line, 0.7, { Transparency = 1, Thickness = 2 }, nil, nil, (i - 1) * 0.12)
		end
		for i = 1, 10 + level * 2 do -- long sparks shoot out of the middle
			local angle = i / (10 + level * 2) * math.pi * 2 + math.random() * 0.2
			local far = 280 + math.random() * 260
			local spark = Ui.Frame({ Name = "Spark", Parent = middle, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(angle) * 60, 0.5, math.sin(angle) * 60), Size = O(120, 9), Rotation = math.deg(angle), BackgroundColor3 = if i % 2 == 0 then WHITE else color, ZIndex = 54 }, { Ui.Corner(5) })
			tween(spark, 0.5, { Position = UDim2.new(0.5, math.cos(angle) * far, 0.5, math.sin(angle) * far), Size = O(50, 1), BackgroundTransparency = 1 })
			task.delay(0.55, spark.Destroy, spark)
		end
		for i, rays in layers do
			tween(rays, 9 / i, { Rotation = if i == 1 then 360 else -360 }, Enum.EasingStyle.Linear)
		end
		Anime.Impact(color, 0.7)
	end
	local picture = Icon.Single(id, slot, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(280, 280), ZIndex = 55 })
	if picture then
		picture.Parent = middle
		if not calm() then -- falls towards you, lands, floats up and down
			Juice.Bump(picture, 2.6)
			picture.Rotation = -50
			tween(picture, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
			tween(picture, 0.7, { Position = UDim2.new(0.5, 0, 0.5, -14) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0.5, -1, true)
		end
	end
	local big = Ui.Text({ Parent = middle, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -42), Size = O(760, 70), Text = words, FontFace = Ui.Wild, TextSize = 60, Rotation = -3, TextColor3 = C(255, 226, 74), Outline = true, ZIndex = 56 })
	if not calm() then
		Juice.Bump(big, 1.8)
	end
	Ui.Text({ Parent = middle, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -2), Size = O(620, 40), Text = name, TextSize = 36, Outline = true, ZIndex = 56 })
	letters(middle, string.upper(rarity), 62, 40 + level * 2, color, rarity == "Eternal", 0.25)
	if chance and chance > 0 and chance < 1 then
		Ui.Text({ Name = "Chance", Parent = middle, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 96), Size = O(560, 26), Text = `{string.format("%.3g", chance * 100)}% in the {rarity} Egg`, TextSize = 19, FontFace = Ui.Body, Outline = true, ZIndex = 56 })
	end
	Juice.Confetti(0.5, 0.45, 26 + level * 5)
	if level >= 5 then
		task.delay(0.6, function()
			if cover.Parent then
				Juice.Confetti(0.2, 0.35, 24)
				Juice.Confetti(0.8, 0.35, 24)
			end
		end)
	end
	task.delay(seconds, cover.Destroy, cover)
end

-------------------------------------------------------------- opening an egg: a portal pulls it in, then a long row of pets runs by and stops at yours
local TILE, GAP = 132, 8
local function cover(name)
	local old = root:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	return Ui.New("TextButton", { Name = name, Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(20, 14, 46), BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false, ZIndex = 52 })
end
-- egg: from Config.Eggs, petId: what the server has already decided
-- spot: where the nest is
function Juice.Reel(egg, petId, spot)
	local pool, won, chance = {}, nil, 0
	for _, entry in egg.Pool do
		table.insert(pool, math.random(1, #pool + 1), entry.Pet)
		if entry.Pet.Id == petId then
			won, chance = entry.Pet, entry.Chance
		end
	end
	if not won then
		return
	end
	local function finish()
		Scene.Sound("Hatch")
		Juice.Reveal("IT HATCHED!", won.Name, won.Rarity, won.Id, nil, chance)
	end
	if calm() then
		finish()
		return
	end
	local color = if egg.Id == "Secret" then C(255, 255, 255) else Balance.RarityColor[egg.Id]
	local back = cover("Reel")
	back.BackgroundTransparency = 1
	local stage = if spot then Show.Hatch(egg, spot) else nil
	local OPEN, POP, ROW = if stage then Show.HatchSeconds else 0, if stage then Show.PopSeconds(egg.Id) else 0, 3.4
	local name = Ui.Text({ Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -136), Size = O(600, 60), Text = egg.Name, TextSize = 46, TextColor3 = color, Visible = false, Outline = true, ZIndex = 54 })
	Ui.Text({ Parent = back, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = O(600, 30), Text = "Tap to skip", TextSize = 20, Outline = true, ZIndex = 54 })
	local case = Ui.Frame({ Name = "Case", Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(700, 172), BackgroundColor3 = C(74, 56, 150), BackgroundTransparency = 0.25, Visible = false, ClipsDescendants = true, ZIndex = 53 }, { Ui.Corner(20), Ui.Stroke(color, 4) })
	local caseZoom = Ui.New("UIScale", { Name = "Near", Parent = case })
	local pointer, pointers = nil, {} -- a red mark above and below the winner
	for _, side in { -1, 1 } do
		pointer = Ui.Frame({ Name = "Pointer", Parent = back, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, side * 96), Size = O(34, 34), Rotation = 45, BackgroundColor3 = C(255, 62, 74), Visible = false, ZIndex = 57 }, { Ui.Corner(5), Ui.Stroke(Ui.Line, 3) })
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
		Ui.New("UIScale", { Name = "Zoom", Parent = tile })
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
			if stage then
				stage.Close()
			end
			finish()
		end
	end
	loop = RunService.RenderStepped:Connect(function()
		if back.Parent == nil then
			loop:Disconnect()
			if stage then
				stage.Close()
			end
			return
		end
		local age = os.clock() - start
		local popping = age >= OPEN + ROW * 1.12
		if stage then
			local ok, problem = pcall(if popping then stage.Pop else stage.Step, if popping then age - OPEN - ROW * 1.12 else age, petId)
			if not ok then
				warn("[LEVEL UP] hatching: " .. tostring(problem))
				stop()
				return
			end
		end
		if popping and case.Visible then
			Anime.Punch(-10)
		end
		if popping then -- the row is gone, the pet jumps out of the portal
			case.Visible, name.Visible, pointers[1].Visible, pointers[2].Visible = false, false, false, false
			back.BackgroundTransparency = 1
			if age >= OPEN + ROW * 1.12 + POP then
				stop()
			end
			return
		elseif age < OPEN then
			return
		elseif not case.Visible then
			case.Visible, name.Visible, pointers[1].Visible, pointers[2].Visible = true, true, true, true
			back.BackgroundTransparency = 0.55
			Anime.Impact(color, 0.6)
			Scene.Sound("Hatch")
		end
		local t = (age - OPEN) / ROW -- it ends at 1.12: a short moment to look at the winner
		local at = way * (1 - (1 - math.min(1, t)) ^ 4)
		for i, tile in tiles do
			local x = ((i - 1) * step - at + all / 2) % all - all / 2
			tile.Position = UDim2.new(0.5, x, 0.5, 0)
		end
		local calmDown = math.min(1, t)
		if calmDown < 1 then -- the faster, the more wind; at the end the picture moves closer
			Anime.Lines(0.75 * (1 - calmDown) + (if calmDown > 0.75 then (calmDown - 0.75) * 1.4 else 0), color, 0.5)
			Anime.Focus()
		end
		local closer = if calmDown > 0.55 then 1 + 0.16 * Anime.Soft((calmDown - 0.55) / 0.45) else 1
		for i, tile in tiles do -- the one in the middle is bigger
			tile.Zoom.Scale = 1 + 0.16 * math.max(0, 1 - math.abs(tile.Position.X.Offset) / step)
		end
		caseZoom.Scale = closer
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
		Juice.Confetti(0.5, 0.45, 40)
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
