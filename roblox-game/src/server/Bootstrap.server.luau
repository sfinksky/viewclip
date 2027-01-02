--!nonstrict
-- Starts the server: loads players, gives them a farm, and answers their requests.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Gems = require(Shared.Config.Gems)
local Text = require(Shared.Config.Text)
local Dungeons = require(Shared.Config.Dungeons)
local Formulas = require(Shared.Util.Formulas)
local GearVisuals = require(Shared.GearVisuals)
local Services = script.Parent:WaitForChild("Services")
local Rules = require(Services.Rules)
local DataStore = require(Services.DataStore)
local Dungeon = require(Services.Dungeon)
local Party = require(Services.Party)
local Passes = require(Services.Passes)
local Pets = require(Shared.Config.Pets)
local World = require(Services.World)
local Wheel = require(Shared.Config.Wheel)
local Fonts = require(Shared.Config.Fonts)
local Store = require(Shared.Config.Store)
local Leaderboards = require(Services.Leaderboards)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local E = Text.Error
local SHOP_DISTANCE = 30

local hub = Workspace:FindFirstChild("WorldHub")
if not hub then
	hub = World.BuildHub()
	hub.Parent = Workspace
end
local active = Instance.new("Folder")
active.Name = "ActiveDungeons"
active.Parent = Workspace
local farmPets = Instance.new("Folder")
farmPets.Name = "FarmPets"
farmPets.Parent = Workspace

local sessions = {}
local now = os.time
local studio = RunService:IsStudio() -- the Lucky Wheel is ready sooner there

local function notify(session, message)
	Remotes.Notification:FireClient(session.Player, message)
end

-- luck for everybody on this server, for 15 minutes
local luck = { Factor = 1, Until = 0 }
Dungeon.ServerLuck = function()
	return if now() < luck.Until then luck.Factor else 1
end

-------------------------------------------------------------- farm plots
local function plotModel(session)
	return hub.FarmPlots:FindFirstChild("Plot" .. tostring(session.Plot))
end
local function setSign(plot, text)
	plot.Sign.Title.Label.Text = text
end
local function assignPlot(session)
	for i = 1, Balance.MaxPlayers do
		local plot = hub.FarmPlots:FindFirstChild("Plot" .. i)
		if plot and plot:GetAttribute("Owner") == 0 then
			plot:SetAttribute("Owner", session.Player.UserId)
			session.Plot = i
			setSign(plot, session.Player.DisplayName .. "'s Farm")
			return
		end
	end
end
local function clearPets(userId)
	for _, child in farmPets:GetChildren() do
		if child:GetAttribute("Owner") == userId then
			child:Destroy()
		end
	end
end
-- one invisible marker per placed pet; clients draw the pets
local function showPets(session)
	clearPets(session.Player.UserId)
	local plot = plotModel(session)
	if not plot then
		return
	end
	for i = 1, World.Nests do
		plot["Nest" .. i].Transparency = if i <= Formulas.Incubators(session.Profile) then 0 else 0.65 -- locked nests are pale
	end
	for _, egg in session.Profile.Eggs do
		local nest = egg.Nest and plot:FindFirstChild("Nest" .. egg.Nest)
		if nest then
			local marker = Instance.new("Part")
			marker.Name = "Egg"
			marker.Size = Vector3.new(1, 1, 1)
			marker.Transparency = 1
			marker.Anchored = true
			marker.CanCollide = false
			marker.CanQuery = false
			marker.CanTouch = false
			marker.CFrame = CFrame.new(nest.Position + Vector3.new(0, 0.4, 0))
			marker:SetAttribute("EggId", egg.Egg)
			marker:SetAttribute("Start", egg.Start)
			marker:SetAttribute("Owner", session.Player.UserId)
			marker.Parent = farmPets
		end
	end
	if session.Profile.Decor.GoldenDragon and not plot:FindFirstChild("GoldenDragon") then
		World.GoldenDragon(plot)
	end
	for i, key in session.Profile.Farm.Placed do
		local pet, spot = session.Profile.Pets[key], plot:FindFirstChild("Spot" .. i)
		if pet and spot then
			local marker = Instance.new("Part")
			marker.Name = "Pet"
			marker.Size = Vector3.new(1, 1, 1)
			marker.Transparency = 1
			marker.Anchored = true
			marker.CanCollide = false
			marker.CanQuery = false
			marker.CanTouch = false
			marker.CFrame = CFrame.new(spot.Position)
			marker:SetAttribute("PetId", pet.Pet)
			marker:SetAttribute("Size", pet.Size)
			marker:SetAttribute("Mutation", pet.Mutation)
			marker:SetAttribute("Rate", Formulas.PetRate(pet))
			marker:SetAttribute("Sparkle", session.Profile.Entitlements.PetEffects)
			marker:SetAttribute("Plot", session.Plot)
			marker:SetAttribute("Owner", session.Player.UserId)
			marker.Parent = farmPets
		end
	end
