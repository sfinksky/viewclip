--!nonstrict
-- Menus around the core loop: portal and party, egg plan, pet details, weather, quests,
-- titles, collections, players, presets, settings and the optional Robux extras.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local studio = game:GetService("RunService"):IsStudio()
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Gems = require(Shared.Config.Gems)
local Pets = require(Shared.Config.Pets)
local Dungeons = require(Shared.Config.Dungeons)
local Weather = require(Shared.Config.Weather)
local Stock = require(Shared.Config.Stock)
local Eggs = require(Shared.Config.Eggs)
local Juice = require(script.Parent:WaitForChild("Juice"))
local Quests = require(Shared.Config.Quests)
local Store = require(Shared.Config.Store)
local Formulas = require(Shared.Util.Formulas)
local Ui = require(script.Parent:WaitForChild("Ui"))

local Extra = {}
local C, O = Color3.fromRGB, UDim2.fromOffset
local comma = Formulas.Comma
local player = Players.LocalPlayer
local Menus, request, rarityRow, serverTime, getState

local function clock(seconds)
	seconds = math.max(0, math.ceil(seconds))
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function Extra.GearIcon(kind: any, gemId: string): (string, any)
	if gemId == "wooden" then
		return "thing_wooden", nil
	end
	if Balance.ArmorShare[kind] then
		return "armor_" .. gemId, kind
	end
	return string.lower(kind) .. "_" .. gemId, nil
end
-- every quest and its title have a picture of what you have to do
local QUEST = { set_any = "armor_rare_ruby", gems = "gem_rare_sapphire", hatch = "egg_rare", plus = "thing_anvil", kills = "thing_skull", world = "mob_crystal_colossus", pets = "pet_fox", mastery = "sword_legendary_dragonfire", hard = "sword_epic_diamond" }
function Extra.QuestIcon(quest)
	local rank = string.match(quest.Id, "^clear_(%a)")
	local dungeon = rank and Dungeons.ByRank[string.upper(rank)]
	return if dungeon then dungeon.Waves[3].Id else QUEST[quest.Id] or QUEST[string.match(quest.Id, "^%a+")] or "thing_gift"
end
function Extra.PetName(pet)
	return (if pet.Size then pet.Size .. " " else "") .. (if pet.Mutation then pet.Mutation .. " " else "") .. Pets.ById[pet.Pet].Name
end

-------------------------------------------------------------- views used inside other menus
function Extra.LoadoutView()
	local p, rows = getState().Profile, {}
	for i = 1, Formulas.LoadoutSlots(p) do
		local loadout = p.Loadouts[tostring(i)]
		local names = {}
		for _, slot in { "Weapon", "Helmet", "Chest", "Legs", "Boots" } do
			local gear = loadout and p.Gear[loadout.Equipped[slot] or ""]
			if gear then
				table.insert(names, Extra.GearName(gear))
			end
		end
		local chest = loadout and (p.Gear[loadout.Equipped.Chest or ""] or p.Gear[loadout.Equipped.Weapon or ""])
		local icon, iconSlot = "thing_shirt", nil
		if chest then
			icon, iconSlot = Extra.GearIcon(chest.Kind, chest.Gem)
		end
		table.insert(rows, { Color = Ui.Blue, Icon = icon, IconSlot = iconSlot, Title = `Preset {i}`, Sub = if loadout then table.concat(names, ", ") else "Empty - save what you are wearing now", Buttons = {
			{ Text = "Save", Color = Ui.Blue, Width = 70, Run = function()
				if loadout then
					Ui.Confirm(`Replace preset {i} with what you are wearing now?`, "Save", function()
						request("SaveLoadout", i)
					end)
				else
					request("SaveLoadout", i)
				end
			end },
			{ Text = "Equip", Width = 80, Enabled = loadout ~= nil, Run = function()
				request("UseLoadout", i)
			end },
		} })
	end
	return { Head = "Save your equipment and change everything with one tap.", Rows = rows }
end

function Extra.MasteryView()
	local p, list = getState().Profile, {}
	for id, points in p.Mastery do
		table.insert(list, { Id = id, Points = points })
	end
	table.sort(list, function(a, b)
		return if a.Points == b.Points then a.Id < b.Id else a.Points > b.Points
	end)
	local rows = {}
	for _, entry in list do
		local gem, level = Gems.ById[entry.Id], Formulas.Mastery(entry.Points)
		local need = Balance.MasteryStep * (level + 1) ^ 2
		table.insert(rows, {
			Color = if gem then gem.Color else C(150, 104, 64), Icon = if gem then "sword_" .. gem.Id else "thing_wooden",
			Title = `{if gem then gem.Name else "Wooden"} weapons: Mastery {level}/{Balance.MaxMastery}`,
			Sub = `+{level}% damage  |  {if level >= Balance.MaxMastery then "maximum reached" else `{entry.Points} / {need} points`}`,
		})
	end
	return { Head = "Defeat enemies with a weapon family to get better with it (max +10% damage).", Rows = rows, Empty = "No mastery yet. Defeat some enemies!" }
