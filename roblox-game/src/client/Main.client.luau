--!nonstrict
-- HUD, menus and input. Shows only what the server confirmed.
if not game:IsLoaded() then
	game.Loaded:Wait() -- all modules and models must have arrived first
end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Balance = require(Shared.Config.Balance)
local Gems = require(Shared.Config.Gems)
local Pets = require(Shared.Config.Pets)
local Text = require(Shared.Config.Text)
local Dungeons = require(Shared.Config.Dungeons)
local Formulas = require(Shared.Util.Formulas)
local Ui = require(script.Parent:WaitForChild("Ui"))
local Scene = require(script.Parent:WaitForChild("Scene"))
local Icon = require(script.Parent:WaitForChild("Icon"))
local Extra = require(script.Parent:WaitForChild("Extra"))
local Juice = require(script.Parent:WaitForChild("Juice"))
local Show = require(script.Parent:WaitForChild("Show"))
local Mirror = require(script.Parent:WaitForChild("Mirror"))
local Anime = require(script.Parent:WaitForChild("Anime"))
local Weather = require(Shared.Config.Weather)
local Stock = require(Shared.Config.Stock)
local Quests = require(Shared.Config.Quests)
local Eggs = require(Shared.Config.Eggs)
local Wheel = require(Shared.Config.Wheel)
local Pictures = require(Shared.Config.Pictures)

local player = Players.LocalPlayer
local state = nil -- last message from the server
local C, O = Color3.fromRGB, UDim2.fromOffset
local comma = Formulas.Comma

local _, locale = pcall(function()
	return player.LocaleId
end)
local german = type(locale) == "string" and string.sub(locale, 1, 2) == "de"
local words = if german then Text.German else Text

local guideTo, guideUntil = nil, 0 -- the arrow shows this place for a while
local function showWay(name)
	guideTo, guideUntil = name, os.clock() + 40
end
local pendingAction = 0 -- until when; a lost answer must not lock the buttons
local function request(action, ...)
	if os.clock() < pendingAction then
		return
	end
	pendingAction = os.clock() + 7
	local args = table.pack(...)
	local egg = if action == "ClaimEgg" and state then state.Profile.Eggs[args[1]] else nil
	local plus = if action == "Upgrade" then (args[2] or 0) + 1 else 0
	local function send() -- true if the server said yes
		if action == "Spin" then
			Juice.Hold = true
		end
		local sent, ok, message, result = pcall(function()
			return Remotes.RequestAction:InvokeServer(action, table.unpack(args, 1, args.n))
		end)
		pendingAction = 0
		if action == "Spin" and not (sent and ok) then
			Juice.Hold = nil
		end
		if not sent then
			Ui.Toast(Text.Error.Busy, true)
		elseif message then
			Ui.Toast(message, not ok)
		end
		if ok then
			if action == "Craft" then
				local gem = Gems.ById[args[2]]
				local id, slot = Extra.GearIcon(args[1], args[2])
				Ui.Close()
				Show.Forge(gem, function()
					Scene.Sound("Craft")
					Juice.Reveal("CRAFTED!", `{gem.Name} {args[1]}`, gem.Rarity, id, slot)
				end)
			elseif action == "Upgrade" then
				Show.Plus(plus)
				if plus >= Balance.MaxUpgrade then
					Juice.Confetti(0.5, 0.45, 34)
				end
			elseif action == "Equip" or action == "EquipBest" then
				Scene.Sound("Craft")
			elseif action == "ClaimEgg" then
				Ui.Close()
				if egg then
					local hub = Workspace:FindFirstChild("WorldHub")
					local farm = hub and hub.FarmPlots:FindFirstChild("Plot" .. tostring(state.Plot))
					local nest = farm and farm:FindFirstChild("Nest" .. tostring(egg.Nest))
					Juice.Reel(Eggs.ById[egg.Egg], result, if nest then nest.Position else nil)
				end
			elseif action == "PlaceEgg" or action == "HotEgg" then
				Scene.Sound("Craft")
			elseif action == "Spin" then
				Ui.Close()
				Juice.Wheel(Wheel.List, result.Index, result.Text, Wheel.TurnSeconds)
			elseif action == "BuyEgg" then
				Ui.Close()
				Show.Buy(Eggs.ById[args[1]])
				showWay("Nest")
			elseif action == "Redeem" then
				Scene.Sound("Victory")
				Juice.Confetti(0.5, 0.45, 30)
			elseif action == "BuyProduct" or action == "TryPass" then
				if message then -- only the free test in Studio answers at once
					Scene.Sound("Hatch")
					Juice.Confetti(0.5, 0.45, 30)
				end
			elseif action == "ClaimQuest" then
				Juice.Confetti(0.5, 0.45, 22)
			elseif action == "SpendPoint" then
				Scene.Sound("Coin")
			end
		end
		return sent and ok
	end
	local hub = Workspace:FindFirstChild("WorldHub")
	local gate = nil
	if hub and action == "EnterDungeon" then
		gate = hub.Portals:FindFirstChild("Portal_" .. args[1])
	elseif hub and action == "EnterWorld" then
		gate = hub:FindFirstChild("WorldBossGate")
	end
	if gate then -- first the portal pulls you in, then the server moves you
		Ui.Close()
		local color = if action == "EnterWorld" then Dungeons.WorldBoss.Color else Dungeons.ByRank[args[1]].Color
		Show.Enter(gate:FindFirstChild("Surface"), gate:FindFirstChild("Pad"), color, send)
	else
		task.spawn(send)
	end
end
Scene.OnBoss = Show.Boss
Scene.OnFinale = Show.Finale

-------------------------------------------------------------- HUD
local root = Ui.Root
local info = Ui.Frame({ Parent = root, Position = O(12, 10), Size = O(222, 74), BackgroundColor3 = Ui.Wood }, { Ui.Corner(14), Ui.Stroke(), Ui.Shine() })
local rankLabel = Ui.Text({ Parent = info, Position = O(12, 6), Size = O(198, 28), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Outline = true })
local _, xpFill, xpLabel = Ui.Bar({ Parent = info, Position = O(12, 40), Size = O(198, 22) }, C(60, 190, 255))
local goldBox = Ui.Frame({ Name = "Gold", Parent = root, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = O(192, 46), BackgroundColor3 = Ui.DarkWood }, { Ui.Corner(23), Ui.Stroke(), Ui.Shine() })
local coin = Ui.Frame({ Name = "Coin", Parent = goldBox, Position = O(-6, -4), Size = O(54, 54), BackgroundColor3 = C(255, 190, 30) }, { Ui.Corner(27), Ui.Stroke(), Ui.Shine() })
Ui.Text({ Parent = coin, Position = O(8, 8), Size = O(38, 38), BackgroundTransparency = 0, BackgroundColor3 = C(255, 222, 90), Text = "$", TextSize = 28, Outline = true }, nil)
coin:FindFirstChildOfClass("TextLabel").Name = "Sign"
Ui.Corner(19).Parent = coin.Sign
local goldLabel = Ui.Text({ Parent = goldBox, Position = O(52, 0), Size = UDim2.new(1, -62, 1, 0), TextSize = 23, TextColor3 = C(255, 226, 74), Outline = true })
Juice.Init(goldBox, goldLabel)
local rateLabel = Ui.Text({ Parent = root, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 58), Size = O(210, 22), TextSize = 15, TextColor3 = C(255, 240, 190), Outline = true })
local _, hpFill, hpLabel = Ui.Bar({ Parent = root, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = O(340, 30) }, C(255, 62, 74))