end
local GRASS, BLOSSOM = Color3.fromRGB(128, 192, 92), Color3.fromRGB(244, 176, 206)
local function themePlot(session)
	local plot, owned = plotModel(session), session.Profile.Entitlements
	if plot then
		plot.Base.Color = if owned.FarmTheme then BLOSSOM else GRASS
		if owned.FarmDecor and not plot:FindFirstChild("Decor") then
			World.DecorateFarm(plot)
		end
	end
end
local function freePlot(session)
	local plot = plotModel(session)
	if plot then
		plot.Base.Color = GRASS
		if plot:FindFirstChild("Decor") then
			plot.Decor:Destroy()
		end
		if plot:FindFirstChild("GoldenDragon") then
			plot.GoldenDragon:Destroy()
		end
		for i = 1, World.Nests do
			plot["Nest" .. i].Transparency = 0.65
		end
		plot:SetAttribute("Owner", 0)
		setSign(plot, `Free Farm {session.Plot}`)
	end
	clearPets(session.Player.UserId)
end

-------------------------------------------------------------- character
local function teleport(session, cf)
	local character = session.Player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		World.StandUp(character)
		character:PivotTo(cf)
	end
end
local function applyStats(session)
	local character = session.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local max = Formulas.MaxHealth(session.Profile)
	if humanoid.MaxHealth ~= max then
		local share = humanoid.Health / humanoid.MaxHealth
		humanoid.MaxHealth = max
		humanoid.Health = max * share
	end
	humanoid.WalkSpeed = 16 * (1 + Formulas.AgilityBonus(session.Profile)) * (if session.Fast then Wheel.SpeedFactor else 1)
end
local function rankText(profile)
	return if profile.Progress.HighestRank == "" then "E-TRAINEE" else profile.Progress.HighestRank .. " RANK"
end
local function updateTag(session)
	local character = session.Player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = head:FindFirstChild("PlayerTag")
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "PlayerTag"
		gui.Size = UDim2.fromScale(6, 2.8)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		gui.MaxDistance = 70
		for i, name in { "Title", "Rank", "Who", "Level" } do
			local label = Instance.new("TextLabel")
			label.Name = name
			label.Size = UDim2.fromScale(1, 0.25)
			label.Position = UDim2.fromScale(0, (i - 1) * 0.25)
			label.BackgroundTransparency = 1
			label.TextScaled = true
			label.FontFace = Fonts.Big
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.2
			label.Parent = gui
		end
		gui.Parent = head
	end
	local rank = session.Profile.Progress.HighestRank
	gui.Rank.Text = rankText(session.Profile)
	gui.Rank.TextColor3 = Dungeons.ByRank[if rank == "" then "E" else rank].Color
	local p, owned = session.Profile, session.Profile.Entitlements
	gui.Title.Text = if p.Title == "" then "" else `"{p.Title}"`
	gui.Title.TextColor3 = Color3.fromRGB(255, 226, 130)
	gui:SetAttribute("Rainbow", owned.NametagEffect) -- clients animate the title colour
	gui.Who.Text = session.Player.DisplayName
	gui.Who.TextColor3 = if owned.Vip then Color3.fromRGB(255, 205, 70) else Color3.new(1, 1, 1)
	gui.Level.Text = "Lv. " .. session.Profile.Level
