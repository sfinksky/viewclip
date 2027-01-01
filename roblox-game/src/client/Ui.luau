--!nonstrict
-- Small UI kit: wood frame, parchment window, large buttons. Scales for phones.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Icon = require(script.Parent:WaitForChild("Icon"))
local Ui = {}
local C = Color3.fromRGB
Ui.Wood, Ui.DarkWood, Ui.Gold, Ui.Paper, Ui.Ink = C(110, 70, 44), C(62, 40, 30), C(232, 180, 76), C(246, 230, 196), C(66, 42, 30)
Ui.Green, Ui.Red, Ui.Blue, Ui.Grey = C(84, 160, 70), C(190, 70, 60), C(66, 112, 184), C(140, 128, 118)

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
	return Ui.New("UIStroke", { Color = color or Ui.Gold, Thickness = thickness or 2, ApplyStrokeMode = if text then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border })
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
	return Ui.New("TextLabel", props, if outline then { Ui.Stroke(C(30, 20, 16), 2, true) } else nil)
end
Ui.OnClick = function() end -- set by Main: click sound
function Ui.Button(props, callback)
	props.Font = Enum.Font.FredokaOne
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextSize = props.TextSize or 18
	props.BackgroundColor3 = props.BackgroundColor3 or Ui.Green
	props.TextWrapped = true
	props.AutoButtonColor = true
	local button = Ui.New("TextButton", props, { Ui.Corner(10), Ui.Stroke(Ui.DarkWood, 2) })
	if callback then
		button.Activated:Connect(function()
			Ui.OnClick()
			callback()
		end)
	end
	return button
end
function Ui.Bar(props, color)
	props.BackgroundColor3 = C(40, 28, 26)
	local fill = Ui.Frame({ Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, { Ui.Corner(8) })
	local label = Ui.Text({ Name = "Label", Size = UDim2.fromScale(1, 1), TextSize = 15, ZIndex = 2, Outline = true })
	return Ui.New("Frame", props, { Ui.Corner(8), Ui.Stroke(Ui.Gold, 2), fill, label }), fill, label
end

-------------------------------------------------------------- toast messages
local toasts = Ui.New("Frame", { Name = "Toasts", Parent = root, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 112), Size = UDim2.fromOffset(520, 200), BackgroundTransparency = 1, ZIndex = 50 }, {
	Ui.New("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})
function Ui.Toast(text, bad)
	local label = Ui.Text({ Parent = toasts, Text = text, Size = UDim2.fromOffset(500, 40), TextSize = 18, BackgroundTransparency = 0.1, BackgroundColor3 = if bad then Ui.Red else Ui.DarkWood, ZIndex = 50 })
	Ui.Corner(10).Parent = label
	Ui.Stroke(Ui.Gold, 2).Parent = label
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
local window = Ui.Frame({ Name = "Window", Parent = root, Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -36), Size = UDim2.fromOffset(720, 470), BackgroundColor3 = Ui.Wood, Active = true, ZIndex = 20 }, { Ui.Corner(16), Ui.Stroke(Ui.Gold, 3) })
local title = Ui.Text({ Parent = window, Position = UDim2.fromOffset(20, 8), Size = UDim2.new(1, -90, 0, 40), TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, Outline = true, ZIndex = 11 })
local close = Ui.Button({ Parent = window, Text = "X", TextSize = 24, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(46, 40), BackgroundColor3 = Ui.Red, ZIndex = 11 })
local tabs = Ui.New("Frame", { Parent = window, Position = UDim2.fromOffset(14, 54), Size = UDim2.new(1, -28, 0, 40), BackgroundTransparency = 1, ZIndex = 11 }, { Ui.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }) })
local paper = Ui.Frame({ Parent = window, Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 1, -114), BackgroundColor3 = Ui.Paper, ZIndex = 11 }, { Ui.Corner(10) })
local head = Ui.Text({ Parent = paper, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 30), TextColor3 = Ui.Ink, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 })
local list = Ui.New("ScrollingFrame", { Parent = paper, Position = UDim2.fromOffset(8, 36), Size = UDim2.new(1, -16, 1, -42), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 10, ScrollBarImageColor3 = Ui.Wood, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 12 }, {
	Ui.New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	Ui.New("UIPadding", { PaddingRight = UDim.new(0, 14), PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }),
})
-- search, rarity and order; shown by lists that ask for it
local filterBar = Ui.New("Frame", { Name = "FilterBar", Parent = paper, Visible = false, Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -20, 0, 34), BackgroundTransparency = 1, ZIndex = 12 })
local search = Ui.New("TextBox", { Parent = filterBar, Size = UDim2.new(1, -300, 1, 0), Text = "", PlaceholderText = "Search...", ClearTextOnFocus = false, Font = Enum.Font.GothamMedium, TextSize = 16, TextColor3 = Ui.Ink, BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 13 }, { Ui.Corner(8), Ui.Stroke(C(196, 160, 110), 1) })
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
	window.Visible = false
end
close.Activated:Connect(Ui.Close)

