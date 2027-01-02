--!nonstrict
-- Small UI kit: bright cartoon look, glossy buttons, thick dark outlines. Scales for phones.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Icon = require(script.Parent:WaitForChild("Icon"))
local Pictures = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Pictures)
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Fonts)
local drawCards -- below
local Ui = { Font = Fonts.Big, Body = Fonts.Body, Wild = Fonts.Wild }
local C = Color3.fromRGB
Ui.Wood, Ui.DarkWood, Ui.Gold, Ui.Paper, Ui.Ink = C(82, 112, 246), C(36, 32, 66), C(255, 198, 64), C(238, 242, 255), C(40, 36, 76)
Ui.Green, Ui.Red, Ui.Blue, Ui.Grey = C(62, 198, 96), C(255, 86, 100), C(60, 150, 255), C(164, 170, 194)
Ui.Line, Ui.Muted = C(30, 24, 58), C(100, 100, 140) -- outline of everything, small text on light rows
-- every window has its own colour
local THEME = { Inventory = C(76, 148, 255), ["Pets & Farm"] = C(72, 196, 112), Skills = C(150, 104, 250), Shops = C(255, 166, 64), Blacksmith = C(250, 130, 72), ["Gem Seller"] = C(170, 104, 246), ["Egg Shop"] = C(255, 112, 152), ["Egg Nest"] = C(255, 166, 84), More = C(56, 186, 212) }

-- a picture for every tab, so that nobody has to read
local SIGN = {
	Gems = "💎", Gear = "⚔️", Pets = "🐶", Eggs = "🥚", Presets = "👕", ["My Pets"] = "🐶", Farm = "🏡", Weather = "🌦️", Stats = "💪", Mastery = "🏅", Sell = "💰", Helmet = "⛑️", Chest = "🛡️", Legs = "👖", Boots = "👢", Sword = "🗡️", Staff = "🪄",
	Upgrade = "⬆️", Traders = "🛒", Robux = "🎁", Codes = "🔑", Quests = "📜", Titles = "👑", Players = "👥", Settings = "⚙️", Play = "▶️", Parties = "👥", Nest = "🥚", Chances = "🎲", Wheel = "🎡", Details = "🐾",
}
Ui.Calm = false -- set by Main: fewer animations
Ui.Press = nil -- set by Main: start of the button text the tutorial is waiting for
Ui.PressNow = nil -- what the Enter key does in the open menu
Ui.Pressing = function() return false end -- set by Main: a finger or the mouse is down
Ui.PressRow = nil -- and, if needed, a word that must be in the small text of that row

local gui = Instance.new("ScreenGui")
gui.Name = "LevelUpUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
Ui.Gui = gui

-- everything inside Root is designed for a 1100 x 620 screen and scaled to the real one
local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Parent = gui
Ui.Root = root
-- full screen, behind everything: light and speed lines of the animations (Anime)
local under = Instance.new("Frame")
under.Name = "Under"
under.BackgroundTransparency = 1
under.ZIndex = 0
under.Parent = gui
Ui.Under = under
local scale = Instance.new("UIScale")
scale.Parent = root
local function fit()
	local size = gui.AbsoluteSize
	if size.X < 1 then
		size = Workspace.CurrentCamera.ViewportSize
	end
	local s = math.clamp(math.min(size.X / 1100, size.Y / 620), 0.5, 1.6)
	scale.Scale = s
	root.Size = UDim2.fromOffset(size.X / s, size.Y / s)
	under.Position = UDim2.fromOffset(-60, -60) -- also behind the bar of Roblox at the top
	under.Size = UDim2.fromOffset(size.X + 120, size.Y + 64)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

function Ui.New(class, props, children)
	local inst = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	if inst:IsA("GuiObject") and props.BorderSizePixel == nil then
		inst.BorderSizePixel = 0
	end
	for key, value in props do
		inst[key] = value
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end
function Ui.Corner(r)
	return Ui.New("UICorner", { CornerRadius = UDim.new(0, r or 10) })
end
function Ui.Stroke(color, thickness, text)
	return Ui.New("UIStroke", { Color = color or Ui.Line, Thickness = thickness or 3, ApplyStrokeMode = if text then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border })
end
-- glossy light from above; multiplies the colour below, so colours can still change
function Ui.Shine(low)
	local v = math.floor((low or 0.8) * 255) -- one soft fade, no hard line in the middle
	local mid = math.floor((255 * 2 + v) / 3)
	return Ui.New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C(255, 255, 255)),
		ColorSequenceKeypoint.new(0.5, C(mid, mid, mid)),
		ColorSequenceKeypoint.new(1, C(v, v, v)),
	}) })
end
-- the same for buttons, with a darker lip at the bottom: looks like a real key
function Ui.Key()
	return Ui.New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C(255, 255, 255)),
		ColorSequenceKeypoint.new(0.84, C(232, 232, 232)),
		ColorSequenceKeypoint.new(0.86, C(168, 168, 168)),
		ColorSequenceKeypoint.new(1, C(160, 160, 160)),
	}) })