local waveBox = Ui.Frame({ Parent = root, Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = O(340, 62) }, { Ui.Corner(14), Ui.Stroke(), Ui.Shine() })
local waveTitle = Ui.Text({ Parent = waveBox, Position = O(8, 4), Size = O(324, 30), TextSize = 23, Outline = true })
local waveSub = Ui.Text({ Parent = waveBox, Position = O(8, 34), Size = O(324, 22), TextSize = 16, TextColor3 = C(255, 226, 120), Outline = true })

local quest = Ui.Frame({ Parent = root, Visible = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 88), Size = O(300, 128), BackgroundColor3 = C(255, 240, 130) }, { Ui.Corner(14), Ui.Stroke(), Ui.Shine(0.9) })
local questTitle = Ui.Text({ Parent = quest, Position = O(12, 6), Size = O(276, 30), TextSize = 21, TextColor3 = Ui.Ink, TextXAlignment = Enum.TextXAlignment.Left })
local questHint = Ui.Text({ Parent = quest, Position = O(12, 38), Size = O(276, 54), TextSize = 17, FontFace = Ui.Body, TextColor3 = Ui.Ink, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
Ui.Button({ Parent = quest, Position = O(202, 94), Size = O(88, 26), Text = "Skip", TextSize = 14, BackgroundColor3 = Ui.Grey }, function()
	Ui.Confirm("Skip the tutorial? You can still do everything on your own.", "Skip", function()
		request("SkipTutorial")
	end)
end)

-------------------------------------------------------------- helpers for menus
local function rarityRow(row, rarity)
	row.Rarity = rarity
	row.RarityColor = Balance.RarityColor[rarity]
	return row
end
local function gearName(gear)
	local base = if gear.Gem == "wooden" then "Wooden" else Gems.ById[gear.Gem].Name
	return `{base} {gear.Kind}{if gear.Plus > 0 then " +" .. gear.Plus else ""}`
end
local function gearStat(gear)
	return `{if Formulas.IsWeapon(gear.Kind) then "Damage" else "Armor"} {string.format("%g", math.floor(Formulas.GearValue(gear) * 10 + 0.5) / 10)}`
end
local function slotOf(kind)
	return if Formulas.IsWeapon(kind) then "Weapon" else kind
end
-- green arrow = better than what you wear, red arrow = worse
local function compare(gear)
	local worn = state.Profile.Gear[state.Profile.Equipped[slotOf(gear.Kind)] or ""]
	local diff = Formulas.GearValue(gear) - (if worn then Formulas.GearValue(worn) else 0)
	if math.abs(diff) < 0.05 then
		return "same as yours"
	end
	return if diff > 0 then `<font color="#168a1e"><b>▲ {string.format("%.1f", diff)} better</b></font>` else `<font color="#c8283c"><b>▼ {string.format("%.1f", -diff)} worse</b></font>`
end
local function rarityIndex(rarity)
	return table.find(Balance.RarityOrder, rarity)
end
local function sortedKeys(t, value)
	local keys = {}
	for key in t do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		local va, vb = value(t[a], a), value(t[b], b)
		if va == vb then
			return a < b
		end
		return va > vb
	end)
	return keys
end
local function serverTime()
	return Workspace:GetServerTimeNow()
end

-------------------------------------------------------------- rows
local Menus = {}
local function gemRows(makeButtons)
	local rows = {}
	for _, id in sortedKeys(state.Profile.Gems, function(_, key)
		return rarityIndex(Gems.ById[key].Rarity) * 100 - Gems.ById[key].Index
	end) do
		local gem, amount = Gems.ById[id], state.Profile.Gems[id]
		table.insert(rows, rarityRow({ Color = gem.Color, Icon = "gem_" .. gem.Id, Key = "gem" .. id, Short = gem.Name, Count = amount, Title = `{gem.Name}  x{amount}`, Sub = `{comma(Balance.GemValue[gem.Rarity])} gold each`, Buttons = makeButtons and makeButtons(gem, amount) }, gem.Rarity))
	end
	return rows
end
local function gearRows(makeButtons)
	local p, rows = state.Profile, {}
	for _, key in sortedKeys(p.Gear, function(gear, key)
		return (if p.Equipped[slotOf(gear.Kind)] == key then 1e6 else 0) + Formulas.GearValue(gear)
	end) do
		local gear = p.Gear[key]
		local gem = Gems.ById[gear.Gem]
		local worn = p.Equipped[slotOf(gear.Kind)] == key
		local icon, iconSlot = Extra.GearIcon(gear.Kind, gear.Gem)
		table.insert(rows, rarityRow({ Color = if gem then gem.Color else C(150, 104, 64), Key = "gear" .. key, Short = gearName(gear), On = worn, Icon = icon, IconSlot = iconSlot, Title = gearName(gear) .. (if worn then "  (equipped)" else ""), Sub = gearStat(gear) .. (if worn then "" else `   {compare(gear)}`), Buttons = makeButtons(key, gear, worn) }, if gem then gem.Rarity else "Common"))
	end
	return rows
end
local function petRows()
	local p, rows = state.Profile, {}
	for _, key in sortedKeys(p.Pets, function(pet, key)
		return (if table.find(p.Farm.Placed, key) then 1e6 else 0) + Formulas.PetRate(pet)
	end) do
		local pet = Pets.ById[p.Pets[key].Pet]
		local placed = table.find(p.Farm.Placed, key) ~= nil
		table.insert(rows, rarityRow({ Color = pet.Color, Key = "pet" .. key, Short = Extra.PetName(p.Pets[key]), On = placed or p.Equipped.Companion == key, Icon = pet.Id, Title = Extra.PetName(p.Pets[key]) .. (if placed then "  (on farm)" else "") .. (if p.Equipped.Companion == key then "  (with you)" else ""), Sub = `{string.format("%g", Formulas.PetRate(p.Pets[key]))} gold/s`, Buttons = { { Text = "More", Color = Ui.Blue, Width = 70, Run = function()
			Menus.Pet(key)
		end }, if placed
			then { Text = "Remove", Color = Ui.Grey, Run = function()
				request("RemovePet", key)
			end }
			else { Text = "Place", Enabled = #p.Farm.Placed < Formulas.FarmSlots(p), Run = function()
				request("PlacePet", key)
			end } } }, pet.Rarity))
	end
	return rows
end
local function equipButtons(key, gear, worn)
	if worn then
		return if Formulas.IsWeapon(gear.Kind) then {} else { { Text = "Take off", Color = Ui.Grey, Run = function()
			request("Unequip", gear.Kind)
		end } }
	end
	return { { Text = "Equip", Run = function()
		request("Equip", key)
	end } }
end

Scene.OnCave = function(theme, color)
	Anime.Cave = if theme then 0.2 else 0
	Mirror.Update(theme, color)
end
-------------------------------------------------------------- menus
-- everything you own in one window: tap a picture, its buttons are on the right
function Menus.Inventory()
	Ui.Show("Inventory", { "All" }, function()
		local p, d = state.Profile, state.Derived
		local eggs, amount = {}, {}
		for _, egg in p.Eggs do
			if not egg.Nest then
				amount[egg.Egg] = (amount[egg.Egg] or 0) + 1
			end
		end
		for _, egg in Eggs.All do
			if amount[egg.Id] then
				table.insert(eggs, rarityRow({ Key = "egg" .. egg.Id, Short = egg.Name, Count = amount[egg.Id], Color = Ui.Gold, Icon = egg.Model, Title = egg.Name, Sub = "Put it in a nest on your farm", Buttons = { { Text = "Put in nest", Enabled = state.Run == nil, Run = function()
					Ui.Close()
					request("HotEgg", egg.Id)
				end } } }, egg.Id))
			end
		end
		local outfits = Extra.LoadoutView().Rows
		for i, row in outfits do
			row.Key, row.Short = "outfit" .. i, `Outfit {i}`
			row.Title = row.Short
		end
		local gems = gemRows(function()
			return { { Text = "Make gear", Color = Ui.Blue, Enabled = state.Run == nil, Run = function()
				Ui.Close()
				Ui.Toast("Take your gems to the Blacksmith!")
			end } }
		end)
		return {
			Head = `Damage {d.Damage}   |   Armor {d.Armor}   |   Pets {d.Rate} gold/s{if d.SetBonus then `   |   {d.SetBonus} set +10%` else ""}`,
			Filter = true,
			Grid = {
				{ Name = "Gear", Rows = gearRows(equipButtons), Button = { Text = "Wear best", Run = function()
					request("EquipBest")
				end } },
				{ Name = "Gems", Rows = gems, Empty = "No gems yet. Clear a dungeon!" },
				{ Name = "Pets", Rows = petRows(), Empty = "No pets yet. Visit the Egg Shop!" },
				{ Name = "Eggs", Rows = eggs, Empty = "No eggs. Buy one in the Egg Shop!" },
				{ Name = "Outfits", Rows = outfits },
			},
		}
	end)
end
function Menus.Pets()
	Ui.Show("Pets & Farm", { "My Pets", "Farm", "Weather" }, function(tab)
		local p = state.Profile
		if tab == "My Pets" then
			return { Head = `{#p.Farm.Placed} of {Formulas.FarmSlots(p)} pets work on your farm and earn {state.Derived.Rate} gold/s for you.`, Rows = petRows(), Filter = true, Empty = "No pets yet. Visit the Egg Shop!" }
		elseif tab == "Weather" then
			return Extra.WeatherView()
		end
		local price = Balance.FarmSlotPrice[p.Farm.Slots + 1]
		local rows = { { Color = Ui.Gold, Icon = "thing_coins", Title = `+{string.format("%g", state.Derived.Rate)} gold every second`, Sub = "Goes straight to you, even when you are offline" } }
		if price then
			table.insert(rows, { Color = Ui.Green, Icon = "thing_fence", Title = `Farm slot {p.Farm.Slots + 1}`, Sub = `{comma(price)} gold`, Buttons = { { Text = "Unlock", Enabled = p.Gold >= price, Run = function()
				Ui.Confirm(`Unlock farm slot {p.Farm.Slots + 1} for {comma(price)} gold?`, "Unlock", function()
					request("BuyFarmSlot")
				end)
			end } } })
		end
		local nextPrice = Balance.IncubatorPrice[p.Incubators + 1]
		if nextPrice then
			table.insert(rows, { Color = C(240, 160, 90), Icon = "thing_nest", Title = `Egg nest {p.Incubators + 1}`, Sub = `{comma(nextPrice)} gold - hatch more eggs at the same time`, Buttons = { { Text = "Unlock", Enabled = p.Gold >= nextPrice, Run = function()
				Ui.Confirm(`Unlock egg nest {p.Incubators + 1} for {comma(nextPrice)} gold?`, "Unlock", function()
					request("BuyIncubator")
				end)
			end } } })
		end
		return { Head = "More slots = more pets = more gold!", Rows = rows }
	end)
end
local STAT_TEXT = { Strength = "Sword damage +2%", Agility = "Move and attack speed +0.5% (max 30%)", Defense = "Armor +2", Vitality = "Health +5", Magic = "Staff damage +2%" }
local STAT_ICON = { Strength = "sword_rare_ruby", Agility = "thing_boot", Defense = "thing_shield", Vitality = "thing_heart", Magic = "staff_epic_astral_lotus" }
function Menus.Skills()
	Ui.Show("Skills", { "Stats", "Mastery" }, function(tab)
		if tab == "Mastery" then
			return Extra.MasteryView()
		end
		local p, rows = state.Profile, {}
		for _, stat in Balance.Stats do
			table.insert(rows, { Icon = STAT_ICON[stat], Title = `{stat}: {p.Stats[stat]}`, Sub = STAT_TEXT[stat] .. " per point", Buttons = { { Text = "+", Width = 60, Enabled = p.Points > 0, Run = function()
				request("SpendPoint", stat)
			end } } })
		end
		return { Head = if p.Points > 0 then `You have {p.Points} points. Tap + to get stronger!` else "Level up in dungeons to get new points.", Rows = rows }
	end)
end
function Menus.GemSeller()
	Ui.Show("Gem Seller", { "Sell" }, function()
		return { Head = "Tap Sell to turn your gems into gold.", Filter = true, Empty = "No gems to sell. Clear a dungeon!", Rows = gemRows(function(gem, amount)
			local value = Balance.GemValue[gem.Rarity]
			local function sell(n)
				if n > 1 or value >= Balance.GemValue.Legendary then
					Ui.Confirm(`Sell {n}x {gem.Name} ({gem.Rarity}) for {comma(value * n)} gold?`, "Sell", function()
						request("SellGem", gem.Id, n, true)
					end)
				else
					request("SellGem", gem.Id, 1)
				end
			end
			local buttons = { { Text = "Sell 1", Run = function()
				sell(1)
			end } }
			if amount > 5 then
				table.insert(buttons, { Text = "Sell 5", Width = 70, Run = function()
					sell(5)
				end })
			end
			if amount > 1 then
				table.insert(buttons, { Text = `All ({comma(value * amount)})`, Color = Ui.Blue, Width = 110, Run = function()
					sell(amount)
				end })
			end
			return buttons
		end) }
	end)
end
function Menus.Blacksmith()
	Ui.Show("Blacksmith", { "Helmet", "Chest", "Legs", "Boots", "Sword", "Staff", "Upgrade" }, function(tab)
		local p = state.Profile
		if tab == "Upgrade" then
			return { Head = "Pay gold to make your gear stronger. It always works: +10% each time!", Filter = true, Rows = gearRows(function(key, gear)
				local cost = Formulas.UpgradeCost(gear)
				return { { Text = if cost then `+{gear.Plus + 1}: {comma(cost)}` else "MAX", Width = 110, Enabled = cost ~= nil and p.Gold >= cost, Run = function()
					request("Upgrade", key, gear.Plus)
				end } }
			end) }
		end
		local rows = {}
		for _, gem in Gems.List do
			local owned = p.Gems[gem.Id] or 0
			if owned > 0 or gem.Rarity == "Common" or gem.Rarity == "Uncommon" then
				local cost = Formulas.CraftCost(tab, gem.Id)
				local reason = if owned < 1 then "you need 1 gem" elseif p.Gold < cost then `you need {comma(cost - p.Gold)} more gold` else `you have {owned}`
				local icon, iconSlot = Extra.GearIcon(tab, gem.Id)
				table.insert(rows, rarityRow({
					Color = gem.Color, Icon = icon, IconSlot = iconSlot, Title = `{gem.Name} {tab}`, Owned = owned, Order = #rows,
					Sub = `{gearStat({ Kind = tab, Gem = gem.Id, Plus = 0 })}   {compare({ Kind = tab, Gem = gem.Id, Plus = 0 })}   ({reason})`,
					Buttons = { { Text = `1 gem + {comma(cost)}`, Width = 124, Enabled = owned > 0 and p.Gold >= cost, Run = function()
						local secret = gem.Rarity == "Secret"
						local what = if secret and not Formulas.IsWeapon(tab) then "the WHOLE 4-piece armor set" else `a {gem.Name} {tab}`
						Ui.Confirm(`Craft {what} for 1 {gem.Name} gem and {comma(cost)} gold?`, "Craft", function()
							request("Craft", tab, gem.Id, secret)
						end)
					end } },
				}, gem.Rarity))
			end
		end
		table.sort(rows, function(a, b)
			if (a.Owned > 0) ~= (b.Owned > 0) then
				return a.Owned > 0
			end
			return a.Order < b.Order
		end)
		return { Head = `1 gem + gold = a new {string.lower(tab)}! Tap the green button.`, Filter = true, Rows = rows }
	end)
end
-- the traders stand in the hub: this menu only shows the way to them
function Menus.Shop(first)
	Ui.Show("Shops", { "Traders", "Robux", "Codes" }, function(tab)
		if tab == "Robux" then
			return Extra.StoreView()
		elseif tab == "Codes" then
			return Extra.CodesView()
		end
		local rows = {}
		for _, def in { { "EggShop", "Egg Shop", "Buy pet eggs", "egg_legendary" }, { "GemSeller", "Gem Seller", "Sell your gems for gold", "gem_rare_sapphire" }, { "Blacksmith", "Blacksmith", "Craft and upgrade swords, staffs and armor", "thing_anvil" }, { "Wheel", "Lucky Wheel", "A free spin every few hours", "thing_wheel" } } do
			table.insert(rows, { Icon = def[4], Title = def[2], Sub = def[3], Buttons = { { Text = "Show way", Width = 110, Enabled = state.Run == nil, Run = function()
				if state.Run then
					Ui.Toast("The traders are in the hub.", true)
					return
				end
				showWay(def[1])
				Ui.Close()
			end } } })
		end
		return { Head = "Tap Show way and follow the yellow line.", Rows = rows }
	end, first)
end

local sideButtons = {}
local SIDE = { -- name, colour, picture, armour slot, or a sign
	{ "Inventory", C(54, 132, 255), "gem_rare_ruby" }, { "Skills", C(158, 84, 255), nil, nil, "💪" }, { "Pets", C(72, 208, 62), "pet_puppy" },
	{ "Shop", C(255, 84, 132), nil, nil, "🛒" }, { "More", C(255, 176, 32), nil, nil, "📜" }, { "My Farm", C(36, 190, 214), "pet_bunny" },
}
for i, def in SIDE do
	sideButtons[def[1]] = Ui.Button({ Parent = root, Position = O(14 + (i - 1) % 2 * 84, 98 + (i - 1) // 2 * 84), Size = O(76, 76), Text = def[1], TextSize = 15, TextYAlignment = Enum.TextYAlignment.Bottom, BackgroundColor3 = def[2] }, function()
		if not state then
			Ui.Toast(words.Loading, true)
			return
		elseif def[1] == "My Farm" then
			Ui.Close()
			request("GoToFarm")
		elseif Ui.Open and Ui.Window.Visible and Ui.Open.Menu == def[1] then
			Ui.Close()
		else
			Menus[def[1]]()
			Ui.Open.Menu = def[1]
		end
	end)
	local id = Pictures[def[1]] or 0
	local picture = if id > 0 then Ui.New("ImageLabel", { Name = "Sign", Position = O(11, 2), Size = O(54, 50), BackgroundTransparency = 1, Image = "rbxassetid://" .. id, ScaleType = Enum.ScaleType.Fit }) elseif def[3] then Icon.Single(def[3], def[4], { Position = O(13, 1), Size = O(50, 50) }) else Ui.Text({ Name = "Sign", Position = O(8, 2), Size = O(60, 48), Text = def[5], TextSize = 38 })
	if picture then
		picture.Parent = sideButtons[def[1]]
	end
end

-------------------------------------------------------------- dungeon buttons and result
local leave = Ui.Button({ Parent = root, Visible = false, Position = UDim2.new(0, 14, 0, 352), Size = O(160, 42), Text = "Leave", BackgroundColor3 = Ui.Red }, function()
	Ui.Confirm("Leave now? Gems you already earned stay yours, but there is no completion reward.", "Leave", function()
		request("LeaveDungeon")
	end)
end)
local resultFrame
local function showResult(result)
	local combo = root:FindFirstChild("Combo")
	if combo then -- nothing may stick out behind the window
		combo:Destroy()
	end
	if resultFrame then
		resultFrame:Destroy()
	end
	Ui.Close()
	Scene.Sound(if result.Levels > 0 then "LevelUp" else "Victory")
	local frame = Ui.Frame({ Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = O(480, 360), BackgroundColor3 = Ui.Wood, Active = true, ZIndex = 40 }, { Ui.Corner(18), Ui.Stroke(Ui.Line, 5), Ui.Shine(0.8) })
	resultFrame = frame
	Ui.Text({ Parent = frame, Position = O(10, 12), Size = UDim2.new(1, -20, 0, 44), Text = if result.World then "COLOSSUS DEFEATED!" else "DUNGEON CLEARED!", TextSize = 34, TextColor3 = C(255, 222, 110), Outline = true, ZIndex = 41 })
	Juice.Bump(frame, 0.4)
	Juice.Confetti(0.5, 0.35, 44)
	local lines = { if result.World then "Well done, everybody!" else `{result.Name} ({result.Rank} Rank{if result.Hard then ", Hard" else ""})`, `+{comma(result.Gold)} gold    +{comma(result.Xp)} XP{if result.Friend then "  (friend bonus)" else ""}` }
	if result.Levels > 0 then
		table.insert(lines, `LEVEL UP! +{result.Levels * Balance.PointsPerLevel} skill points`)
	end
	if result.Mutation then
		table.insert(lines, `Weather task done: {result.Mutation} is ready!`)
	end
	Ui.Text({ Parent = frame, Position = O(10, 60), Size = UDim2.new(1, -20, 0, 84), Text = table.concat(lines, "\n"), TextSize = 21, Outline = true, ZIndex = 41 })
	local names = {}
	for _, id in sortedKeys(result.Gems, function(_, key)
		return rarityIndex(Gems.ById[key].Rarity)
	end) do
		table.insert(names, `{result.Gems[id]}x {Gems.ById[id].Name}`)
	end
	local found = if result.World then result.Note or "Everybody who helped got the same reward." else "Gems: " .. table.concat(names, ", ")
	if result.Secret then
		found = `SECRET GEM: {Gems.ById[result.Secret].Name}!\n{found}`
	end
	local box = Ui.Frame({ Parent = frame, Position = O(20, 152), Size = UDim2.new(1, -40, 0, 124), BackgroundColor3 = Ui.Paper, ZIndex = 41 }, { Ui.Corner(10) })
	local prizes = {} -- a picture for every kind of gem, the best first
	for _, id in sortedKeys(result.Gems, function(_, key)
		return rarityIndex(Gems.ById[key].Rarity)
	end) do
		if id ~= result.Secret then
			table.insert(prizes, id)
		end
	end
	if result.Secret then
		table.insert(prizes, 1, result.Secret)
	end
	if #prizes == 0 then
		Ui.Text({ Parent = box, Position = O(10, 6), Size = UDim2.new(1, -20, 1, -12), Text = found, TextSize = 16, FontFace = Ui.Body, TextColor3 = Ui.Ink, ZIndex = 42 })
	end
	local shownPrizes = math.min(#prizes, 5)
	for i = 1, shownPrizes do
		local gem = Gems.ById[prizes[i]]
		local many, more = result.Gems[gem.Id] or 1, if i == 5 then #prizes - 5 else 0
		local tile = Ui.Frame({ Name = "Prize", Parent = box, Position = UDim2.new(0.5, (i - 1 - shownPrizes / 2) * 86 + 3, 0, 8), Size = O(80, 108), BackgroundColor3 = Color3.new(1, 1, 1):Lerp(Balance.RarityColor[gem.Rarity], 0.45), ZIndex = 42 }, { Ui.Corner(12), Ui.Stroke(if gem.Id == result.Secret then Ui.Gold else Ui.Line, 3) })
		local picture = Icon.Single("gem_" .. gem.Id, nil, { Position = O(10, 2), Size = O(60, 60), ZIndex = 43 })
		if picture then
			picture.Parent = tile
		end
		Ui.Text({ Parent = tile, Position = O(2, 62), Size = O(76, 42), Text = if more > 0 then `+{more} more` else gem.Name, TextSize = 13, Outline = 2, ZIndex = 44 })
		if many > 1 and more == 0 then
			Ui.Text({ Parent = tile, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 2), Size = O(40, 20), Text = "x" .. many, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, Outline = true, ZIndex = 44 })
		end
	end
	local again = Ui.Button({ Parent = frame, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -16), Size = O(212, 54), Text = "Play again", TextSize = 21, BackgroundColor3 = Ui.Blue, ZIndex = 41 }, function()
		frame:Destroy()
		resultFrame = nil
		request("RetryDungeon")
	end)
	again.Visible = result.Leader and not result.World -- in a party the leader starts the next run
	Ui.Button({ Parent = frame, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -16), Size = O(212, 54), Text = "Return to the hub", TextSize = 21, ZIndex = 41 }, function()
		frame:Destroy()
		resultFrame = nil
		request("LeaveDungeon")
	end)
end

-------------------------------------------------------------- hotbar: 1 = best sword, 2 = best staff
local hotbar = {}
local function bestWeapon(kind)
	local best, value = nil, -1
	for key, gear in state.Profile.Gear do
		local v = Formulas.GearValue(gear)
		if gear.Kind == kind and v > value then
			best, value = key, v
		end
	end
	return best
end
local function useSlot(kind)
	local key = state and bestWeapon(kind)
	if not key then
		Ui.Toast(`You have no {string.lower(kind)} yet. Craft one at the Blacksmith!`, true)
	elseif state.Profile.Equipped.Weapon ~= key then
		request("Equip", key)
	end
end
for i, kind in { "Sword", "Staff" } do
	local slot = Ui.Button({ Parent = root, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (i - 1.5) * 118, 1, -54), Size = O(108, 78), Text = "", TextSize = 14, TextYAlignment = Enum.TextYAlignment.Bottom, BackgroundColor3 = Ui.Wood }, function()
		useSlot(kind)
	end)
	local id = Pictures[kind] or 0
	if id > 0 then
		Ui.New("ImageLabel", { Name = "Sign", Parent = slot, Position = O(31, -6), Size = O(46, 46), BackgroundTransparency = 1, Image = "rbxassetid://" .. id, ScaleType = Enum.ScaleType.Fit })
	end
	hotbar[kind] = { Button = slot, Number = i }
