--!nonstrict
-- Small UI kit: bright cartoon look, glossy buttons, thick dark outlines. Scales for phones.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Icon = require(script.Parent:WaitForChild("Icon"))
local Pictures = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Pictures)
local drawCards -- below
local Ui = {}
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
function Ui.Frame(props, children)
	props.BackgroundColor3 = props.BackgroundColor3 or Ui.DarkWood
	return Ui.New("Frame", props, children)
end
function Ui.Text(props)
	local outline = props.Outline
	props.Outline = nil
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextSize = props.TextSize or 18
	props.TextWrapped = if props.TextWrapped == nil then true else props.TextWrapped
	return Ui.New("TextLabel", props, if outline then { Ui.Stroke(Ui.Line, 2.5, true) } else nil)
end
Ui.OnClick = function() end -- set by Main: click sound
function Ui.Button(props, callback)
	props.Font = Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextSize = props.TextSize or 18
	props.BackgroundColor3 = props.BackgroundColor3 or Ui.Green
	props.TextWrapped = true
	props.AutoButtonColor = true
	local button = Ui.New("TextButton", props, { Ui.Corner(12), Ui.Stroke(Ui.Line, 3), Ui.Stroke(Ui.Line, 2, true), Ui.Shine() })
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
local head = Ui.Text({ Parent = tip, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), TextColor3 = Ui.Ink, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 })
local list = Ui.New("ScrollingFrame", { Parent = paper, Position = UDim2.fromOffset(8, 36), Size = UDim2.new(1, -16, 1, -42), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 10, ScrollBarImageColor3 = Ui.Wood, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 12 }, {
	Ui.New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	Ui.New("UIPadding", { PaddingRight = UDim.new(0, 14), PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }),
})
-- search, rarity and order; shown by lists that ask for it
local filterBar = Ui.New("Frame", { Name = "FilterBar", Parent = paper, Visible = false, Position = UDim2.fromOffset(10, 44), Size = UDim2.new(1, -20, 0, 34), BackgroundTransparency = 1, ZIndex = 12 })
local search = Ui.New("TextBox", { Parent = filterBar, Size = UDim2.new(1, -300, 1, 0), Text = "", PlaceholderText = "Search...", ClearTextOnFocus = false, Font = Enum.Font.GothamMedium, TextSize = 16, TextColor3 = Ui.Ink, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 13 }, { Ui.Corner(10), Ui.Stroke(Ui.Line, 2) })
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
local typed = Ui.New("TextBox", { Name = "Typed", Parent = inputBar, Size = UDim2.new(1, -170, 1, 0), Text = "", ClearTextOnFocus = false, Font = Enum.Font.GothamBold, TextSize = 22, TextColor3 = Ui.Ink, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 13 }, { Ui.Corner(10), Ui.Stroke(Ui.Line, 2) })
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
local function drawCard(parent, card, x, w, h, big)
	local frame = Ui.Frame({ Name = "Card", Parent = parent, Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 12 }, { Ui.Corner(18), Ui.Stroke(Ui.Line, 4), Ui.New("UIGradient", { Rotation = 90, Color = ColorSequence.new(card.Colors[1], card.Colors[2]) }) })
	local glow = if big then 124 else 88 -- a light spot behind the picture
	local at = if big then UDim2.fromOffset(12 + glow / 2, h / 2) else UDim2.new(0.5, 0, 0, 52)
	Ui.Frame({ Parent = frame, AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(glow, glow), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, ZIndex = 12 }, { Ui.New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	Ui.Sheet(card.Picture, { Parent = frame, AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(glow + 8, glow + 8), ZIndex = 13 })
	local button = Ui.Button({ Parent = frame, AnchorPoint = if big then Vector2.new(1, 0.5) else Vector2.new(0.5, 1), Position = if big then UDim2.new(1, -16, 0.5, 0) else UDim2.new(0.5, 0, 1, -10), Size = if big then UDim2.fromOffset(150, 62) else UDim2.new(1, -24, 0, 36), Text = card.Button, TextSize = if big then 24 else 19, BackgroundColor3 = if card.Enabled == false then Ui.Grey else Ui.Green, ZIndex = 14 }, card.Run)
	button.Name = "Price"
	if big then
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(152, 10), Size = UDim2.new(1, -330, 0, 36), Text = card.Title, TextSize = 29, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, Outline = true, ZIndex = 13 })
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(152, 48), Size = UDim2.new(1, -330, 1, -54), Text = card.Sub, TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 13 })
	else
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(6, 100), Size = UDim2.new(1, -12, 0, 26), Text = card.Title, TextSize = 20, TextWrapped = false, Outline = true, ZIndex = 13 })
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(10, 126), Size = UDim2.new(1, -20, 0, 32), Text = card.Sub, TextSize = 12, Font = Enum.Font.GothamBold, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 13 })
	end
	return frame