end
function Ui.Frame(props, children)
	props.BackgroundColor3 = props.BackgroundColor3 or Ui.DarkWood
	return Ui.New("Frame", props, children)
end
function Ui.Text(props)
	local outline = props.Outline
	props.Outline = nil
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.FontFace = props.FontFace or Ui.Font
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextSize = props.TextSize or 18
	props.TextWrapped = if props.TextWrapped == nil then true else props.TextWrapped
	return Ui.New("TextLabel", props, if outline then { Ui.Stroke(Ui.Line, if outline == true then 3 else outline, true) } else nil)
end
Ui.OnClick = function() end -- set by Main: click sound
function Ui.Button(props, callback)
	props.FontFace = Ui.Font
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextSize = props.TextSize or 18
	props.BackgroundColor3 = props.BackgroundColor3 or Ui.Green
	props.TextWrapped = true
	props.AutoButtonColor = true
	local button = Ui.New("TextButton", props, { Ui.Corner(12), Ui.Stroke(Ui.Line, 3.5), Ui.Key() })
	-- Roblox draws pictures inside a button over the button's own words. So the words get their own label in front of everything.
	button.TextTransparency = 1
	local words = Ui.Text({ Name = "Words", Parent = button, Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -4, 1, -3), TextYAlignment = button.TextYAlignment, Outline = 2.5, ZIndex = 4 })
	for _, name in { "Text", "TextSize", "TextColor3" } do
		local function copy()
			words[name] = button[name]
		end
		button:GetPropertyChangedSignal(name):Connect(copy)
		copy()
	end
	local zoom = Ui.New("UIScale", { Parent = button })
	local function to(size)
		TweenService:Create(zoom, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = size }):Play()
	end
	button.MouseEnter:Connect(function()
		to(1.05)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.93)
	end)
	button.MouseButton1Up:Connect(function()
		to(1)
	end)
	if callback then
		button.Activated:Connect(function()
			Ui.OnClick()
			callback()
		end)
	end
	return button
end
function Ui.Bar(props, color)
	props.BackgroundColor3 = C(30, 25, 50)
	local fill = Ui.Frame({ Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, { Ui.Corner(9), Ui.Shine(0.7) })
	local label = Ui.Text({ Name = "Label", Size = UDim2.fromScale(1, 1), TextSize = 15, ZIndex = 2, Outline = true })
	return Ui.New("Frame", props, { Ui.Corner(9), Ui.Stroke(), fill, label }), fill, label
end

-- pulsing yellow frame and a pointing hand: "press this!"
function Ui.Point(button, on)
	local hand = button:FindFirstChild("Hand")
	if hand and not on then
		hand:Destroy()
		button.PointFrame:Destroy()
		button.ZIndex -= 5
	elseif on and not hand then
		button.ZIndex += 5 -- in front of the buttons next to it
		hand = Ui.Text({ Name = "Hand", Parent = button, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 2, 0.5, 0), Size = UDim2.fromOffset(46, 46), Text = "👈", TextSize = 40, TextWrapped = false, ZIndex = 30 })
		local frame = Ui.New("Frame", { Name = "PointFrame", Parent = button, Position = UDim2.fromOffset(-5, -5), Size = UDim2.new(1, 10, 1, 10), BackgroundTransparency = 1, ZIndex = 29 }, { Ui.Corner(16), Ui.Stroke(C(255, 236, 60), 5) })
		if not Ui.Calm then
			TweenService:Create(hand, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 14 }):Play()
			TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(-9, -9), Size = UDim2.new(1, 18, 1, 18) }):Play()
		end
	end
end
-- red bubble on a button: something is waiting for you there
function Ui.Badge(button, text)
	local badge = button:FindFirstChild("Badge")
	if not text then
		if badge then
			badge:Destroy()
		end
		return
	elseif not badge then
		badge = Ui.Text({ Name = "Badge", Parent = button, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 0, BackgroundColor3 = Ui.Red, TextSize = 18, ZIndex = 5 })
		Ui.Corner(14).Parent = badge
		Ui.Stroke(Color3.new(1, 1, 1), 2).Parent = badge
		if not Ui.Calm then
			local grow = Ui.New("UIScale", { Parent = badge })
			TweenService:Create(grow, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.2 }):Play()
		end
	end
	badge.Text = text
end