end
-- 3, 4, 5 = your eggs, the rarest first. One tap puts an egg into a nest. They are only there while you have eggs.
local EGG_SLOTS = 3
local eggSlots, eggCount = {}, nil
local function useEgg(i)
	local slot = eggSlots[i]
	if slot and slot.Button.Visible then
		request("HotEgg", slot.Egg)
	end
end
for i = 1, EGG_SLOTS do
	local slot = Ui.Button({ Name = "EggSlot" .. i, Parent = root, Visible = false, AnchorPoint = Vector2.new(0.5, 1), Size = O(82, 78), Text = "", TextSize = 13, TextYAlignment = Enum.TextYAlignment.Bottom, BackgroundColor3 = Ui.Gold }, function()
		useEgg(i)
	end)
	eggSlots[i] = { Button = slot, Egg = nil }
end
local function drawEggSlots(p, inRun)
	local amount, list = {}, {}
	for _, egg in p.Eggs do
		if not egg.Nest then
			amount[egg.Egg] = (amount[egg.Egg] or 0) + 1
		end
	end
	for i = #Eggs.All, 1, -1 do
		if amount[Eggs.All[i].Id] and #list < EGG_SLOTS and not inRun then
			table.insert(list, Eggs.All[i])
		end
	end
	-- everything stays in the middle: two weapons (118 wide), then the eggs (90 wide)
	local left = -(2 * 118 + #list * 90) / 2
	for _, slot in hotbar do
		slot.Button.Position = UDim2.new(0.5, left + (slot.Number - 0.5) * 118, 1, -54)
	end
	for i, slot in eggSlots do
		local egg = list[i]
		slot.Button.Visible = egg ~= nil
		if egg then
			slot.Button.Position = UDim2.new(0.5, left + 236 + (i - 0.5) * 90, 1, -54)
			slot.Button.Text = `{i + 2}  {egg.Id}`
			slot.Button.BackgroundColor3 = if egg.Id == "Common" then C(150, 160, 190) elseif egg.Id == "Secret" then C(84, 66, 130) else Balance.RarityColor[egg.Id] or Ui.Gold
			Ui.Badge(slot.Button, if amount[egg.Id] > 1 then "x" .. amount[egg.Id] else nil)
			if slot.Egg ~= egg.Id then
				if slot.Picture then
					slot.Picture:Destroy()
				end
				slot.Picture = Icon.Single(egg.Model, nil, { Name = "Picture", Parent = slot.Button, Position = O(14, 0), Size = O(54, 54) })
			end
		end
		slot.Egg = egg and egg.Id
		if egg and eggCount and (amount[egg.Id] or 0) > (eggCount[egg.Id] or 0) and not Ui.Calm then -- new: it jumps into its place
			local zoom = slot.Button:FindFirstChildOfClass("UIScale")
			zoom.Scale = 1.5
			TweenService:Create(zoom, TweenInfo.new(0.5, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	if eggCount and (amount.Royal or 0) > (eggCount.Royal or 0) then -- bought with Robux: it may arrive at any moment
		Scene.After(function()
			Ui.Close()
			local hub, body = Workspace:FindFirstChild("WorldHub"), player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hub and body and not inRun and (body.Position - hub.Shops.EggShop.Counter.Position).Magnitude < 45 then
				Show.Buy(Eggs.ById.Royal)
			else
				Scene.Sound("Hatch")
				Juice.Confetti(0.5, 0.45, 34)
			end
		end)
	end
	eggCount = amount
end

-------------------------------------------------------------- attack input
local attackButton = Ui.Button({ Parent = root, Visible = false, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -150, 1, -40), Size = O(120, 120), Text = "ATTACK", TextSize = 22, BackgroundColor3 = Ui.Red })
attackButton:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
local held, nextAttack = false, 0
local pressing = 0 -- a menu must not be rebuilt under the finger (at most for one second)
local redraw = false
Ui.Pressing = function()
	return os.clock() < pressing
end
attackButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		held = true
	end
end)
UserInputService.InputBegan:Connect(function(input, overUi)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		pressing = os.clock() + 1
	end
	if overUi then
		return
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.F then
		held = true
	elseif (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter) and Ui.PressNow then
		Ui.PressNow()
	elseif input.KeyCode == Enum.KeyCode.One then
		useSlot("Sword")
	elseif input.KeyCode == Enum.KeyCode.Two then
		useSlot("Staff")
	elseif input.KeyCode == Enum.KeyCode.Three then
		useEgg(1)
	elseif input.KeyCode == Enum.KeyCode.Four then
		useEgg(2)
	elseif input.KeyCode == Enum.KeyCode.Five then
		useEgg(3)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local kind = input.UserInputType
	if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
		pressing = 0
	end
	if kind == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.F then
		held = false
	end
end)
attackButton.InputEnded:Connect(function()
	held = false
end)
local ACTIVE = { Wave1 = true, Wave2 = true, Boss = true }
local function nearDummy()
	local target = Workspace.WorldHub:FindFirstChild("Target", true)
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return target and r and (target.Position - r.Position).Magnitude < 26
end
local atDummy = false
RunService.Heartbeat:Connect(function()
	local run = state and state.Run
	if held and state and (if run then ACTIVE[run.State] else atDummy) and not Ui.Window.Visible and os.clock() >= nextAttack then
		nextAttack = os.clock() + state.Derived.Cooldown + 0.02
		task.spawn(pcall, Remotes.RequestAction.InvokeServer, Remotes.RequestAction, "Attack")
	end
end)

local function openPlace(kind, value)
	guideTo = nil
	Ui.Close()
	if kind == "Shop" and Menus[value] then
		Menus[value]()
	elseif kind == "Portal" then
		Menus.Portal(value)
	elseif kind == "Wheel" then
		Extra.Spin()
	elseif kind == "Menu" then
		Menus.More()
	elseif kind == "Nest" then
		local plot, nest = string.match(value, "^(%d+)/(%d+)$")
		if tonumber(plot) == state.Plot then
			Menus.Nest(tonumber(nest))
		else
			Ui.Toast("This nest belongs to another farm.", true)
		end
	elseif kind == "Farm" then
		Menus.Farm(tonumber(value))
	elseif kind == "World" then
		Ui.Confirm(`{Dungeons.WorldBoss.Name}\nA free fight for all levels, together with everybody in the hub. {Balance.WorldBoss.Gold} gold and {Balance.WorldBoss.Xp} XP for everybody who helps.`, "Join", function()
			request("EnterWorld")
		end)
	end
end
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who == player and state then
		openPlace(prompt:GetAttribute("Kind"), prompt:GetAttribute("Value"))
	end
end)
local function ownFarm()
	local hub = Workspace:FindFirstChild("WorldHub")
	local plots = hub and hub:FindFirstChild("FarmPlots")
	return plots and state and plots:FindFirstChild("Plot" .. tostring(state.Plot))