end
local function dress(session)
	local character = session.Player.Character
	if not character then
		return
	end
	for _, slot in Balance.ArmorSlots do
		local gear = session.Profile.Gear[session.Profile.Equipped[slot] or ""]
		if gear then
			GearVisuals.EquipArmor(character, gear.Gem, slot)
		else
			GearVisuals.RemoveArmor(character, slot)
		end
	end
	local weapon = session.Profile.Gear[session.Profile.Equipped.Weapon or ""]
	if weapon then
		GearVisuals.EquipWeapon(character, string.lower(weapon.Kind), weapon.Gem)
	end
	-- clients draw the companion pet and the sword effect from these attributes
	local p, owned = session.Profile, session.Profile.Entitlements
	local pet = p.Pets[p.Equipped.Companion or ""]
	character:SetAttribute("PetMutation", if pet then pet.Mutation else nil)
	character:SetAttribute("PetSize", if pet then pet.Size else nil)
	character:SetAttribute("Pet", if pet and Pets.ById[pet.Pet] then pet.Pet else nil)
	character:SetAttribute("SwordEffect", owned.SwordEffects)
	local root = character:FindFirstChild("HumanoidRootPart")
	local glow = root and root:FindFirstChild("Glow")
	if root and (owned.Vip or owned.Glow) and not glow then
		glow = Instance.new("PointLight")
		glow.Name = "Glow"
		glow.Color = Color3.fromRGB(255, 210, 90)
		glow.Range = 10
		glow.Brightness = 1.4
		glow.Parent = root
	end
end

-------------------------------------------------------------- state for the client
local function push(session)
	session.Dirty = false
	local p = session.Profile
	local damage, cooldown = Formulas.Attack(p)
	local score, set = Formulas.ArmorScore(p)
	Remotes.GameState:FireClient(session.Player, {
		Profile = p,
		Derived = {
			Rate = Rules.GoldPerSecond(p), Damage = damage or 0, Cooldown = cooldown or 1, Armor = Formulas.Round(score),
			SetBonus = set and Gems.ById[set] and Gems.ById[set].Name or nil, Rank = rankText(p),
		},
		Plot = session.Plot,
		Run = Dungeon.View(session),
		Party = Party.View(session),
		Parties = Party.List(),
		Luck = luck,
		Random = session.Random == true,
		SaveOff = DataStore.Memory,
	})
	applyStats(session)
	updateTag(session)
	-- public numbers for the server leaderboard (farm income without paid boosts)
	local player = session.Player
	player:SetAttribute("Level", p.Level)
	player:SetAttribute("Runs", p.Counters.Runs or 0)
	player:SetAttribute("Rate", Rules.BaseRate(p))
	player:SetAttribute("Rank", rankText(p))
	player:SetAttribute("Title", p.Title)
end
local function changed(session)
	session.Dirty = true
end
Dungeon.Changed = changed
Party.Changed = function()
	for _, session in sessions do
		changed(session)
	end
end
Dungeon.Notify = notify
Dungeon.ToHub = function(session)
	teleport(session, hub.HubSpawn.CFrame + Vector3.new(0, 4, 0))
	local humanoid = session.Player.Character and session.Player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = humanoid.MaxHealth
	end
end
Dungeon.Feedback = function(kind, data)
	local player = data.Player
	data.Player = nil
	if player then
		Remotes.CombatFeedback:FireClient(player, kind, data)
	else
		Remotes.CombatFeedback:FireAllClients(kind, data)
	end
