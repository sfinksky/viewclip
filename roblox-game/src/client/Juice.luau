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
function Juice.Reveal(words, name, rarity, id, slot, egg)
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
	for i = 0, 5 do -- turning sun rays
		Ui.Frame({ Parent = rays, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(34, 470), Rotation = i * 30, BackgroundColor3 = color, BackgroundTransparency = 0.55, ZIndex = 53 })
	end
	local function show()
		if cover.Parent == nil then
			return
		end
		rays.Visible = true
		if not calm() then
			tween(rays, 12, { Rotation = 360 }, Enum.EasingStyle.Linear)
		end
		local picture = Icon.Single(id, slot, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(230, 230), ZIndex = 55 })
		if picture then
			picture.Parent = middle
			Juice.Bump(picture, 0.2)
		end
		Ui.Text({ Parent = middle, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -66), Size = O(560, 56), Text = words, TextSize = 46, TextColor3 = C(255, 226, 74), Outline = true, ZIndex = 56 })
		Ui.Text({ Parent = middle, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = O(560, 40), Text = name, TextSize = 34, Outline = true, ZIndex = 56 })
		Ui.Text({ Parent = middle, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 42), Size = O(560, 30), Text = rarity, TextSize = 24, TextColor3 = color, Outline = true, ZIndex = 56 })
		Juice.Confetti(0.5, 0.45, 34)
		task.delay(2.2, cover.Destroy, cover)
	end
	local shell = if egg and not calm() then Icon.Single(egg, nil, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(220, 220), Rotation = -9, ZIndex = 55 }) else nil
	if shell then -- the egg shakes, then it opens
		shell.Parent = middle
		tween(shell, 0.09, { Rotation = 9 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, 11, true)
		tween(shell, 0.3, { Size = O(290, 290) }, Enum.EasingStyle.Back, nil, 0.7)
		task.delay(1, function()
			shell:Destroy()
			show()
		end)
	else
		show()
	end
end
return Juice