end
local function eggReady(egg)
	return egg.Start and Formulas.HatchProgress(egg.Start, serverTime()) >= Balance.HatchSeconds[egg.Egg]
end
-- shops and portals open by themselves when you walk up to them, and close when you walk away
local visiting = nil -- { Part, Shown }
local function autoOpen()
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hub = Workspace:FindFirstChild("WorldHub")
	if not r or not hub or state.Run then
		visiting = nil
		return
	end
	if visiting then
		if (visiting.Part.Position - r.Position).Magnitude > visiting.Leave then
			if visiting.Shown and Ui.Open == visiting.Shown then
				Ui.Close()
			end
			visiting = nil
		end
		return
	end
	local best, near, leave = nil, math.huge, 17
	local function look(spot, reach, far)
		local away = if spot then (spot.Position - r.Position).Magnitude else math.huge
		if away < reach and away < near then
			best, near, leave = spot, away, far
		end
	end
	for name, reach in { Shops = 9, Portals = 7 } do
		local group = hub:FindFirstChild(name)
		for _, each in if group then group:GetChildren() else {} do
			look(each:FindFirstChild("Counter") or each:FindFirstChild("Pad"), reach, 17)
		end
	end
	local farm = ownFarm()
	for i = 1, 4 do
		look(farm and farm:FindFirstChild("Nest" .. i), 4.5, 6.5)
	end
	local prompt = best and best:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		visiting = { Part = best, Shown = nil, Leave = leave }
		if not Ui.Window.Visible then
			openPlace(prompt:GetAttribute("Kind"), prompt:GetAttribute("Value"))
			visiting.Shown = Ui.Open
		end
	end
