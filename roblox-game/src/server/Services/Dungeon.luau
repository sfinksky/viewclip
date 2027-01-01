--!nonstrict
-- Server-side runs: waves 6 -> 3 -> boss, enemy AI, hits, drops and the one-time reward.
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

Dungeon.Runs = {} :: { [any]: any } -- session -> run
Dungeon.Clock = 0
Dungeon.Random = function()
	return math.random()
end
-- set by Bootstrap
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

local function spawnEnemy(run, def, position)
	run.NextEnemy += 1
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
	root:SetAttribute("DisplayName", def.Name)
	root:SetAttribute("Health", def.Health)
	root:SetAttribute("MaxHealth", def.Health)
	root:SetAttribute("State", "Spawn")
	root:SetAttribute("Radius", def.Radius)
	root.Parent = run.Enemies
	table.insert(run.Alive, { Def = def, Root = root, Health = def.Health, Position = position, Ready = Dungeon.Clock + 1.2 + 0.25 * #run.Alive })
end

local function startWave(run, index)
	run.Wave = index
	run.State = STATES[index]
	local def = run.Def.Waves[index]
	for i = 1, def.Count do
		local angle = if def.Count == 1 then 0 else math.rad(-62 + 124 * (i - 1) / (def.Count - 1))
		local r = if def.Count == 1 then 16 else 22 + (i % 2) * 6
		spawnEnemy(run, def, run.Origin + Vector3.new(math.sin(angle) * r, 0.5, -math.cos(angle) * r))
	end
	Dungeon.Changed(run.Session)
end

local function giveGems(run, amount, position)
	local p, drops = run.Session.Profile, {}
	for _ = 1, amount do
		local id = Rules.RollGem(run.Def, Dungeon.Random)
		if not p.Tutorial.FirstClear then -- the very first gem is always a craftable Common
			id = Gems.List[1].Id
			p.Tutorial.FirstClear = true
		end
		Rules.AddGem(p, id, 1)
		run.Loot[id] = (run.Loot[id] or 0) + 1
		table.insert(drops, id)
	end
	Dungeon.Feedback("Drop", { Player = run.Session.Player, Position = position, Gems = drops })
end

local function cleanup(run)
	if run.Cleaned then
		return
	end
	run.Cleaned = true
	Dungeon.Runs[run.Session] = nil
	usedSlots[run.Slot] = nil
	run.Arena:Destroy()
end

local function kill(run, index)
	local enemy = table.remove(run.Alive, index)
	enemy.Root:Destroy()
	if enemy.Marker then
		enemy.Marker:Destroy()
	end
	giveGems(run, enemy.Def.Gems, enemy.Position)
	if #run.Alive == 0 then
		if run.Wave < #run.Def.Waves then
			run.State = "Transition"
			run.NextAt = Dungeon.Clock + Dungeons.TransitionSeconds
		else
			run.State = "Completed" -- leaves the active states first: this block can run only once per run
			local gold, xp, levels = Rules.CompleteDungeon(run.Session.Profile, run.Def.Rank)
			run.Result = { Gold = gold, Xp = xp, Levels = levels, Gems = run.Loot, RunId = run.Id, Rank = run.Def.Rank, Name = run.Def.Name }
			run.EndAt = Dungeon.Clock + 180
			Dungeon.Feedback("Result", { Player = run.Session.Player, Result = run.Result })
		end
	end
	Dungeon.Changed(run.Session)
end

function Dungeon.Enter(session, rank): (boolean, string?)
	local def = if type(rank) == "string" then Dungeons.ByRank[rank] else nil
	if not def then
		return false, E.Invalid
	elseif not def.Open then
		return false, E.Locked
	elseif session.Profile.Level < def.MinLevel then
		return false, E.Level
	elseif Dungeon.Runs[session] then
		return false, E.InRun
	end
	local humanoid = humanoidAndRoot(session)
	if not humanoid then
		return false, E.Dead
	end
	local slot = 1
	while usedSlots[slot] do
		slot += 1
	end
	usedSlots[slot] = true
	local arena = World.BuildArenaE(slot)
	local enemies = Instance.new("Folder")
	enemies.Name = "Enemies"
	enemies.Parent = arena
	arena:SetAttribute("Owner", session.Player.UserId)
	arena.Parent = Workspace:FindFirstChild("ActiveDungeons")
	local run = {
		Id = HttpService:GenerateGUID(false), Session = session, Def = def, Slot = slot, Arena = arena, Enemies = enemies,
		Origin = World.ArenaOrigin(slot), State = "Starting", Wave = 0, Alive = {}, NextEnemy = 0, Loot = {}, Shots = {},
		NextAt = Dungeon.Clock + 3, LastAttack = -10, Cooldown = 0,
	}
	Dungeon.Runs[session] = run
	humanoid.Health = humanoid.MaxHealth
	session.Player.Character:PivotTo(CFrame.new(run.Origin + Vector3.new(0, 4, World.ArenaRadius - 10)))
	Rules.Tutorial(session.Profile, "EnterDungeon")
	Dungeon.Changed(session)
	return true
end

-- Leaving, dying or disconnecting: no completion reward, gems already earned stay.
function Dungeon.Leave(session): (boolean, string?)
	local run = Dungeon.Runs[session]
	if not run then
		return false, E.Invalid
	end
	cleanup(run)
	Dungeon.ToHub(session)
	Dungeon.Changed(session)
	return true
end
-- "Play again" on the result screen: only after a finished run, always as a completely new run.
function Dungeon.Retry(session): (boolean, string?)
	local run = Dungeon.Runs[session]
	if not run or run.State ~= "Completed" then
		return false, E.Invalid
	elseif not humanoidAndRoot(session) then
		return false, E.Dead
	end
	cleanup(run)
	return Dungeon.Enter(session, run.Def.Rank)
end
function Dungeon.Died(session)
	local run = Dungeon.Runs[session]
	if run then
		cleanup(run)
		Dungeon.Notify(session, if run.State == "Completed" then "Dungeon cleared!" else "You were defeated. Your gems are safe - try again for free!")
		Dungeon.Changed(session)
	end
end
function Dungeon.Disconnected(session)
	local run = Dungeon.Runs[session]
	if run then
		cleanup(run)
	end
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- The client only says "I attack". Target, distance, cooldown and damage are decided here.
function Dungeon.Attack(session): (boolean, string?)
	local run = Dungeon.Runs[session]
	local humanoid, root = humanoidAndRoot(session)
	if not run or not humanoid or not ACTIVE[run.State] then
		return false
	end
	local damage, cooldown, range, kind = Formulas.Attack(session.Profile)
	if not damage then
		return false, E.Equipped
	elseif Dungeon.Clock - run.LastAttack < run.Cooldown - 0.05 then -- the cooldown of the weapon used last
		return false
	elseif flat(root.Position - run.Origin).Magnitude > World.ArenaRadius + 4 then
		return false
	end
	run.LastAttack = Dungeon.Clock
	run.Cooldown = cooldown
	local best, bestDistance = nil, math.huge
	for _, enemy in run.Alive do
		local distance = flat(enemy.Position - root.Position).Magnitude - enemy.Def.Radius
		if distance < bestDistance then
			best, bestDistance = enemy, distance
		end
	end
	local hit = best ~= nil and bestDistance <= range
	Dungeon.Feedback("Swing", { UserId = session.Player.UserId, Kind = kind, Target = if hit then best.Root else nil })
	if hit then
		local delay = if kind == "Staff" then bestDistance / Balance.ProjectileSpeed else 0.15
		table.insert(run.Shots, { Enemy = best, Damage = damage, At = Dungeon.Clock + math.max(delay, 0.05) })
	end
	return true
end

local function resolveShots(run)
	for i = #run.Shots, 1, -1 do
		local shot = run.Shots[i]
		if Dungeon.Clock >= shot.At then
			table.remove(run.Shots, i)
			local index = table.find(run.Alive, shot.Enemy)
			if index then -- already defeated enemies cannot be hit or rewarded again
				local enemy = shot.Enemy
				enemy.Health -= shot.Damage
				enemy.Root:SetAttribute("Health", math.max(0, enemy.Health))
				Dungeon.Feedback("Hit", { Position = enemy.Position, Amount = shot.Damage, Radius = enemy.Def.Radius, Player = run.Session.Player })
				if enemy.Health <= 0 then
					kill(run, index)
				end
			end
		end
	end
end

local function hurtPlayer(run, humanoid, amount)
	local score = Formulas.ArmorScore(run.Session.Profile)
	local damage = math.max(1, Formulas.Round(amount * (1 - Formulas.Reduction(score))))
	humanoid:TakeDamage(damage)
	Dungeon.Feedback("Hurt", { Player = run.Session.Player, Amount = damage })
end

local function stepEnemy(run, enemy, dt, humanoid, target)
	local def = enemy.Def
	local now = Dungeon.Clock
	local offset = flat(target - enemy.Position)
	local distance = offset.Magnitude
	if enemy.HitAt then -- announced attack
		if now >= enemy.HitAt then
			local boss = def.Count == 1
			local center = if boss then enemy.SlamAt else enemy.Position
			local reach = if boss then Dungeons.SlamRadius else def.Reach + 1
			if enemy.Marker then
				enemy.Marker:Destroy()
				enemy.Marker = nil
			end
			enemy.HitAt = nil
			enemy.Ready = now + def.Pause
			enemy.Root:SetAttribute("State", "Strike")
			if flat(target - center).Magnitude <= reach and target.Y - run.Origin.Y < 9 then
				hurtPlayer(run, humanoid, def.Damage) -- last: a deadly hit ends the run and removes all enemies
			end
		end
		return
	end
	if now < enemy.Ready then
		return
	end
	if distance <= def.Reach then
		enemy.HitAt = now + def.Windup
		enemy.Root:SetAttribute("State", "Windup")
		if def.Count == 1 then -- ground slam in a clearly marked zone
			enemy.SlamAt = run.Origin + flat(target - run.Origin)
			local marker = Instance.new("Part")
			marker.Name = "SlamMarker"
			marker.Shape = Enum.PartType.Cylinder
			marker.Size = Vector3.new(0.3, Dungeons.SlamRadius * 2, Dungeons.SlamRadius * 2)
			marker.CFrame = CFrame.new(enemy.SlamAt + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90))
			marker.Color = Color3.fromRGB(255, 60, 50)
			marker.Material = Enum.Material.Neon
			marker.Transparency = 0.5
			marker.Anchored = true
			marker.CanCollide = false
			marker.CanQuery = false
			marker.CanTouch = false
			marker:SetAttribute("Seconds", def.Windup)
			marker.Parent = run.Arena
			enemy.Marker = marker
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

function Dungeon.Step(dt)
	Dungeon.Clock += dt
	for session, run in table.clone(Dungeon.Runs) do
		if run.State == "Starting" and Dungeon.Clock >= run.NextAt then
			startWave(run, 1)
		elseif run.State == "Transition" and Dungeon.Clock >= run.NextAt then
			startWave(run, run.Wave + 1)
		elseif ACTIVE[run.State] then
			resolveShots(run)
			if ACTIVE[run.State] then
				for _, enemy in table.clone(run.Alive) do
					local humanoid, root = humanoidAndRoot(session) -- again each time: the player may have just died
					if not humanoid then
						break
					end
					stepEnemy(run, enemy, dt, humanoid, root.Position)
				end
			end
		elseif run.State == "Completed" and Dungeon.Clock >= run.EndAt then
			Dungeon.Leave(session)
		end
	end
end

-- what the HUD may know
function Dungeon.View(session)
	local run = Dungeon.Runs[session]
	if not run then
		return nil
	end
	return { Rank = run.Def.Rank, Name = run.Def.Name, State = run.State, Wave = run.Wave, Waves = #run.Def.Waves, Left = #run.Alive, Result = run.Result }
end

return Dungeon
