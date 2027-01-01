-- lune run tests/run      (after tools/build.sh)
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local serde = require("@lune/serde")
local process = require("@lune/process")
local H = require("./harness")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local passed, failed = 0, 0
local function check(name, value, detail)
	if value then
		passed += 1
	else
		failed += 1
		print("FAIL", name, if detail == nil then "" else detail)
	end
end
local only = process.args[1] -- "server" or "client": run one half
local function section(name, fn)
	if only and (string.sub(name, 1, 6) == "client") ~= (only == "client") then
		return
	end
	local ok, err = pcall(fn)
	if not ok then
		failed += 1
		print("ERROR in " .. name, err)
	end
	print("-- " .. name .. " done")
end

local server = H.Start(H.Server("job-A"))
local RS = server.game:GetService("ReplicatedStorage")
local Services = server.game:GetService("ServerScriptService"):FindFirstChild("Services")
local Balance = server.require(RS.Shared.Config.Balance)
local Gems = server.require(RS.Shared.Config.Gems)
local Pets = server.require(RS.Shared.Config.Pets)
local Dungeons = server.require(RS.Shared.Config.Dungeons)
local F = server.require(RS.Shared.Util.Formulas)
local Rules = server.require(Services.Rules)
local Dungeon = server.require(Services.Dungeon)
local hub = server.game:GetService("Workspace"):FindFirstChild("WorldHub")

local function profileOf(player)
	H.Tick(server, 0.2)
	local last
	for _, m in H.log do
		if m[1] == "GameState" and m[2].Profile then
			last = if H.owner[m] == player or H.owner[m] == nil then m[2] else last
		end
	end
	return last
end
H.owner = {}
local latest = {}
H.onClient = function(remote, player, a)
	if remote.Name == "GameState" and player then
		latest[player.UserId] = a
	end
end
local function state(player)
	H.Tick(server, 0.2)
	return latest[player.UserId]
end
local function moveTo(player, part, offset)
	player.Character.HumanoidRootPart.CFrame = CFrame.new(part.CFrame.Position + (offset or Vector3.new(0, 2, 4)))
end
local function call(player, ...)
	H.now += 1 -- a normal player is not faster than the request limit
	return H.Call(server, player, ...)
end
local function runOf(player)
	for session, run in Dungeon.Runs do
		if session.Player.UserId == player.UserId then
			return run
		end
	end
	return nil