end

function Extra.WeatherView()
	local p, now = getState().Profile, serverTime()
	local current, left = Weather.At(now)
	local coming = Weather.Forecast(now, 3)
	local names = {}
	for _, each in coming do
		table.insert(names, `{Weather.ById[each.Id].Name} in {clock(each.In)}`)
	end
	local rows = {}
	for _, kind in Weather.List do
		local chosen, tokens = p.Weather.Goal == kind.Id, p.Weather.Tokens[kind.Id] or 0
		table.insert(rows, {
			Color = kind.Color, Icon = "thing_" .. kind.Id, Title = `{kind.Name}: {kind.Mutation} (x{string.format("%g", kind.Factor)} gold)`,
			Sub = `{p.Weather.Progress[kind.Id] or 0} / {kind.Clears} dungeons{if tokens > 0 then `  |  {tokens} ready! Choose a pet > More` else ""}`,
			Buttons = { { Text = if chosen then "Active" else "Choose", Enabled = not chosen, Run = function()
				if not chosen then
					request("SetWeatherGoal", kind.Id)
				end
			end } },
		})
	end
	return { Head = `{if current then `Now: {Weather.ById[current].Name} ({clock(left)}), matching task counts double` else "Next: " .. names[1]}  |  then {names[if current then 1 else 2]}`, Rows = rows }
end

-- Robux shop. Without a real number (Config.Store) nobody can pay; in Roblox Studio everything can be tried for free.
local ROBUX = utf8.char(0xE002)
local function price(item)
	return if item.Id > 0 then `{ROBUX} {item.Price}` elseif studio then `Test ({item.Price})` else "Soon"
end
local function buyable(item)
	return item.Id > 0 or studio