-------------------------------------------------------------- toast messages
local toasts = Ui.New("Frame", { Name = "Toasts", Parent = root, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 112), Size = UDim2.fromOffset(520, 200), BackgroundTransparency = 1, ZIndex = 50 }, {
	Ui.New("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})
function Ui.Toast(text, bad)
	local label = Ui.Text({ Parent = toasts, Text = text, Size = UDim2.fromOffset(500, 40), TextSize = 18, BackgroundTransparency = 0, BackgroundColor3 = if bad then Ui.Red else Ui.Green, Outline = true, ZIndex = 50 })
	Ui.Corner(14).Parent = label
	Ui.Stroke().Parent = label
	local grow = Ui.New("UIScale", { Parent = label, Scale = if Ui.Calm then 1 else 0.5 })
	TweenService:Create(grow, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(3.5, label.Destroy, label)
	local all = {}
	for _, child in toasts:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(all, child)
		end
	end
	if #all > 4 then
		all[1]:Destroy()
	end
end

-------------------------------------------------------------- one shared window
local shade = Ui.Frame({ Name = "Shade", Parent = root, Visible = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(12, 8, 30), BackgroundTransparency = 0.55, ZIndex = 19 }) -- never catches clicks
local window = Ui.Frame({ Name = "Window", Parent = root, Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -34), Size = UDim2.fromOffset(740, 492), BackgroundColor3 = Ui.Wood, Active = true, ZIndex = 20 }, { Ui.Corner(20), Ui.Stroke(Ui.Line, 5), Ui.Shine(0.8) })
local zoom = Ui.New("UIScale", { Parent = window })
local title = Ui.Text({ Parent = window, Position = UDim2.fromOffset(20, 5), Size = UDim2.new(1, -90, 0, 44), TextSize = 34, TextXAlignment = Enum.TextXAlignment.Left, Outline = true, ZIndex = 12 })
local close = Ui.Button({ Parent = window, Text = "X", TextSize = 28, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 12, 0, -12), Size = UDim2.fromOffset(56, 52), BackgroundColor3 = Ui.Red, ZIndex = 14 })
local tabs = Ui.New("Frame", { Parent = window, Position = UDim2.fromOffset(14, 54), Size = UDim2.new(1, -28, 0, 56), BackgroundTransparency = 1, ZIndex = 11 }, { Ui.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }) })
local paper = Ui.Frame({ Parent = window, Position = UDim2.fromOffset(14, 116), Size = UDim2.new(1, -28, 1, -130), BackgroundColor3 = Ui.Paper, ZIndex = 11 }, { Ui.Corner(14), Ui.Stroke() })
local tip = Ui.Frame({ Name = "Tip", Parent = paper, Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 32), BackgroundColor3 = C(255, 244, 204), ZIndex = 11 }, { Ui.Corner(10), Ui.Stroke(C(244, 214, 130), 2) })
local head = Ui.Text({ Parent = tip, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), TextColor3 = Ui.Ink, TextSize = 17, FontFace = Ui.Body, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 })
local list = Ui.New("ScrollingFrame", { Parent = paper, Position = UDim2.fromOffset(8, 36), Size = UDim2.new(1, -16, 1, -42), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 10, ScrollBarImageColor3 = Ui.Wood, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 12 }, {
	Ui.New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	Ui.New("UIPadding", { PaddingRight = UDim.new(0, 14), PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }),
})
-- search, rarity and order; shown by lists that ask for it
local filterBar = Ui.New("Frame", { Name = "FilterBar", Parent = paper, Visible = false, Position = UDim2.fromOffset(10, 44), Size = UDim2.new(1, -20, 0, 34), BackgroundTransparency = 1, ZIndex = 12 })
local search = Ui.New("TextBox", { Parent = filterBar, Size = UDim2.new(1, -300, 1, 0), Text = "", PlaceholderText = "Search...", ClearTextOnFocus = false, FontFace = Ui.Body, TextSize = 16, TextColor3 = Ui.Ink, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 13 }, { Ui.Corner(10), Ui.Stroke(Ui.Line, 2) })
local RARITIES = { "All", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Secret", "Eternal" }
local filter = { Rarity = 1, Name = false }
local rarityButton = Ui.Button({ Parent = filterBar, Position = UDim2.new(1, -292, 0, 0), Size = UDim2.fromOffset(160, 34), TextSize = 15, BackgroundColor3 = Ui.Blue, Text = "Rarity: All", ZIndex = 13 }, function()
	filter.Rarity = filter.Rarity % #RARITIES + 1
	Ui.Refresh()
end)
local orderButton = Ui.Button({ Parent = filterBar, Position = UDim2.new(1, -126, 0, 0), Size = UDim2.fromOffset(126, 34), TextSize = 15, BackgroundColor3 = Ui.Blue, Text = "Best first", ZIndex = 13 }, function()
	filter.Name = not filter.Name
	Ui.Refresh()
end)
search.FocusLost:Connect(function()
	Ui.Refresh()
end)
-- one line to type something (codes); it stays while the list below is drawn again
local inputBar = Ui.New("Frame", { Name = "InputBar", Parent = paper, Visible = false, Position = UDim2.fromOffset(10, 46), Size = UDim2.new(1, -20, 0, 52), BackgroundTransparency = 1, ZIndex = 12 })
local typed = Ui.New("TextBox", { Name = "Typed", Parent = inputBar, Size = UDim2.new(1, -170, 1, 0), Text = "", ClearTextOnFocus = false, FontFace = Ui.Body, TextSize = 22, TextColor3 = Ui.Ink, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 13 }, { Ui.Corner(10), Ui.Stroke(Ui.Line, 2) })
local onInput = nil
local inputButton = Ui.Button({ Parent = inputBar, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(158, 52), TextSize = 21, Text = "", ZIndex = 13 }, function()
	if onInput and typed.Text ~= "" then
		onInput(typed.Text)
		typed.Text = ""
	end
end)
local function filtered(rows)
	local result, word, rarity = {}, string.lower(search.Text), RARITIES[filter.Rarity]
	for _, row in rows do
		if (rarity == "All" or row.Rarity == rarity) and (word == "" or string.find(string.lower(row.Title), word, 1, true)) then
			table.insert(result, row)
		end
	end
	if filter.Name then
		table.sort(result, function(a, b)
			return a.Title < b.Title
		end)
	end
	return result
end
Ui.Window = window
Ui.Open = nil -- { Title, Tabs, Tab, Draw }

function Ui.Close()
	Ui.Open = nil
	Ui.PressNow = nil
	window.Visible = false
	shade.Visible = false
end
close.Activated:Connect(Ui.Close)

-------------------------------------------------------------- cards: the Robux shop
-- a picture out of the big sheet (Config.Pictures)
function Ui.Sheet(name, props)
	local cell = table.find(Pictures.Cells, name)
	if not cell or Pictures.Sheet == 0 then
		return nil
	end
	props.BackgroundTransparency = 1
	props.Image = "rbxassetid://" .. Pictures.Sheet
	props.ScaleType = Enum.ScaleType.Fit
	props.ImageRectSize = Vector2.new(204, 204)
	props.ImageRectOffset = Vector2.new((cell - 1) % 5 * 204, (cell - 1) // 5 * 204)
	return Ui.New("ImageLabel", props)
end
-- rays behind a picture, like the sun in a comic
local function sunburst(parent, at, size, strong)
	local holder = Ui.New("Frame", { Name = "Sun", Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 12 })
	for i = 0, 5 do
		Ui.New("Frame", { Name = "SunRay", Parent = holder, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size * 0.15, size * 1.5), Rotation = i * 30, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 12 }, {
			Ui.New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 1 - strong), NumberSequenceKeypoint.new(1, 1) }) }),
		})
	end
	if not Ui.Calm then
		TweenService:Create(holder, TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }):Play()
	end
	return holder
