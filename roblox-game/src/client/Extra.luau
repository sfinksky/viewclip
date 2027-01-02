--!nonstrict
-- Menus around the core loop: portal and party, egg plan, pet details, weather, quests,
-- titles, collections, players, presets, settings and the optional Robux extras.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Gems = require(Shared.Config.Gems)
local Pets = require(Shared.Config.Pets)
local Dungeons = require(Shared.Config.Dungeons)
local Weather = require(Shared.Config.Weather)
local Stock = require(Shared.Config.Stock)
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

function Extra.GearIcon(kind, gemId)
	if Balance.ArmorShare[kind] then
		return "armor_" .. gemId, kind
	end
	return string.lower(kind) .. "_" .. gemId, nil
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
		table.insert(rows, { Color = Ui.Blue, Title = `Preset {i}`, Sub = if loadout then table.concat(names, ", ") else "Empty - save what you are wearing now", Buttons = {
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
			Color = if gem then gem.Color else C(150, 104, 64), Icon = if gem then "sword_" .. gem.Id else nil,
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
			Color = kind.Color, Title = `{kind.Name}: {kind.Mutation} (x{string.format("%g", kind.Factor)} gold)`,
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

function Extra.HasStore()
	return Store.Any()
end
function Extra.StoreView()
	local owned, rows = getState().Profile.Entitlements, {}
	for _, item in Store.List do
		if item.Id > 0 then
			table.insert(rows, { Color = C(240, 190, 80), Title = item.Name, Sub = item.Text, Buttons = { { Text = if owned[item.Key] then "Owned" else `{item.Price} Robux`, Width = 104, Enabled = not owned[item.Key], Run = function()
				if not owned[item.Key] then
					request("BuyPass", item.Key) -- opens Roblox's own purchase window
				end
			end } } })
		end
	end
	return { Head = "Optional. Fixed content, never luck. The whole game can be played for free.", Rows = rows }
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
	boxList = Ui.Text({ Parent = box, Position = O(12, 32), Size = O(246, 66), TextSize = 15, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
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
					table.insert(rows, { Color = d.Color, Title = `{party.Rank} Rank{if party.Hard then " (Hard)" else ""}  {#party.Members}/{Balance.MaxParty}`, Sub = table.concat(names, ", "), Buttons = { { Text = if inside then "Joined" else "Join", Enabled = not inside and #party.Members < Balance.MaxParty and p.Level >= d.MinLevel, Run = function()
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
	function Menus.EggShop()
		Ui.Show("Egg Shop", { "Today", "All eggs" }, function(tab)
			local p, now, rows = getState().Profile, serverTime(), {}
			local function add(pet)
				local inShop, reserved = Stock.Has(pet.EggId, now), p.Reserved[pet.EggId]
				local canBuy = inShop or (reserved and now >= reserved)
				local level = Balance.EggLevel[pet.Rarity]
				local when = if canBuy then (if reserved then "reserved for you" else "in the shop now") else `back in {clock((Stock.NextTime(pet.EggId, now) or now) - now)}`
				local buttons = {}
				if p.Level < level then
					table.insert(buttons, { Text = `Level {level}`, Width = 120, Enabled = false, Run = function()
						Ui.Toast(`You need level {level} for {pet.Rarity} eggs.`, true)
					end })
				else
					if not canBuy or reserved then
						table.insert(buttons, { Text = if reserved then "Undo" else "Reserve", Color = Ui.Blue, Width = 84, Run = function()
							request("ReserveEgg", pet.EggId)
						end })
					end
					if canBuy then
						table.insert(buttons, { Text = `{comma(pet.Price)} gold`, Width = 120, Enabled = p.Gold >= pet.Price, Run = function()
							Ui.Confirm(`Buy a {pet.Name} Egg for {comma(pet.Price)} gold?\nIt always hatches {pet.Name} ({pet.Rarity}).`, "Buy", function()
								request("BuyEgg", pet.EggId)
							end)
						end })
					end
				end
				table.insert(rows, rarityRow({ Color = pet.Color, Icon = pet.EggId, Title = pet.Name .. " Egg", Sub = `{pet.GoldPerSecond} gold/s  |  {clock(Balance.HatchSeconds[pet.Rarity])}{if tab == "All eggs" or reserved then `  |  {comma(pet.Price)} gold, {when}` else ""}`, Buttons = buttons }, pet.Rarity))
			end
			if tab == "Today" then
				for egg in p.Reserved do
					if not Stock.Has(egg, now) then
						add(Pets.ByEgg[egg])
					end
				end
				for _, egg in Stock.Offers(math.floor(now / Stock.Window)) do
					add(Pets.ByEgg[egg])
				end
				return { Head = `Buy an egg, hatch it, get the pet! New eggs in {clock(Stock.Changes(now))}`, Rows = rows }
			end
			for _, pet in Pets.List do
				add(pet)
			end
			return { Head = "Like an egg? Tap Reserve and it waits for you - free.", Rows = rows, Filter = true }
		end)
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
				table.insert(rows, { Color = C(200, 170, 120), Title = `Size: {size}`, Sub = "Only the look, same income", Buttons = { { Text = if active then "Active" elseif known then "Use" else `{comma(price)} gold`, Width = 120, Enabled = not active and p.Gold >= price, Run = function()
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
				table.insert(rows, { Color = kind.Color, Title = `{kind.Mutation} (x{string.format("%g", kind.Factor)} gold)`, Sub = if known then "Unlocked for this pet" elseif tokens > 0 then `{tokens} ready to use` else `Finish the {kind.Name} task in Pets > Weather`, Buttons = { { Text = if active then "Active" elseif known then "Use" else "Apply", Enabled = not active and (known or tokens > 0), Run = function()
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
							table.insert(rows, { Color = if taken then Ui.Grey elseif ready then Ui.Green else Ui.Gold, Title = quest.Name, Sub = `{comma(value)} / {comma(quest.Need)}  |  {comma(quest.Gold)} gold{if quest.Title then ` + title "{quest.Title}"` else ""}`, Buttons = { { Text = if taken then "Done" else "Claim", Enabled = ready and not taken, Run = function()
								if not taken then
									request("ClaimQuest", quest.Id)
								end
							end } } })
						end
					end
				end
				return { Head = `{done}/{#Quests.List} finished. No time limit. Each one gives +2% free gem luck (now x{string.format("%.2f", Formulas.Luck(p))}).`, Rows = rows }
			elseif name == "Titles" then
				local function add(title, sub, owned)
					local active = p.Title == title
					table.insert(rows, { Color = if owned then Ui.Gold else Ui.Grey, Title = if title == "" then "No title" else title, Sub = sub, Buttons = { { Text = if active then "Active" else "Use", Enabled = owned and not active, Run = function()
						request("SetTitle", title)
					end } } })
				end
				add("", "Only rank, name and level", true)
				if p.Entitlements.Vip then
					add("VIP", "VIP pass", true)
				end
				for _, quest in Quests.List do
					if quest.Title then
						add(quest.Title, quest.Name, p.Titles[quest.Title] == true)
					end
				end
				return { Head = "Titles are shown above your name.", Rows = rows }
			elseif name == "Gems" then
				local n = 0
				for _, gem in Gems.List do
					local found = p.Index.Gems[gem.Id]
					n += if found then 1 else 0
					table.insert(rows, rarityRow({ Color = if found then gem.Color else Ui.Grey, Icon = if found then "gem_" .. gem.Id else nil, Title = if found then gem.Name else "???", Sub = if found then `{comma(Balance.GemValue[gem.Rarity])} gold  |  you have {p.Gems[gem.Id] or 0}` else "Not discovered yet" }, gem.Rarity))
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
				table.insert(rows, { Title = "Sort by", Sub = "", Buttons = buttons })
				for i, each in list do
					table.insert(rows, { Color = if i == 1 then Ui.Gold else C(150, 170, 200), Title = `{i}. {each.DisplayName}`, Sub = `{each:GetAttribute("Rank") or "-"}  |  Level {each:GetAttribute("Level") or 1}  |  {each:GetAttribute("Runs") or 0} dungeons  |  farm {string.format("%g", each:GetAttribute("Rate") or 0)} gold/s` })
				end
				return { Head = "Players on this server. Farm income is counted without paid extras.", Rows = rows }
			end
			for _, def in { { "Music", "Music", "Songs in the hub, the dungeons and boss fights" }, { "Sound", "Sound", "Hits, clicks and victory sounds" }, { "ReducedEffects", "Fewer effects", "Less rain, snow and sparks - good for slow phones" } } do
				local on = p.Settings[def[1]] == true
				table.insert(rows, { Color = if on then Ui.Green else Ui.Grey, Title = def[2], Sub = def[3], Buttons = { { Text = if on then "On" else "Off", Color = if on then Ui.Green else Ui.Grey, Run = function()
					request("SetSetting", def[1], not on)
				end } } })
			end
			table.insert(rows, { Color = Ui.Gold, Title = "Tutorial", Sub = "Show all steps again (start gifts only once)", Buttons = { { Text = "Start", Run = function()
				request("ReplayTutorial")
				Ui.Close()
			end } } })
			table.insert(rows, { Color = Ui.Blue, Title = "Controls", Sub = "Attack: click, F or R2  |  1 = sword, 2 = staff  |  phone: red button" })
			return { Head = "", Rows = rows }
		end, tab)
	end
end
return Extra