end
local TINT = {
	StarterPack = { C(110, 226, 120), C(36, 158, 92) }, Vip = { C(255, 222, 96), C(244, 148, 40) }, SwordEffects = { C(255, 150, 214), C(214, 70, 160) },
	PetEffects = { C(120, 214, 255), C(50, 130, 236) }, FarmTheme = { C(255, 176, 206), C(240, 98, 150) }, DoubleMoney = { C(255, 226, 110), C(240, 160, 40) },
	FarmSlot = { C(150, 234, 130), C(60, 176, 92) }, FarmSlot2 = { C(110, 236, 196), C(30, 160, 150) }, Incubator = { C(206, 170, 255), C(130, 88, 236) },
	Loadouts = { C(136, 196, 255), C(70, 110, 236) }, NametagEffect = { C(255, 170, 150), C(238, 84, 96) }, PortalEffect = { C(196, 150, 255), C(108, 62, 214) },
	FarmDecor = { C(255, 206, 130), C(236, 120, 60) }, PremiumBundle = { C(255, 130, 176), C(196, 50, 130) }, LegendaryBundle = { C(190, 150, 255), C(92, 60, 214) },
}
-- what Server Luck really does, in numbers, for the best gem of your best dungeon
local function luckNumbers(rolls)
	local p, best = getState().Profile, Dungeons.List[1]
	for _, dungeon in Dungeons.List do
		best = if p.Level >= dungeon.MinLevel then dungeon else best
	end
	local top = best.Loot[#best.Loot]
	return `{top[1]} gem in {best.Name}: {string.format("%.3g", top[2] * 100)}% > {string.format("%.3g", (1 - (1 - top[2]) ^ rolls) * 100)}%`
end
function Extra.ServerLuck()
	local luck = getState().Luck
	local left = luck.Until - serverTime()
	return if left > 0 then luck.Factor else 1, math.max(0, left)
end
function Extra.Restock()
	local product = Store.Product("Restock")
	if not buyable(product) then
		Ui.Toast("This comes later. You can not buy it yet.", true)
		return
	end
	local lines = {}
	for _, egg in Eggs.List do
		if not Stock.Has(egg.Id, serverTime(), getState().Profile.Restock) then
			table.insert(lines, `{egg.Id} {string.format("%g", Stock.Chance[egg.Id])}%`)
		end
	end
	Ui.Confirm(`New chance for the sold out eggs, only for you, until the next stock:\n{table.concat(lines, ", ")}`, if product.Id > 0 then `{ROBUX} {product.Price}` else "Test", function()
		request("BuyProduct", "Restock")
	end)
end
-- the egg for Robux: the real chances are always shown before the purchase
function Extra.RoyalNumbers()
	local parts = {}
	for _, each in Eggs.RoyalChance do
		table.insert(parts, `{each[1]} {string.format("%g", each[2] * 100)}%`)
	end
	return table.concat(parts, "  |  ")
end
function Extra.Royal()
	local product = Store.Product("RoyalEgg")
	if not buyable(product) then
		Ui.Toast("This comes later. You can not buy it yet.", true)
		return
	end
	Ui.Confirm(`Royal Egg: you get 1 pet.\n{Extra.RoyalNumbers()}\nEvery pet: Egg Shop > Chances`, if product.Id > 0 then `{ROBUX} {product.Price}` else "Test", function()
		request("BuyProduct", "RoyalEgg")
	end)
end
function Extra.StoreView()
	local state = getState()
	local owned, cards = state.Profile.Entitlements, {}
	local function soon()
		Ui.Toast("This comes later. You can not buy it yet.", true)
	end
	if state.Random then -- Roblox does not allow things with chance for every player
		local active, left = Extra.ServerLuck()
		local product = Store.NextLuck(active)
		local top = active >= product.Luck
		local royal = Store.Product("RoyalEgg")
		table.insert(cards, { Header = "ROYAL EGG" })
		table.insert(cards, { Big = { Tag = "NEW", TagColor = C(255, 176, 30), Icon = "egg_royal", Colors = { C(255, 176, 214), C(226, 52, 130) }, Button = price(royal), Enabled = buyable(royal), Title = "Royal Egg", Sub = `Only good pets!\n{Extra.RoyalNumbers()}`, Run = Extra.Royal } })
		table.insert(cards, { Header = "SERVER LUCK" })
		table.insert(cards, { Big = {
			Tag = "FOR ALL", Picture = "Luck", Colors = { C(140, 240, 110), C(28, 160, 90) }, Button = price(product), Enabled = buyable(product),
			Title = if active > 1 then (if top then `x{active} is on! +15 minutes` else `x{active} is on! Go to x{product.Luck}`) else `Server Luck x{product.Luck}`,
			Sub = `For everybody here, 15 minutes{if left > 0 then ` ({clock(math.ceil(left))} left)` else ""}. Every dungeon gem is rolled {product.Luck} times and the best one counts.\n{luckNumbers(product.Luck)}`,
			Run = function()
				if buyable(product) then
					request("BuyProduct", product.Key)
				else
					soon()
				end
			end,
		} })
		local restock = Store.Product("Restock")
		table.insert(cards, { Big = { Tag = "ONLY YOU", TagColor = C(158, 84, 255), Picture = "Restock", Colors = { C(130, 206, 255), C(54, 110, 236) }, Button = price(restock), Enabled = buyable(restock), Title = "New eggs now!", Sub = "The sold out eggs get a new chance, only for you. You see all chances before you buy.", Run = Extra.Restock } })
	end
	table.insert(cards, { Header = "GAME PASSES - FOREVER" })
	local row = {}
	for i, item in Store.List do
		local have = Store.Has(owned, item)
		table.insert(row, { Tag = if have then "OWNED" elseif item.Key == "StarterPack" then "STARTER" elseif item.Key == "DoubleMoney" then "x2" else nil, TagColor = if have then C(60, 190, 100) else nil, Picture = item.Key, Colors = TINT[item.Key], Title = item.Name, Sub = item.Text, Button = if have then "Owned" else price(item), Enabled = buyable(item) and not have, Run = function()
			if have then
				return
			elseif item.Id > 0 then
				request("BuyPass", item.Key) -- opens Roblox's own purchase window
			elseif studio then
				request("TryPass", item.Key)
			else
				soon()
			end
		end })
		if #row == 3 or i == #Store.List then
			table.insert(cards, { Row = row })
			row = {}
		end
	end
	return { Head = if studio and not Store.Any() then "Studio: you can TEST everything for free. No Robux are used." elseif Store.Any() then "Optional. The whole game can be played for free." else "Coming later! You can play the whole game for free.", Cards = cards }
end
function Extra.CodesView()
	return {
		Head = "Type a code and press REDEEM. Every code works once.",
		Input = { Hint = "Your code...", Button = "Redeem", Run = function(text)
			request("Redeem", text)
		end },
		Rows = { { Color = Ui.Gold, Icon = "thing_gift", Title = "Where do I find codes?", Sub = "The makers of the game give them away, for example for updates." } },
	}
end

-------------------------------------------------------------- party box on the right
local box, boxTitle, boxList, readyButton, startButton
function Extra.DrawParty()
	local state = getState()
	local party = state.Party
	box.Visible = party ~= nil and state.Run == nil and not Ui.Window.Visible
	if not party then
		return
	end
	boxTitle.Text = `Party: {party.Rank} Rank{if party.Hard then " (Hard)" else ""}`
	local lines, all, me = {}, true, nil
	for i, member in party.Members do
		table.insert(lines, `{if member.Ready then "[ready]" else "[waiting]"} {member.Name}{if i == 1 then " (leader)" else ""}`)
		all = all and member.Ready
		if member.UserId == player.UserId then
			me = { Ready = member.Ready, Leader = i == 1 }
		end
	end
	for _ = #party.Members + 1, Balance.MaxParty do
		table.insert(lines, "- free place -")
	end
	boxList.Text = table.concat(lines, "\n")
	startButton.Visible = me ~= nil and me.Leader
	startButton.BackgroundColor3 = if all then Ui.Green else Ui.Grey
	readyButton.Visible = me ~= nil and not me.Leader
	readyButton.Text = if me and me.Ready then "Not ready" else "Ready!"
end

-------------------------------------------------------------- start
function Extra.Init(ctx)
	Menus, request, rarityRow, serverTime, getState = ctx.Menus, ctx.Request, ctx.RarityRow, ctx.ServerTime, ctx.State
	Extra.GearName = ctx.GearName

	box = Ui.Frame({ Name = "Party", Parent = Ui.Root, Visible = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 202), Size = O(270, 152), BackgroundColor3 = Ui.Wood }, { Ui.Corner(14), Ui.Stroke(), Ui.Shine() })
	boxTitle = Ui.Text({ Parent = box, Position = O(12, 6), Size = O(246, 24), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })
	boxList = Ui.Text({ Parent = box, Position = O(12, 32), Size = O(246, 66), TextSize = 15, FontFace = Ui.Body, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
	startButton = Ui.Button({ Parent = box, Position = O(12, 106), Size = O(146, 38), Text = "Start" }, function()
		request("PartyStart")
	end)
	readyButton = Ui.Button({ Parent = box, Position = O(12, 106), Size = O(146, 38), Text = "Ready!" }, function()
		for _, member in getState().Party.Members do
			if member.UserId == player.UserId then
				request("PartyReady", not member.Ready)
			end
		end
	end)
	Ui.Button({ Parent = box, Position = O(168, 106), Size = O(90, 38), Text = "Leave", BackgroundColor3 = Ui.Red }, function()
		request("PartyLeave")
	end)
	Ui.Window:GetPropertyChangedSignal("Visible"):Connect(function()
		if getState() then
			Extra.DrawParty()
		end
	end)

	-------------------------------------------------- portal
	function Menus.Portal(rank)
		local dungeon = Dungeons.ByRank[rank]
		Ui.Show(`{rank} Rank - {dungeon.Name}`, { "Play", "Parties" }, function(tab)
			local state = getState()
			local p, rows = state.Profile, {}
			if tab == "Parties" then
				for _, party in state.Parties do
					local d, names, inside = Dungeons.ByRank[party.Rank], {}, false
					for _, member in party.Members do
						table.insert(names, member.Name)
						inside = inside or member.UserId == player.UserId
					end
					table.insert(rows, { Color = d.Color, Icon = "thing_party", Title = `{party.Rank} Rank{if party.Hard then " (Hard)" else ""}  {#party.Members}/{Balance.MaxParty}`, Sub = table.concat(names, ", "), Buttons = { { Text = if inside then "Joined" else "Join", Enabled = not inside and #party.Members < Balance.MaxParty and p.Level >= d.MinLevel, Run = function()
						if not inside then
							request("PartyJoin", party.Members[1].UserId)
							Ui.Close()
						end
					end } } })
				end
				return { Head = "Open parties on this server. Everybody gets own gems and rewards.", Rows = rows, Empty = "No open parties. Create one in the Play tab!" }
			end
			local open, cleared = p.Level >= dungeon.MinLevel, (p.Progress.Clears[rank] or 0) > 0
			local function row(title, sub, hard, enabled)
				local waves = dungeon.Waves
				table.insert(rows, { Color = if hard then Ui.Red else dungeon.Color, Icon = waves[if hard then 3 else 1].Id, Title = title, Sub = sub, Buttons = {
					{ Text = "Party", Color = Ui.Blue, Width = 80, Enabled = enabled, Run = function()
						request("PartyCreate", rank, hard)
						Ui.Close()
					end },
					{ Text = "Enter", Width = 90, Enabled = enabled, Run = function()
						request("EnterDungeon", rank, hard)
					end },
				} })
			end
			row("Normal", if open then `{comma(dungeon.Gold)} gold, {comma(dungeon.Xp)} XP and 16{if rank == "S" then "-18" else ""} gems` else `Needs level {dungeon.MinLevel}`, false, open)
			row("Hard", if cleared then `Stronger enemies, extra attacks - {comma(dungeon.Gold * Balance.Hard.Reward)} gold, {comma(dungeon.Xp * Balance.Hard.Reward)} XP` else "Clear the normal dungeon once to unlock", true, open and cleared)
			for i, wave in dungeon.Waves do
				table.insert(rows, { Color = dungeon.Color, Icon = wave.Id, Title = `{if i == 3 then "Boss" else "Wave " .. i}: {wave.Count}x {wave.Name}`, Sub = `{comma(wave.Health)} health, {wave.Damage} damage` })
			end
			local armor = getState().Derived.Armor
			return { Head = if armor >= dungeon.GearScore then `You are strong enough! (armor {armor} of {dungeon.GearScore})` else `Careful: armor {dungeon.GearScore} is better, you have {armor}.`, Rows = rows }
		end)
	end

	-------------------------------------------------- egg shop
	local function percent(chance)
		return string.format(if chance < 0.01 then "%.2f%%" else "%.1f%%", chance * 100)
	end
	function Menus.EggShop()
		Ui.Show("Egg Shop", { "Eggs", "Chances" }, function(tab)
			local p, rows = getState().Profile, {}
			if tab == "Chances" then
				for _, egg in if getState().Random then Eggs.All else Eggs.List do
					for _, entry in egg.Pool do
						table.insert(rows, rarityRow({ Color = entry.Pet.Color, Icon = entry.Pet.Id, Title = `{entry.Pet.Name}  -  {percent(entry.Chance)}`, Sub = `{egg.Name}  |  {entry.Pet.GoldPerSecond} gold/s` }, entry.Pet.Rarity))
					end
				end
				return { Head = "Which pet can be in which egg? The chances never change.", Rows = rows, Filter = true }
			end
			local t = serverTime()
			if p.Tutorial.Done and getState().Random and buyable(Store.Product("Restock")) then
				table.insert(rows, { Color = Ui.Blue, Icon = "thing_eggs", Title = "New eggs now!", Sub = "A new chance for all sold out eggs, only for you", Buttons = { { Text = price(Store.Product("Restock")), Width = 130, Color = Ui.Blue, Run = Extra.Restock } } })
			end
			for _, egg in Eggs.List do
				local there, chance = Stock.Has(egg.Id, t, p.Restock), Stock.Chance[egg.Id]
				local names = {}
				for i = 1, 3 do
					table.insert(names, if egg.Pool[i] then egg.Pool[i].Pet.Name else nil)
				end
				table.insert(rows, rarityRow({ Color = Ui.Gold, Icon = egg.Model, Title = egg.Name, Sub = `{if chance >= 100 then "Always in stock" else `In stock: {string.format("%g", chance)}%`}  |  opens in {clock(Balance.HatchSeconds[egg.Id])}  |  {table.concat(names, ", ")}{if #egg.Pool > 3 then " ..." else ""}`, Buttons = { if not there then { Text = "Sold out", Width = 130, Enabled = false, Run = function()
					Ui.Toast(`{egg.Name}: not in stock. Look again in {clock(math.ceil(Stock.Left(serverTime())))}!`, true)
				end } else { Text = `{comma(egg.Price)} gold`, Width = 130, Enabled = p.Gold >= egg.Price, Run = function()
					Ui.Confirm(`Buy a {egg.Name} for {comma(egg.Price)} gold?\nYou get 1 of {#egg.Pool} {egg.Id} pets. See "Chances" for all of them.`, "Buy", function()
						request("BuyEgg", egg.Id)
					end)
				end } } }, egg.Id))
			end
			if getState().Random then -- first the free way for beginners; and not for every player: Roblox does not allow bought luck everywhere
				local royal = Store.Product("RoyalEgg")
				table.insert(rows, if p.Tutorial.Done then 1 else 2, rarityRow({ Color = Ui.Gold, Icon = "egg_royal", Title = "Royal Egg", Sub = `opens in {clock(Balance.HatchSeconds.Royal)}  |  {Extra.RoyalNumbers()}`, Buttons = { { Text = price(royal), Width = 130, Color = C(255, 84, 160), Run = Extra.Royal } } }, "Royal"))
			end
			return { Head = `New eggs in {clock(math.ceil(Stock.Left(t)))}`, Timer = function()
				return `New eggs in {clock(math.ceil(Stock.Left(serverTime())))}`
			end, Rows = rows }
		end)
	end

	-------------------------------------------------- a nest on your own farm
	function Menus.Nest(nest)
		Ui.Show("Egg Nest", { "Nest" }, function()
			local p, rows = getState().Profile, {}
			if nest > Formulas.Incubators(p) then
				local price = Balance.IncubatorPrice[p.Incubators + 1]
				if price then
					table.insert(rows, { Color = Ui.Gold, Icon = "thing_lock", Title = "This nest is locked", Sub = `{comma(price)} gold - hatch more eggs at the same time`, Buttons = { { Text = "Unlock", Enabled = p.Gold >= price, Run = function()
						Ui.Confirm(`Unlock one more nest for {comma(price)} gold?`, "Unlock", function()
							request("BuyIncubator")
						end)
					end } } })
				end
				return { Head = "More nests = more eggs at the same time!", Rows = rows, Empty = "This nest comes later." }
			end
			for key, placed in p.Eggs do
				local egg = Eggs.ById[placed.Egg]
				if placed.Nest == nest and egg then
					local left = Balance.HatchSeconds[egg.Id] - Formulas.HatchProgress(placed.Start, serverTime())
					table.insert(rows, rarityRow({ Color = Ui.Gold, Icon = egg.Model, Title = egg.Name, Sub = if left <= 0 then "Ready!" else `{clock(math.ceil(left))} left (evenings count x{Balance.NightHatchFactor})`, Buttons = { { Text = "Open!", Main = true, Width = 120, Enabled = left <= 0, Run = function()
						request("ClaimEgg", key)
					end } } }, egg.Id))
					for _, entry in egg.Pool do
						table.insert(rows, rarityRow({ Color = entry.Pet.Color, Icon = entry.Pet.Id, Title = `{entry.Pet.Name}  -  {percent(entry.Chance)}`, Sub = `{entry.Pet.GoldPerSecond} gold/s` }, entry.Pet.Rarity))
					end
					return { Head = if left <= 0 then "Press OPEN and see which pet comes out!" else "One of these pets is inside:", Rows = rows }
				end
			end
			local amount = {}
			for key, placed in p.Eggs do
				if not placed.Nest then
					amount[placed.Egg] = amount[placed.Egg] or { Key = key, Count = 0 }
					amount[placed.Egg].Count += 1
				end
			end
			for _, egg in Eggs.All do
				local have = amount[egg.Id]
				if have then
					table.insert(rows, rarityRow({ Color = Ui.Gold, Icon = egg.Model, Title = `{have.Count}x {egg.Name}`, Sub = `Takes {clock(Balance.HatchSeconds[egg.Id])}`, Buttons = { { Text = "Place", Main = true, Width = 120, Run = function()
						request("PlaceEgg", have.Key, nest)
					end } } }, egg.Id))
				end
			end
			return { Head = "Put an egg in this nest!", Rows = rows, Empty = "You have no egg. Buy one in the Egg Shop!" }
		end)
	end

	-------------------------------------------------- Lucky Wheel: no window, the real wheel turns
	function Extra.Spin()
		local wait = Extra.SpinWait()
		if wait > 0 then
			Ui.Toast(`Next free spin in {clock(math.ceil(wait))}`, true)
		elseif not Juice.Hold then
			request("Spin")
		end
	end
	function Extra.WheelSign()
		local hub = Workspace:FindFirstChild("WorldHub")
		local sign = hub and hub:FindFirstChild("LuckyWheel") and hub.LuckyWheel.Counter:FindFirstChild("Timer")
		if sign then
			local wait = Extra.SpinWait()
			sign.Label.Text = if Juice.Hold then "Good luck!" elseif wait <= 0 then "Your free spin is ready!" else `Next free spin in {clock(math.ceil(wait))}`
			sign.Label.TextColor3 = if wait <= 0 then C(120, 255, 100) else C(255, 255, 255)
		end
	end

	-------------------------------------------------- one pet
	function Menus.Pet(key)
		Ui.Show("Pet", { "Details" }, function()
			local p = getState().Profile
			local pet = p.Pets[key]
			local info = Pets.ById[pet.Pet]
			local with = p.Equipped.Companion == key
			local rows = { rarityRow({ Color = info.Color, Icon = info.Id, Title = Extra.PetName(pet), Sub = `{string.format("%g", Formulas.PetRate(pet))} gold/s`, Buttons = {
				{ Text = "Back", Color = Ui.Grey, Width = 70, Run = function()
					Menus.Pets()
				end },
				{ Text = if with then "Stay home" else "Follow me", Width = 104, Run = function()
					request("SetCompanion", if with then nil else key)
				end },
			} }, info.Rarity) }
			for _, size in Balance.Sizes do
				local active = (pet.Size or "Normal") == size
				local known = size == "Normal" or (pet.Sizes and pet.Sizes[size])
				local price = if known then 0 else Formulas.SizePrice(pet.Pet, size)
				table.insert(rows, { Color = C(200, 170, 120), Icon = info.Id, Title = `Size: {size}`, Sub = "Only the look, same income", Buttons = { { Text = if active then "Active" elseif known then "Use" else `{comma(price)} gold`, Width = 120, Enabled = not active and p.Gold >= price, Run = function()
					if active then
						return
					elseif price > 0 then
						Ui.Confirm(`Make this {info.Name} {size} for {comma(price)} gold?`, "Buy", function()
							request("SetSize", key, size)
						end)
					else
						request("SetSize", key, size)
					end
				end } } })
			end
			for _, kind in Weather.List do
				local active = pet.Mutation == kind.Mutation
				local known, tokens = pet.Unlocked and pet.Unlocked[kind.Mutation], p.Weather.Tokens[kind.Id] or 0
				table.insert(rows, { Color = kind.Color, Icon = "thing_" .. kind.Id, Title = `{kind.Mutation} (x{string.format("%g", kind.Factor)} gold)`, Sub = if known then "Unlocked for this pet" elseif tokens > 0 then `{tokens} ready to use` else `Finish the {kind.Name} task in Pets > Weather`, Buttons = { { Text = if active then "Active" elseif known then "Use" else "Apply", Enabled = not active and (known or tokens > 0), Run = function()
					if known and not active then
						request("Mutate", key, kind.Mutation)
					elseif not active then
						Ui.Confirm(`Use one finished {kind.Name} task to make this {info.Name} {kind.Mutation}?`, "Apply", function()
							request("Mutate", key, kind.Mutation)
						end)
					end
				end } } })
			end
			return { Head = "One mutation is active at a time. You can switch between unlocked ones for free.", Rows = rows }
		end)
	end

	-------------------------------------------------- farm of any player, only to look at
	function Menus.Farm(index)
		local plot = Workspace.WorldHub.FarmPlots:FindFirstChild("Plot" .. tostring(index))
		if not plot then
			return
		end
		Ui.Show("Farm visit", { "Pets" }, function()
			local owner = Players:GetPlayerByUserId(plot:GetAttribute("Owner") or 0)
			local rows, sum = {}, 0
			for _, marker in Workspace.FarmPets:GetChildren() do
				local info = Pets.ById[marker:GetAttribute("PetId") or ""]
				if info and owner and marker:GetAttribute("Owner") == owner.UserId then
					local rate = marker:GetAttribute("Rate") or 0
					sum += rate
					table.insert(rows, rarityRow({ Color = info.Color, Icon = info.Id, Title = Extra.PetName({ Pet = info.Id, Size = marker:GetAttribute("Size"), Mutation = marker:GetAttribute("Mutation") }), Sub = `{string.format("%g", rate)} gold/s` }, info.Rarity))
				end
			end
			return { Head = if owner then `{owner.DisplayName}'s farm: {string.format("%g", sum)} gold/s` else "This farm is free.", Rows = rows, Empty = "No pets here yet." }
		end)
	end

	-------------------------------------------------- quests, titles, collections, players, settings
	local sortBy = "Level"
	function Menus.More(tab)
		Ui.Show("More", { "Quests", "Titles", "Gems", "Pets", "Players", "Settings" }, function(name)
			local p, rows = getState().Profile, {}
			if name == "Quests" then
				local done = 0
				for pass = 1, 3 do -- ready first, then open, then finished
					for _, quest in Quests.List do
						local value = math.min(quest.Need, quest.Value(p))
						local taken, ready = p.Quests[quest.Id] == true, value >= quest.Need
						if (if taken then 3 elseif ready then 1 else 2) == pass then
							done += if taken then 1 else 0
							table.insert(rows, { Color = if taken then Ui.Grey elseif ready then Ui.Green else Ui.Gold, Icon = Extra.QuestIcon(quest), Title = quest.Name, Sub = `{comma(value)} / {comma(quest.Need)}  |  {comma(quest.Gold)} gold{if quest.Title then ` + title "{quest.Title}"` else ""}`, Buttons = { { Text = if taken then "Done" else "Claim", Enabled = ready and not taken, Run = function()
								if not taken then
									request("ClaimQuest", quest.Id)
								end
							end } } })
						end
					end
				end
				return { Head = `{done}/{#Quests.List} finished. No time limit. Each one gives +2% free gem luck (now x{string.format("%.2f", Formulas.Luck(p))}).`, Rows = rows }
			elseif name == "Titles" then
				local function add(title, sub, owned, icon)
					local active = p.Title == title
					table.insert(rows, { Color = if owned then Ui.Gold else Ui.Grey, Icon = icon, Dark = not owned, Title = if title == "" then "No title" else title, Sub = sub, Buttons = { { Text = if active then "Active" else "Use", Enabled = owned and not active, Run = function()
						request("SetTitle", title)
					end } } })
				end
				add("", "Only rank, name and level", true, "thing_tag")
				if p.Entitlements.Vip then
					add("VIP", "VIP pass", true, "thing_crown")
				end
				for _, quest in Quests.List do
					if quest.Title then
						add(quest.Title, quest.Name, p.Titles[quest.Title] == true, Extra.QuestIcon(quest))
					end
				end
				return { Head = "Titles are shown above your name.", Rows = rows }
			elseif name == "Gems" then
				local n = 0
				for _, gem in Gems.List do
					local found = p.Index.Gems[gem.Id]
					n += if found then 1 else 0
					table.insert(rows, rarityRow({ Color = if found then gem.Color else Ui.Grey, Icon = "gem_" .. gem.Id, Dark = not found, Title = if found then gem.Name else "???", Sub = if found then `{comma(Balance.GemValue[gem.Rarity])} gold  |  you have {p.Gems[gem.Id] or 0}` else "Not discovered yet" }, gem.Rarity))
				end
				return { Head = `{n}/80 gems discovered`, Rows = rows, Filter = true }
			elseif name == "Pets" then
				local n, mutations = 0, {}
				for _, pet in Pets.List do
					local found = p.Index.Pets[pet.Id]
					n += if found then 1 else 0
					table.insert(rows, rarityRow({ Color = if found then pet.Color else Ui.Grey, Icon = if found then pet.Id else pet.EggId, Title = pet.Name, Sub = `{pet.GoldPerSecond} gold/s{if found then "" else "  |  not hatched yet"}` }, pet.Rarity))
				end
				for _, kind in Weather.List do
					if p.Index.Mutations[kind.Mutation] then
						table.insert(mutations, kind.Mutation)
					end
				end
				return { Head = `{n}/45 pets discovered   |   Mutations: {if #mutations > 0 then table.concat(mutations, ", ") else "none yet"}`, Rows = rows, Filter = true }
			elseif name == "Players" then
				local list = Players:GetPlayers()
				table.sort(list, function(a, b)
					local x, y = a:GetAttribute(sortBy) or 0, b:GetAttribute(sortBy) or 0
					return if x == y then a.UserId < b.UserId else x > y
				end)
				local buttons = {}
				for _, def in { { "Level", "Level" }, { "Runs", "Dungeons" }, { "Rate", "Farm" } } do
					table.insert(buttons, { Text = def[2], Width = 96, Color = if sortBy == def[1] then Ui.Green else Ui.Blue, Run = function()
						sortBy = def[1]
						Ui.Refresh()
					end })
				end
				table.insert(rows, { Icon = "thing_party", Title = "Sort by", Sub = "", Buttons = buttons })
				for i, each in list do
					table.insert(rows, { Color = if i == 1 then Ui.Gold else C(150, 170, 200), Photo = each.UserId, Title = `{i}. {each.DisplayName}`, Sub = `{each:GetAttribute("Rank") or "-"}  |  Level {each:GetAttribute("Level") or 1}  |  {each:GetAttribute("Runs") or 0} dungeons  |  farm {string.format("%g", each:GetAttribute("Rate") or 0)} gold/s` })
				end
				return { Head = "Players on this server. Farm income is counted without paid extras.", Rows = rows }
			end
			for _, def in { { "Music", "Music", "Songs in the hub, the dungeons and boss fights", "note" }, { "Sound", "Sound", "Hits, clicks and victory sounds", "speaker" }, { "ReducedEffects", "Fewer effects", "Less rain, snow and sparks - good for slow phones", "sparkles" } } do
				local on = p.Settings[def[1]] == true
				table.insert(rows, { Color = if on then Ui.Green else Ui.Grey, Icon = "thing_" .. def[4], Title = def[2], Sub = def[3], Buttons = { { Text = if on then "On" else "Off", Color = if on then Ui.Green else Ui.Grey, Run = function()
					request("SetSetting", def[1], not on)
				end } } })
			end
			local loud = {}
			for i, name in { "Quiet", "Normal", "Loud" } do
				table.insert(loud, { Text = name, Width = 84, Color = if (p.Settings.Volume or 2) == i then Ui.Green else Ui.Grey, Run = function()
					request("SetSetting", "Volume", i)
				end })
			end
			table.insert(rows, 3, { Color = Ui.Blue, Icon = "thing_volume", Title = "Sound volume", Sub = "How loud hits and clicks are", Buttons = loud })
			table.insert(rows, { Color = Ui.Gold, Icon = "thing_book", Title = "Tutorial", Sub = "Show all steps again (start gifts only once)", Buttons = { { Text = "Start", Run = function()
				request("ReplayTutorial")
				Ui.Close()
			end } } })
			table.insert(rows, { Color = Ui.Blue, Icon = "thing_pad", Title = "Controls", Sub = "Attack: click, F or R2  |  1 = sword, 2 = staff, 3 - 5 = eggs  |  phone: red button" })
			return { Head = "", Rows = rows }
		end, tab)
	end
end
return Extra