end
-- cards: { { Header = text }, { Big = card }, { Row = { card, card, card } } }
function drawCards(cards, pop)
	for i, each in cards do
		local h = if each.Header then 36 elseif each.Big then 142 else 214
		local line = Ui.New("Frame", { Name = "Line", Parent = list, LayoutOrder = i, Size = UDim2.new(1, -2, 0, h), BackgroundTransparency = 1, ZIndex = 12 })
		if each.Header then
			Ui.Text({ Parent = line, Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 1, -2), Text = each.Header, TextSize = 25, TextColor3 = Ui.Gold, TextXAlignment = Enum.TextXAlignment.Left, Outline = true, ZIndex = 13 })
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
		Ui.Text({ Name = "Sign", Parent = button, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 30), Text = SIGN[name] or "⭐", TextSize = 24, ZIndex = 13 })
	end
	local view = open.Draw(open.Tab)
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
	list.Size = UDim2.new(1, -16, 1, -top - 6)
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
			if Ui.Press and not pointed and def.Enabled ~= false and string.sub(def.Text, 1, #Ui.Press) == Ui.Press and (not Ui.PressRow or string.find(row.Sub or "", Ui.PressRow, 1, true)) then
				pointed = true
				Ui.PressNow = def.Run
				Ui.Point(button, true)
				button.Hand.AnchorPoint = Vector2.new(1, 0.5) -- inside the window, left of the button
				button.Hand.Text = "👉"
				button.Hand.Position = UDim2.new(0, -4, 0.5, 0)
			end
			if not Ui.PressNow and (def.Text == "Enter" or def.Main) and def.Enabled ~= false then
				Ui.PressNow = def.Run
			end
			width += w + 6
		end
		local left = 12
		local back = Ui.Frame({ Name = "Back", Parent = frame, Visible = false, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = if row.Rarity == "Secret" then C(70, 62, 92) else tint, ZIndex = 12 }, { Ui.Corner(10), Ui.Stroke(Ui.Line, 2), Ui.Shine() })
		if row.Icon and Icon.Put(row.Icon, row.IconSlot, frame, UDim2.fromOffset(5, 5), UDim2.fromOffset(64, 64), 13) then
			back.Visible = true
			left = 80
		elseif row.Color then
			Ui.Frame({ Parent = frame, Position = UDim2.fromOffset(21, 21), Size = UDim2.fromOffset(32, 32), Rotation = 45, BackgroundColor3 = row.Color, ZIndex = 13 }, { Ui.Corner(6), Ui.Stroke(), Ui.Shine() })
			left = 74
		end
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(left, 9), Size = UDim2.new(1, -left - width, 0, 28), Text = row.Title, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, TextSize = 22, TextColor3 = Ui.Ink, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 })
		local sub = Ui.Text({ Parent = frame, Position = UDim2.fromOffset(left, 38), Size = UDim2.new(1, -left - width, 0, 32), Text = row.Sub or "", RichText = true, TextSize = 14, Font = Enum.Font.GothamMedium, TextColor3 = Ui.Muted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 13 })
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