end

-------------------------------------------------------------- updates
local function place(name) -- a shop or a portal; nil while the village is still loading
	local hub = Workspace:FindFirstChild("WorldHub")
	if name == "Wheel" then
		local wheel = hub and hub:FindFirstChild("LuckyWheel")
		return wheel and wheel:FindFirstChild("Counter")
	elseif name == "Nest" then -- the nest with a ready egg, or any egg, or the first empty one
		local farm, used, best = ownFarm(), {}, nil
		for _, egg in state.Profile.Eggs do
			if egg.Nest then
				used[egg.Nest] = true
				best = if eggReady(egg) or not best then egg.Nest else best
			end
		end
		local step = Text.Tutorial[state.Profile.Tutorial.Step]
		if not best or not (step and step.Event == "ClaimPet" and not state.Profile.Tutorial.Done) then
			for i = Formulas.Incubators(state.Profile), 1, -1 do
				best = if used[i] then best else i
			end
		end
		return farm and farm:FindFirstChild("Nest" .. tostring(best or 1))
	end
	local group = hub and hub:FindFirstChild(if string.sub(name, 1, 7) == "Portal_" then "Portals" else "Shops")
	local spot = group and group:FindFirstChild(name)
	return spot and (spot:FindFirstChild("Counter") or spot:FindFirstChild("Pad"))