-- view: { Head = string, Rows = { { Color, Title, TitleColor, Sub, Badge, Buttons = { { Text, Color, Enabled, Run } } } } }
function Ui.Refresh()
	local open = Ui.Open
	if not open then
		return
	end
	title.Text = open.Title
	for _, child in tabs:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	for _, name in open.Tabs do
		Ui.Button({ Parent = tabs, Text = name, TextSize = 16, Size = UDim2.new(1 / #open.Tabs, -6, 1, 0), BackgroundColor3 = if name == open.Tab then Ui.Gold else Ui.DarkWood, TextColor3 = if name == open.Tab then Ui.Ink else Color3.new(1, 1, 1), ZIndex = 12 }, function()
			open.Tab = name
			search.Text = ""
			filter.Rarity = 1
			list.CanvasPosition = Vector2.zero
			Ui.Refresh()
		end)
	end
	local view = open.Draw(open.Tab)
	head.Text = view.Head or ""
	filterBar.Visible = view.Filter == true
	list.Position = UDim2.fromOffset(8, if view.Filter then 74 else 36)
	list.Size = UDim2.new(1, -16, 1, if view.Filter then -80 else -42)
	rarityButton.Text = "Rarity: " .. RARITIES[filter.Rarity]
	orderButton.Text = if filter.Name then "A - Z" else "Best first"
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
	if #view.Rows == 0 then
		table.insert(view.Rows, { Title = if nothing then view.Empty or "Nothing here yet." else "Nothing matches your search.", Sub = "" })
	end
	for i, row in view.Rows do
		local buttons = row.Buttons or {}
		local width = 10
		local frame = Ui.Frame({ Parent = list, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = C(255, 244, 218), ZIndex = 12 }, { Ui.Corner(10), Ui.Stroke(C(196, 160, 110), 1) })
		for b = #buttons, 1, -1 do
			local def = buttons[b]
			local w = def.Width or 92
			Ui.Button({ Parent = frame, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -width, 0.5, 0), Size = UDim2.fromOffset(w, 46), Text = def.Text, TextSize = 15, BackgroundColor3 = if def.Enabled == false then Ui.Grey else def.Color or Ui.Green, ZIndex = 13 }, def.Run)
			width += w + 6
		end
		local left = 12
		if row.Icon and Icon.Put(row.Icon, row.IconSlot, frame, UDim2.fromOffset(5, 3), UDim2.fromOffset(56, 56), 13) then
			left = 66
		elseif row.Color then
			Ui.Frame({ Parent = frame, Position = UDim2.fromOffset(18, 17), Size = UDim2.fromOffset(28, 28), Rotation = 45, BackgroundColor3 = row.Color, ZIndex = 13 }, { Ui.Corner(5), Ui.Stroke(Ui.Ink, 2) })
			left = 66
		end
		Ui.Text({ Parent = frame, Position = UDim2.fromOffset(left, 6), Size = UDim2.new(1, -left - width, 0, 26), Text = row.Title, TextScaled = false, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, TextSize = 19, TextColor3 = Ui.Ink, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 })
		local sub = Ui.Text({ Parent = frame, Position = UDim2.fromOffset(left, 31), Size = UDim2.new(1, -left - width, 0, 26), Text = row.Sub or "", RichText = true, TextSize = 14, Font = Enum.Font.GothamMedium, TextColor3 = C(104, 74, 54), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 13 })
		if row.Rarity then -- rarity always as text on its own dark (Secret: light) plate
			sub.Position = UDim2.fromOffset(left + 88, 33)
			sub.Size = UDim2.new(1, -left - width - 88, 0, 26)
			local plate = Ui.Text({ Parent = frame, Position = UDim2.fromOffset(left, 33), Size = UDim2.fromOffset(82, 20), Text = row.Rarity, TextSize = 13, TextColor3 = row.RarityColor, BackgroundTransparency = 0, BackgroundColor3 = if row.Rarity == "Secret" then Color3.new(1, 1, 1) else Ui.DarkWood, ZIndex = 13 })
			Ui.Corner(6).Parent = plate
		end
	end
	window.Visible = true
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
	local frame = Ui.Frame({ Name = "Confirm", Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 210), BackgroundColor3 = Ui.Wood, Active = true, ZIndex = 60 }, { Ui.Corner(16), Ui.Stroke(Ui.Gold, 3) })
	Ui.Text({ Parent = frame, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 110), Text = text, TextSize = 21, ZIndex = 61 })
	Ui.Button({ Parent = frame, Position = UDim2.new(0, 24, 1, -72), Size = UDim2.new(0.5, -36, 0, 52), Text = "Cancel", BackgroundColor3 = Ui.Grey, ZIndex = 61 }, function()
		frame:Destroy()
	end)
	Ui.Button({ Parent = frame, Position = UDim2.new(0.5, 12, 1, -72), Size = UDim2.new(0.5, -36, 0, 52), Text = yes, ZIndex = 61 }, function()
		frame:Destroy()
		callback()
	end)
end

return Ui