end
local function drawCard(parent, card, x, w, h, big)
	-- thick dark edge, white line inside it, strong colours
	local frame = Ui.Frame({ Name = "Card", Parent = parent, Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 12 }, { Ui.Corner(16), Ui.Stroke(Ui.Line, 4), Ui.New("UIGradient", { Rotation = 90, Color = ColorSequence.new(card.Colors[1], card.Colors[2]) }) })
	local pictureSize = if big then 150 else 104
	local at = if big then UDim2.fromOffset(84, h / 2) else UDim2.new(0.5, 0, 0, 62)
	sunburst(frame, at, if big then 260 else 200, 0.42)
	Ui.New("Frame", { Name = "Inside", Parent = frame, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, ZIndex = 12 }, { Ui.Corner(13), Ui.Stroke(card.Colors[1]:Lerp(Color3.new(1, 1, 1), 0.55), 3) })
	local picture = Ui.Sheet(card.Picture, { Parent = frame, AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(pictureSize, pictureSize), ZIndex = 13 })
	if not picture and card.Icon then
		picture = Icon.Single(card.Icon, nil, { Parent = frame, AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(pictureSize, pictureSize), ZIndex = 13 })
	end
	if picture and not Ui.Calm then
		picture.Rotation = -4
		TweenService:Create(picture, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 4 }):Play()
	end
	local green = if card.Enabled == false then Ui.Grey else C(70, 214, 84)
	local button = Ui.Button({ Parent = frame, AnchorPoint = if big then Vector2.new(1, 0.5) else Vector2.new(0.5, 1), Position = if big then UDim2.new(1, -18, 0.5, 0) else UDim2.new(0.5, 0, 1, -12), Size = if big then UDim2.fromOffset(158, 66) else UDim2.new(1, -26, 0, 42), Text = card.Button, TextSize = if big then 27 else 22, BackgroundColor3 = green, ZIndex = 14 }, card.Run)
	button.Name = "Price"
	if big then
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(168, 12), Size = UDim2.new(1, -356, 0, 38), Text = card.Title, TextSize = 30, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Outline = true, ZIndex = 13 })
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(168, 52), Size = UDim2.new(1, -356, 1, -58), Text = card.Sub, TextSize = 15, FontFace = Ui.Body, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Outline = 1.6, ZIndex = 13 })
	else
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(6, 118), Size = UDim2.new(1, -12, 0, 28), Text = card.Title, TextSize = 22, TextWrapped = false, Outline = true, ZIndex = 14 })
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(10, 146), Size = UDim2.new(1, -20, 0, 34), Text = card.Sub, TextSize = 13, FontFace = Ui.Body, TextYAlignment = Enum.TextYAlignment.Top, Outline = 1.6, ZIndex = 13 })
	end
	if card.Tag then -- a red ribbon across the corner
		Ui.Frame({ Name = "Ribbon", Parent = frame, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(30, 30), Size = UDim2.fromOffset(150, 26), Rotation = -45, BackgroundColor3 = card.TagColor or Ui.Red, ZIndex = 15 }, {
			Ui.Stroke(Ui.Line, 3),
			Ui.Text({ Size = UDim2.fromScale(1, 1), Text = card.Tag, TextSize = 15, TextWrapped = false, Outline = true, ZIndex = 16 }),
		})
	end
	return frame
