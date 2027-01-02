--!nonstrict
-- Server-side runs for 1-3 players (and the shared world boss): waves 6 -> 3 -> boss,
-- enemy AI, marked boss attacks, hits, personal drops and the one-time reward.
-- Time comes only from Step(dt), so a run can be replayed exactly in tests.
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Dungeons = require(Shared.Config.Dungeons)
local Gems = require(Shared.Config.Gems)
local Text = require(Shared.Config.Text)
local Formulas = require(Shared.Util.Formulas)
local Rules = require(script.Parent.Rules)
local World = require(script.Parent.World)

local Dungeon = {}
local E = Text.Error
local ACTIVE = { Wave1 = true, Wave2 = true, Boss = true }
local STATES = { "Wave1", "Wave2", "Boss" }
local HIT = 100 -- world boss: one sword hit

Dungeon.Runs = {} :: { [any]: any } -- session -> run (party members share one run)
Dungeon.World = nil :: any
Dungeon.Clock = 0
Dungeon.Random = function()
	return math.random()
end
-- set by Bootstrap
Dungeon.Now = os.time
Dungeon.Notify = function(_session, _message) end
Dungeon.Feedback = function(_kind, _data) end
Dungeon.Changed = function(_session) end
Dungeon.ToHub = function(_session) end

local usedSlots = {}

local function humanoidAndRoot(session)
	local character = session.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return humanoid, root
	end
	return nil, nil
end
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function changedAll(run)
	for _, member in run.Members do
		Dungeon.Changed(member.Session)
	end
end
local function memberOf(run, session)
	for i, member in run.Members do
		if member.Session == session then
			return member, i
		end
	end
	return nil, nil
end