end
local arrowOn = true -- after the tutorial the arrow can be switched off
local function bestPortal()
	local best = nil
	for _, dungeon in Dungeons.List do
		if state.Profile.Level >= dungeon.MinLevel then
			best = dungeon
		end
	end
	return best and place("Portal_" .. best.Rank)
end
local function arrowTarget()
	if not state then
		return place("Portal_E") -- every new player starts there
	end
	local p, run = state.Profile, state.Run
	if guideTo and not run and os.clock() < guideUntil then
		return place(guideTo)
	end
	local step = Text.Tutorial[p.Tutorial.Step]
	if p.Tutorial.Done or not step then
		return if run then (if run.State == "Completed" then nil else Scene.NearestEnemy()) elseif arrowOn then bestPortal() else nil
	elseif run then -- inside the dungeon: to the next monster
		return if run.State == "Completed" then nil else Scene.NearestEnemy()
	elseif step.Target == "" then
		return nil
	end
	return place(step.Target)
end
local WAVE_NAMES = { "Wave 1/3", "Wave 2/3", "BOSS" }
local hits = {} -- training: damage of the last seconds
local function drawTraining()
	while hits[1] and os.clock() - hits[1].At > 5 do
		table.remove(hits, 1)
	end
	if state.Run or not hits[1] then
		return false
	end
	local sum = 0
	for _, hit in hits do
		sum += hit.Amount
	end
	local seconds = math.max(1, hits[#hits].At - hits[1].At + state.Derived.Cooldown)
	waveBox.Visible = true
	waveTitle.Text = `{comma(sum / seconds)} damage per second`
	waveSub.Text = `{hits[#hits].Amount} per hit - just for testing, no rewards`
	return true
end
local glideHints = 0
Scene.OnGlide = function()
	glideHints += 1
	if glideHints <= 3 then
		Ui.Toast(words.Glide)
	end
end
-- after the tutorial the arrow keeps showing the best dungeon; this button switches it off and on
local whereTo
whereTo = Ui.Button({ Name = "WhereTo", Parent = root, Visible = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 88), Size = O(160, 44), Text = words.WhereTo, TextSize = 17, BackgroundColor3 = Ui.Green }, function()
	arrowOn = not arrowOn
	whereTo.Text = if arrowOn then words.WhereTo else words.WhereToOff
	whereTo.BackgroundColor3 = if arrowOn then Ui.Green else Ui.Grey
	Scene.PointTo(arrowTarget())
end)
Ui.Text({ Name = "Version", Parent = root, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -8), Size = O(120, 18), Text = Text.Version, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Outline = true })
-- running boosts of the Lucky Wheel, at the top in the middle
local boostLabel = Ui.Text({ Name = "Boost", Parent = root, Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = O(360, 40), TextSize = 28, TextColor3 = C(255, 226, 74), Outline = true })
local stateAt = os.clock()
local studio = RunService:IsStudio()
local luckPill = Ui.Button({ Name = "Luck", Parent = root, Visible = false, Position = O(246, 12), Size = O(150, 38), Text = "", TextSize = 17, BackgroundColor3 = Ui.Green }, function()
	Menus.Shop("Robux")
end)
function Extra.SpinWait()
	local p = state.Profile
	local spin = { Played = p.Spin.Played + os.clock() - stateAt, Last = p.Spin.Last }
	return Formulas.SpinWait({ Spin = spin }, serverTime(), studio)