end
-- plays like a careful human: walk to the enemy, hit it, step out of red circles
local function fight(player, limit)
	local root = player.Character.HumanoidRootPart
	local waves = {}
	for _ = 1, limit or 4000 do
		H.Tick(server, 0.05)
		local run = runOf(player)
		if not run or run.State == "Completed" then
			return run, waves
		end
		if run.Wave > 0 then
			waves[run.Wave] = math.max(waves[run.Wave] or 0, #run.Alive)
		end
		local target = run.Alive[1]
		if target and player.Character.Humanoid.Health > 0 then
			local danger = target.Def.Count == 1 and target.HitAt
			local away = (root.CFrame.Position - target.Position) * Vector3.new(1, 0, 1)
			away = if away.Magnitude < 0.1 then Vector3.new(0, 0, 1) else away.Unit
			local goal = target.Position + away * (if danger then 24 else 7)
			if danger and (goal - run.Origin).Magnitude > 38 then
				goal = target.SlamAt + (run.Origin - target.SlamAt).Unit * 12
			end
			local step = (goal - root.CFrame.Position) * Vector3.new(1, 0, 1)
			if step.Magnitude > 0.8 then
				root.CFrame = CFrame.new(root.CFrame.Position + step.Unit * 0.8)
			end
			H.Call(server, player, "Attack")
		end
	end
	return runOf(player), waves
end

section("catalogues and formulas", function()
	check("80 gems", #Gems.List == 80)
	check("45 pets", #Pets.List == 45)
	local ids = {}
	for _, g in Gems.List do
		check("unique gem " .. g.Id, not ids[g.Id])
		ids[g.Id] = true
		local sum = 0
		for _, slot in Balance.ArmorSlots do
			sum += F.GearValue({ Kind = slot, Gem = g.Id, Plus = 0 })
		end
		local r = Balance.SetArmor[g.Rarity]
		check("set sum " .. g.Id, sum >= r[1] and sum <= r[2] and sum % 1 == 0, sum)
	end
	check("first/last damage", F.GearValue({ Kind = "Sword", Gem = "common_jade", Plus = 0 }) == 12 and F.GearValue({ Kind = "Sword", Gem = "secret_aureon_prime", Plus = 0 }) == 650)
	check("+5 = +50%", F.GearValue({ Kind = "Sword", Gem = "common_jade", Plus = 5 }) == 18)
	check("upgrade cost", F.UpgradeCost({ Kind = "Sword", Gem = "common_jade", Plus = 0 }) == 20 and F.UpgradeCost({ Kind = "Sword", Gem = "common_jade", Plus = 5 }) == nil)
	for level, want in { [1] = 100, [9] = 220, [10] = 220, [25] = 500, [40] = 1200, [60] = 2500, [80] = 5000, [99] = 8800 } do
		check("xp " .. level, F.XpForNext(level) == want, F.XpForNext(level))
	end
	check("day 1x", F.HatchProgress(0, 270) == 270)
	check("night 5x", F.HatchProgress(270, 300) == 150)
	check("offline over many nights", F.HatchProgress(100, 100 + 3000) == 4200)
	check("split = whole", math.abs(F.HatchProgress(37, 900) + F.HatchProgress(900, 5000) - F.HatchProgress(37, 5000)) < 1e-6)
	check("time going back gives nothing", F.HatchProgress(500, 400) == 0)
	local value, n = 0, 200000
	for _ = 1, n do
		value += Balance.GemValue[Gems.ById[Rules.RollGem(Dungeons.ByRank.E, math.random)].Rarity]
	end
	check("E loot near 100 gold per run", math.abs(value / n * 16 - 100) < 3, value / n * 16)
	print(string.format("   average gem value of an E run: %.1f gold (target 100)", value / n * 16))
	local p = Rules.NewProfile(0)
	Rules.AddXp(p, 1e9)
	check("level cap", p.Level == 100 and p.Points == 297 and p.Xp == 0)
end)

local anna
section("new player, tutorial from start to end", function()
	anna = H.Join(server, 101, "Anna")
	local s = state(anna)
	check("profile sent", s ~= nil and s.Profile.Gold == 0 and s.Derived.Damage == 10)
	check("own plot", hub.FarmPlots:FindFirstChild("Plot" .. s.Plot):GetAttribute("Owner") == 101)
	check("too far from portal", not call(anna, "EnterDungeon", "E"))
	moveTo(anna, hub.Portals.Portal_D.Pad)
	check("D is closed", not call(anna, "EnterDungeon", "D"))
	moveTo(anna, hub.Portals.Portal_E.Pad)
	check("enter E", call(anna, "EnterDungeon", "E"))
	check("no second entry", not call(anna, "EnterDungeon", "E"))
	check("no selling in a run", not call(anna, "SellGem", "common_jade", 1))
	local start = H.now
	local run, waves = fight(anna)
	check("run completed", run and run.State == "Completed", run and run.State)
	check("waves 6 / 3 / 1", waves[1] == 6 and waves[2] == 3 and waves[3] == 1, serde.encode("json", waves))
	print(string.format("   E run: %.0f s, health left %d", H.now - start, anna.Character.Humanoid.Health))
	s = state(anna)
	local amount = 0
	for _, n in s.Profile.Gems do
		amount += n
	end
	check("16 gems", amount == 16, amount)
	check("50 gold once", s.Profile.Gold == 50, s.Profile.Gold)
	check("100 xp = level 2, 3 points", s.Profile.Level == 2 and s.Profile.Points == 3)
	H.Tick(server, 2)
	check("no second reward", state(anna).Profile.Gold == 50)
	check("play again", call(anna, "RetryDungeon") and runOf(anna).State == "Starting" and runOf(anna) ~= run)
	check("play again only after a win", not call(anna, "RetryDungeon"))
	check("leave", call(anna, "LeaveDungeon"))
	check("back in hub", anna.Character.HumanoidRootPart.CFrame.Position.Z < 200)
	check("arena removed", #server.game:GetService("Workspace").ActiveDungeons:GetChildren() == 0)

	moveTo(anna, hub.Shops.GemSeller.Counter)
	for id, n in table.clone(state(anna).Profile.Gems) do -- try to sell everything
		call(anna, "SellGem", id, n, true)
	end
	s = state(anna)
	local commons = 0
	for id, n in s.Profile.Gems do
		commons += if Gems.ById[id].Rarity == "Common" then n else 0
	end
	check("tutorial keeps a Common gem", commons >= 1, commons)
	check("enough gold for armor + puppy", s.Profile.Gold >= 85, s.Profile.Gold)
	local gem
	for id in s.Profile.Gems do
		gem = if Gems.ById[id].Rarity == "Common" then id else gem
	end
	check("blacksmith too far", not call(anna, "Craft", "Chest", gem))
	moveTo(anna, hub.Shops.Blacksmith.Counter)
	local before = s.Profile.Gold
	check("craft", call(anna, "Craft", "Chest", gem))
	s = state(anna)
	check("craft costs 60", s.Profile.Gold == before - 60)
	local key
	for k, g in s.Profile.Gear do
		key = if g.Kind == "Chest" then k else key
	end
	check("equip", call(anna, "Equip", key))
	check("armor visible", anna.Character:FindFirstChild("Armor_Chest") and #anna.Character.Armor_Chest:GetChildren() > 0)
	check("weapon visible", anna.Character:FindFirstChild("WeaponVisual") and #anna.Character.WeaponVisual:GetChildren() > 0)
	moveTo(anna, hub.Shops.EggShop.Counter)
	H.now = math.ceil(H.now / 300) * 300 + 10 -- daytime
	check("buy puppy", call(anna, "BuyEgg", "egg_puppy"))
	check("no Mythical for sale", not call(anna, "BuyEgg", "egg_seraph"))
	local egg = next(state(anna).Profile.Eggs)
	check("not hatched yet", not call(anna, "ClaimEgg", egg))
	H.Tick(server, 6)
	check("hatched", call(anna, "ClaimEgg", egg))
	check("no double claim", not call(anna, "ClaimEgg", egg))
	local pet = next(state(anna).Profile.Pets)
	check("place", call(anna, "PlacePet", pet))
	check("not twice", not call(anna, "PlacePet", pet))
	s = state(anna)
	check("1 gold/s", s.Derived.Rate == 1)
	check("pet marker", #server.game:GetService("Workspace").FarmPets:GetChildren() == 1)
	check("skill point", call(anna, "SpendPoint", "Strength"))
	s = state(anna)
	check("tutorial done", s.Profile.Tutorial.Done, s.Profile.Tutorial.Step)
	check("rank tag", anna.Character.Head.PlayerTag.Rank.Text == "E RANK")
end)

section("cheating and wrong input", function()
	moveTo(anna, hub.Shops.GemSeller.Counter)
	local before = serde.encode("json", state(anna).Profile)
	local id = next(state(anna).Profile.Gems) or "common_jade"
	local nan = 0 / 0
	for _, bad in { -1, 0, 0.5, nan, math.huge, 1e9, "1", {}, true } do
		check("sell " .. tostring(bad), not call(anna, "SellGem", id, bad, true))
	end
	for _, args in {
		{ "SellGem", "gold", 1 }, { "SellGem", nil, nil }, { "Craft", "Gold", "common_jade" }, { "Craft", {}, {} }, { "Upgrade", "nope", 0 }, { "Equip", "g999" }, { "Equip", {} }, { "Unequip", "Weapon" },
		{ "SpendPoint", "Gold" }, { "SpendPoint", "__index" }, { "ClaimEgg", "x" }, { "PlacePet", "x" }, { "RemovePet", nil }, { "BuyFarmSlot" }, { "EnterDungeon", {} }, { "LeaveDungeon" }, { "RetryDungeon" }, { "Hack" }, { 5 }, { "Attack", 9999 },
	} do
		check("rejected " .. tostring(args[1]) .. " " .. tostring(args[2]), not call(anna, table.unpack(args)))
	end
	local now = state(anna).Profile
	check("nothing changed", now.Gold == serde.decode("json", before).Gold and now.Points == serde.decode("json", before).Points)
	local ok = 0
	for _ = 1, 100 do
		ok += if H.Call(server, anna, "Ready") then 1 else 0
	end
	check("rate limit", ok <= 26, ok)
	H.now += 10
end)

section("combat rules", function()
	moveTo(anna, hub.Portals.Portal_E.Pad)
	check("enter", call(anna, "EnterDungeon", "E"))
	H.Tick(server, 3.2)
	local run = runOf(anna)
	local target = run.Alive[1]
	local root = anna.Character.HumanoidRootPart
	root.CFrame = CFrame.new(run.Origin + Vector3.new(0, 3, 34))
	H.Call(server, anna, "Attack")
	H.Tick(server, 0.3)
	check("no hit from far away", #run.Alive == 6)
	H.Tick(server, 1)
	root.CFrame = CFrame.new(target.Position + Vector3.new(0, 3, 5))
	local swings = 0
	for _ = 1, 10 do
		swings += if H.Call(server, anna, "Attack") then 1 else 0
	end
	H.Tick(server, 0.3)
	check("cooldown: one swing counts", swings == 1, swings)
	check("one hit kills one slime", #run.Alive == 5, #run.Alive)
	-- stand still until dead
	local gemsBefore, goldBefore = 0, state(anna).Profile.Gold
	for _, n in state(anna).Profile.Gems do
		gemsBefore += n
	end
	for _ = 1, 400 do
		H.Tick(server, 1)
		if not runOf(anna) then
			break
		end
	end
	check("death ends the run", runOf(anna) == nil and anna.Character.Humanoid.Health == 0)
	local s, gems = state(anna), 0
	for _, n in s.Profile.Gems do
		gems += n
	end
	check("gems stay, no completion gold", gems == gemsBefore and s.Profile.Gold == goldBefore)
	H.Character(anna) -- respawn
	H.Tick(server, 0.3)
end)

section("farm ledger, saving, two servers", function()
	call(anna, "CollectGold")
	local gold = state(anna).Profile.Gold
	H.Tick(server, 100)
	check("collect", call(anna, "CollectGold"))
	local got = state(anna).Profile.Gold - gold
	check("about 100 gold in 100 s", got >= 99 and got <= 103, got)
	check("no second payout", not H.Call(server, anna, "CollectGold"))
	gold = state(anna).Profile.Gold

	-- a second server must not open the profile while the first one has it
	local second = H.Start(H.Server("job-B"))
	local early = second.game:GetService("Players")
	local DataStoreA = server.require(Services.DataStore)
	DataStoreA.Save(101, { Gold = 1 }, false)
	check("profile is locked", serde.decode("json", H.store.player_101).Lock.Job == "job-A")
	local DataStoreB = second.require(second.game:GetService("ServerScriptService").Services.DataStore)
	local t = H.now
	local p, reason = DataStoreB.Load(101, function()
		return H.now - t < 20
	end)
	check("second server waits", p == nil and reason == "left", reason)
	check("second server cannot write", DataStoreB.Save(101, {}, true) == false)

	H.now += 0
	H.Leave(server, anna)
	local saved = serde.decode("json", H.store.player_101)
	check("saved and released", saved.Lock == nil and saved.Profile.Gold == gold, saved.Profile.Gold)
	check("plot is free", hub.FarmPlots.Plot1:GetAttribute("Owner") == 0 and #server.game:GetService("Workspace").FarmPets:GetChildren() == 0)
	H.now += 3600
	local again = H.Join(second, 101, "Anna")
	H.Tick(second, 0.3)
	local s = latest[101]
	check("offline gold for one hour", s.Profile.Farm.Pending >= 3600 and s.Profile.Farm.Pending < 3640, s.Profile.Farm.Pending)
	H.Leave(second, again)
	again = H.Join(second, 101, "Anna")
	H.Tick(second, 0.3)
	check("rejoin does not pay twice", latest[101].Profile.Farm.Pending < 3650, latest[101].Profile.Farm.Pending)
	H.close()
	task.wait(0.05)
	check("shutdown saves and releases", serde.decode("json", H.store.player_101).Lock == nil)
	_ = early
end)

section("load errors never erase data", function()
	local before = H.store.player_101
	H.failLoads = true
	local bea = H.Join(server, 101, "Anna")
	task.wait(0.05)
	check("kicked with a reason", H.data(bea).Kicked ~= nil)
	H.failLoads = false
	H.Leave(server, bea)
	check("data untouched", H.store.player_101 == before)
	H.now += 1000
end)

section("eight players", function()
	local list, plots = {}, {}
	for i = 1, 8 do
		list[i] = H.Join(server, 200 + i, "P" .. i)
	end
	for _, p in list do
		local plot = state(p).Plot
		check("unique plot", plot and not plots[plot], plot)
		plots[plot or 0] = true
		moveTo(p, hub.Portals.Portal_E.Pad)
		check("enter", call(p, "EnterDungeon", "E"))
	end
	H.Tick(server, 4)
	local arenas = {}
	for _, p in list do
		local run = runOf(p)
		check("separate arena", not arenas[run.Slot])
		arenas[run.Slot] = true
	end
	fight(list[1])
	check("only one player cleared", state(list[1]).Profile.Gold == 50 and state(list[2]).Profile.Gold == 0)
	H.Leave(server, list[2])
	check("disconnect gives no reward", serde.decode("json", H.store.player_202).Profile.Gold == 0)
	for i, p in list do
		if i ~= 2 then
			H.Leave(server, p)
		end
	end
	check("all arenas cleaned", #server.game:GetService("Workspace").ActiveDungeons:GetChildren() == 0)
end)

section("special rules", function()
	local p = Rules.NewProfile(0)
	p.Tutorial.Done = true
	p.Gems = { secret_nullheart = 2, common_jade = 1 }
	check("Secret needs confirmation", not Rules.Craft(p, "Helmet", "secret_nullheart"))
	check("Secret set", Rules.Craft(p, "Helmet", "secret_nullheart", true) and p.Gems.secret_nullheart == 1)
	local n = 0
	for key, g in p.Gear do
		if g.Gem == "secret_nullheart" then
			n += 1
			Rules.Equip(p, key)
		end
	end
	local score, set = F.ArmorScore(p)
	check("whole set + 10% bonus", n == 4 and set == "secret_nullheart" and math.abs(score - 425 * 1.1) < 1e-6, score)
	check("reduction cap 65%", F.Reduction(1e6) == 0.65)
	check("jade needs gold", not Rules.Craft(p, "Sword", "common_jade") and p.Gems.common_jade == 1)
	p.Gold = 1000
	check("upgrade", Rules.Upgrade(p, "g1", 0) and not Rules.Upgrade(p, "g1", 0) and p.Gear.g1.Plus == 1)
	p.Gold = 300
	check("eggs queue", Rules.BuyEgg(p, "egg_puppy", 10) and Rules.BuyEgg(p, "egg_kitten", 10))
	local started, waiting = 0, 0
	for _, e in p.Eggs do
		started += if e.Start then 1 else 0
		waiting += if e.Start then 0 else 1
	end
	check("one incubator", started == 1 and waiting == 1)
	local old = Rules.Normalize({ Gold = 7, Gear = {}, Equipped = { Weapon = "gone" }, Pets = { p1 = { Pet = "pet_removed" } } }, 5)
	check("old profile is completed, not replaced", old.Gold == 7 and old.Level == 1 and old.Equipped.Weapon == nil and old.Pets.p1 ~= nil)
end)

section("client: every menu and effect", function()
	H.studio = true
	H.store = {}
	local env = H.Start(H.Server("job-C"))
	server = env
	local players = env.game:GetService("Players")
	local player = roblox.Instance.new("Player")
	player.Name = "Cleo"
	pcall(function()
		player.UserId = 303
	end)
	player.DisplayName = "Cleo"
	local pg = roblox.Instance.new("PlayerGui")
	pg.Parent = player
	player.Parent = players
	players.LocalPlayer = player
	H.client = player
	local camera = env.game:GetService("Workspace"):FindFirstChildOfClass("Camera")
	env.game:GetService("Workspace").CurrentCamera = camera
	local session = nil
	H.onClient = function(remote, who, ...)
		if remote.Name == "GameState" then
			session = ...
			latest[303] = ...
		end
		if who == nil or who == player then
			env.game:GetService("ReplicatedStorage").Remotes:FindFirstChild(remote.Name).OnClientEvent:Fire(...)
		end
	end
	players.PlayerAdded:Fire(player)
	task.wait(0.02)
	H.Character(player)
	env.run(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp:FindFirstChild("Main"), "Main")
	H.Tick(env, 0.5)
	check("client received state", session ~= nil)
	-- a rich profile, so that every kind of row is drawn
	local D = env.require(env.game:GetService("ServerScriptService").Services.Dungeon)
	local myRules = env.require(env.game:GetService("ServerScriptService").Services.Rules)
	local p = session.Profile
	p.Gold, p.Points = 1e6, 9
	for i, g in Gems.List do
		if i % 5 == 0 then
			p.Gems[g.Id] = i
		end
	end
	myRules.Craft(p, "Chest", "common_fluorite", true)
	myRules.Craft(p, "Staff", "common_aquamarine", true)
	myRules.BuyEgg(p, "egg_bunny", H.now)
	myRules.BuyEgg(p, "egg_puppy", H.now)
	p.Pets.p90, p.Pets.p91 = { Pet = "pet_lamb" }, { Pet = "pet_null_dragon" }
	H.Call(env, player, "PlacePet", "p90")
	H.Call(env, player, "PlacePet", "p91")
	H.Tick(env, 1)
	local gui = pg:FindFirstChild("LevelUpUI")
	local function press(text, under)
		for _, b in (under or gui):GetDescendants() do
			if b.ClassName == "TextButton" and b.Text == text then
				b.Activated:Fire()
				task.wait()
				return true
			end
		end
		return false
	end
	local window = gui.Root.Window
	local shots = {}
	local function shoot(name) -- optional: store the menus so they can be drawn and looked at
		if not process.args[2] then
			return
		end
		H.Tick(env, 0.3)
		local function dump(o)
			if not (o:IsA("GuiObject")) or not o.Visible then
				return nil
			end
			local n = { c = o.ClassName, n = o.Name, p = { o.Position.X.Scale, o.Position.X.Offset, o.Position.Y.Scale, o.Position.Y.Offset }, s = { o.Size.X.Scale, o.Size.X.Offset, o.Size.Y.Scale, o.Size.Y.Offset }, a = { o.AnchorPoint.X, o.AnchorPoint.Y }, bg = { o.BackgroundColor3.R, o.BackgroundColor3.G, o.BackgroundColor3.B, 1 - o.BackgroundTransparency }, z = o.ZIndex, r = o.Rotation, kids = {} }
			if o.ClassName ~= "Frame" and o.ClassName ~= "ScrollingFrame" then
				n.t, n.ts, n.tc = o.Text, o.TextSize, { o.TextColor3.R, o.TextColor3.G, o.TextColor3.B }
				n.left, n.top = o.TextXAlignment.Name == "Left", o.TextYAlignment.Name == "Top"
				n.g = o.FontFace.Family ~= "rbxasset://fonts/families/FredokaOne.json" and not string.find(o.FontFace.Family, "Fredoka")
			end
			for _, k in o:GetChildren() do
				if k.ClassName == "UICorner" then
					n.corner = { k.CornerRadius.Scale, k.CornerRadius.Offset }
				elseif k.ClassName == "UIStroke" then
					n.stroke = { k.Color.R, k.Color.G, k.Color.B, k.Thickness, if k.ApplyStrokeMode.Name == "Border" then 1 else 0 }
				elseif k.ClassName == "UIListLayout" then
					n.list = { k.FillDirection.Name, k.Padding.Offset, k.HorizontalAlignment.Name }
				else
					table.insert(n.kids, dump(k))
				end
			end
			return n
		end
		table.insert(shots, { name = name, root = dump(gui.Root) })
		require("@lune/fs").writeFile(process.args[2], serde.encode("json", shots))
	end
	shoot("hud")
	local function rows()
		local n = 0
		for _, d in window:GetDescendants() do
			n += if d.ClassName == "Frame" and d.Parent.ClassName == "ScrollingFrame" then 1 else 0
		end
		return n
	end
	check("open inventory", press("Inventory") and window.Visible)
	for _, tab in { "Gems", "Gear", "Pets", "Eggs" } do
		check("inventory " .. tab, press(tab, window) and rows() >= 2, rows())
	end
	press("Gear", window)
	shoot("inventory")
	check("shop guide", press("Shop") and rows() == 3 and press("Show way", window) and not window.Visible)
	check("skills", press("Skills (9)") and rows() == 5, rows())
	shoot("skills")
	local prompts = env.game:GetService("ProximityPromptService")
	local live = env.game:GetService("Workspace").WorldHub
	prompts.PromptTriggered:Fire(live.Shops.Blacksmith.Counter.ProximityPrompt, player)
	task.wait()
	for _, tab in { "Helmet", "Chest", "Legs", "Boots", "Sword", "Staff", "Upgrade" } do
		check("blacksmith " .. tab, press(tab, window) and rows() >= 3, rows())
	end
	press("Chest", window)
	shoot("blacksmith")
	prompts.PromptTriggered:Fire(live.Shops.GemSeller.Counter.ProximityPrompt, player)
	task.wait()
	shoot("seller")
	check("seller", rows() >= 10, rows())
	prompts.PromptTriggered:Fire(live.Shops.EggShop.Counter.ProximityPrompt, player)
	task.wait()
	check("egg shop", rows() == 8, rows())
	shoot("eggs")
	check("close", press("X") and not window.Visible)
	-- buy through the real button
	player.Character.HumanoidRootPart.CFrame = CFrame.new(live.Shops.EggShop.Counter.CFrame.Position + Vector3.new(4, 2, 0))
	prompts.PromptTriggered:Fire(live.Shops.EggShop.Counter.ProximityPrompt, player)
	task.wait()
	local goldBefore = p.Gold
	press("35 gold", window)
	H.Tick(env, 0.3)
	for _, b in gui.Root:GetChildren() do
		if b.ClassName == "TextButton" and string.find(b.Text, "^2  Staff") then
			b.Activated:Fire()
		end
	end
	H.Tick(env, 0.3)
	check("hotbar equips the staff", p.Gear[p.Equipped.Weapon].Kind == "Staff")
	check("button buys a Kitten Egg", p.Gold == goldBefore - 35, goldBefore - p.Gold)
	-- dungeon with visuals
	player.Character.HumanoidRootPart.CFrame = CFrame.new(live.Portals.Portal_E.Pad.CFrame.Position + Vector3.new(0, 2, 3))
	prompts.PromptTriggered:Fire(live.Portals.Portal_E.Pad.ProximityPrompt, player)
	task.wait()
	shoot("question")
	check("portal question", press("Enter"))
	H.Tick(env, 4)
	shoot("fight")
	check("in dungeon", next(D.Runs) ~= nil)
	local known = {}
	local function syncArena()
		for e, info in table.clone(known) do -- changed or removed since the last look
			if e.Parent == nil then
				known[e] = nil
				info.Enemies.ChildRemoved:Fire(e)
			else
				for _, name in { "Health", "State" } do
					if e:GetAttribute(name) ~= info[name] then
						info[name] = e:GetAttribute(name)
						e:GetAttributeChangedSignal(name):Fire()
					end
				end
			end
		end
		-- the stand-in engine has no ChildAdded, so announce arenas and enemies by hand
		local active = env.game:GetService("Workspace").ActiveDungeons
		for _, arena in active:GetChildren() do
			if not arena:GetAttribute("seen") then
				arena:SetAttribute("seen", true)
				active.ChildAdded:Fire(arena)
			end
			for _, e in arena.Enemies:GetChildren() do
				if not e:GetAttribute("seen") then
					e:SetAttribute("seen", true)
					known[e] = { Enemies = H.data(arena.Enemies) }
					arena.Enemies.ChildAdded:Fire(e)
				end
			end
		end
	end
	for _, marker in env.game:GetService("Workspace").FarmPets:GetChildren() do
		env.game:GetService("Workspace").FarmPets.ChildAdded:Fire(marker)
	end
	local _, run = next(D.Runs)
	local root = player.Character.HumanoidRootPart
	player.Character.Humanoid.MaxHealth = 1e6
	player.Character.Humanoid.Health = 1e6
	for i = 1, 3000 do
		H.Tick(env, 0.1)
		if i % 3 == 0 then
			syncArena()
			env.game:GetService("RunService").RenderStepped:Fire(0.016)
			env.game:GetService("RunService").PreSimulation:Fire(0.016)
		end
		if run.State == "Completed" then
			break
		end
		if run.Alive[1] then
			root.CFrame = CFrame.new(run.Alive[1].Position + Vector3.new(0, 2, 5))
			H.Call(env, player, "Attack")
		end
	end
	check("cleared with client running", run.State == "Completed", run.State)
	check("enemy models were built", #env.game:GetService("Workspace").ClientVisuals:GetChildren() > 2)
	H.Tick(env, 0.5)
	shoot("result")
	check("result screen", press("Return to the hub"))
	H.Tick(env, 0.5)
	check("back", next(D.Runs) == nil)
end)

print(string.format("\n%d checks passed, %d failed", passed, failed))
process.exit(if failed == 0 then 0 else 1)