end

-------------------------------------------------------------- requests
local function near(session, target)
	local character = session.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and target and (root.Position - target.Position).Magnitude <= SHOP_DISTANCE
end
local function atShop(id, action)
	return function(session, ...)
		if Dungeon.Runs[session] then
			return false, E.InRun
		elseif not near(session, hub.Shops[id].Counter) then
			return false, E.TooFar
		end
		return action(session, ...)
	end
end
local function atNest(session, nest)
	local plot = plotModel(session)
	local spot = plot and type(nest) == "number" and plot:FindFirstChild("Nest" .. nest)
	if Dungeon.Runs[session] then
		return false, E.InRun
	elseif not spot then
		return false, E.Invalid
	elseif not near(session, spot) then
		return false, E.TooFar
	end
	return true, nil
end
local function farmChange(action)
	return function(session, key)
		local ok, message = action(session.Profile, key, now())
		if ok then
			showPets(session)
		end
		return ok, message
	end
end
local function gearChange(action)
	return function(session, key)
		if Dungeon.IsFighting(session) and action ~= Rules.Equip then
			return false, E.InRun
		end
		local ok, message = action(session.Profile, key)
		if ok then
			dress(session)
		end
		return ok, message
	end
end

-- The training dummy shows real damage numbers but never gives XP, gold, gems or mastery.
local function train(session)
	local target = hub:FindFirstChild("Target", true)
	local character = session.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local damage, cooldown, range, kind = Formulas.Attack(session.Profile)
	local t = os.clock()
	if not root or not target or not damage or t < (session.TrainAt or 0) - 0.05 or (root.Position - target.Position).Magnitude > range + 4 then
		return false, nil
	end
	session.TrainAt = t + cooldown
	local weapon = session.Profile.Gear[session.Profile.Equipped.Weapon]
	Dungeon.Feedback("Swing", { UserId = session.Player.UserId, Kind = kind, Gem = weapon.Gem, Target = target })
	Dungeon.Feedback("Hit", { Position = target.Position, Amount = damage, Height = 4, Training = true, Player = session.Player })
	return true, nil
end
local function atPortal(action)
	return function(session, rank, hard)
		local portal = type(rank) == "string" and hub.Portals:FindFirstChild("Portal_" .. rank)
		if not portal then
			return false, E.Invalid
		elseif not near(session, portal.Pad) then
			return false, E.TooFar
		end
		return action(session, rank, hard)
	end
end
local function inHub(action)
	return function(session, ...)
		if Dungeon.Runs[session] then
			return false, E.InRun
		end
		return action(session, ...)
	end
end
local function onProfile(action)
	return function(session, ...)
		return action(session.Profile, ...)
	end
end
local function petLook(action) -- the change is visible on the farm and next to the player
	return function(session, key, value)
		local ok, message = action(session.Profile, key, value, now())
		if ok then
			showPets(session)
			dress(session)
		end
		return ok, message
	end
end

local function giveProduct(session, product)
	if product.Luck then
		local t = now()
		if product.Luck > Dungeon.ServerLuck() then
			luck.Factor, luck.Until = product.Luck, t + Store.LuckSeconds
		else -- somebody else was faster: nothing is lost, the time gets longer
			luck.Until += Store.LuckSeconds
		end
		luck.By = session.Player.DisplayName
		for _, each in sessions do
			notify(each, `{session.Player.DisplayName} switched on Server Luck x{luck.Factor} for everybody!`)
			changed(each)
		end
		return `Server Luck x{luck.Factor}!`
	end
	if product.Egg then
		return Rules.GiveEgg(session.Profile, product.Egg)
	end
	return Rules.Restock(session.Profile, now(), math.random)
end
local grant -- below

