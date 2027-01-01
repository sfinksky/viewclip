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
local World = require(Services.World)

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

local function notify(session, message)
	Remotes.Notification:FireClient(session.Player, message)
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
			marker:SetAttribute("Owner", session.Player.UserId)
			marker.Parent = farmPets
		end
	end
end
local function freePlot(session)
	local plot = plotModel(session)
	if plot then
		plot:SetAttribute("Owner", 0)
		setSign(plot, `Free Farm {session.Plot}`)
		plot.GoldChest.Gold.Label.Text = ""
	end
	clearPets(session.Player.UserId)
end

-------------------------------------------------------------- character
local function teleport(session, cf)
	local character = session.Player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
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
	humanoid.WalkSpeed = 16 * (1 + Formulas.AgilityBonus(session.Profile))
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
		gui.Size = UDim2.fromScale(6, 2.1)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		gui.MaxDistance = 70
		for i, name in { "Rank", "Who", "Level" } do
			local label = Instance.new("TextLabel")
			label.Name = name
			label.Size = UDim2.fromScale(1, 0.33)
			label.Position = UDim2.fromScale(0, (i - 1) * 0.33)
			label.BackgroundTransparency = 1
			label.TextScaled = true
			label.Font = Enum.Font.FredokaOne
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.2
			label.Parent = gui
		end
		gui.Parent = head
	end
	local rank = session.Profile.Progress.HighestRank
	gui.Rank.Text = rankText(session.Profile)
	gui.Rank.TextColor3 = Dungeons.ByRank[if rank == "" then "E" else rank].Color
	gui.Who.Text = session.Player.DisplayName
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
		SaveOff = DataStore.Memory,
	})
	applyStats(session)
	updateTag(session)
end
local function changed(session)
	session.Dirty = true
end
Dungeon.Changed = changed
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
		if Dungeon.Runs[session] and Dungeon.Runs[session].State ~= "Completed" and action == Rules.Unequip then
			return false, E.InRun
		end
		local ok, message = action(session.Profile, key)
		if ok then
			dress(session)
		end
		return ok, message
	end
end

local Actions = {
	Attack = Dungeon.Attack,
	EnterDungeon = function(session, rank)
		local portal = type(rank) == "string" and hub.Portals:FindFirstChild("Portal_" .. rank)
		if not portal then
			return false, E.Invalid
		elseif not near(session, portal.Pad) then
			return false, E.TooFar
		end
		return Dungeon.Enter(session, rank)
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
		return Rules.ClaimEgg(session.Profile, key, now())
	end,
	PlacePet = farmChange(Rules.PlacePet),
	RemovePet = farmChange(Rules.RemovePet),
	BuyFarmSlot = function(session)
		return Rules.BuyFarmSlot(session.Profile)
	end,
	CollectGold = function(session)
		return Rules.Collect(session.Profile, now())
	end,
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
	local ok, message = handler(session, ...)
	if ok and action ~= "Attack" then
		changed(session)
	end
	return ok, message
end

-------------------------------------------------------------- players
local leaving = {}

local function save(session, release)
	-- one save at a time per player, so an old autosave can never finish after the last one
	while session.Saving do
		task.wait(0.1)
	end
	if session.Released then
		return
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
	local before = profile.Farm.Pending
	Rules.Accrue(profile, now())
	local session = { Player = player, Profile = profile, Tokens = 25, TokenTime = os.clock(), Dirty = true, SavedAt = os.clock() }
	sessions[player] = session
	assignPlot(session)
	showPets(session)
	player.CharacterAdded:Connect(function(character)
		onCharacter(session, character)
	end)
	if player.Character then
		task.spawn(onCharacter, session, player.Character)
	end
	local earned = math.floor(profile.Farm.Pending - before)
	if earned >= 1 then
		notify(session, `Welcome back! Your pets earned {Formulas.Comma(earned)} gold. Collect it at your farm.`)
	end
end

local function onLeave(player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	leaving[session] = true
	Dungeon.Disconnected(session)
	freePlot(session)
	save(session, true)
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

local pushTimer, farmTimer = 0, 0
RunService.Heartbeat:Connect(function(dt)
	Dungeon.Step(math.min(dt, 0.1))
	pushTimer += dt
	farmTimer += dt
	if pushTimer >= 0.1 then
		pushTimer = 0
		for _, session in sessions do
			if session.Dirty then
				push(session)
			end
			if os.clock() - session.SavedAt > DataStore.AutosaveSeconds then
				session.SavedAt = os.clock()
				task.spawn(save, session, false)
			end
		end
	end
	if farmTimer >= 1 then
		farmTimer = 0
		for _, session in sessions do
			local plot = plotModel(session)
			if plot then
				local farm = session.Profile.Farm
				local rate = Rules.GoldPerSecond(session.Profile)
				local pending = farm.Pending + rate * math.max(0, now() - farm.LastAccrual)
				plot.GoldChest.Gold.Label.Text = if rate > 0 or pending >= 1 then `{Formulas.Comma(pending)} gold  (+{rate}/s)` else ""
			end
		end
	end
end)
print("[LEVEL UP] Server ready")
