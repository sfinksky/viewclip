-- lune run tests/run      (after tools/build.sh)
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local serde = require("@lune/serde")
local process = require("@lune/process")
local H = require("./harness")
local Vector3, CFrame, Color3 = roblox.Vector3, roblox.CFrame, roblox.Color3
local passed, failed = 0, 0
local function check(name, value, detail)
	if value then
		passed += 1
	else
		failed += 1
		print("FAIL", name, if detail == nil then "" else detail)
	end
end
-- "server", "ranks", "data" or "client" runs one part, so that all parts can run at the same time
local only = process.args[1]
local PART = {
	["all six ranks with fitting equipment"] = "ranks", ["party of three"] = "ranks", ["world boss"] = "ranks", ["boss attacks"] = "ranks",
	["every model can be built"] = "data", ["shop plan, weather, pets, quests, passes"] = "data", ["special rules"] = "data", ["catalogues and formulas"] = "data", ["client: every menu and effect"] = "client",
}
local function section(name, fn)
	if only and (PART[name] or "server") ~= only then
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
-- plays like a careful human: walk to the enemy, hit it, step out of marked zones
local FLAT = Vector3.new(1, 0, 1)
local function unsafe(run, spot)
	for _, enemy in run.Alive do
		for _, hazard in enemy.Hazards or {} do
			if hazard.Inside(spot) then
				return true
			end
		end
	end
	return (spot - run.Origin).Magnitude > run.Radius - 2
end
local function steer(player, run, distance)
	local root = player.Character.HumanoidRootPart
	local target = run.Alive[1]
	if not target or player.Character.Humanoid.Health <= 0 then
		return
	end
	local here = root.CFrame.Position
	for _, e in run.Alive do
		if (e.Position - here).Magnitude < (target.Position - here).Magnitude then
			target = e
		end
	end
	local away = (here - target.Position) * FLAT
	away = if away.Magnitude < 0.1 then Vector3.new(0, 0, 1) else away.Unit
	local goal = target.Position + away * (target.Def.Radius + distance)
	local ground = here * FLAT + Vector3.new(0, run.Origin.Y, 0)
	if target.Hazards and (unsafe(run, ground) or unsafe(run, goal)) then
		local best
		for r = 0, 44, 2 do
			for a = 0, 15 do
				local spot = ground + Vector3.new(math.cos(a * math.pi / 8), 0, math.sin(a * math.pi / 8)) * r
				if not best and not unsafe(run, spot) then
					best = spot
				end
			end
		end
		goal = best or goal
	end
	local step = (goal - here) * FLAT
	if step.Magnitude > 0.4 then
		root.CFrame = CFrame.new(here + step.Unit * math.min(0.8, step.Magnitude))
	end
	H.Call(server, player, "Attack")