end
-- cards: { { Header = text }, { Big = card }, { Row = { card, card, card } } }
function drawCards(cards, pop)
	for i, each in cards do
		local h = if each.Header then 50 elseif each.Big then 152 else 246
		local line = Ui.New("Frame", { Name = "Line", Parent = list, LayoutOrder = i, Size = UDim2.new(1, -2, 0, h), BackgroundTransparency = 1, ZIndex = 12 })
		if each.Header then
			for side = -1, 1, 2 do -- a ribbon with two ends behind it
				Ui.Frame({ Parent = line, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 206, 0.5, 9), Size = UDim2.fromOffset(60, 32), Rotation = side * 4, BackgroundColor3 = C(206, 46, 66), ZIndex = 12 }, { Ui.Corner(4), Ui.Stroke(Ui.Line, 3) })
			end
			local ribbon = Ui.Frame({ Parent = line, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(410, 38), BackgroundColor3 = C(255, 84, 92), ZIndex = 13 }, { Ui.Corner(6), Ui.Stroke(Ui.Line, 4), Ui.Shine() })
			Ui.Text({ Parent = ribbon, Size = UDim2.fromScale(1, 1), Text = each.Header, TextSize = 25, TextWrapped = false, Outline = true, ZIndex = 14 })
		elseif each.Big then
			drawCard(line, each.Big, 4, 662, h - 8, true)
		else
			for k, card in each.Row do
				drawCard(line, card, 4 + (k - 1) * 224, 214, h - 8, false)
			end
		end
		if pop and i <= 6 then
			local grow = Ui.New("UIScale", { Parent = line, Scale = 0.75 })
			TweenService:Create(grow, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, i * 0.05), { Scale = 1 }):Play()
		end
	end
end