local Actions = {
	Attack = function(session)
		if Dungeon.Runs[session] then
			return Dungeon.Attack(session)
		end
		return train(session)
	end,
	EnterDungeon = atPortal(function(session, rank, hard)
		local ok, message = Dungeon.Enter({ session }, rank, hard)
		if ok and Party.Of[session] then
			Party.Leave(session)
		end
		return ok, message
	end),
	EnterWorld = function(session)
		if not near(session, hub.WorldBossGate.Pad) then
			return false, E.TooFar
		end
		local ok, message = Dungeon.EnterWorld(session)
		if ok and Party.Of[session] then
			Party.Leave(session)
		end
		return ok, message
	end,
	PartyCreate = atPortal(Party.Create),
	PartyJoin = inHub(Party.Join),
	PartyReady = inHub(Party.Ready),
	PartyStart = inHub(Party.Start),
	PartyLeave = Party.Leave,
	BuyIncubator = function(session)
		local ok, message = Rules.BuyIncubator(session.Profile)
		if ok then
			showPets(session)
		end
		return ok, message
	end,
	PlaceEgg = function(session, key, nest)
		local ok, message = atNest(session, nest)
		if ok then
			ok, message = Rules.PlaceEgg(session.Profile, key, nest, now())
			showPets(session)
		end
		return ok, message
	end,
	-- an egg from the bar at the bottom: to your farm and into the first free nest
	HotEgg = function(session, id)
		local p, plot = session.Profile, plotModel(session)
		if Dungeon.Runs[session] then
			return false, E.InRun
		elseif not plot then
			return false, E.Invalid
		end
		local mine, full = nil, {}
		for key, egg in p.Eggs do
			if egg.Nest then
				full[egg.Nest] = true
			elseif egg.Egg == id then
				mine = key
			end
		end
		local nest = 1
		while full[nest] do
			nest += 1
		end
		if not mine then
			return false, E.NotOwned
		elseif nest > Formulas.Incubators(p) then
			return false, E.NestFull
		end
		local ok, message = Rules.PlaceEgg(p, mine, nest, now())
		if ok then
			if not near(session, plot:FindFirstChild("Nest" .. nest)) then
				teleport(session, plot.Base.CFrame * CFrame.new(0, 4, -16) * CFrame.Angles(0, math.pi, 0))
			end
			showPets(session)
		end
		return ok, message
	end,
	Spin = function(session)
		if Dungeon.Runs[session] then
			return false, E.InRun
		elseif not near(session, hub.LuckyWheel.Counter) then
			return false, E.TooFar
		end
		local ok, message, result = Rules.Spin(session.Profile, now(), math.random, studio)
		if ok then
			session.SpinTold = nil
			showPets(session)
		end
		return ok, message, result
	end,
	SetCompanion = petLook(Rules.SetCompanion),
	SetSize = petLook(Rules.SetSize),
	Mutate = petLook(Rules.Mutate),
	SetWeatherGoal = onProfile(Rules.SetWeatherGoal),
	ClaimQuest = onProfile(Rules.ClaimQuest),
	SetTitle = onProfile(Rules.SetTitle),
	SetSetting = onProfile(Rules.SetSetting),
	ReplayTutorial = onProfile(Rules.ReplayTutorial),
	SaveLoadout = onProfile(Rules.SaveLoadout),
	UseLoadout = gearChange(Rules.UseLoadout),
	BuyPass = function(session, key)
		if Dungeon.IsFighting(session) then
			return false, E.InRun
		end
		for _, item in Store.List do -- nobody pays for something that is already there
			if item.Key == key and Store.Has(session.Profile.Entitlements, item) then
				return false, E.Invalid
			end
		end
		if not Passes.Prompt(session.Player, key) then
			return false, E.NotAvailable
		end
		return true
	end,
	BuyProduct = function(session, key)
		local product = Store.Product(key)
		if not product then
			return false, E.Invalid
		elseif not session.Random then
			return false, E.Restricted
		elseif product.Luck and product ~= Store.NextLuck(Dungeon.ServerLuck()) then
			return false, E.Invalid
		elseif product.Key == "Restock" and not Rules.CanRestock(session.Profile, now()) then
			return false, E.AllInStock
		elseif product.Egg and not Rules.EggSpace(session.Profile) then
			return false, E.BagFull
		elseif product.Id > 0 then
			Passes.PromptProduct(session.Player, product)
			return true
		elseif studio then
			return true, "TEST, no Robux: " .. giveProduct(session, product)
		end
		return false, E.NotAvailable
	end,
	TryPass = function(session, key) -- only in Roblox Studio: look at a pass that is not for sale yet
		for _, item in Store.List do
			if studio and item.Id == 0 and item.Key == key then
				local owned = Store.Contents({ [item.Key] = true })
				for each in session.Profile.Entitlements do
					owned[each] = true
				end
				grant(session, owned)
				return true, "TEST, no Robux: " .. item.Name
			end
		end
		return false, E.NotAvailable
	end,
	Redeem = function(session, text)
		local t = os.clock()
		if t < (session.NextCode or 0) then
			return false, E.CodeWait
		end
		session.NextCode = t + 3 -- nobody can try out thousands of codes
		return Rules.Redeem(session.Profile, text)
	end,
	LeaveDungeon = Dungeon.Leave,
	RetryDungeon = Dungeon.Retry,
	SellGem = atShop("GemSeller", function(session, id, amount, confirmed)
		return Rules.SellGem(session.Profile, id, amount, confirmed)
	end),
	Craft = atShop("Blacksmith", function(session, kind, id, confirmed)
		return Rules.Craft(session.Profile, kind, id, confirmed)
	end),
	Upgrade = atShop("Blacksmith", function(session, key, plus)
		return Rules.Upgrade(session.Profile, key, plus)
	end),
	BuyEgg = atShop("EggShop", function(session, id)
		return Rules.BuyEgg(session.Profile, id, now())
	end),
	Equip = gearChange(Rules.Equip),
	Unequip = gearChange(Rules.Unequip),
	ClaimEgg = function(session, key)
		local egg = if type(key) == "string" then session.Profile.Eggs[key] else nil
		if not egg then
			return false, E.NotOwned
		end
		local ok, message = atNest(session, egg.Nest)
		local pet = nil
		if ok then
			ok, message, pet = Rules.ClaimEgg(session.Profile, key, now(), math.random)
			showPets(session)
		end
		return ok, message, pet
	end,
	PlacePet = farmChange(Rules.PlacePet),
	RemovePet = farmChange(Rules.RemovePet),
	BuyFarmSlot = function(session)
		return Rules.BuyFarmSlot(session.Profile)
	end,
	EquipBest = gearChange(Rules.EquipBest),
	SpendPoint = function(session, stat)
		return Rules.SpendPoint(session.Profile, stat)
	end,
	SkipTutorial = function(session)
		return Rules.SkipTutorial(session.Profile)
	end,
	GoToFarm = function(session)
		local plot = plotModel(session)
		if Dungeon.Runs[session] then
			return false, E.InRun
		elseif not plot then
			return false, E.Invalid
		end
		teleport(session, plot.Base.CFrame * CFrame.new(0, 4, -16) * CFrame.Angles(0, math.pi, 0))
		return true
	end,
	Ready = function(session)
		changed(session)
		return true
	end,
}