end
-- every five minutes the Egg Shop gets new eggs; a rare one is announced
local lastStock = nil
local function checkStock()
	local t = serverTime()
	local slot = Stock.Slot(t)
	if slot == lastStock then
		return
	end
	lastStock = slot
	if state.Profile.Tutorial.Done then
		for _, egg in Eggs.List do
			if Stock.Chance[egg.Id] <= 10 and Stock.Has(egg.Id, t) then
				Ui.Toast(`{egg.Name} in stock now! Run to the Egg Shop!`)
				Scene.Sound("Hatch")
			end
		end
	end
	if Ui.Open and Ui.Open.Title == "Egg Shop" and not Ui.Pressing() then
		Ui.Refresh()
	end
end
local hatched, luckUntil = 0, nil
local function drawTimers()
	local p, t, count = state.Profile, serverTime(), 0
	for _, egg in p.Eggs do
		count += if eggReady(egg) then 1 else 0
	end
	if count ~= hatched then
		Ui.Badge(sideButtons["My Farm"], if count > 0 then tostring(count) else nil)
		if count > hatched and p.Tutorial.Done then
			Ui.Toast("An egg on your farm is ready! Go and open it.")
		end
		hatched = count
	end
	local parts = {}
	for kind, words in { Farm = `Pets x{Wheel.FarmFactor}`, Speed = "Super speed" } do
		local left = math.ceil(p.Boost[kind] - t)
		if left > 0 then
			table.insert(parts, `{words}: {math.min(left, Wheel.BoostSeconds)} s`)
		end
	end
	Extra.WheelSign()
	local luck, rest = Extra.ServerLuck()
	luckPill.Visible = luck > 1
	if luckUntil and state.Luck.Until > luckUntil and luck > 1 then
		Show.Luck(luck, state.Luck.By)
	end
	luckUntil = state.Luck.Until
	if luck > 1 then
		Show.Lucky(luck)
	end
	luckPill.Text = `Luck x{luck}  {math.floor(rest / 60)}:{string.format("%02d", math.floor(rest % 60))}`
	boostLabel.Visible = #parts > 0 and not waveBox.Visible and not Juice.Hold
	boostLabel.Text = table.concat(parts, "   ")
end
local wasDone, lastGold, lastLevel = nil, nil, nil
Ui.Window:GetPropertyChangedSignal("Visible"):Connect(function() -- the quest box never hides behind a menu
	quest.Visible = state ~= nil and not state.Profile.Tutorial.Done and not (Ui.Window :: Frame).Visible
end)
local function drawGuide()
	local p, run = state.Profile, state.Run
	local step = Text.Tutorial[p.Tutorial.Step]
	quest.Visible = not p.Tutorial.Done and step ~= nil and not Ui.Window.Visible
	whereTo.Visible = p.Tutorial.Done and run == nil
	local active = if p.Tutorial.Done or run then nil else step
	if step then
		local words = if german then Text.German[p.Tutorial.Step] else nil
		questTitle.Text = `{p.Tutorial.Step}/{#Text.Tutorial}  {if words then words[1] else step.Title}`
		questHint.Text = if words then words[2] else step.Hint
	end
	Ui.Press = active and active.Press
	Ui.PressRow = active and active.Row
	for name, button in sideButtons do
		Ui.Point(button, active ~= nil and active.Open == name)
	end