-------------------------------------------------------------- waves
local function spawnEnemy(run, def, wave, position)
	run.NextEnemy += 1
	local scale = def.Scale or 1
	local health = def.Health
	if run.World then
		health = Balance.WorldBoss.HitsPerPlayer * HIT * #run.Members
	else
		health = Formulas.Round(health * Balance.PartyHealth[run.Size] * (if run.Hard then Balance.Hard.Health else 1))
	end
	local root = Instance.new("Part")
	root.Name = "Enemy" .. run.NextEnemy
	root.Size = Vector3.new(def.Radius * 2, def.Radius * 2, def.Radius * 2)
	root.CFrame = CFrame.new(position)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	-- clients build and animate the visible model from these attributes
	root:SetAttribute("EnemyId", def.Id)
	root:SetAttribute("Boss", def.Boss == true) -- clients show the entrance
	root:SetAttribute("DisplayName", if run.Hard then def.Name .. " (Hard)" else def.Name)
	root:SetAttribute("Health", health)
	root:SetAttribute("MaxHealth", health)
	root:SetAttribute("State", "Spawn")
	root:SetAttribute("Radius", def.Radius)
	root:SetAttribute("Height", def.Height * scale)
	root:SetAttribute("Scale", scale)
	root.Parent = run.Enemies
	table.insert(run.Alive, { Def = def, Wave = wave, Root = root, Health = health, MaxHealth = health, Position = position, Ready = Dungeon.Clock + (if def.Boss then 2.2 else 1.2) + 0.25 * #run.Alive, Pattern = 0 })
end

local function startWave(run, index)
	run.Wave = index
	local def = run.Def.Waves[index]
	run.State = if def.Boss then "Boss" else STATES[index]
	for i = 1, def.Count do
		local angle = if def.Count == 1 then 0 else math.rad(-62 + 124 * (i - 1) / (def.Count - 1))
		local r = if def.Count == 1 then 16 else 22 + (i % 2) * 6
		spawnEnemy(run, def, index, run.Origin + Vector3.new(math.sin(angle) * r, 0.5, -math.cos(angle) * r))
	end
	changedAll(run)
end

Dungeon.ServerLuck = function() -- set by Bootstrap
	return 1
end
local function giveGems(run, amount, position)
	for _, member in run.Members do -- everybody gets own gems; nobody can take them away
		local p, drops = member.Session.Profile, {}
		for _ = 1, amount do
			local id = Rules.RollGem(run.Def, Dungeon.Random, Formulas.Luck(p), Dungeon.ServerLuck())
			if not p.Tutorial.FirstClear then -- the very first gem is always a craftable Common
				id = Gems.List[1].Id
				p.Tutorial.FirstClear = true
			end
			Rules.AddGem(p, id, 1)
			member.Loot[id] = (member.Loot[id] or 0) + 1
			table.insert(drops, id)
		end
		if amount > 0 then
			Dungeon.Feedback("Drop", { Player = member.Session.Player, Position = position, Gems = drops })
		end
	end
end

local function cleanup(run)
	if run.Cleaned then
		return
	end
	run.Cleaned = true
	for _, member in run.Members do
		Dungeon.Runs[member.Session] = nil
	end
	if Dungeon.World == run then
		Dungeon.World = nil
	end
	usedSlots[run.Slot] = nil
	run.Arena:Destroy()
end

local function clearHazards(enemy)
	for _, hazard in enemy.Hazards or {} do
		for _, part in hazard.Parts do
			part:Destroy()
		end
	end
	enemy.Hazards = nil
end

local function complete(run)
	run.State = "Completed" -- leaves the active states first: this can run only once per run
	run.EndAt = Dungeon.Clock + 180
	for _, member in run.Members do
		local p = member.Session.Profile
		local result = nil
		if run.World then
			if member.Hits >= Balance.WorldBoss.MinHits then
				local gold, xp = Balance.WorldBoss.Gold, Balance.WorldBoss.Xp
				p.Gold += gold
				Rules.Count(p, "WorldBoss")
				result = { Gold = gold, Xp = xp, Levels = Rules.AddXp(p, xp) }
			else
				result = { Gold = 0, Xp = 0, Levels = 0, Note = "Hit the boss at least 10 times to get the reward." }
			end
		else
			result = Rules.CompleteDungeon(p, run.Def.Rank, Dungeon.Now(), Dungeon.Random, run.Hard, member.Friend)
			if result.Secret then
				member.Loot[result.Secret] = (member.Loot[result.Secret] or 0) + 1
			end
		end
		result.Gems, result.RunId, result.Rank, result.Name = member.Loot, run.Id, run.Def.Rank, run.Def.Name
		result.Hard, result.Leader, result.World, result.Friend = run.Hard, run.Members[1] == member, run.World, member.Friend
		member.Result = result
		Dungeon.Feedback("Result", { Player = member.Session.Player, Result = result })
	end
end

local function kill(run, index, by)
	local enemy = table.remove(run.Alive, index)
	clearHazards(enemy)
	enemy.Root:Destroy()
	if by and not run.World then
		Rules.AddKill(by.Session.Profile, by.Gem, enemy.Wave)
	end
	giveGems(run, enemy.Def.Gems, enemy.Position)
	if #run.Alive == 0 then
		if run.Wave < #run.Def.Waves then
			run.State = "Transition"
			run.NextAt = Dungeon.Clock + Dungeons.TransitionSeconds
		else
			complete(run)
		end
	end
	changedAll(run)
end

-------------------------------------------------------------- enter and leave
local function newMember(session)
	return { Session = session, Loot = {}, LastAttack = -10, Cooldown = 0, Hits = 0, Friend = false }
end
local function newRun(def, members, hard, world)
	local slot = 1
	while usedSlots[slot] do
		slot += 1
	end
	usedSlots[slot] = true
	local arena = World.BuildArena(def.Theme, slot)
	local enemies = Instance.new("Folder")
	enemies.Name = "Enemies"
	enemies.Parent = arena
	arena:SetAttribute("Theme", def.Theme)
	arena.Parent = Workspace:FindFirstChild("ActiveDungeons")
	return {
		Id = HttpService:GenerateGUID(false), Members = members, Size = math.min(#members, Balance.MaxParty), Def = def, Hard = hard, World = world, Slot = slot, Arena = arena, Enemies = enemies,
		Origin = World.ArenaOrigin(slot), Radius = World.Radius(def.Theme), State = "Starting", Wave = 0, Alive = {}, NextEnemy = 0, Shots = {}, NextAt = Dungeon.Clock + (if world then 8 else 3),
	}
end
local function place(run, session, index)
	local humanoid = humanoidAndRoot(session)
	Dungeon.Runs[session] = run
	if humanoid then
		humanoid.Health = humanoid.MaxHealth
		World.StandUp(session.Player.Character)
		session.Player.Character:PivotTo(CFrame.new(run.Origin + Vector3.new((index - 2) * 5, 4, run.Radius - 10)))
	end
end

function Dungeon.Check(session, rank, hard): (boolean, string?)
	local def = if type(rank) == "string" then Dungeons.ByRank[rank] else nil
	if not def then
		return false, E.Invalid
	elseif session.Profile.Level < def.MinLevel then
		return false, E.Level
	elseif hard and not session.Profile.Progress.Clears[rank] then
		return false, E.HardLocked
	elseif Dungeon.Runs[session] then
		return false, E.InRun
	elseif not humanoidAndRoot(session) then
		return false, E.Dead
	end
	return true, nil
end

-- sessions: 1 to 3 players, the first one is the leader
function Dungeon.Enter(sessions, rank, hard): (boolean, string?)
	hard = hard == true
	if #sessions < 1 or #sessions > Balance.MaxParty then
		return false, E.Invalid
	end
	for _, session in sessions do
		local ok, message = Dungeon.Check(session, rank, hard)
		if not ok then
			return false, if #sessions > 1 and message == E.Level then E.PartyLevel else message
		end
	end
	local members = {}
	for _, session in sessions do
		table.insert(members, newMember(session))
	end
	local run = newRun(Dungeons.ByRank[rank], members, hard, false)
	for i, member in members do
		place(run, member.Session, if #members == 1 then 2 else i)
		Rules.Tutorial(member.Session.Profile, "EnterDungeon")
		if #members > 1 then
			task.spawn(function() -- small free bonus for playing with a Roblox friend
				for _, other in sessions do
					local ok, friends = pcall(function()
						return other ~= member.Session and member.Session.Player:IsFriendsWith(other.Player.UserId)
					end)
					member.Friend = member.Friend or (ok and friends == true)
				end
			end)
		end
	end
	changedAll(run)
	return true, nil
end

function Dungeon.EnterWorld(session): (boolean, string?)
	if Dungeon.Runs[session] then
		return false, E.InRun
	elseif not humanoidAndRoot(session) then
		return false, E.Dead
	end
	local run = Dungeon.World
	if run and run.State == "Completed" then
		return false, "The Colossus was just defeated. Try again in a moment."
	elseif run and #run.Members >= Balance.MaxPlayers then
		return false, E.PartyFull
	elseif run then
		table.insert(run.Members, newMember(session))
		local boss = run.Alive[1]
		if boss then -- one more helper, a bit more health
			local extra = Balance.WorldBoss.HitsPerPlayer * HIT
			boss.Health += extra
			boss.MaxHealth += extra
			boss.Root:SetAttribute("MaxHealth", boss.MaxHealth)
			boss.Root:SetAttribute("Health", boss.Health)
		end
	else
		run = newRun(Dungeons.WorldBoss, { newMember(session) }, false, true)
		Dungeon.World = run
	end
	place(run, session, #run.Members % 5)
	changedAll(run)
	return true, nil
end

-- One player goes; the others keep fighting. No completion reward for leaving early.
local function remove(run, session)
	local _, index = memberOf(run, session)
	Dungeon.Runs[session] = nil
	if index then
		table.remove(run.Members, index)
	end
	if #run.Members == 0 then
		cleanup(run)
		return
	end
	local boss = run.Alive[1]
	if run.World and boss then
		local keep = #run.Members / (#run.Members + 1)
		boss.Health = math.max(1, math.floor(boss.Health * keep))
		boss.MaxHealth = math.floor(boss.MaxHealth * keep)
		boss.Root:SetAttribute("MaxHealth", boss.MaxHealth)
		boss.Root:SetAttribute("Health", boss.Health)
	end
	changedAll(run)
end

function Dungeon.Leave(session): (boolean, string?)
	local run = Dungeon.Runs[session]
	if not run then
		return false, E.Invalid
	end
	remove(run, session)
	Dungeon.ToHub(session)
	Dungeon.Changed(session)
	return true, nil
end
-- "Play again" on the result screen: always a completely new run with everybody who is still there.
function Dungeon.Retry(session): (boolean, string?)
	local run = Dungeon.Runs[session]
	if not run or run.State ~= "Completed" or run.World then
		return false, E.Invalid
	elseif run.Members[1].Session ~= session then
		return false, E.PartyLeader
	end
	local sessions = {}
	for _, member in run.Members do
		if humanoidAndRoot(member.Session) then
			table.insert(sessions, member.Session)
		end
	end
	if not table.find(sessions, session) then
		return false, E.Dead
	end
	local rank, hard = run.Def.Rank, run.Hard
	cleanup(run)
	return Dungeon.Enter(sessions, rank, hard)
end
function Dungeon.Died(session)
	local run = Dungeon.Runs[session]
	if run then
		local done = run.State == "Completed"
		remove(run, session)
		Dungeon.Notify(session, if done then "Dungeon cleared!" else "You were defeated. Your gems are safe - try again for free!")
		Dungeon.Changed(session)
	end
end
function Dungeon.Disconnected(session)
	local run = Dungeon.Runs[session]
	if run then
		remove(run, session)
	end
end

-------------------------------------------------------------- player attacks
-- The client only says "I attack". Target, distance, cooldown and damage are decided here.
function Dungeon.Attack(session): (boolean, string?)
	local run = Dungeon.Runs[session]
	local humanoid, root = humanoidAndRoot(session)
	if not run or not humanoid or not ACTIVE[run.State] then
		return false, nil
	end
	local member = memberOf(run, session)
	local damage, cooldown, range, kind = Formulas.Attack(session.Profile)
	if not damage then
		return false, E.Equipped
	elseif Dungeon.Clock - member.LastAttack < member.Cooldown - 0.05 then -- the cooldown of the weapon used last
		return false, nil
	elseif flat(root.Position - run.Origin).Magnitude > run.Radius + 4 then
		return false, nil
	end
	member.LastAttack = Dungeon.Clock
	member.Cooldown = cooldown
	local best, bestDistance = nil, math.huge
	for _, enemy in run.Alive do
		local distance = flat(enemy.Position - root.Position).Magnitude - enemy.Def.Radius
		if distance < bestDistance then
			best, bestDistance = enemy, distance
		end
	end
	local hit = best ~= nil and bestDistance <= range
	local weapon = session.Profile.Gear[session.Profile.Equipped.Weapon]
	Dungeon.Feedback("Swing", { UserId = session.Player.UserId, Kind = kind, Gem = weapon.Gem, Target = if hit then best.Root else nil })
	if hit then
		local delay = if kind == "Staff" then bestDistance / Balance.ProjectileSpeed else 0.15
		if run.World then
			damage = if kind == "Staff" then Balance.WorldBoss.StaffHit * HIT else HIT
		end
		table.insert(run.Shots, { Enemy = best, Damage = damage, Member = member, Gem = weapon.Gem, At = Dungeon.Clock + math.max(delay, 0.05) })
	end
	return true, nil
end

local function resolveShots(run)
	for i = #run.Shots, 1, -1 do
		local shot = run.Shots[i]
		if Dungeon.Clock >= shot.At then
			table.remove(run.Shots, i)
			local index = table.find(run.Alive, shot.Enemy)
			if index and table.find(run.Members, shot.Member) then -- already defeated enemies cannot be hit or rewarded again
				local enemy = shot.Enemy
				enemy.Health -= shot.Damage
				shot.Member.Hits += 1
				enemy.Root:SetAttribute("Health", math.max(0, enemy.Health))
				Dungeon.Feedback("Hit", { Position = enemy.Position, Amount = shot.Damage, Height = enemy.Def.Height * (enemy.Def.Scale or 1), Player = shot.Member.Session.Player })
				if enemy.Health <= 0 then
					kill(run, index, { Session = shot.Member.Session, Gem = shot.Gem })
				end
			end
		end
	end
end

-------------------------------------------------------------- enemy attacks
local function hurt(run, member, humanoid, amount)
	local damage
	if run.World then
		damage = humanoid.MaxHealth * Balance.WorldBoss.DamageShare
	else
		amount *= Balance.PartyDamage[run.Size] * (if run.Hard then Balance.Hard.Damage else 1)
		damage = amount * (1 - Formulas.Reduction(Formulas.ArmorScore(member.Session.Profile)))
	end
	damage = math.max(1, Formulas.Round(damage))
	Dungeon.Feedback("Hurt", { Player = member.Session.Player, Amount = damage })
	humanoid:TakeDamage(damage) -- last: a deadly hit removes the player from the run
end

-- Marked zones. Everything a boss does is visible on the ground before it hurts.
local RED, SAFE = Color3.fromRGB(255, 60, 50), Color3.fromRGB(90, 230, 120)
local function marker(run, className, size, cf, seconds, color)
	local part = Instance.new(className)
	part.Name = "SlamMarker"
	part.Size = size
	part.CFrame = cf
	part.Color = color or RED
	part.Material = Enum.Material.Neon
	part.Transparency = 0.55
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part:SetAttribute("Seconds", seconds)
	part:SetAttribute("Safe", color == SAFE)
	part.Parent = run.Arena
	return part
end
local UP = Vector3.new(0, 1, 0)
local function disc(run, center, radius, height, seconds, color)
	local part = marker(run, "Part", Vector3.new(0.3, radius * 2, radius * 2), CFrame.new(center + UP * height) * CFrame.Angles(0, 0, math.rad(90)), seconds, color)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function addHazard(enemy, at, inside, parts, damage)
	table.insert(enemy.Hazards, { At = at, Inside = inside, Parts = parts, Damage = damage })
	enemy.HitAt = math.max(enemy.HitAt or 0, at)
end
local function circle(run, enemy, center, radius, seconds)
	addHazard(enemy, Dungeon.Clock + seconds, function(p)
		return flat(p - center).Magnitude <= radius
	end, { disc(run, center, radius, 0.6, seconds) })
end
local function inArena(run, p)
	local offset = flat(p - run.Origin)
	if offset.Magnitude > run.Radius - 3 then
		offset = offset.Unit * (run.Radius - 3)
	end
	return run.Origin + offset
end
local PATTERNS = {}
function PATTERNS.Slam(run, enemy, target, seconds)
	circle(run, enemy, inArena(run, target), if run.World then 13 else 9, seconds)
end
function PATTERNS.Shockwave(run, enemy, _target, seconds)
	circle(run, enemy, inArena(run, enemy.Position), if run.World then 22 else 15, seconds)
end
function PATTERNS.Core(run, enemy, _target, seconds)
	circle(run, enemy, inArena(run, enemy.Position), 21, seconds + 0.9)
end
function PATTERNS.Crystals(run, enemy, target, seconds)
	circle(run, enemy, inArena(run, target), 6, seconds)
	for i = 1, if run.World then 8 else 5 do
		local angle, r = i * 1.257 + Dungeon.Random() * 0.8, 11 + Dungeon.Random() * 12
		circle(run, enemy, inArena(run, target + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)), 6, seconds + i * 0.22)
	end
end
function PATTERNS.Pulse(run, enemy, _target, seconds)
	-- first the outer ring (the green middle is safe), then the middle
	local center, inner, outer = inArena(run, enemy.Position), 11, if run.World then 30 else 24
	addHazard(enemy, Dungeon.Clock + seconds, function(p)
		local d = flat(p - center).Magnitude
		return d > inner and d <= outer
	end, { disc(run, center, outer, 0.6, seconds), disc(run, center, inner, 0.75, seconds, SAFE) })
	enemy.Later = { At = Dungeon.Clock + seconds + 0.1, Center = center, Radius = inner }
	enemy.HitAt = Dungeon.Clock + seconds + 1.7
end
function PATTERNS.Breath(run, enemy, target, seconds)
	local tip = inArena(run, enemy.Position)
	local dir = flat(target - enemy.Position)
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, 1)
	local length, width = 36, 16
	local parts = {}
	for _, s in { 1, -1 } do -- two flat wedges make one triangle with its tip at the boss
		local x = UP * s
		local y = dir:Cross(x)
		table.insert(parts, marker(run, "WedgePart", Vector3.new(0.3, width, length), CFrame.fromMatrix(tip + UP * 0.6 + dir * length / 2 + y * width / 2, x, y, dir), seconds))
	end
	addHazard(enemy, Dungeon.Clock + seconds, function(p)
		local offset = flat(p - tip)
		local along = offset:Dot(dir)
		return along > 0 and along <= length and (offset - dir * along).Magnitude <= along * width / length
	end, parts)
end
function PATTERNS.Beams(run, enemy, target, seconds)
	local center = inArena(run, enemy.Position)
	local dir = flat(target - enemy.Position)
	local base = if dir.Magnitude > 0.1 then math.atan2(dir.X, dir.Z) else 0
	for i = 0, 2 do
		local angle = base + i * math.pi / 3
		local along = Vector3.new(math.sin(angle), 0, math.cos(angle))
		addHazard(enemy, Dungeon.Clock + seconds + i * 0.15, function(p)
			local offset = flat(p - center)
			return (offset - along * offset:Dot(along)).Magnitude <= 3.5
		end, { marker(run, "Part", Vector3.new(7, 0.3, run.Radius * 2), CFrame.lookAt(center + UP * (0.6 + i * 0.02), center + UP * (0.6 + i * 0.02) + along), seconds) })
	end
end

local function resolveHazards(run, enemy)
	for i = #enemy.Hazards, 1, -1 do
		local hazard = enemy.Hazards[i]
		if Dungeon.Clock >= hazard.At then
			table.remove(enemy.Hazards, i)
			for _, part in hazard.Parts do
				part:SetAttribute("Strike", true) -- clients turn this into an impact effect
				part:Destroy()
			end
			for _, member in table.clone(run.Members) do
				local humanoid, root = humanoidAndRoot(member.Session)
				if humanoid and hazard.Inside(root.Position) and root.Position.Y - run.Origin.Y < 12 then
					hurt(run, member, humanoid, enemy.Def.Damage)
				end
			end
			if run.Cleaned then
				return
			end
		end
	end
	local later = enemy.Later
	if later and Dungeon.Clock >= later.At then
		enemy.Later = nil
		circle(run, enemy, later.Center, later.Radius, 1.6)
	end
end

local function stepEnemy(run, enemy, dt, humanoid, root, member)
	local def, now, target = enemy.Def, Dungeon.Clock, root.Position
	local offset = flat(target - enemy.Position)
	local distance = offset.Magnitude
	if enemy.HitAt then -- announced attack
		if def.Boss then
			resolveHazards(run, enemy)
			if run.Cleaned or now < enemy.HitAt or #enemy.Hazards > 0 then
				return
			end
		elseif now < enemy.HitAt then
			return
		end
		enemy.HitAt = nil
		enemy.Ready = now + def.Pause * (if run.Hard then 0.75 else 1)
		enemy.Root:SetAttribute("State", "Strike")
		if not def.Boss and distance <= def.Reach + 1 and target.Y - run.Origin.Y < 12 then
			hurt(run, member, humanoid, def.Damage)
		end
		return
	elseif now < enemy.Ready then
		return
	end
	if distance <= def.Reach then
		local seconds = def.Windup * (if run.Hard then 0.85 else 1)
		enemy.Root.CFrame = CFrame.lookAt(enemy.Position, enemy.Position + (if distance > 0.1 then offset else Vector3.new(0, 0, 1)))
		enemy.Root:SetAttribute("State", "Windup")
		if def.Boss then
			enemy.Hazards, enemy.HitAt = {}, 0
			enemy.Pattern = enemy.Pattern % #def.Attacks + 1
			enemy.Root:SetAttribute("Attack", def.Attacks[enemy.Pattern])
			PATTERNS[def.Attacks[enemy.Pattern]](run, enemy, target, seconds)
			if run.Hard and def.Attacks[enemy.Pattern] ~= "Slam" then -- Hard: one extra marked zone
				circle(run, enemy, inArena(run, target), 7, seconds + 0.5)
			end
		else
			enemy.HitAt = now + seconds
		end
		return
	end
	-- walk towards the player, keep some space between each other
	local push = Vector3.zero
	for _, other in run.Alive do
		if other ~= enemy then
			local away = flat(enemy.Position - other.Position)
			local gap = away.Magnitude
			if gap < def.Radius * 2.4 and gap > 0.01 then
				push += away.Unit * (1 - gap / (def.Radius * 2.4))
			end
		end
	end
	local direction = offset.Unit + push * 1.5
	if direction.Magnitude > 0.05 then
		enemy.Position += direction.Unit * def.Speed * dt
		enemy.Root.CFrame = CFrame.lookAt(enemy.Position, enemy.Position + offset.Unit)
	end
	if enemy.Root:GetAttribute("State") ~= "Walk" then
		enemy.Root:SetAttribute("State", "Walk")
	end
end

local function nearestMember(run, position)
	local best, bestDistance, bestHumanoid, bestRoot = nil, math.huge, nil, nil
	for _, member in run.Members do
		local humanoid, root = humanoidAndRoot(member.Session)
		if humanoid then
			local distance = flat(root.Position - position).Magnitude
			if distance < bestDistance then
				best, bestDistance, bestHumanoid, bestRoot = member, distance, humanoid, root
			end
		end
	end
	return best, bestHumanoid, bestRoot
end

function Dungeon.Step(dt)
	Dungeon.Clock += dt
	local runs = {}
	for _, run in Dungeon.Runs do
		runs[run] = true
	end
	for run in runs do
		if run.Cleaned then
			continue
		elseif (run.State == "Starting" or run.State == "Transition") and Dungeon.Clock >= run.NextAt then
			startWave(run, run.Wave + 1)
		elseif ACTIVE[run.State] then
			resolveShots(run)
			for _, enemy in if ACTIVE[run.State] then table.clone(run.Alive) else {} do
				local member, humanoid, root = nearestMember(run, enemy.Position) -- again each time: somebody may have just died
				if not member or run.Cleaned then
					break
				end
				stepEnemy(run, enemy, dt, humanoid, root, member)
			end
		elseif run.State == "Completed" and Dungeon.Clock >= run.EndAt then
			for _, member in table.clone(run.Members) do
				Dungeon.Leave(member.Session)
			end
		end
	end
end

function Dungeon.IsFighting(session): boolean
	local run = Dungeon.Runs[session]
	return run ~= nil and run.State ~= "Completed"
end

-- what the HUD shows
function Dungeon.View(session)
	local run = Dungeon.Runs[session]
	if not run then
		return nil
	end
	local names = {}
	for _, member in run.Members do
		table.insert(names, member.Session.Player.DisplayName)
	end
	return { Rank = run.Def.Rank, Name = run.Def.Name, Theme = run.Def.Theme, State = run.State, Wave = run.Wave, Waves = #run.Def.Waves, Left = #run.Alive, Hard = run.Hard, World = run.World, Members = names }
end

return Dungeon