Remotes.RequestAction.OnServerInvoke = function(player, action, ...)
	local session = sessions[player]
	if not session then
		return false, E.Busy
	end
	-- at most 25 requests at once, refilled with 12 per second
	local t = os.clock()
	session.Tokens = math.min(25, session.Tokens + (t - session.TokenTime) * 12)
	session.TokenTime = t
	if session.Tokens < 1 then
		return false, E.Busy
	end
	session.Tokens -= 1
	local handler = if type(action) == "string" then Actions[action] else nil
	if not handler then
		return false, E.Invalid
	end
	Rules.Collect(session.Profile, now()) -- the farm gold is always there before something is bought
	local ok, message, extra = handler(session, ...)
	if ok and action ~= "Attack" then
		changed(session)
	end
	return ok, message, extra
end

-------------------------------------------------------------- players
local leaving = {}

local function save(session, release)
	-- one save at a time per player, so an old autosave can never finish after the last one
	while session.Saving do
		task.wait(0.1)
	end
	if session.Released then
		return false
	end
	session.Saving = true
	Rules.Accrue(session.Profile, now())
	local ok, lost = DataStore.Save(session.Player.UserId, session.Profile, release)
	session.Released = session.Released or (release and ok)
	session.Saving = false
	if lost and not release then
		session.Player:Kick("Your data was opened on another server.")
	elseif not ok then
		warn(`[LEVEL UP] saving {session.Player.UserId} failed`)
	end
	return ok