end
local function draw()
	local p, d, run = state.Profile, state.Derived, state.Run
	rankLabel.Text = `{d.Rank}   Lv. {p.Level}`
	local need = Formulas.XpForNext(p.Level)
	local capped = p.Level >= Balance.LevelCap
	xpFill.Size = UDim2.fromScale(if capped then 1 else math.clamp(p.Xp / need, 0, 1), 1)
	xpLabel.Text = if capped then "MAX LEVEL" else `{comma(p.Xp)} / {comma(need)} XP`
	if run and lastGold and p.Gold > lastGold then -- the coins of a finished dungeon fly after the last hit on the boss
		Scene.After(Juice.Gold, p.Gold, false)
	else
		Juice.Gold(p.Gold, lastGold ~= nil and p.Gold - lastGold <= d.Rate * 4 + 1)
	end
	lastGold = p.Gold
	if lastLevel and p.Level > lastLevel then
		local level = p.Level
		Scene.After(function()
			Juice.Banner("LEVEL UP!", `You are level {level} now`, C(255, 226, 74))
			Scene.LevelUp()
		end)
	end
	lastLevel = p.Level
	Ui.Calm = p.Settings.ReducedEffects == true
	-- red bubbles show where something is waiting
	Ui.Badge(sideButtons.Skills, if p.Points > 0 then "!" else nil)
	local weather, left = Weather.At(serverTime())
	rateLabel.Text = (if d.Rate > 0 then `Farm: +{d.Rate}/s` else "") .. (if weather then `   {Weather.ById[weather].Name} {math.floor(left / 60)}:{string.format("%02d", left % 60)}` else "")
	rateLabel.TextScaled = #rateLabel.Text > 26
	Scene.Settings = p.Settings
	Scene.PlayMusic(if not run then "Music_Hub" elseif run.World or run.State == "Boss" then "Music_Boss" elseif run.State == "Completed" then nil else "Music_Dungeon")
	local theme = if run then run.Theme else nil
	if theme ~= Scene.Theme then
		Scene.Theme = theme
		if theme and p.Entitlements.PortalEffect then
			Scene.PortalColumn()
		end
		if theme then
			Ui.Close()
			local def = if run.World then Dungeons.WorldBoss else Dungeons.ByRank[run.Rank]
			Show.Land(string.upper(run.Name), if run.World then "World Boss" else `{run.Rank} Rank{if run.Hard then " - HARD" else ""}`, def.Color)
		end
		Scene.Sky()
	end
	local claimable = 0
	for _, each in Quests.List do
		claimable += if not p.Quests[each.Id] and each.Value(p) >= each.Need then 1 else 0
	end
	Ui.Badge(sideButtons.More, if claimable > 0 then "!" else nil)
	sideButtons.More.Text = if claimable > 0 then `More ({claimable})` else "More"
	Extra.DrawParty()
	sideButtons.Skills.Text = if p.Points > 0 then `Skills ({p.Points})` else "Skills"
	sideButtons["My Farm"].Visible = run == nil
	waveBox.Visible = run ~= nil
	drawTraining()
	leave.Visible = run ~= nil and run.State ~= "Completed"
	attackButton.Visible = if run then run.State ~= "Completed" else atDummy
	if run then
		waveTitle.Text = if run.State == "Completed" then "VICTORY!" elseif run.State == "Starting" then run.Name .. (if run.Hard then " - HARD" else "") elseif run.World then "WORLD BOSS" else WAVE_NAMES[run.Wave]
		waveSub.Text = if run.State == "Starting" then "Get ready..." elseif run.State == "Transition" then "Next wave is coming..." elseif run.State == "Completed" then "" elseif run.World then `{#run.Members} {if #run.Members == 1 then "player" else "players"} fighting` else `Enemies left: {run.Left}{if #run.Members > 1 then `   |   {#run.Members} players` else ""}`
	elseif resultFrame then
		resultFrame:Destroy()
		resultFrame = nil
	end
	for kind, slot in hotbar do
		local key = bestWeapon(kind)
		slot.Button.Text = `{slot.Number}  {kind}` .. (if key then `\n{gearStat(p.Gear[key])}` else "\n-")
		slot.Button.BackgroundColor3 = if key and p.Equipped.Weapon == key then Ui.Green elseif key then Ui.Wood else Ui.Grey
	end
	drawEggSlots(p, run ~= nil)
	if wasDone == false and p.Tutorial.Done then
		Ui.Toast(Text.TutorialDone)
	end
	wasDone = p.Tutorial.Done
	Ui.Gui:SetAttribute("Ready", true)
end
local function redrawMenu()
	redraw = Ui.Pressing()
	if not redraw then
		Ui.Refresh()
	end
end

Remotes.GameState.OnClientEvent:Connect(function(new)
	local first = state == nil
	state = new
	stateAt = os.clock()
	Scene.Safe("help box", drawGuide) -- one broken part must not stop the others
	Scene.Safe("screen", draw)
	Scene.Safe("menu", redrawMenu)
	if first and new.SaveOff then
		Ui.Toast("Test mode: progress is not saved.")
	end
end)
Remotes.Notification.OnClientEvent:Connect(function(message)
	Ui.Toast(message)
end)
Remotes.CombatFeedback.OnClientEvent:Connect(function(kind, data)
	if kind == "Result" then -- the window waits until the boss has been finished
		Scene.After(showResult, data.Result)
	elseif kind == "Farm" then -- gold from the pets, every three seconds
		if state then
			state.Profile.Gold = data.Gold
			lastGold = data.Gold
			Juice.Gold(data.Gold, true)
			Scene.FarmGold(data.Amount)
		end
	else
		if kind == "Hit" and not data.Training then
			Juice.Combo()
		end
		if kind == "Hit" and data.Training then
			table.insert(hits, { At = os.clock(), Amount = data.Amount })
			drawTraining()
		end
		Scene.Feedback(kind, data)
	end
end)

Ui.OnClick = function()
	Scene.Sound("Click")
end
Extra.Init({ Menus = Menus, Request = request, RarityRow = rarityRow, GearName = gearName, ServerTime = serverTime, State = function()
	return state
end })
Juice.Logo(Pictures.Logo or 0)
task.spawn(Scene.Start) -- waits for the village; the menus work meanwhile
task.spawn(function() -- ask until the server has loaded our profile
	while not state do
		pcall(Remotes.RequestAction.InvokeServer, Remotes.RequestAction, "Ready")
		task.wait(1)
	end
end)
local slow = 0
RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		hpFill.Size = UDim2.fromScale(math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1), 1)
		hpLabel.Text = `{math.ceil(humanoid.Health)} / {math.floor(humanoid.MaxHealth)} HP`
	end
	slow += dt
	if slow >= 0.25 then
		slow = 0
		Scene.PointTo(arrowTarget())
		if not state then
			return
		end
		if redraw then
			redrawMenu()
		end
		Scene.Safe("open by walking", autoOpen)
		Scene.Safe("timers", drawTimers)
		local was = atDummy
		atDummy = state.Run == nil and nearDummy() == true
		if was ~= atDummy or hits[1] then
			attackButton.Visible = (atDummy or (state.Run ~= nil and state.Run.State ~= "Completed"))
			if not drawTraining() then
				waveBox.Visible = state.Run ~= nil
			end
		end
		checkStock()
		Ui.Tick()
		-- running timers: refresh only the tabs that show one
		if Ui.Open and not Ui.Pressing() and table.find({ "Nest", "Farm", "Weather" }, Ui.Open.Tab) then
			Ui.Refresh()
		end
	end
end)