-------------------------------------------------------------- pictures in rows: the Inventory
-- sections: { { Name, Rows, Empty, Button } }. A tap on a picture shows its text and buttons on the right.
local detail = Ui.Frame({ Name = "Detail", Parent = paper, Visible = false, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(222, 300), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 12 }, { Ui.Corner(16), Ui.Stroke(C(200, 208, 234), 3) })
local function presses(row): boolean -- does the tutorial want a button of this thing?
	for _, def in row.Buttons or {} do
		if Ui.Press and def.Enabled ~= false and string.sub(def.Text, 1, #Ui.Press) == Ui.Press and (not Ui.PressRow or string.find(row.Sub or "", Ui.PressRow or "", 1, true)) then
			return true
		end
	end
	return false
end
local function picture(row, parent, at, size)
	if row.Icon and Icon.Put(row.Icon, row.IconSlot, parent, at, UDim2.fromOffset(size, size), 13, row.Dark) then
		return
	elseif row.Sign then
		Ui.Text({ Name = "Sign", Parent = parent, Position = at, Size = UDim2.fromOffset(size, size), Text = row.Sign, TextSize = math.floor(size * 0.7), ZIndex = 13 })
	else
		local small = math.floor(size * 0.5)
		Ui.Frame({ Parent = parent, Position = at + UDim2.fromOffset(size // 4, size // 4), Size = UDim2.fromOffset(small, small), Rotation = 45, BackgroundColor3 = row.Color or Ui.Gold, ZIndex = 13 }, { Ui.Corner(6), Ui.Stroke(), Ui.Shine() })
	end
end
local function tintOf(row)
	return if row.Rarity == "Secret" then C(70, 62, 92) elseif row.Rarity and row.Rarity ~= "Common" then row.RarityColor else C(176, 190, 226)
end
local function drawDetail(row)
	for _, child in detail:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local tint = tintOf(row)
	Ui.Frame({ Name = "Back", Parent = detail, Position = UDim2.fromOffset(51, 10), Size = UDim2.fromOffset(120, 104), BackgroundColor3 = tint, ZIndex = 12 }, { Ui.Corner(16), Ui.Stroke(Ui.Line, 3), Ui.Shine() })
	picture(row, detail, UDim2.fromOffset(61, 12), 100)
	Ui.Text({ Name = "Title", Parent = detail, Position = UDim2.fromOffset(8, 118), Size = UDim2.new(1, -16, 0, 44), Text = row.Title, TextSize = 19, TextColor3 = Ui.Ink, ZIndex = 13 })
	local y = 166
	if row.Rarity then
		local plate = Ui.Text({ Parent = detail, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(104, 24), Text = row.Rarity, TextSize = 15, BackgroundTransparency = 0, BackgroundColor3 = if row.Rarity == "Common" then C(160, 166, 186) else row.RarityColor, Outline = true, ZIndex = 13 })
		Ui.Corner(8).Parent = plate
		y += 28
	end
	Ui.Text({ Parent = detail, Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 1, -y - 8 - #(row.Buttons or {}) * 50), Text = row.Sub or "", RichText = true, TextSize = 15, FontFace = Ui.Body, TextColor3 = Ui.Muted, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 13 })
	for i, def in row.Buttons or {} do
		local button = Ui.Button({ Parent = detail, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8 - (#row.Buttons - i) * 50), Size = UDim2.new(1, -24, 0, 44), Text = def.Text, TextSize = 20, BackgroundColor3 = if def.Enabled == false then Ui.Grey else def.Color or Ui.Green, ZIndex = 13 }, def.Run)
		if Ui.Press and not Ui.PressNow and def.Enabled ~= false and string.sub(def.Text, 1, #Ui.Press) == Ui.Press and presses(row) then
			Ui.PressNow = def.Run
			Ui.Point(button, true)
			button.Hand.Visible = false -- the yellow frame is enough here
		end
	end
end
local PER_LINE, TILE = 4, 108
local function drawGrid(open, sections, searching)
	local all, want = {}, nil
	for _, section in sections do
		for _, row in section.Rows do
			all[row.Key] = row
			if not want and presses(row) then
				want = row.Key
			end
		end
	end
	local pick = all[open.Pick or ""]
	if want and not (pick and presses(pick)) then
		pick = all[want]
	end
	local order = 0
	local function line(name, h)
		order += 1
		return Ui.New("Frame", { Name = name, Parent = list, LayoutOrder = order, Size = UDim2.new(1, -2, 0, h), BackgroundTransparency = 1, ZIndex = 12 })
	end
	for _, section in sections do
		if searching and #section.Rows == 0 then
			continue
		end
		pick = pick or section.Rows[1]
		local top = line("Section", 34)
		local sign = Ui.Frame({ Parent = top, Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = window.BackgroundColor3, ZIndex = 12 }, { Ui.Corner(10), Ui.Shine() })
		Ui.Text({ Parent = sign, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -150, 1, 0), Text = if section.Name == "Outfits" then section.Name else `{section.Name}  ({#section.Rows})`, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Outline = true, ZIndex = 13 })
		if section.Button and not searching then
			Ui.Button({ Parent = sign, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(120, 28), Text = section.Button.Text, TextSize = 16, BackgroundColor3 = Ui.Gold, ZIndex = 14 }, section.Button.Run)
		end
		if #section.Rows == 0 then
			Ui.Text({ Parent = line("Nothing", 30), Size = UDim2.fromScale(1, 1), Text = section.Empty or "", TextSize = 16, FontFace = Ui.Body, TextColor3 = Ui.Muted, ZIndex = 13 })
		end
		for first = 1, #section.Rows, PER_LINE do
			local holder = line("Tiles", 116)
			for k = 0, PER_LINE - 1 do
				local row = section.Rows[first + k]
				if not row then
					break
				end
				local tint, chosen = tintOf(row), row == pick
				local tile = Ui.New("TextButton", { Name = "Tile", Parent = holder, Text = "", AutoButtonColor = true, Position = UDim2.fromOffset(2 + k * (TILE + 5), 2), Size = UDim2.fromOffset(TILE, 112), BackgroundColor3 = Color3.new(1, 1, 1):Lerp(tint, if row.Rarity == "Secret" then 0.75 else 0.4), ZIndex = 12 }, { Ui.Corner(14), Ui.Stroke(if chosen then C(255, 196, 30) else Ui.Line:Lerp(tint, 0.35), if chosen then 5 else 2.5) })
				tile:SetAttribute("Key", row.Key)
				tile.Activated:Connect(function()
					Ui.OnClick()
					open.Pick = row.Key
					Ui.Refresh()
				end)
				picture(row, tile, UDim2.fromOffset(18, 6), 72)
				Ui.Text({ Name = "Name", Parent = tile, Position = UDim2.fromOffset(3, 80), Size = UDim2.new(1, -6, 0, 30), Text = row.Short or row.Title, TextSize = 13, Outline = 2, ZIndex = 14 })
				if row.Count and row.Count > 1 then
					Ui.Text({ Name = "Count", Parent = tile, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 3), Size = UDim2.fromOffset(50, 22), Text = "x" .. row.Count, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right, Outline = true, ZIndex = 14 })
				end
				if row.On then -- you wear it, or it works for you
					Ui.Text({ Name = "On", Parent = tile, Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(26, 22), BackgroundTransparency = 0, BackgroundColor3 = Ui.Green, Text = "✓", TextSize = 17, ZIndex = 14 }, nil)
				end
			end
		end
	end
	detail.Visible = pick ~= nil
	if pick then
		drawDetail(pick)
	end
end

-- view: { Head = string, Rows = { { Color, Title, TitleColor, Sub, Badge, Buttons = { { Text, Color, Enabled, Run } } } } }
function Ui.Refresh()
	local open = Ui.Open
	if not open then
		return
	end
	title.Text = open.Title
	window.BackgroundColor3 = THEME[open.Title] or Ui.Wood
	local fresh = not window.Visible or open.Shown ~= open.Tab
	open.Shown = open.Tab
	if not window.Visible then -- pops open
		zoom.Scale = 0.8
		TweenService:Create(zoom, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	for _, child in tabs:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	for _, name in open.Tabs do
		local button = Ui.Button({ Parent = tabs, Text = name, TextSize = 17, TextYAlignment = Enum.TextYAlignment.Bottom, Size = UDim2.new(1 / #open.Tabs, -6, 1, 0), BackgroundColor3 = if name == open.Tab then Ui.Gold else window.BackgroundColor3:Lerp(C(30, 24, 70), 0.45), ZIndex = 12 }, function()
			open.Tab = name
			search.Text = ""
			filter.Rarity = 1
			list.CanvasPosition = Vector2.zero
			Ui.Refresh()
		end)
		Ui.Text({ Name = "Sign", Parent = button, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 26), Text = SIGN[name] or "⭐", TextSize = 21, ZIndex = 2 })
	end
	-- one page needs no tabs: more room for the things
	tabs.Visible = #open.Tabs > 1
	paper.Position = UDim2.fromOffset(14, if tabs.Visible then 116 else 58)
	paper.Size = UDim2.new(1, -28, 1, if tabs.Visible then -130 else -72)
	local view = open.Draw(open.Tab)
	detail.Visible = false
	if view.Grid then
		view.Rows = {}
		for _, section in view.Grid do
			for _, row in section.Rows do
				table.insert(view.Rows, row)
			end
		end
	end
	head.Text = view.Head or ""
	tip.Visible = head.Text ~= ""
	-- searching only makes sense in a long list
	view.Filter = view.Filter and (#view.Rows > 8 or filter.Rarity > 1 or search.Text ~= "")
	filterBar.Visible = view.Filter == true
	open.Timer = view.Timer
	inputBar.Visible = view.Input ~= nil
	onInput = view.Input and view.Input.Run
	if view.Input then
		typed.PlaceholderText, inputButton.Text = view.Input.Hint, view.Input.Button
	end
	local top = if view.Input then 106 elseif view.Filter then 84 elseif tip.Visible then 44 else 8
	list.Position = UDim2.fromOffset(8, top)
	list.Size = UDim2.new(1, if view.Grid then -244 else -16, 1, -top - 6)
	detail.Position = UDim2.new(1, -8, 0, top + 4)
	detail.Size = UDim2.new(0, 222, 1, -top - 12)
	rarityButton.Text = "Rarity: " .. RARITIES[filter.Rarity]
	orderButton.Text = if filter.Name then "A - Z" else "Best first"
	view.Rows = view.Rows or {}
	local nothing = #view.Rows == 0
	if view.Filter then
		view.Rows = filtered(view.Rows)
	end
	Icon.Collect()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	paper.BackgroundColor3 = if view.Cards then C(52, 46, 100) else Ui.Paper
	if view.Cards then
		Ui.PressNow = nil
		drawCards(view.Cards, fresh and not Ui.Calm)
		window.Visible = true
		shade.Visible = true
		return
	end
	if view.Grid then
		Ui.PressNow = nil
		for _, section in view.Grid do
			section.Rows = if view.Filter then filtered(section.Rows) else section.Rows
		end
		drawGrid(open, view.Grid, search.Text ~= "" or filter.Rarity > 1)
		window.Visible = true
		shade.Visible = true
		return
	end
	if #view.Rows == 0 then
		table.insert(view.Rows, { Title = if nothing then view.Empty or "Nothing here yet." else "Nothing matches your search.", Sub = "" })
	end
	local pointed = false
	Ui.PressNow = nil
	for i, row in view.Rows do
		local buttons = row.Buttons or {}
		local width = 10
		local tint = if row.Rarity and row.Rarity ~= "Common" and row.Rarity ~= "Secret" then row.RarityColor else C(176, 190, 226)
		local frame = Ui.Frame({ Parent = list, LayoutOrder = i, Size = UDim2.new(1, -2, 0, 74), BackgroundColor3 = Color3.new(1, 1, 1):Lerp(tint, 0.1), ZIndex = 12 }, { Ui.Corner(14), Ui.Stroke(C(200, 208, 234):Lerp(tint, 0.45), 2) })
		if fresh and i <= 7 and not Ui.Calm then -- rows pop in one after the other
			local grow = Ui.New("UIScale", { Parent = frame, Scale = 0.7 })
			TweenService:Create(grow, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, i * 0.03), { Scale = 1 }):Play()
		end
		for b = #buttons, 1, -1 do
			local def = buttons[b]
			local w = (def.Width or 92) + 10
			local button = Ui.Button({ Parent = frame, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -width, 0.5, 0), Size = UDim2.fromOffset(w, 54), Text = def.Text, TextSize = 19, BackgroundColor3 = if def.Enabled == false then Ui.Grey else def.Color or Ui.Green, ZIndex = 13 }, def.Run)
			if Ui.Press and not pointed and def.Enabled ~= false and string.sub(def.Text, 1, #Ui.Press) == Ui.Press and (not Ui.PressRow or string.find(row.Sub or "", Ui.PressRow or "", 1, true)) then
				pointed = true
				Ui.PressNow = def.Run
				Ui.Point(button, true)
				button.Hand.AnchorPoint = Vector2.new(1, 0.5) -- inside the window, left of the button
				button.Hand.Text = "👉"
				button.Hand.Position = UDim2.new(0, -4, 0.5, 0)
				button.Hand.Visible = b == 1 -- never on top of the button next to it; the yellow frame is enough there
			end
			if not Ui.PressNow and (def.Text == "Enter" or def.Main) and def.Enabled ~= false then
				Ui.PressNow = def.Run
			end
			width += w + 6
		end
		local left = 12
		local back = Ui.Frame({ Name = "Back", Parent = frame, Visible = false, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = if row.Rarity == "Secret" then C(70, 62, 92) else tint, ZIndex = 12 }, { Ui.Corner(10), Ui.Stroke(Ui.Line, 2), Ui.Shine() })
		if row.Photo then -- the face of a player
			Ui.New("ImageLabel", { Name = "Photo", Parent = frame, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Image = `rbxthumb://type=AvatarHeadShot&id={row.Photo}&w=150&h=150`, ZIndex = 13 }, { Ui.Corner(10) })
			back.Visible = true
			left = 80
		elseif row.Icon and Icon.Put(row.Icon, row.IconSlot, frame, UDim2.fromOffset(5, 5), UDim2.fromOffset(64, 64), 13, row.Dark) then
			back.Visible = true
			left = 80
		elseif row.Color then
			Ui.Frame({ Parent = frame, Position = UDim2.fromOffset(21, 21), Size = UDim2.fromOffset(32, 32), Rotation = 45, BackgroundColor3 = row.Color, ZIndex = 13 }, { Ui.Corner(6), Ui.Stroke(), Ui.Shine() })
			left = 74
		end
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(left, 9), Size = UDim2.new(1, -left - width, 0, 28), Text = row.Title, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, TextSize = 22, TextColor3 = Ui.Ink, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 })
		local sub = Ui.Text({ Parent = frame, Position = UDim2.fromOffset(left, 38), Size = UDim2.new(1, -left - width, 0, 32), Text = row.Sub or "", RichText = true, TextSize = 14, FontFace = Ui.Body, TextColor3 = Ui.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 13 })
		if row.Rarity then -- rarity always as text on its own dark (Secret: light) plate
			sub.Position = UDim2.fromOffset(left + 88, 40)
			sub.Size = UDim2.new(1, -left - width - 88, 0, 32)
			local plate = Ui.Text({ Parent = frame, Position = UDim2.fromOffset(left, 41), Size = UDim2.fromOffset(82, 22), Text = row.Rarity, TextSize = 14, BackgroundTransparency = 0, BackgroundColor3 = if row.Rarity == "Common" then C(160, 166, 186) else row.RarityColor, Outline = true, ZIndex = 13 })
			Ui.Stroke(if row.Rarity == "Secret" then Color3.new(1, 1, 1) else Ui.Line, 1.5).Parent = plate
			Ui.Corner(6).Parent = plate
		end
	end
	window.Visible = true
	shade.Visible = true
end
-- only the yellow line on top: for a running clock
function Ui.Tick()
	if Ui.Open and Ui.Open.Timer then
		head.Text = Ui.Open.Timer()
	end
end
function Ui.Show(name, tabNames, draw, tab)
	search.Text = ""
	filter.Rarity = 1
	Ui.Open = { Title = name, Tabs = tabNames, Tab = tab or tabNames[1], Draw = draw }
	list.CanvasPosition = Vector2.zero
	Ui.Refresh()
end

-------------------------------------------------------------- yes / no question
function Ui.Confirm(text, yes, callback)
	local old = root:FindFirstChild("Confirm")
	if old then
		old:Destroy()
	end
	local frame = Ui.Frame({ Name = "Confirm", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 210), BackgroundColor3 = Ui.Wood, Active = true, ZIndex = 60 }, { Ui.Corner(20), Ui.Stroke(Ui.Line, 5), Ui.Shine(0.8) })
	Ui.Text({ Outline = true, Parent = frame, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 110), Text = text, TextSize = 21, ZIndex = 61 })
	Ui.Button({ Parent = frame, Position = UDim2.new(0, 24, 1, -72), Size = UDim2.new(0.5, -36, 0, 52), Text = "Cancel", BackgroundColor3 = Ui.Grey, ZIndex = 61 }, function()
		frame:Destroy()
	end)
	Ui.Button({ Parent = frame, Position = UDim2.new(0.5, 12, 1, -72), Size = UDim2.new(0.5, -36, 0, 52), Text = yes, ZIndex = 61 }, function()
		frame:Destroy()
		callback()
	end)
end

return Ui