end

local function onCharacter(session, character)
	local humanoid = character:WaitForChild("Humanoid")
	character:WaitForChild("HumanoidRootPart")
	humanoid.Died:Connect(function()
		Dungeon.Died(session)
	end)
	dress(session)
	changed(session)
	if not session.Player:HasAppearanceLoaded() then
		session.Player.CharacterAppearanceLoaded:Wait()
		if session.Player.Character == character then
			dress(session) -- again with the final body size
		end
	end
end

function grant(session, owned)
	if Rules.SetEntitlements(session.Profile, owned, now()) then
		themePlot(session)
		showPets(session)
		dress(session)
		changed(session)
	end
end
local function spent(session, robux) -- only for the leaderboard "Top Supporters"
	local counters = session.Profile.Counters
	counters.Robux = (counters.Robux or 0) + robux
end
Passes.Watch(function(player, contents, price)
	local session = sessions[player]
	if session then
		spent(session, price)
		for key in session.Profile.Entitlements do
			contents[key] = true
		end
		grant(session, contents)
		notify(session, "Thank you! Your purchase is active.")
	end
end)

Passes.Receipts(function(player, product, receiptId, robux)
	local session = sessions[player]
	if not session then
		return false -- Roblox asks again later
	end
	local receipts = session.Profile.Receipts
	if not table.find(receipts, receiptId) then
		table.insert(receipts, receiptId)
		spent(session, robux)
		if #receipts > 50 then
			table.remove(receipts, 1)
		end
		notify(session, "Thank you! " .. giveProduct(session, product))
		changed(session)
	end
	return save(session, false) == true
end)

local function onPlayer(player)
	local profile, reason = DataStore.Load(player.UserId, function()
		return player.Parent ~= nil
	end)
	if not profile then
		player:Kick(reason)
		return
	end
	if player.Parent == nil then -- left while loading
		DataStore.Release(player.UserId)
		return
	end
	local _, _, earned = Rules.Collect(profile, now()) -- also the time while the player was away
	local session = { Player = player, Profile = profile, Tokens = 25, TokenTime = os.clock(), Dirty = true, SavedAt = os.clock() }
	sessions[player] = session
	assignPlot(session)
	showPets(session)
	themePlot(session)
	task.spawn(function() -- may take a moment; the game is playable meanwhile
		session.Random = studio or Passes.RandomAllowed(player)
		changed(session)
		local owned = Passes.Owned(player.UserId)
		if owned and sessions[player] == session then
			grant(session, owned)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		onCharacter(session, character)
	end)
	if player.Character then
		task.spawn(onCharacter, session, player.Character)
	end
	if earned then
		notify(session, `Welcome back! Your pets earned {Formulas.Comma(earned)} gold for you.`)
	end
end