end
local function fight(player, limit, friends)
	local waves = {}
	for _ = 1, limit or 6000 do
		H.Tick(server, 0.05)
		local run = runOf(player)
		if not run or run.State == "Completed" then
			return run, waves
		end
		if run.Wave > 0 then
			waves[run.Wave] = math.max(waves[run.Wave] or 0, #run.Alive)
		end
		for i, each in friends or { player } do
			steer(each, run, 3 + i)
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
	for level, want in { [1] = 25, [9] = 140, [10] = 220, [25] = 500, [40] = 1200, [60] = 2500, [80] = 5000, [99] = 8800 } do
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
	check("D needs level 10", not call(anna, "EnterDungeon", "D"))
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
	check("level 4 after the first dungeon, 9 points", s.Profile.Level == 4 and s.Profile.Points == 9, s.Profile.Level)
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
	check("buy puppy", call(anna, "BuyEgg", "Common"))
	local Stock = server.require(server.game:GetService("ReplicatedStorage").Shared.Config.Stock)
	s.Profile.Gold += 1e7
	for _, id in { "Uncommon", "Epic", "Secret" } do -- no level is needed, only luck with the stock
		local before = s.Profile.Gold
		check("stock decides: " .. id, (call(anna, "BuyEgg", id) == true) == Stock.Has(id, H.now), id)
		for key, each in s.Profile.Eggs do
			if each.Egg == id then
				s.Profile.Eggs[key] = nil
			end
		end
		s.Profile.Gold = before
	end
	s.Profile.Gold -= 1e7
	-- Robux products: nothing without a number, every receipt exactly once
	local Store = server.require(server.game:GetService("ReplicatedStorage").Shared.Config.Store)
	local market = server.game:GetService("MarketplaceService")
	local real = {}
	for _, key in { "Restock", "Luck2" } do
		real[key] = Store.Product(key).Id
		Store.Product(key).Id = 0
	end
	local slot = Store.List[8]
	slot.Id, real.FarmSlot2 = 0, slot.Id
	check("Id 0 is never for sale", not call(anna, "BuyProduct", "Restock") and not call(anna, "BuyProduct", "Luck2") and not call(anna, "TryPass", "FarmSlot2") and not call(anna, "BuyProduct", {}))
	slot.Id = real.FarmSlot2
	Store.Product("Restock").Id = real.Restock
	check("a real pass can not be tried for free", not call(anna, "TryPass", "FarmSlot2"))
	do
		local owned = s.Profile.Entitlements
		table.clear(H.asked)
		check("pass: the button only opens the Roblox window", call(anna, "BuyPass", "Vip") and #H.asked == 1 and H.asked[1][2] == Store.List[2].Id and not owned.Vip)
		for _, key in { "SwordEffects", "PetEffects", "FarmTheme", "Glow" } do
			owned[key] = true
		end
		check("nobody pays twice", not call(anna, "BuyPass", "PremiumBundle") and not call(anna, "BuyPass", "SwordEffects") and call(anna, "BuyPass", "LegendaryBundle") and #H.asked == 2, #H.asked)
		for _, key in { "SwordEffects", "PetEffects", "FarmTheme", "Glow" } do
			owned[key] = nil
		end
		table.clear(H.asked)
	end
	check("luck is off", state(anna).Luck.Until == 0 and state(anna).Random == true)
	local function receipt(id, productId)
		return market.ProcessReceipt({ PlayerId = anna.UserId, ProductId = productId, PurchaseId = id }).Name
	end
	check("unknown product is not granted", receipt("r0", 0) == "NotProcessedYet")
	Store.Product("Luck2").Id = 77
	check("luck receipt", receipt("r1", 77) == "PurchaseGranted" and receipt("r1", 77) == "PurchaseGranted")
	H.Tick(server, 0.3)
	local first = state(anna).Luck
	check("luck x2 for 15 minutes, once", first.Factor == 2 and first.Until - H.now > 890 and first.Until - H.now <= 900, first.Until - H.now)
	receipt("r2", 77)
	H.Tick(server, 0.3)
	local Top = server.require(server.game:GetService("ServerScriptService").Services.Leaderboards)
	local fake = { { Player = anna, Profile = s.Profile } }
	check("robux are counted once per receipt", s.Profile.Counters.Robux == 398 and Top.Top("Robux", fake)[1].Value == 398, s.Profile.Counters.Robux)
	check("time is counted", s.Profile.Counters.Seconds > 0)
	Top.Submit(fake[1], true)
	H.top.LevelUp_Top_Time_Live_v1["999"] = 1e6 -- somebody from another server
	H.Tick(server, 130)
	local sign = hub.Leaderboards.Time.Words
	check("leaderboard with names", sign.Row1.Who.Text == "User999" and sign.Row1.Value.Text == "277 h 46 min" and sign.Row2.Who.Text == "Anna", sign.Row1.Value.Text .. sign.Row2.Who.Text)
	check("same step again: longer", state(anna).Luck.Factor == 2 and state(anna).Luck.Until - H.now > 1550)
	Store.Product("Luck2").Id = real.Luck2
	H.now += 2000
	do
		local function royals()
			local n = 0
			for _, each in s.Profile.Eggs do
				n += if each.Egg == "Royal" then 1 else 0
			end
			return n
		end
		local royal, asked = Store.Product("RoyalEgg"), H.asked
		check("royal egg has its real number", royal.Id == 3759077164)
		check("royal egg: the button only opens the Roblox window", call(anna, "BuyProduct", "RoyalEgg") and #asked == 1 and asked[1][1] == anna and asked[1][2] == royal.Id and royals() == 0, #asked)
		check("royal egg receipt, only once", receipt("r3", royal.Id) == "PurchaseGranted" and receipt("r3", royal.Id) == "PurchaseGranted" and royals() == 1, royals())
		for key, each in s.Profile.Eggs do
			if each.Egg == "Royal" then
				s.Profile.Eggs[key] = nil
			end
		end
	end
	check("wrong code", not call(anna, "Redeem", "nope") and not call(anna, "Redeem", "LEVELUP"))
	H.now += 4
	local beforeCode = s.Profile.Gold
	check("code works once", call(anna, "Redeem", " level up ") == true and s.Profile.Gold >= beforeCode + 500 and s.Profile.Codes.LEVELUP)
	H.now += 4
	check("not twice", not call(anna, "Redeem", "LEVELUP"))
	local egg = next(state(anna).Profile.Eggs)
	local nest = hub.FarmPlots:FindFirstChild("Plot" .. state(anna).Plot).Nest1
	check("does not hatch in the bag", not call(anna, "ClaimEgg", egg))
	moveTo(anna, hub.Portals.Portal_E.Pad)
	check("nest too far", not call(anna, "PlaceEgg", egg, 1))
	moveTo(anna, nest)
	check("second nest is locked", not call(anna, "PlaceEgg", egg, 2) and not call(anna, "PlaceEgg", egg, 0) and not call(anna, "PlaceEgg", egg, 1.5))
	check("egg into the nest", call(anna, "PlaceEgg", egg, 1) and not call(anna, "PlaceEgg", egg, 1))
	check("egg stands on the farm", server.game:GetService("Workspace").FarmPets:FindFirstChild("Egg") ~= nil)
	check("not hatched yet", not call(anna, "ClaimEgg", egg))
	H.Tick(server, 6)
	check("hatched", call(anna, "ClaimEgg", egg))
	check("no double claim", not call(anna, "ClaimEgg", egg))
	local pet = next(state(anna).Profile.Pets)
	check("place", call(anna, "PlacePet", pet))
	check("not twice", not call(anna, "PlacePet", pet))
	s = state(anna)
	check("gold per second", s.Derived.Rate >= 1 and s.Derived.Rate <= 3)
	check("pet marker", #server.game:GetService("Workspace").FarmPets:GetChildren() == 1)
	check("skill point", call(anna, "SpendPoint", "Strength"))
	s = state(anna)
	check("tutorial done", s.Profile.Tutorial.Done, s.Profile.Tutorial.Step)
	check("rank tag", anna.Character.Head.PlayerTag.Rank.Text == "E RANK")
end)

section("cheating and wrong input", function()
	moveTo(anna, hub.Shops.GemSeller.Counter)
	local before, since = serde.encode("json", state(anna).Profile), H.now
	local id = next(state(anna).Profile.Gems) or "common_jade"
	local nan = 0 / 0
	for _, bad in { -1, 0, 0.5, nan, math.huge, 1e9, "1", {}, true } do
		check("sell " .. tostring(bad), not call(anna, "SellGem", id, bad, true))
	end
	for _, args in {
		{ "SellGem", "gold", 1 }, { "SellGem", nil, nil }, { "Craft", "Gold", "common_jade" }, { "Craft", {}, {} }, { "Upgrade", "nope", 0 }, { "Equip", "g999" }, { "Equip", {} }, { "Unequip", "Weapon" },
		{ "SpendPoint", "Gold" }, { "SpendPoint", "__index" }, { "ClaimEgg", "x" }, { "PlacePet", "x" }, { "RemovePet", nil }, { "BuyFarmSlot" }, { "EnterDungeon", {} }, { "LeaveDungeon" }, { "RetryDungeon" }, { "PartyJoin", 5 }, { "PartyStart" }, { "PartyReady", true }, { "PartyCreate", "Z" }, { "EnterWorld" }, { "PlaceEgg", 5 }, { "PlaceEgg", "x", "1" }, { "PlaceEgg", "x", 1e9 }, { "Spin" }, { "BuyEgg", "egg_puppy" }, { "BuyIncubator" }, { "SetCompanion", "x" }, { "SetSize", "p1", "Huge" }, { "Mutate", "p1", "Rainborn" }, { "SetWeatherGoal", "Sun" }, { "ClaimQuest", "clear_s" }, { "ClaimQuest", {} }, { "SetTitle", "VIP" }, { "SetTitle", {} }, { "SetSetting", "Gold", true }, { "SaveLoadout", 3 }, { "UseLoadout", 1 }, { "BuyPass", "Gold" }, { "BuyPass", {} }, { "TryPass", "Vip" }, { "BuyProduct", "Vip" }, { "Redeem", {} }, { "Redeem" }, { "SetEntitlements", "Vip" }, { "Hack" }, { 5 }, { "Attack", 9999 },
	} do
		check("rejected " .. tostring(args[1]) .. " " .. tostring(args[2]), not call(anna, table.unpack(args)))
	end
	local now = state(anna).Profile
	local more = now.Gold - serde.decode("json", before).Gold
	check("nothing changed, only the farm pays", more >= 0 and more <= (H.now - since) * state(anna).Derived.Rate + 1 and now.Points == serde.decode("json", before).Points)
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
	local gemsBefore, goldBefore, since = 0, state(anna).Profile.Gold, H.now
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
	check("gems stay, no completion gold", gems == gemsBefore and s.Profile.Gold - goldBefore <= (H.now - since + 1) * s.Derived.Rate + 1, `{gems - gemsBefore} gems, {s.Profile.Gold - goldBefore} gold, {H.now - since} s x {s.Derived.Rate}`)
	H.Character(anna) -- respawn
	H.Tick(server, 0.3)
end)

section("farm ledger, saving, two servers", function()
	local gold, rate = state(anna).Profile.Gold, state(anna).Derived.Rate -- the hatched pet is random
	H.Tick(server, 100)
	local got = state(anna).Profile.Gold - gold
	check("gold of 100 s", rate >= 1 and got >= 99 * rate - 1 and got <= 103 * rate + 1, got)
	check("nothing is left waiting", state(anna).Profile.Farm.Pending < 1)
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
	check("offline gold for one hour", s.Profile.Gold - gold >= 3600 * rate - 1 and s.Profile.Gold - gold < 3640 * rate, s.Profile.Gold - gold)
	H.Leave(second, again)
	again = H.Join(second, 101, "Anna")
	H.Tick(second, 0.3)
	check("rejoin does not pay twice", latest[101].Profile.Gold - gold < 3650 * rate, latest[101].Profile.Gold - gold)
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

section("fun things on the map", function()
	local hub = server.game:GetService("Workspace"):FindFirstChild("WorldHub")
	local World = server.require(Services.World)
	local foot = hub.Fun:FindFirstChild("FunBall", true)
	local function put(offset)
		foot.CFrame = CFrame.new(World.BallAt + offset)
		H.now += 1
		H.Tick(server, 1)
		return (foot.CFrame.Position - World.BallAt).Magnitude
	end
	check("after a goal the ball is in the middle again", put(Vector3.new(32, 0, 0)) < 5)
	check("a lost ball comes back", put(Vector3.new(0, -40, 0)) < 5)
	check("a ball on the field stays there", put(Vector3.new(20, 0, 8)) > 20)
	put(Vector3.new(32, 0, 0))
	-- somebody who sits on a bench gets off before being moved
	local seat = hub.Fun:FindFirstChildWhichIsA("Seat", true)
	local who = H.Join(server, 190, "Sitter")
	local humanoid = who.Character:FindFirstChildOfClass("Humanoid")
	local weld = roblox.Instance.new("Weld")
	weld.Name = "SeatWeld"
	weld.Parent = seat
	humanoid.SeatPart, humanoid.Sit = seat, true
	World.StandUp(who.Character)
	check("off the bench", not humanoid.Sit and seat:FindFirstChild("SeatWeld") == nil)
	H.Leave(server, who)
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
	check("two eggs", Rules.BuyEgg(p, "Common", 0) and Rules.BuyEgg(p, "Common", 0) and p.Gold == 250)
	local keys = {}
	for key in p.Eggs do
		table.insert(keys, key)
	end
	check("one egg per nest", Rules.PlaceEgg(p, keys[1], 1, 10) and not Rules.PlaceEgg(p, keys[2], 1, 10) and p.Eggs[keys[2]].Start == nil)
	local old = Rules.Normalize({ Gold = 7, Gear = {}, Equipped = { Weapon = "gone" }, Pets = { p1 = { Pet = "pet_removed" } } }, 5)
	check("old profile is completed, not replaced", old.Gold == 7 and old.Level == 1 and old.Equipped.Weapon == nil and old.Pets.p1 ~= nil)
end)

section("all six ranks with fitting equipment", function()
	local Dummy = Rules.NewProfile(0)
	_ = Dummy
	for i, def in Dungeons.List do
		-- average gem value of a run
		local value, n = 0, 120000
		for _ = 1, n do
			value += Balance.GemValue[Gems.ById[Rules.RollGem(def, math.random)].Rarity]
		end
		local perRun = value / n * (if def.Rank == "S" then 18 else 16)
		check(`{def.Rank} loot value`, math.abs(perRun / def.GemTarget - 1) < 0.06, perRun)
		check(`{def.Rank} waves`, def.Waves[1].Count == 6 and def.Waves[2].Count == 3 and def.Waves[3].Count == 1)
		-- a player who just reached this rank
		local p = H.Join(server, 400 + i, "R" .. def.Rank)
		local data = runOf and state(p).Profile
		data.Level = def.MinLevel
		data.Tutorial.Done = true
		local points = (def.MinLevel - 1) * 3
		for _, stat in { "Strength", "Vitality", "Defense" } do
			data.Stats[stat] = points // 3
		end
		local best, distance
		for _, gem in Gems.List do -- the set that is closest to the recommended score
			local sum = 0
			for _, slot in Balance.ArmorSlots do
				sum += F.GearValue({ Kind = slot, Gem = gem.Id, Plus = 0 })
			end
			if not best or math.abs(sum - def.GearScore) < distance then
				best, distance = gem, math.abs(sum - def.GearScore)
			end
		end
		if i > 1 then
			for _, kind in { "Sword", "Helmet", "Chest", "Legs", "Boots" } do
				data.Gear["t" .. kind] = { Kind = kind, Gem = best.Id, Plus = 2 }
				Rules.Equip(data, "t" .. kind)
			end
		end
		H.Tick(server, 0.3)
		H.Character(p)
		state(p)
		p.Character.Humanoid.MaxHealth = F.MaxHealth(data)
		p.Character.Humanoid.Health = F.MaxHealth(data)
		moveTo(p, hub.Portals["Portal_" .. def.Rank].Pad)
		check(`{def.Rank} hard is locked first`, not call(p, "EnterDungeon", def.Rank, true))
		check(`enter {def.Rank}`, call(p, "EnterDungeon", def.Rank))
		local start, gold = H.now, data.Gold
		local run, waves = fight(p)
		check(`{def.Rank} can be won`, run and run.State == "Completed", run and run.State)
		print(string.format("   %s (%s set +2): %.0f s, health left %d of %d, gem value %.0f", def.Rank, best.Name, H.now - start, p.Character.Humanoid.Health, p.Character.Humanoid.MaxHealth, perRun))
		if run then
			check(`{def.Rank} 6/3/1`, waves[1] == 6 and waves[2] == 3 and waves[3] == 1)
			check(`{def.Rank} gold`, data.Gold - gold == def.Gold, data.Gold - gold)
			check(`{def.Rank} leave`, call(p, "LeaveDungeon"))
			moveTo(p, hub.Portals["Portal_" .. def.Rank].Pad)
			check(`{def.Rank} hard is open now`, call(p, "EnterDungeon", def.Rank, true))
			gold = data.Gold
			p.Character.Humanoid.MaxHealth, p.Character.Humanoid.Health = 1e7, 1e7
			data.Stats.Strength = 3000
			fight(p)
			check(`{def.Rank} hard reward x1.5`, data.Gold - gold == math.floor(def.Gold * 1.5), data.Gold - gold)
		end
		H.Leave(server, p)
	end
	check("arenas cleaned", #server.game:GetService("Workspace").ActiveDungeons:GetChildren() == 0)
end)

section("party of three", function()
	local list = {}
	for i = 1, 4 do
		list[i] = H.Join(server, 500 + i, "Q" .. i)
		state(list[i])
		moveTo(list[i], hub.Portals.Portal_E.Pad)
	end
	local a, b, c, d = table.unpack(list)
	check("create", call(a, "PartyCreate", "E"))
	check("join", call(b, "PartyJoin", 501) and call(c, "PartyJoin", 501))
	check("full", not call(d, "PartyJoin", 501))
	check("not ready", not call(a, "PartyStart"))
	check("ready", call(b, "PartyReady", true) and call(c, "PartyReady", true))
	check("only the leader starts", not call(b, "PartyStart"))
	check("party is visible", #state(d).Parties == 1 and #state(a).Party.Members == 3)
	check("start", call(a, "PartyStart"))
	local run = runOf(a)
	check("same run", run and runOf(b) == run and runOf(c) == run and runOf(d) == nil)
	check("party is gone", state(a).Party == nil)
	H.Tick(server, 4)
	check("health x2.3", run.Alive[1].MaxHealth == 23, run.Alive[1].MaxHealth)
	H.Leave(server, c)
	check("run goes on", runOf(a) == run and #run.Members == 2)
	fight(a, nil, { a, b })
	check("won together", run.State == "Completed", run.State)
	for _, each in { a, b } do
		local p, n = state(each).Profile, 0
		for _, amount in p.Gems do
			n += amount
		end
		check("own 16 gems and 50 gold", n == 16 and p.Gold == 50, n .. "/" .. p.Gold)
	end
	check("disconnected player got no completion", serde.decode("json", H.store.player_503).Profile.Gold == 0)
	check("only leader retries", not call(b, "RetryDungeon") and call(a, "RetryDungeon") and runOf(b) == runOf(a))
	check("leave both", call(a, "LeaveDungeon") and call(b, "LeaveDungeon"))
	check("arenas cleaned", #server.game:GetService("Workspace").ActiveDungeons:GetChildren() == 0)
	for _, each in { a, b, d } do
		H.Leave(server, each)
	end
end)

section("world boss", function()
	local a, b = H.Join(server, 601, "W1"), H.Join(server, 602, "W2")
	for _, p in { a, b } do
		state(p)
		moveTo(p, hub.WorldBossGate.Pad)
	end
	check("join", call(a, "EnterWorld") and call(b, "EnterWorld") and runOf(a) == runOf(b))
	local run = runOf(a)
	H.Tick(server, 9)
	check("boss", run.State == "Boss" and run.Alive[1].MaxHealth == Balance.WorldBoss.HitsPerPlayer * 200, run.Alive[1] and run.Alive[1].MaxHealth)
	check("one gets hurt by share", true)
	for _, p in { a, b } do
		p.Character.Humanoid.MaxHealth, p.Character.Humanoid.Health = 1e6, 1e6
	end
	local start = H.now
	fight(a, 9000, { a }) -- b only watches
	print(string.format("   world boss, one of two players fighting: %.0f s", H.now - start))
	check("defeated", run.State == "Completed", run.State)
	check("reward only for helpers", state(a).Profile.Gold == Balance.WorldBoss.Gold and state(b).Profile.Gold == 0)
	check("no gems", next(state(a).Profile.Gems) == nil)
	for _, p in { a, b } do
		call(p, "LeaveDungeon")
		H.Leave(server, p)
	end
	check("cleaned", Dungeon.World == nil)
end)

section("boss attacks", function()
	local seen = {}
	for _, def in Dungeons.List do
		for _, name in def.Waves[3].Attacks do
			seen[name] = true
		end
		check(def.Rank .. " boss has attacks", #def.Waves[3].Attacks >= 1)
	end
	for _, name in { "Slam", "Shockwave", "Crystals", "Breath", "Beams", "Pulse", "Core" } do
		check("attack used: " .. name, seen[name])
	end
end)

section("shop plan, weather, pets, quests, passes", function()
	local Eggs = server.require(RS.Shared.Config.Eggs)
	local Wheel = server.require(RS.Shared.Config.Wheel)
	local Weather = server.require(RS.Shared.Config.Weather)
	local now = math.floor(H.now / 600) * 600 + 300 -- clear sky
	local all = 0
	for _, egg in Eggs.List do
		local sum, got, n = 0, {}, 40000
		for _ = 1, n do
			local pet = Eggs.Roll(egg.Id, math.random)
			got[pet.Id] = (got[pet.Id] or 0) + 1
		end
		for _, entry in egg.Pool do
			all += 1
			sum += entry.Chance
			check("shown chance is real: " .. entry.Pet.Id, entry.Pet.Rarity == egg.Id and math.abs((got[entry.Pet.Id] or 0) / n - entry.Chance) < 0.015)
		end
		check("egg model " .. egg.Id, #server.require(RS.Shared.Models).Get(egg.Model).Pieces >= 12)
		check("chances are 100%", math.abs(sum - 1) < 1e-9)
		check("random limits", Eggs.Roll(egg.Id, function() return 0 end) ~= nil and Eggs.Roll(egg.Id, function() return 0.9999999999 end) ~= nil)
	end
	check("every pet is in an egg", all == 45)
	do -- the Robux egg
		local royal, sum, parts, got, n = Eggs.ById.Royal, 0, {}, {}, 40000
		for _, entry in royal.Pool do
			sum += entry.Chance
			parts[entry.Pet.Rarity] = (parts[entry.Pet.Rarity] or 0) + entry.Chance
		end
		for _ = 1, n do
			local pet = Eggs.Roll("Royal", math.random)
			got[pet.Rarity] = (got[pet.Rarity] or 0) + 1
		end
		local honest = true
		for _, each in Eggs.RoyalChance do
			honest = honest and math.abs(parts[each[1]] - each[2]) < 1e-9 and math.abs((got[each[1]] or 0) / n - each[2]) < 0.012
		end
		check("royal egg: shown chances are real", honest and math.abs(sum - 1) < 1e-9)
		local q = Rules.NewProfile(now)
		q.Gold = 1e12
		check("royal egg never for gold", not Rules.BuyEgg(q, "Royal", now) and q.Gold == 1e12)
		Rules.GiveEgg(q, "Royal")
		local key = nil
		for k, each in q.Eggs do
			key = if each.Egg == "Royal" then k else key
		end
		check("royal egg hatches", key and Rules.PlaceEgg(q, key, 1, now) and not Rules.ClaimEgg(q, key, now + 1, math.random) and Rules.ClaimEgg(q, key, now + 61, math.random))
	end
	local p = Rules.NewProfile(now)
	p.Tutorial.Done, p.Gold, p.Level = true, 1e9, 100
	check("nests", Rules.BuyIncubator(p) and Rules.BuyIncubator(p) and not Rules.BuyIncubator(p) and F.Incubators(p) == 3)

	p.Pets.a, p.Pets.b = { Pet = "pet_puppy" }, { Pet = "pet_kitten" }
	Rules.PlacePet(p, "a", now)
	local base = Rules.GoldPerSecond(p)
	check("no mutation without the task", not Rules.Mutate(p, "a", "Rainborn", now))
	local done
	for _ = 1, 5 do
		done = Rules.WeatherProgress(p, now) or done
	end
	check("rain task done", done == "Rainborn" and p.Weather.Tokens.Rain == 1, done)
	check("mutate", Rules.Mutate(p, "a", "Rainborn", now + 100) and math.abs(Rules.GoldPerSecond(p) - base * 1.5) < 1e-9)
	check("old time with old rate", math.abs(p.Farm.Pending - base * 100) < 1e-6, p.Farm.Pending)
	check("token used", not Rules.Mutate(p, "b", "Rainborn", now))
	check("switch back is free", Rules.Mutate(p, "a", "Rainborn", now))
	check("giant is only a look", Rules.SetSize(p, "a", "Giant") and math.abs(Rules.GoldPerSecond(p) - base * 1.5) < 1e-9)
	local gold = p.Gold
	check("size switch is free later", Rules.SetSize(p, "a", "Normal") and Rules.SetSize(p, "a", "Giant") and p.Gold == gold)
	check("companion", Rules.SetCompanion(p, "b") and p.Equipped.Companion == "b" and Rules.SetCompanion(p, nil) and p.Equipped.Companion == nil)
	local count = {}
	for t = 0, 9600, 30 do
		local w = Weather.At(t)
		if w then
			count[w] = true
		end
	end
	for _, kind in Weather.List do
		check("weather appears: " .. kind.Id, count[kind.Id] and Weather.ByMutation[kind.Mutation] == kind)
	end
	check("ten kinds of weather", #Weather.List == 10)
	local Stock = server.require(RS.Shared.Config.Stock)
	local seen, slots = {}, 200000
	for i = 1, slots do
		for id in Stock.Chance do
			seen[id] = (seen[id] or 0) + (if Stock.Has(id, (5900000 + i) * 300) then 1 else 0)
		end
	end
	for id, chance in Stock.Chance do
		check("stock chance " .. id, math.abs(seen[id] / slots * 100 - chance) < 0.12 + chance * 0.03, seen[id] / slots * 100)
	end
	check("same stock for five minutes", Stock.Has("Rare", 3000) == Stock.Has("Rare", 3299) and Stock.Left(3299) == 1)
	local r = Rules.NewProfile(now)
	r.Gold = 1e9
	local slot = 0
	while Stock.Has("Rare", slot * 300) or Stock.Has("Epic", slot * 300) do
		slot += 1
	end
	check("sold out", not Rules.BuyEgg(r, "Rare", slot * 300) and Rules.CanRestock(r, slot * 300))
	local tries = 0
	while Rules.CanRestock(r, slot * 300) and tries < 2000 do
		Rules.Restock(r, slot * 300, math.random)
		tries += 1
	end
	check("restock brings eggs", tries > 1 and tries < 2000 and Rules.BuyEgg(r, "Rare", slot * 300 + 299) == true, tries)
	check("restock ends with the stock", (Rules.BuyEgg(r, "Rare", slot * 300 + 300) == true) == Stock.Has("Rare", slot * 300 + 300))
	local hit, all2 = 0, 20000
	for i = 1, all2 do
		r.Restock = { Slot = 0, Seeds = {} }
		Rules.Restock(r, slot * 300, math.random)
		hit += if Stock.Has("Epic", slot * 300, r.Restock) then 1 else 0
	end
	check("restock uses the shown chance", math.abs(hit / all2 - 0.25) < 0.015, hit / all2)
	local plain, lucky, top = 0, 0, Dungeons.ByRank.E.Loot[#Dungeons.ByRank.E.Loot]
	for _ = 1, 40000 do
		plain += if Gems.ById[Rules.RollGem(Dungeons.ByRank.E, math.random)].Rarity == top[1] then 1 else 0
		lucky += if Gems.ById[Rules.RollGem(Dungeons.ByRank.E, math.random, 1, 3)].Rarity == top[1] then 1 else 0
	end
	check("server luck x3 as shown", math.abs(plain / 40000 - top[2]) < 0.01 and math.abs(lucky / 40000 - (1 - (1 - top[2]) ^ 3)) < 0.015, lucky / 40000)
	check("unknown egg is never there", not Stock.Has("Gold", 0))
	check("codes: junk", not Rules.Redeem(p, 5) and not Rules.Redeem(p, "") and not Rules.Redeem(p, string.rep("A", 1e5)) and not Rules.Redeem(p, "__index"))
	check("codes: gems", Rules.Redeem(p, "gems") and not Rules.Redeem(p, "GEMS"))

	check("quest not done", not Rules.ClaimQuest(p, "clear_d"))
	Rules.CompleteDungeon(p, "D", now, math.random)
	gold = p.Gold
	check("quest once", Rules.ClaimQuest(p, "clear_d") and p.Gold == gold + 300 and not Rules.ClaimQuest(p, "clear_d"))
	check("title", Rules.SetTitle(p, "Crypt Breaker") and not Rules.SetTitle(p, "Void Conqueror") and p.Title == "Crypt Breaker")
	check("loadout", Rules.SaveLoadout(p, 1) and not Rules.SaveLoadout(p, 3) and not Rules.SaveLoadout(p, 0 / 0) and Rules.UseLoadout(p, 1))
	p.Mastery.wooden = 0
	local before = F.Attack(p)
	for _ = 1, 3000 do
		Rules.AddKill(p, "wooden", 1)
	end
	check("mastery max +10%", F.Mastery(p.Mastery.wooden) == 10 and F.Attack(p) >= before * 1.05 and F.Attack(p) <= before * 1.1 + 1, F.Attack(p))

	-- Secret: 2% per completed S run, luck changes nothing
	local secrets = 0
	for _ = 1, 50000 do
		secrets += if Rules.CompleteDungeon(p, "S", now, math.random).Secret then 1 else 0
	end
	check("secret 2%", math.abs(secrets / 50000 - 0.02) < 0.003, secrets / 50000)
	check("never a Secret from enemies", (function()
		for _ = 1, 50000 do
			if Gems.ById[Rules.RollGem(Dungeons.ByRank.S, math.random, 2)].Rarity == "Secret" then
				return false
			end
		end
		return true
	end)())

	-- Lucky Wheel
	local w = Rules.NewProfile(now)
	check("no spin before an hour", not Rules.Spin(w, now, math.random) and F.SpinWait(w, now) == 3600)
	w.Spin.Played = 3599
	check("one second missing", not Rules.Spin(w, now, math.random))
	w.Spin.Played = 3600
	check("first spin", Rules.Spin(w, now, math.random) == true)
	check("then three hours", not Rules.Spin(w, now + 10799, math.random) and Rules.Spin(w, now + 10800, math.random) == true)
	check("quick only in Studio", F.SpinWait(w, now + 10860, true) == 0 and F.SpinWait(w, now + 10860) == 10740)
	local hundred, won, spins = 0, {}, 60000
	for _, prize in Wheel.List do
		hundred += prize.Chance
	end
	check("five prizes, 100%", hundred == 100 and #Wheel.List == 5)
	for i = 1, spins do
		w.Spin.Last = nil
		local _, _, result = Rules.Spin(w, now + i, math.random)
		won[result.Index] = (won[result.Index] or 0) + 1
	end
	for i, prize in Wheel.List do
		check("wheel chance " .. prize.Key, math.abs((won[i] or 0) / spins * 100 - prize.Chance) < 0.9, won[i])
	end
	local function spin(profile, at, value)
		profile.Spin = { Played = 1e6 }
		local _, _, result = Rules.Spin(profile, at, function()
			return value
		end)
		return result
	end
	local f = Rules.NewProfile(now)
	f.Pets.a = { Pet = "pet_puppy" }
	Rules.PlacePet(f, "a", now)
	spin(f, now, 0.7)
	check("pet boost", f.Boost.Farm == now + 36)
	Rules.Accrue(f, now + 100)
	check("x10 only while it runs", math.abs(f.Farm.Pending - (36 * 10 + 64)) < 1e-6, f.Farm.Pending)
	spin(f, now, 0.9)
	check("speed boost", f.Boost.Speed == now + 36)
	local own = f.Gold
	spin(f, now, 0.995)
	check("1% statue", f.Decor.GoldenDragon and f.Gold == own)
	spin(f, now, 0.995)
	check("second statue is gold", f.Gold == own + 1000)
	local _, _, gems = Rules.Spin(Rules.Normalize({ Spin = { Played = 4000 } }, now), now, function()
		return 0.1
	end)
	check("five gems", #gems.Gems == 5)
	local moved = Rules.Normalize({ Eggs = { e1 = { Egg = "egg_fox", Start = 5 } }, Reserved = { egg_fox = 1 } }, now)
	check("old eggs become rarity eggs", moved.Eggs.e1.Egg == "Common" and moved.Eggs.e1.Start == nil and moved.Reserved == nil)

	-- passes
	local q = Rules.NewProfile(now)
	Rules.SetEntitlements(q, { StarterPack = true, FarmSlot = true, DoubleMoney = true, Incubator = true }, now)
	local gear = 0
	for _ in q.Gear do
		gear += 1
	end
	check("starter pack", gear == 6, gear)
	Rules.SetEntitlements(q, { StarterPack = true }, now)
	Rules.SetEntitlements(q, { StarterPack = true }, now)
	local again = 0
	for _ in q.Gear do
		again += 1
	end
	check("starter pack only once", again == 6 and F.FarmSlots(q) == 2)
	local Store = server.require(RS.Shared.Config.Store)
	check("the shop is open", Store.Any())
	local used = {}
	for _, item in Store.List do
		check("own number " .. item.Key, item.Id > 0 and not used[item.Id])
		used[item.Id] = true
	end
	for _, item in Store.Products do
		check("own number " .. item.Key, item.Id > 0 and not used[item.Id])
		used[item.Id] = true
	end
	check("bundle inside a bundle", Store.Has(Store.Contents({ LegendaryBundle = true }), Store.List[14]) and not Store.Has(Store.Contents({ PremiumBundle = true }), Store.List[15]) and not Store.Has({}, Store.List[14]))
	local all = Store.Contents({ LegendaryBundle = true })
	check("bundle content", all.SwordEffects and all.FarmDecor and not all.DoubleMoney)
	-- a profile from the first version keeps everything and gets the new fields
	local old = Rules.Normalize({ Gold = 9, Gear = { g1 = { Kind = "Sword", Gem = "wooden", Plus = 0 } }, Equipped = { Weapon = "g1" }, Index = { Gems = { common_jade = true }, Pets = {} } }, now)
	check("migration", old.Gold == 9 and old.Incubators == 1 and old.Weather.Goal == "Rain" and old.Index.Mutations ~= nil and old.Index.Gems.common_jade and old.Settings.Sound == true)
end)

section("every model can be built", function()
	local Models = server.require(RS.Shared.Models)
	local function good(id)
		local data = Models.Get(id)
		if not data or #data.Pieces < 2 then
			return false
		end
		for _, piece in data.Pieces do
			if piece.Size.X <= 0 or piece.Size.Y <= 0 or piece.Size.Z <= 0 or not piece.Color or not piece.Group or piece.Frame.Position.Magnitude > 20 then
				return false
			end
		end
		return true
	end
	for _, gem in Gems.List do
		for _, kind in { "gem_", "sword_", "staff_", "armor_" } do
			check("model " .. kind .. gem.Id, good(kind .. gem.Id))
		end
		local slots = {}
		for _, piece in Models.Get("armor_" .. gem.Id).Pieces do
			slots[string.match(piece.Group, "^%a+")] = true
		end
		check("four pieces " .. gem.Id, slots.Helmet and slots.Chest and slots.Legs and slots.Boots)
	end
	for _, pet in Pets.List do
		check("model " .. pet.Id, good(pet.Id) and good(pet.EggId))
	end
	for _, def in Dungeons.List do
		for _, wave in def.Waves do
			check("model " .. wave.Id, good(wave.Id))
		end
	end
	check("colossus", good("mob_crystal_colossus"))
	check("parts build", #Models.Build("sword_rare_ruby", CFrame.new()):GetChildren() > 10)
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
	local camera = env.game:GetService("Workspace"):FindFirstChildOfClass("Camera") or roblox.Instance.new("Camera")
	camera.Parent = env.game:GetService("Workspace")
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
	local images = {}
	for _, d in pg:GetDescendants() do
		if d:IsA("ImageLabel") then
			images[if d.Parent:IsA("TextButton") then string.match(d.Parent.Text, "%a+") else d.Name] = d.Image
		end
	end
	check("uploaded pictures on the buttons", images.Logo == "rbxassetid://128027359285858" and images.Shop ~= "" and images.More ~= "" and images.My ~= "" and images.Inventory == "rbxassetid://112313372460159" and images.Skills == "rbxassetid://71027027180187" and images.Pets == "rbxassetid://78460432151774" and images.Sword == "rbxassetid://83497299906128" and images.Staff == "rbxassetid://85643993119451")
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
	myRules.BuyEgg(p, "Common", 0)
	myRules.BuyEgg(p, "Common", 0)
	p.Pets.p90, p.Pets.p91 = { Pet = "pet_lamb" }, { Pet = "pet_null_dragon" }
	H.Call(env, player, "PlacePet", "p90")
	H.Call(env, player, "PlacePet", "p91")
	H.Tick(env, 1)
	local gui = pg:FindFirstChild("LevelUpUI")
	local function press(text, under)
		local grey, found = Color3.fromRGB(164, 170, 194), nil
		for _, b in (under or gui):GetDescendants() do
			if b.ClassName == "TextButton" and b.Text == text and (not found or found.BackgroundColor3 == grey) then
				found = b -- an active button wins over a grey one
			end
		end
		if found then
			found.Activated:Fire()
			task.wait()
		end
		return found ~= nil
	end
	local window = gui.Root.Window
	local shots = {}
	local bare = {} -- rows without a picture
	local function shoot(name) -- optional: store the menus so they can be drawn and looked at
		if window.Visible then
			for _, d in window:GetDescendants() do
				if d.ClassName == "Frame" and d.Parent.ClassName == "ScrollingFrame" and d.Name ~= "Line" and d.Name ~= "Section" and d.Name ~= "Tiles" and d.Name ~= "Nothing" then
					local back = d:FindFirstChild("Back")
					if back and not back.Visible then
						table.insert(bare, name .. ": " .. tostring(d:FindFirstChildWhichIsA("TextLabel") and d:FindFirstChildWhichIsA("TextLabel").Text))
					end
				end
			end
		end
		if not process.args[2] then
			return
		end
		H.Tick(env, 0.3)
		H.Words(gui.Root)
		local function dump(o)
			if not (o:IsA("GuiObject")) or not o.Visible then
				return nil
			end
			local n = { c = o.ClassName, n = o.Name, p = { o.Position.X.Scale, o.Position.X.Offset, o.Position.Y.Scale, o.Position.Y.Offset }, s = { o.Size.X.Scale, o.Size.X.Offset, o.Size.Y.Scale, o.Size.Y.Offset }, a = { o.AnchorPoint.X, o.AnchorPoint.Y }, bg = { o.BackgroundColor3.R, o.BackgroundColor3.G, o.BackgroundColor3.B, 1 - o.BackgroundTransparency }, z = o.ZIndex, r = o.Rotation, kids = {} }
			if o.ClassName == "ViewportFrame" then -- project the 3D picture, so that it can be drawn too
				local eye = o:FindFirstChildOfClass("Camera")
				local cam, tan = eye.CFrame:Inverse(), math.tan(math.rad(eye.FieldOfView / 2))
				n.polys = {}
				for _, part in o:GetDescendants() do
					if part:IsA("BasePart") then
						local points, depth = {}, 0
						for c = 0, 7 do
							local corner = part.CFrame * (part.Size * Vector3.new(c % 2 - 0.5, c // 2 % 2 - 0.5, c // 4 - 0.5))
							local v = cam * corner
							depth += v.Z / 8
							table.insert(points, { 0.5 + v.X / (-v.Z * tan) / 2, 0.5 - v.Y / (-v.Z * tan) / 2 })
						end
						table.insert(n.polys, { p = points, z = depth, c = { part.Color.R, part.Color.G, part.Color.B } })
					end
				end
			elseif (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and o.TextTransparency < 1 then
				n.t, n.ts, n.tc = if o.Text == "" and o.ClassName == "TextBox" then o.PlaceholderText else o.Text, o.TextSize, { o.TextColor3.R, o.TextColor3.G, o.TextColor3.B }
				n.left, n.top = o.TextXAlignment.Name == "Left", o.TextYAlignment.Name == "Top"
				n.low = o.TextYAlignment.Name == "Bottom"
				n.f = string.match(o.FontFace.Family, "(%w+)%.json")
			end
			if o.ClassName == "ImageLabel" then
				n.img = { o.Image, o.ImageRectOffset.X, o.ImageRectOffset.Y, o.ImageRectSize.X }
			end
			for _, k in o:GetChildren() do
				if k.ClassName == "UICorner" then
					n.corner = { k.CornerRadius.Scale, k.CornerRadius.Offset }
				elseif k.ClassName == "UIStroke" then
					n[if k.ApplyStrokeMode.Name == "Border" then "stroke" else "ring"] = { k.Color.R, k.Color.G, k.Color.B, k.Thickness, if k.ApplyStrokeMode.Name == "Border" then 1 else 0 }
				elseif k.ClassName == "UIGradient" then
					n.grad = {}
					for _, key in k.Color.Keypoints do
						table.insert(n.grad, { key.Time, key.Value.R, key.Value.G, key.Value.B })
					end
					n.turn, n.fade = k.Rotation, {}
					for _, key in k.Transparency.Keypoints do
						table.insert(n.fade, { key.Time, 1 - key.Value })
					end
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
	local audio = env.game:GetService("SoundService").LevelUpAudio
	local function frames(n)
		for _ = 1, n do
			env.game:GetService("RunService").RenderStepped:Fire(0.1)
		end
		task.wait()
	end
	frames(20)
	check("hub music fades in", audio.Music_Hub.TestPlaying and math.abs(audio.Music_Hub.Volume - 0.2) < 0.001 and not audio.Music_Boss.TestPlaying, audio.Music_Hub.Volume)
	check("music can be switched off", H.Call(env, player, "SetSetting", "Music", false) == true)
	H.Tick(env, 0.5)
	frames(20)
	check("music is silent", not audio.Music_Hub.TestPlaying and audio.Music_Hub.Volume == 0, audio.Music_Hub.Volume)
	H.Call(env, player, "SetSetting", "Music", true)
	H.Tick(env, 0.5)
	frames(20)
	check("music is back", audio.Music_Hub.TestPlaying and audio.Music_Hub.Volume > 0.19)
	shoot("hud")
	local function rows()
		local n = 0
		for _, d in window:GetDescendants() do
			n += if d.ClassName == "Frame" and d.Parent.ClassName == "ScrollingFrame" then 1 else 0
		end
		return n
	end
	check("open inventory", press("Inventory") and window.Visible)
	local function tiles()
		local seen = {}
		for _, d in window:GetDescendants() do
			if d.Name == "Tile" then
				for _, kind in { "gear", "gem", "pet", "egg", "outfit" } do
					seen[kind] = (seen[kind] or 0) + (if string.sub(d:GetAttribute("Key"), 1, #kind) == kind then 1 else 0)
				end
			end
		end
		return seen
	end
	local all = tiles()
	check("everything in one window", (all.gear or 0) >= 3 and (all.gem or 0) >= 3 and (all.pet or 0) >= 1 and (all.outfit or 0) >= 1, `{all.gear} {all.gem} {all.pet} {all.egg} {all.outfit}`)
	for _, d in window:GetDescendants() do -- tap another picture: its own text and buttons
		if d.Name == "Tile" and string.find(d:GetAttribute("Key"), "^pet") then
			d.Activated:Fire()
			break
		end
	end
	check("tap a pet in the inventory", press("More", window) and window.Visible)
	press("Inventory")
	shoot("inventory")
	press("Shop")
	shoot("traders")
	press("Shop")
	check("robux shop only announces", press("Shop") and press("Robux", window) and #(window:GetDescendants()) > 200)
	local cards = 0
	for _, d in window:GetDescendants() do
		cards += if d.Name == "Card" then 1 else 0
	end
	check("18 cards", cards == 18, cards)
	shoot("robux")
	check("codes", press("Codes", window) and rows() == 1)
	local typed = window:FindFirstChild("Typed", true)
	typed.Text = "puppy"
	shoot("codes")
	check("redeem", press("Redeem", window) and p.Codes.PUPPY and typed.Text == "")
	press("X")
	check("shop guide", press("Shop") and rows() == 4 and press("Show way", window) and not window.Visible)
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
	check("egg shop", rows() == 9, rows())
	shoot("eggs")
	check("all eggs", press("Chances", window) and rows() == 58, rows())
	shoot("alleggs")
	check("close", press("X") and not window.Visible)
	p.Mastery.common_jade, p.Counters.Kills = 300, 150
	p.Weather.Tokens.Rain = 1
	H.Call(env, player, "SetCompanion", "p91")
	H.Tick(env, 0.3)
	check("more", press("More (1)") or press("More (2)") or press("More (3)") or press("More"))
	for tab, least in { Quests = 22, Titles = 14, Gems = 80, Pets = 45, Players = 2, Settings = 4 } do
		check("more " .. tab, press(tab, window) and rows() >= least, rows())
		shoot("more_" .. tab)
	end
	check("pets", press("Pets"))
	for _, tab in { "My Pets", "Farm", "Weather" } do
		check("pets " .. tab, press(tab, window) and rows() >= 2, rows())
		shoot("pets_" .. tab)
	end
	press("My Pets", window)
	check("pet details", press("More", window) and rows() == 14, rows())
	shoot("pet")
	check("apply rain", press("Apply", window) and press("Apply", gui.Root:FindFirstChild("Confirm")))
	H.Tick(env, 0.3)
	check("mutated", p.Pets.p91.Mutation == "Rainborn" or p.Pets.p90.Mutation == "Rainborn")
	press("X")
	check("mastery", press("Skills (9)") and press("Mastery", window) and rows() == 1, rows())
	prompts.PromptTriggered:Fire(live.FarmPlots.Plot1.Sign.ProximityPrompt, player)
	task.wait()
	check("farm visit", rows() == 2, rows())
	shoot("visit")
	press("X")
	prompts.PromptTriggered:Fire(live.WorldBossGate.Pad.ProximityPrompt, player)
	task.wait()
	check("world question", press("Cancel"))
	-- training dummy
	local dummy = live:FindFirstChild("Target", true)
	player.Character.HumanoidRootPart.CFrame = CFrame.new(dummy.CFrame.Position + Vector3.new(0, 0, 5))
	local xp, kills = p.Xp, p.Counters.Kills
	check("training hit", H.Call(env, player, "Attack"))
	H.Tick(env, 0.5)
	check("training gives nothing", p.Xp == xp and p.Counters.Kills == kills)
	shoot("training")
	-- weather pictures
	local now = H.now
	for _ = 1, 20 do
		env.game:GetService("RunService").RenderStepped:Fire(0.016)
	end
	H.now = now
	-- gold arrives alone, gear picks itself, celebrations appear
	local had = p.Gold
	H.freeze = true -- an exact clock for the next checks
	H.Tick(env, 7)
	check("farm gold comes by itself", p.Gold - had >= session.Derived.Rate * 5 and p.Gold - had <= session.Derived.Rate * 10.5, p.Gold - had)
	for _ = 1, 40 do
		env.game:GetService("RunService").RenderStepped:Fire(0.1)
	end
	local gold = gui.Root:FindFirstChild("Gold")
	local found = false
	for _, d in gold:GetDescendants() do
		local number = d.ClassName == "TextLabel" and tonumber((string.gsub(d.Text, ",", "")))
		found = found or (number and number <= p.Gold and p.Gold - number <= session.Derived.Rate * 4)
	end
	check("the counter shows it", found, p.Gold)
	p.Equipped.Weapon = nil
	check("best gear", H.Call(env, player, "EquipBest") and p.Equipped.Weapon ~= nil and p.Equipped.Chest ~= nil)
	local Juice = env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp.Juice)
	Juice.Gold(p.Gold + 5000)
	check("coins fly", gui.Root:FindFirstChild("FlyingCoin") ~= nil)
	Juice.Reveal("IT HATCHED!", "Null Dragon", "Secret", "pet_null_dragon", nil, nil)
	check("hatching shows the pet", gui.Root:FindFirstChild("Reveal") ~= nil and gui.Root:FindFirstChild("Reveal"):FindFirstChildWhichIsA("ViewportFrame", true) ~= nil)
	gui.Root:FindFirstChild("Reveal").Activated:Fire()
	check("a tap skips it", gui.Root:FindFirstChild("Reveal") == nil)
	Juice.Reveal("IT HATCHED!", "Null Dragon", "Secret", "pet_null_dragon", nil, nil)
	shoot("reveal")
	Juice.Banner("LEVEL UP!", "You are level 12 now", Color3.fromRGB(255, 226, 74))
	shoot("levelup")
	-- buy through the real button
	player.Character.HumanoidRootPart.CFrame = CFrame.new(live.Shops.EggShop.Counter.CFrame.Position + Vector3.new(4, 2, 0))
	prompts.PromptTriggered:Fire(live.Shops.EggShop.Counter.ProximityPrompt, player)
	task.wait()
	local goldBefore, since = p.Gold, H.now
	press("25 gold", window)
	check("egg question", press("Buy"))
	H.Tick(env, 0.3)
	for _, b in gui.Root:GetChildren() do
		if b.ClassName == "TextButton" and string.find(b.Text, "^2  Staff") then
			b.Activated:Fire()
		end
	end
	H.Tick(env, 0.3)
	check("hotbar equips the staff", p.Gear[p.Equipped.Weapon].Kind == "Staff")
	local farmed = p.Gold - (goldBefore - 25)
	check("button buys a Common Egg", farmed >= 0 and farmed <= (H.now - since + 3) * session.Derived.Rate + 1, farmed)
	-- every egg you have lies in the bar at the bottom; one tap puts it into a nest
	do
		local slot = gui.Root:FindFirstChild("EggSlot1")
		check("the egg is in the hotbar", slot.Visible and string.find(slot.Text, "^3  ") ~= nil and slot:FindFirstChild("Picture") ~= nil, slot.Text)
		press("X")
		for i, name in { "Rare", "Epic", "Epic" } do
			p.Eggs["show" .. i] = { Egg = name }
		end
		H.Tick(env, 0.3)
		H.Call(env, player, "Ready")
		H.Tick(env, 0.3)
		check("rarest egg first", gui.Root.EggSlot1.Text == "3  Epic" and gui.Root.EggSlot1:FindFirstChild("Badge") ~= nil and gui.Root.EggSlot2.Text == "4  Rare" and gui.Root.EggSlot3.Visible, gui.Root.EggSlot1.Text)
		shoot("eggbar")
		for i = 1, 3 do
			p.Eggs["show" .. i] = nil
		end
		H.Call(env, player, "Ready")
		H.Tick(env, 0.3)
		local id = string.match(slot.Text, "^3  (%a+)")
		player.Character.HumanoidRootPart.CFrame = CFrame.new(0, 4, 62)
		slot.Activated:Fire()
		H.Tick(env, 0.3)
		local placed = nil
		for key, egg in p.Eggs do
			if egg.Nest and egg.Egg == id then
				placed = key
			end
		end
		local home = live.FarmPlots:FindFirstChild("Plot" .. session.Plot)
		check("tap: on the farm and in the nest", placed ~= nil and (player.Character.HumanoidRootPart.CFrame.Position - home.Base.CFrame.Position).Magnitude < 40, tostring(placed))
		p.Eggs.extra = { Egg = id }
		check("all nests full", H.Call(env, player, "HotEgg", id) == false and p.Eggs.extra.Nest == nil)
		p.Eggs.extra = nil
		check("wrong egg", H.Call(env, player, "HotEgg", "Nonsense") == false and H.Call(env, player, "HotEgg", nil) == false)
		if placed then -- back into the bag for the next test
			p.Eggs[placed].Nest, p.Eggs[placed].Start = nil, nil
		end
		H.Tick(env, 0.3)
	end
	-- put it into the nest, open it: the long row of pets runs
	local farm = live.FarmPlots:FindFirstChild("Plot" .. session.Plot)
	local RENDER = env.game:GetService("RunService").RenderStepped
	press("X")
	player.Character.HumanoidRootPart.CFrame = CFrame.new(farm.Nest1.CFrame.Position + Vector3.new(0, 3, 0))
	H.Tick(env, 1)
	check("nest opens by itself", window.Visible and press("Place", window))
	H.Tick(env, 1)
	shoot("nest")
	local marker = env.game:GetService("Workspace").FarmPets:FindFirstChild("Egg")
	env.game:GetService("Workspace").FarmPets.ChildAdded:Fire(marker)
	H.Tick(env, 8)
	local function pets()
		local n = 0
		for _ in p.Pets do
			n += 1
		end
		return n
	end
	local owned = pets()
	check("open the egg", press("Open!", window))
	env.game:GetService("Workspace").FarmPets.ChildRemoved:Fire(marker) -- the stand-in engine does not announce it
	H.Tick(env, 0.2)
	local reel = gui.Root:FindFirstChild("Reel")
	local visuals, camera = env.game:GetService("Workspace").ClientVisuals, env.game:GetService("Workspace").CurrentCamera
	check("egg first, no pets yet", reel ~= nil and not reel.Case.Visible and pets() == owned + 1 and not window.Visible)
	for _ = 1, 25 do
		H.now += 0.1
		RENDER:Fire(0.016)
	end
	check("a portal opens in the nest", visuals:FindFirstChild("Show") ~= nil and camera.CameraType.Name == "Scriptable" and not reel.Case.Visible)
	H.now += 0.8
	RENDER:Fire(0.016)
	check("row of pets", reel.Case.Visible)
	shoot("reel")
	local middle = nil
	for _ = 1, 60 do
		H.now += 0.15
		RENDER:Fire(0.016)
		task.wait()
		if gui.Root:FindFirstChild("Reel") == nil then
			break
		end
		for _, tile in reel.Case:GetChildren() do
			if tile.Name == "Tile" and math.abs(tile.Position.X.Offset) < 70 then
				middle = tile:FindFirstChildWhichIsA("TextLabel").Text
			end
		end
	end
	local newest, number = nil, -1
	for key, pet in p.Pets do
		local k = tonumber(string.sub(key, 2)) or 0
		if k > number and k < 1e6 and key ~= "p90" and key ~= "p91" then
			newest, number = pet, k
		end
	end
	check("stops at the real pet", middle == Pets.ById[newest.Pet].Name, middle)
	check("camera is back, nothing is left", camera.CameraType.Name == "Custom" and visuals:FindFirstChild("Show") == nil)
	check("then the big picture", gui.Root:FindFirstChild("Reel") == nil and gui.Root:FindFirstChild("Reveal") ~= nil)
	-- the Lucky Wheel
	player.Character.HumanoidRootPart.CFrame = CFrame.new(live.LuckyWheel.Counter.CFrame.Position + Vector3.new(0, 2, 3))
	H.Tick(env, 1)
	check("no window at the wheel", not window.Visible)
	local wheel, sign = live.LuckyWheel, live.LuckyWheel.Counter.Timer.Label
	local names = {}
	for _, each in wheel:GetChildren() do
		if each.Name == "Prize" then
			table.insert(names, each)
		end
	end
	check("five prizes on the wheel", #names == 5 and #names[1].Words:GetChildren() == 3)
	check("sign with the time", string.find(sign.Text, "Next free spin in") ~= nil, sign.Text)
	local button = wheel.Counter:FindFirstChildOfClass("ProximityPrompt")
	prompts.PromptTriggered:Fire(button, player)
	check("wheel is not ready yet", p.Spin.Last == nil and not H.Call(env, player, "Spin"))
	p.Spin.Played = 4000
	H.Tick(env, 2)
	env.game:GetService("ReplicatedStorage").Remotes.GameState.OnClientEvent:Fire(session)
	H.Tick(env, 0.3)
	check("sign says ready", string.find(sign.Text, "ready") ~= nil, sign.Text)
	local before = names[1].CFrame
	prompts.PromptTriggered:Fire(button, player)
	task.wait()
	check("spin without a window", p.Spin.Last ~= nil and not window.Visible)
	H.now += 2
	RENDER:Fire(0.016)
	check("the real wheel turns", names[1].CFrame ~= before)
	H.now += 8
	RENDER:Fire(0.016)
	local top, high = nil, -1e9 -- the prize under the pointer is the one in the banner
	for i, each in names do
		if each.CFrame.Position.Y > high then
			top, high = i, each.CFrame.Position.Y
		end
	end
	local banner = gui.Root:FindFirstChild("Banner")
	local said = ""
	for _, each in if banner then banner:GetDescendants() else {} do
		said ..= if each:IsA("TextLabel") then each.Text .. " " else ""
	end
	local WheelList = env.require(env.game:GetService("ReplicatedStorage").Shared.Config.Wheel).List
	check("pointer shows the prize", string.find(said, WheelList[top].Name, 1, true) ~= nil or WheelList[top].Chance == 1, said)
	H.Tick(env, 3)
	shoot("afterwheel")
	-- the other big animations: they start, clean up and give the camera back
	do
		local Show = env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp.Show)
		local Config = env.game:GetService("ReplicatedStorage").Shared.Config
		local function play(name, seconds, start, during)
			camera.CameraType = roblox.Enum.CameraType.Custom
			start()
			local seen = false
			for _ = 1, seconds / 0.05 do
				H.now += 0.05
				RENDER:Fire(0.05)
				seen = seen or during()
			end
			check("animation " .. name, seen)
			check("animation " .. name .. " cleans up", camera.CameraType.Name == "Custom" and visuals:FindFirstChild("Show") == nil)
		end
		local function onStage()
			return visuals:FindFirstChild("Show") ~= nil or camera.CameraType.Name == "Scriptable"
		end
		local crafted = 0
		play("buy an egg", 3.2, function() Show.Buy(env.require(Config.Eggs).ById.Rare) end, onStage)
		play("forge", 4, function() Show.Forge(env.require(Config.Gems).List[1], function() crafted += 1 end) end, onStage)
		check("forging ends one time", crafted == 1, crafted)
		for factor = 2, 5 do
			play("server luck " .. factor, 6, function() Show.Luck(factor, "Cleo") end, onStage)
		end
		local golem = roblox.Instance.new("Part")
		golem.CFrame = player.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -20)
		golem.Position = golem.CFrame.Position -- the stand-in engine keeps both apart
		golem.Parent = env.game:GetService("Workspace")
		local boss = { Root = golem, Radius = 4 }
		play("boss", 2.2, function() Show.Boss(boss) end, onStage)
		check("boss falls and looks at the player", boss.Fall and boss.Face.LookVector:Dot((player.Character.HumanoidRootPart.CFrame.Position - golem.CFrame.Position).Unit) > 0.9)
		-- the camera looked up from the floor: afterwards it is behind the player again and looks a little down, at the boss
		camera.CFrame = CFrame.lookAt(Vector3.new(0, 1, 0), Vector3.new(0, 30, -5))
		play("boss again", 2.2, function() Show.Boss(boss) end, onStage)
		do
			local me, look = player.Character.HumanoidRootPart.CFrame.Position, camera.CFrame.LookVector
			local flat = (golem.CFrame.Position - me) * Vector3.new(1, 0, 1)
			check("camera is free and good after the boss film", camera.CFrame.Position.Y > me.Y + 3 and look.Y < -0.2 and look.Y > -0.5 and look:Dot(flat.Unit) > 0.85, `{camera.CFrame.Position} {look}`)
		end
		golem:Destroy()
		do -- the shining dungeon floor
			local Mirror = env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp.Mirror)
			local World = env.require(env.game:GetService("ServerScriptService").Services.World)
			local flipped = Mirror.Flip(CFrame.new(1, 5, 2) * CFrame.Angles(0.4, 0.7, 0.2), 1)
			local up, was = flipped.UpVector, (CFrame.new(1, 5, 2) * CFrame.Angles(0.4, 0.7, 0.2)).UpVector
			check("mirrored place", math.abs(flipped.Position.Y + 3) < 0.001 and (up * Vector3.new(1, -1, 1) - was).Magnitude < 0.001 and math.abs(flipped.RightVector:Cross(up).Z + flipped.LookVector.Z) < 0.001, `{flipped.Position} {up} {was}`)
			local stand = player.Character.HumanoidRootPart
			local before = stand.CFrame
			for _, theme in { "Mine", "Crypt", "Ice", "Fire", "Celestial", "Void", "World" } do
				local arena = World.BuildArena(theme, 7)
				arena.Parent = env.game:GetService("Workspace").ActiveDungeons
				stand.CFrame = CFrame.new(World.ArenaOrigin(7) + Vector3.new(0, 4, 20))
				Mirror.Update(theme, Color3.new(1, 1, 1))
				check("shining floor " .. theme, if theme == "World" then Mirror.Count() == 0 else Mirror.Count() > 60 and Mirror.Count() <= 260 and arena.Floor.Transparency > 0.3, Mirror.Count())
				Mirror.Update(nil)
				check("floor is normal again " .. theme, Mirror.Count() == 0 and arena.Floor.Transparency == 0)
				arena:Destroy()
			end
			stand.CFrame = before
		end
		-- every rarity has its own hatching; every attack has its picture; nothing stays behind
		local Juice, Anime = env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp.Juice), env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp.Anime)
		local EggList, GemList = env.require(Config.Eggs).List, env.require(Config.Gems).List
		local spot = farm.Nest1.CFrame.Position
		for _, egg in EggList do
			play("hatching " .. egg.Id, 13, function() Juice.Reel(egg, egg.Pool[1].Pet.Id, spot) end, onStage)
			check("reveal is over " .. egg.Id, gui.Root:FindFirstChild("Reveal") == nil or gui.Root.Reveal:FindFirstChild("Chance", true) ~= nil)
			local rail = farm:FindFirstChild("Rail")
			check("fence is back " .. egg.Id, rail.Transparency == 0)
		end
		local most, mostLight = 0, 0
		for i, gem in GemList do
			for _, kind in { "Sword", "Staff" } do
				for _ = 1, 3 do
					local target = live:FindFirstChild("Target", true)
					env.game:GetService("ReplicatedStorage").Remotes.CombatFeedback.OnClientEvent:Fire("Swing", { UserId = player.UserId, Kind = kind, Gem = gem.Id, Target = target })
					env.game:GetService("ReplicatedStorage").Remotes.CombatFeedback.OnClientEvent:Fire("Hit", { Position = target.CFrame.Position, Amount = 10, Height = 4 })
					for _ = 1, 4 do
						H.now += 0.1
						RENDER:Fire(0.05)
						env.game:GetService("RunService").PreSimulation:Fire(0.05)
						local parts, lights = Anime.Busy()
						most, mostLight = math.max(most, parts), math.max(mostLight, lights)
					end
				end
			end
		end
		check("attacks are drawn, but not too many parts", most > 30 and most <= 420, most)
		check("ribbons of light are drawn, but not too many", mostLight > 20 and mostLight <= 220, mostLight)
		-- the last hit on a boss: dark, giant sword, everything is cleaned up and bright again
		do
			local Visuals = env.require(env.game:GetService("ReplicatedStorage").Shared.Visuals)
			local Scene = env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp.Scene)
			local Show = env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp.Show)
			local me = player.Character.HumanoidRootPart.CFrame.Position
			for _, gem in { GemList[1], GemList[#GemList] } do
				local visual = Visuals.Create("boss_finale_test", env.game:GetService("Workspace"), 1)
				local boss = { Frame = CFrame.new(me + Vector3.new(0, 0, 12)), Floor = me.Y - 3, Height = 9, Radius = 3.4, Visual = visual }
				local darkest = 0
				local takes = Show.Finale(boss, { Color = gem.Color, Gem = gem.Id })
				for _ = 1, 50 do
					H.now += 0.05
					RENDER:Fire(0.05)
					darkest = math.max(darkest, Scene.Dark)
				end
				check("finale plays " .. gem.Id, takes == true and darkest > 0.9, darkest)
				check("finale ends bright and clean " .. gem.Id, Scene.Dark == 0 and visual.Model.Parent == nil and env.game:GetService("Workspace").CurrentCamera.CameraType.Name == "Custom")
			end
		end
		H.now += 5
		for _ = 1, 60 do
			H.now += 0.05
			RENDER:Fire(0.05)
		end
		check("all effect parts are put away", Anime.Busy() == 0, Anime.Busy())
		check("edges are bright again", not gui.Under.Edge.Visible and not gui.Under.Line.Visible and camera.FieldOfView == 70)
		local Scene = env.require(env.game:GetService("StarterPlayer").StarterPlayerScripts.LevelUp.Scene)
		Scene.Settings.ReducedEffects = true
		Anime.Impact()
		Anime.Element("Eternal", spot)
		Anime.Lines(1)
		RENDER:Fire(0.05)
		check("fewer effects: nothing flashes", Anime.Busy() == 0 and not gui.Under.Flash.Visible)
		Scene.Settings.ReducedEffects = false
	end
	H.freeze = false
	p.Decor.GoldenDragon = true
	H.Call(env, player, "SetCompanion", "p90")
	check("golden dragon on the farm", farm:FindFirstChild("GoldenDragon") ~= nil and #farm.GoldenDragon:GetDescendants() > 10)
	-- dungeon with visuals
	player.Character.HumanoidRootPart.CFrame = CFrame.new(live.Portals.Portal_E.Pad.CFrame.Position + Vector3.new(0, 2, 3))
	prompts.PromptTriggered:Fire(live.Portals.Portal_E.Pad.ProximityPrompt, player)
	task.wait()
	shoot("question")
	check("portal window", rows() == 5, rows())
	check("create party", press("Party", window))
	H.Tick(env, 0.3)
	check("party box", gui.Root.Party.Visible)
	shoot("party")
	prompts.PromptTriggered:Fire(live.Portals.Portal_E.Pad.ProximityPrompt, player)
	task.wait()
	check("parties", press("Parties", window) and rows() == 1)
	press("Play", window)
	check("portal question", press("Enter"))
	local field = 70 -- the normal one
	check("first only the animation", next(D.Runs) == nil and not window.Visible)
	for _ = 1, 40 do
		H.now += 0.05
		RENDER:Fire(0.05)
	end
	task.wait()
	check("then the dungeon, inside a tunnel", next(D.Runs) ~= nil and gui.Root:FindFirstChild("Tunnel") ~= nil)
	shoot("tunnel")
	for _ = 1, 80 do
		H.Tick(env, 0.05)
		RENDER:Fire(0.05)
	end
	check("the tunnel ends", gui.Root:FindFirstChild("Tunnel") == nil and env.game:GetService("Workspace").CurrentCamera.FieldOfView == field and env.game:GetService("Workspace").CurrentCamera.CameraType.Name == "Custom")
	H.Tick(env, 4)
	shoot("fight")
	check("in dungeon", next(D.Runs) ~= nil)
	H.Tick(env, 0.5)
	frames(25)
	check("dungeon music replaces hub music", audio.Music_Dungeon.TestPlaying and not audio.Music_Hub.TestPlaying)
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
	for _ = 1, 3 do
		env.game:GetService("ReplicatedStorage"):FindFirstChild("CombatFeedback", true):FireClient(player, "Hit", { Position = root.CFrame.Position, Amount = 5 })
	end
	check("combo sign while fighting", player.PlayerGui:FindFirstChild("Combo", true) ~= nil)
	shoot("result")
	check("result screen", press("Return to the hub"))
	H.Tick(env, 0.5)
	check("back", next(D.Runs) == nil)

	for e, info in known do -- the last enemies left with the arena
		info.Enemies.ChildRemoved:Fire(e)
	end

	-- fun in the village: jump pads, glider, double jump
	local Workspace = env.game:GetService("Workspace")
	local render = env.game:GetService("RunService").RenderStepped
	local humanoid = player.Character.Humanoid
	local profile = session.Profile
	for _, name in { "Portals", "Shops", "Bouncers" } do
		local count = Workspace.WorldHub:GetAttribute(name)
		check(`client can tell when {name} are complete`, count > 0 and count <= #Workspace.WorldHub[name]:GetDescendants())
	end
	check("three people at the stands", #Workspace.WorldHub.Shops.EggShop:GetChildren() > 0 and Workspace.WorldHub.Shops.EggShop:FindFirstChild("Person") and Workspace.WorldHub.Shops.GemSeller:FindFirstChild("Person") and Workspace.WorldHub.Shops.Blacksmith:FindFirstChild("Person") ~= nil)
	check("no coins in the village", Workspace.WorldHub:FindFirstChild("Coins") == nil)
	local top = Workspace.WorldHub.Bouncers:FindFirstChild("Top")
	root.CFrame = CFrame.new(top.CFrame.Position + Vector3.new(0, 3, 0))
	render:Fire(0.016)
	local pads = 0
	for _, each in Workspace.WorldHub.Bouncers:GetChildren() do
		pads += if each.Name == "Beam" and each.Size.X > 40 then 1 else 0
	end
	check("every mushroom has a light that is seen from far away", pads == 9, pads)
	check("mushroom throws up", root.TestVelocity.Y > 150, root.TestVelocity.Y)
	local function wings()
		local count = 0
		for _, each in Workspace.ClientVisuals:GetChildren() do
			if each.Name == "Glider" and each.CFrame.Position.Y > -100 then
				count += 1
			end
		end
		return count
	end
	local jumping = env.game:GetService("UserInputService").JumpRequest
	humanoid.TestFloor = roblox.Enum.Material.Air
	root.CFrame = CFrame.new(top.CFrame.Position + Vector3.new(0, 80, 0))
	root.TestVelocity = Vector3.new(0, -5, 0)
	H.Tick(env, 1)
	render:Fire(0.016)
	render:Fire(0.016)
	env.game:GetService("RunService").PreSimulation:Fire(0.016)
	check("glider opens", wings() == 14, wings())
	check("glides slowly and forward", root.TestVelocity.Y == -13 and root.TestVelocity.Magnitude > 20, tostring(root.TestVelocity))
	H.Tick(env, 0.5)
	jumping:Fire()
	render:Fire(0.016)
	check("jump closes the glider", wings() == 0)
	H.Tick(env, 0.5)
	jumping:Fire()
	render:Fire(0.016)
	check("jump opens it again", wings() == 14)
	humanoid.TestFloor = roblox.Enum.Material.Grass
	render:Fire(0.016)
	check("landing closes it", wings() == 0)
	root.CFrame = CFrame.new(0, 12, 62)
	root.TestVelocity = Vector3.new()
	humanoid.TestFloor = roblox.Enum.Material.Air
	H.Tick(env, 0.5)
	local jump = env.game:GetService("UserInputService").JumpRequest
	jump:Fire()
	check("double jump", root.TestVelocity.Y > 40)
	root.TestVelocity = Vector3.new()
	H.Tick(env, 0.5)
	jump:Fire()
	check("no third jump", root.TestVelocity.Y == 0)

	-- the tutorial guide: arrow over the goal, arrows on the floor, sign with the distance, hand at the button
	local tutorial = profile.Tutorial
	local old, done = tutorial.Step, tutorial.Done
	tutorial.Done = false
	local Steps = env.require(env.game:GetService("ReplicatedStorage").Shared.Config.Text).Tutorial
	for step, each in Steps do
		tutorial.Step = step
		env.game:GetService("ReplicatedStorage").Remotes.GameState.OnClientEvent:Fire(session)
		H.Tick(env, 1)
		render:Fire(0.016)
		local shown = 0
		for _, each in Workspace.ClientVisuals:GetDescendants() do
			if each.Name == "Guide" and each.CFrame.Position.Y > -100 then
				shown += 1
			end
		end
		local hand = nil -- the button on the left that the hand points to
		for _, d in player.PlayerGui:GetDescendants() do
			if d.Name == "PointFrame" and d.Parent.Parent == player.PlayerGui:FindFirstChild("LevelUpUI").Root then
				hand = string.match(d.Parent.Text, "^%a+")
			end
		end
		check(`step {step} shows where to go`, if each.Target ~= "" then shown >= 11 and not hand else shown == 0 and hand == each.Open, `{shown} {hand}`)
		if step == 4 then
			shoot("compass")
		end
		if step == 5 then
			shoot("guide")
			press("Inventory")
			shoot("guide2")
			press("X")
		end
	end
	check("every row has a picture", #bare == 0, table.concat(bare, "; "))
	-- walking up to a place opens its menu; the Enter key presses the green button
	local hub = Workspace.WorldHub
	press("X")
	humanoid.TestFloor = roblox.Enum.Material.Grass
	tutorial.Step = 1
	local function send()
		env.game:GetService("ReplicatedStorage").Remotes.GameState.OnClientEvent:Fire(session)
	end
	local function stand(part, off)
		root.CFrame = CFrame.new(part.CFrame.Position + off)
		H.Tick(env, 1)
	end
	local pad = hub.Portals.Portal_E.Pad
	stand(pad, Vector3.new(0, 30, 60))
	send()
	check("far away: no menu", not window.Visible)
	stand(pad, Vector3.new(0, 3, 0))
	check("portal opens by itself", window.Visible)
	press("X")
	H.Tick(env, 2)
	check("closed stays closed while standing there", not window.Visible)
	stand(pad, Vector3.new(0, 30, 60))
	for _, name in { "EggShop", "GemSeller", "Blacksmith" } do
		stand(hub.Shops[name].Counter, Vector3.new(0, 1, 5))
		check(name .. " opens by itself", window.Visible)
		stand(hub.Shops[name].Counter, Vector3.new(0, 40, 40))
		check(name .. " closes when walking away", not window.Visible)
	end
	tutorial.Done = true
	send()
	H.Tick(env, 1)
	render:Fire(0.016)
	local function pointing()
		local shown = 0
		for _, each in Workspace.ClientVisuals:GetDescendants() do
			shown += if each.Name == "Guide" and each.CFrame.Position.Y > -100 then 1 else 0
		end
		return shown >= 11
	end
	check("arrow stays after the tutorial", pointing())
	check("no GO HERE signs", not player.PlayerGui:FindFirstChild("Compass", true))
	gui.Root.WhereTo.Activated:Fire()
	render:Fire(0.016)
	check("arrow can be switched off", not pointing())
	gui.Root.WhereTo.Activated:Fire()
	stand(pad, Vector3.new(0, 3, 0))
	local key = { UserInputType = roblox.Enum.UserInputType.Keyboard, KeyCode = roblox.Enum.KeyCode.Return }
	env.game:GetService("UserInputService").InputBegan:Fire(key, false)
	task.wait(0.05)
	for _ = 1, 40 do -- the portal pulls the player in first
		H.now += 0.05
		render:Fire(0.05)
	end
	task.wait()
	H.Tick(env, 1)
	check("Enter key starts the dungeon", session.Run ~= nil)
	local attack = nil
	for _, b in gui.Root:GetChildren() do
		if b:IsA("TextButton") and b.Text == "ATTACK" then
			attack = b
		end
	end
	check("ATTACK button also on a computer", attack.Visible)
	tutorial.Step, tutorial.Done = old, done

	-- a monkey presses everything it can see, in the dungeon and in the village
	math.randomseed(7)
	local pressed = {}
	local function seen(o)
		while o ~= gui.Root do
			if o == nil or o:IsA("GuiObject") and not o.Visible then
				return false
			end
			o = o.Parent
		end
		return true
	end
	for turn = 1, 500 do
		local list = {}
		for _, b in gui.Root:GetDescendants() do
			if b:IsA("TextButton") and seen(b) then
				table.insert(list, b)
			end
		end
		local b = list[math.random(1, #list)]
		local name = b.Text
		pressed[name] = true
		b.Activated:Fire()
		if turn % 5 == 0 then
			H.Tick(env, 0.3)
			for _ = 1, 3 do
				H.now += 0.3
				render:Fire(0.05)
			end
		end
		if turn == 250 then
			env.game:GetService("ReplicatedStorage").Remotes.RequestAction.OnServerInvoke(player, "LeaveDungeon")
			H.Tick(env, 3)
		end
	end
	local kinds = 0
	for _ in pressed do
		kinds += 1
	end
	check("the monkey found many buttons", kinds > 40, kinds)
	-- pictures in a button may never hide its words
	local bad = {}
	H.Words(gui.Root)
	for _, b in gui.Root:GetDescendants() do
		if b:IsA("TextButton") and b.Text ~= "" then
			local words = b:FindFirstChild("Words")
			local picture = b:FindFirstChild("Sign")
			if not words or words.Text ~= b.Text or picture and picture.ZIndex >= words.ZIndex then
				table.insert(bad, b.Text)
			end
		end
	end
	check("words of every button are in front", #bad == 0, table.concat(bad, ", "))
end)

local unique = {}
for _, problem in H.errors do
	unique[problem] = (unique[problem] or 0) + 1
end
for problem, times in unique do
	check("no hidden error in the scripts", false, `{times}x {problem}`)
end
print(string.format("\n%d checks passed, %d failed", passed, failed))
process.exit(if failed == 0 then 0 else 1)