local function onLeave(player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	leaving[session] = true
	if Party.Of[session] then
		Party.Leave(session)
	end
	Dungeon.Disconnected(session)
	freePlot(session)
	save(session, true)
	Leaderboards.Submit(session, true)
	leaving[session] = nil
end

DataStore.Init()
Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
game:BindToClose(function()
	for player in table.clone(sessions) do
		task.spawn(onLeave, player)
	end
	local start = os.clock()
	while (next(sessions) or next(leaving)) and os.clock() - start < 25 do
		task.wait(0.1)
	end
end)

local drawing = false
local function drawBoards()
	if drawing then
		return
	end
	drawing = true
	local ok, problem = pcall(Leaderboards.Draw, hub, sessions)
	drawing = false
	if not ok then
		warn("[LEVEL UP] leaderboards: " .. tostring(problem))
	end
end
local pushTimer, farmTimer, boardTimer = 0, 0, 8
-- the slide on the playground carries you down (this cannot be stored in the file)
local slide = hub:FindFirstChild("Fun") and hub.Fun:FindFirstChild("Slide")
if slide then
	slide.AssemblyLinearVelocity = slide.CFrame.LookVector * 42
end
-- the football goes back to the middle after a goal or when it is lost
local nextLook = 0
local function football()
	if os.clock() < nextLook then
		return
	end
	nextLook = os.clock() + 0.25
	local fun = hub:FindFirstChild("Fun")
	local foot = fun and fun:FindFirstChild("FunBall", true)
	if not foot then
		return
	end
	local way = foot.Position - World.BallAt
	local goal = math.abs(way.X) > 30.5 and math.abs(way.X) < 34 and math.abs(way.Z) < 5.2 and way.Y < 5
	if goal or math.abs(way.X) > 48 or math.abs(way.Z) > 32 or way.Y < -12 then
		foot.AssemblyLinearVelocity = Vector3.zero
		foot.CFrame = CFrame.new(World.BallAt + Vector3.new(0, 4, 0))
		for _, player in if goal then Players:GetPlayers() else {} do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - World.BallAt).Magnitude < 70 then
				Remotes.Notification:FireClient(player, "GOOOAL!!!")
			end
		end
	end
end
RunService.Heartbeat:Connect(football)
RunService.Heartbeat:Connect(function(dt)
	Dungeon.Step(math.min(dt, 0.1))
	pushTimer += dt
	farmTimer += dt
	boardTimer += dt
	if boardTimer >= 10 then
		boardTimer = 0
		task.spawn(drawBoards)
	end
	if pushTimer >= 0.1 then
		pushTimer = 0
		for _, session in sessions do
			if session.Dirty then
				push(session)
			end
			if os.clock() - session.SavedAt > DataStore.AutosaveSeconds then
				session.SavedAt = os.clock()
				task.spawn(save, session, false)
				task.spawn(Leaderboards.Submit, session)
			end
		end
	end
	if farmTimer >= 1 then
		farmTimer = 0
		for _, session in sessions do
			-- farm gold goes straight to the player; the client shows it every three seconds
			local _, _, whole = Rules.Collect(session.Profile, now())
			session.Earned = (session.Earned or 0) + (whole or 0)
			session.FarmTick = (session.FarmTick or 0) + 1
			local p, t = session.Profile, now()
			p.Spin.Played += 1
			p.Counters.Seconds = (p.Counters.Seconds or p.Spin.Played) + 1
			if not session.SpinTold and Formulas.SpinWait(p, t, studio) <= 0 then
				session.SpinTold = true
				changed(session)
				notify(session, "Your Lucky Wheel spin is ready! Find the wheel in the village.")
			end
			if (t < p.Boost.Speed) ~= (session.Fast == true) then
				session.Fast = t < p.Boost.Speed
				applyStats(session)
			end
			if session.FarmTick >= 3 and session.Earned > 0 then
				Dungeon.Feedback("Farm", { Player = session.Player, Gold = session.Profile.Gold, Amount = session.Earned })
				session.FarmTick, session.Earned = 0, 0
			end
		end
	end
end)
print("[LEVEL UP] Server ready")
