-- A tiny stand-in for the Roblox engine around the real scripts of LevelUp.rbxl.
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local task = require("@lune/task")
local Env = require("../tools/env")
local H = { now = 1_800_000_000, store = {}, failLoads = false, errors = {} }

local function signal()
	local s = { list = {} }
	function s:Connect(fn)
		table.insert(s.list, fn)
		return { Disconnect = function()
			local i = table.find(s.list, fn)
			if i then
				table.remove(s.list, i)
			end
		end }
	end
	function s:Wait()
		task.wait()
	end
	function s:Fire(...)
		for _, fn in table.clone(s.list) do
			task.spawn(function(...)
				local ok, problem = xpcall(fn, function(e)
					return tostring(e) .. "\n" .. debug.traceback()
				end, ...)
				if not ok and not string.find(problem, "Instance has been destroyed", 1, true) then -- (real Roblox still lets you read a removed part, this stand-in does not) the tests look at this list at the end
					table.insert(H.errors, problem)
				end
			end, ...)
		end
	end
	return s
end
H.signal = signal

-- per-instance extra data, keyed by a hidden attribute
local extra, counter = {}, 0
local function data(inst)
	local id = inst:GetAttribute("__id")
	if not id then
		counter += 1
		id = counter
		inst:SetAttribute("__id", id)
	end
	extra[id] = extra[id] or {}
	return extra[id]
end
H.data = data
local function lazySignal(class, name)
	roblox.implementProperty(class, name, function(self)
		local d = data(self)
		d[name] = d[name] or signal()
		return d[name]
	end)
end
local function prop(class, name, default)
	roblox.implementProperty(class, name, function(self)
		local v = data(self)[name]
		return if v == nil then default else v
	end, function(self, value)
		data(self)[name] = value
	end)
end
for class, names in {
	Players = { "PlayerAdded", "PlayerRemoving" }, Player = { "CharacterAdded", "CharacterAppearanceLoaded" }, Humanoid = { "Died" }, RunService = { "Heartbeat", "RenderStepped", "PreSimulation" },
	RemoteEvent = { "OnClientEvent" }, TextButton = { "Activated", "MouseButton1Down", "MouseButton1Up" }, TextBox = { "FocusLost" }, MarketplaceService = { "PromptGamePassPurchaseFinished" }, GuiObject = { "InputBegan", "InputEnded", "MouseEnter", "MouseLeave" }, UserInputService = { "InputBegan", "InputEnded", "JumpRequest" }, ProximityPromptService = { "PromptTriggered" }, LogService = { "MessageOut" },
	Instance = { "ChildAdded", "ChildRemoved", "Destroying" },
} do
	for _, name in names do
		lazySignal(class, name)
	end
end
prop("Players", "LocalPlayer")
prop("Player", "Character")
prop("Humanoid", "SeatPart")
prop("Humanoid", "Sit", false)
prop("Humanoid", "TestMove", roblox.Vector3.new())
prop("Humanoid", "TestFloor", roblox.Enum.Material.Grass)
prop("BasePart", "TestVelocity", roblox.Vector3.new())
prop("RemoteFunction", "OnServerInvoke")
prop("MarketplaceService", "ProcessReceipt")
prop("UserInputService", "TestTouch", false)
prop("GuiBase2d", "TestSize", roblox.Vector2.new(1100, 620))
prop("Attachment", "WorldPosition", roblox.Vector3.new())
local method = roblox.implementMethod
H.asked = {} -- purchase windows that were opened
method("MarketplaceService", "PromptGamePassPurchase", function(_, player, id)
	table.insert(H.asked, { player, id })
end)
method("MarketplaceService", "PromptProductPurchase", function(_, player, id)
	table.insert(H.asked, { player, id })
end)
method("Instance", "WaitForChild", function(self, name)
	local found = self:FindFirstChild(name)
	if not found then
		error(`WaitForChild: {self:GetFullName()}.{name} does not exist`)
	end
	return found
end)
method("Instance", "GetPropertyChangedSignal", function(self, name)
	local d = data(self)
	d["changed_" .. name] = d["changed_" .. name] or signal()
	return d["changed_" .. name]
end)
method("Instance", "GetAttributeChangedSignal", function(self, name)
	local d = data(self)
	d["attribute_" .. name] = d["attribute_" .. name] or signal()
	return d["attribute_" .. name]
end)
method("LogService", "GetLogHistory", function()
	return {}
end)
method("Players", "GetPlayers", function(self)
	local list = {}
	for _, child in self:GetChildren() do
		if child.ClassName == "Player" then
			table.insert(list, child)
		end
	end
	return list
end)
method("Players", "GetPlayerByUserId", function(self, id)
	for _, child in self:GetPlayers() do
		if child.UserId == id then
			return child
		end
	end
	return nil
end)
method("Player", "HasAppearanceLoaded", function()
	return true
end)
method("Player", "Kick", function(self, reason)
	data(self).Kicked = reason or "kicked"
end)
method("Model", "PivotTo", function(self, cf)
	local root = self:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = cf
	end
end)
method("Humanoid", "TakeDamage", function(self, amount)
	if self.Health > 0 then
		self.Health = math.max(0, self.Health - amount)
		if self.Health <= 0 then
			self.Died:Fire()
		end
	end
end)
method("PolicyService", "GetPolicyInfoForPlayerAsync", function()
	return { ArePaidRandomItemsRestricted = H.restricted == true }
end)
method("RunService", "IsStudio", function()
	return H.studio == true
end)
method("HttpService", "GenerateGUID", function()
	counter += 1
	return "run-" .. counter
end)
method("DataModel", "IsLoaded", function()
	return true
end)
method("DataModel", "BindToClose", function(_, fn)
	H.close = fn
end)
method("Workspace", "GetServerTimeNow", function()
	return H.now
end)
method("Workspace", "BulkMoveTo", function(_, parts, frames)
	assert(#parts == #frames, "BulkMoveTo needs one CFrame per part")
	for i, p in parts do
		p.CFrame = frames[i]
	end
end)
prop("Sound", "TestPlaying", false)
method("Sound", "Play", function(self)
	self.TestPlaying = true
end)
method("Sound", "Stop", function(self)
	self.TestPlaying = false
end)
method("TweenService", "Create", function()
	return { Play = function() end }
end)
H.messages = {}
method("RemoteEvent", "FireClient", function(self, player, ...)
	-- what really crosses the network: plain data, no functions, no mixed tables
	H.messages[self.Name] = { player, ... }
	H.log = H.log or {}
	table.insert(H.log, { self.Name, ... })
	if H.onClient then
		H.onClient(self, player, ...)
	end
end)
method("RemoteEvent", "FireAllClients", function(self, ...)
	table.insert(H.log or {}, { self.Name, ... })
	if H.onClient then
		H.onClient(self, nil, ...)
	end
end)
method("RemoteFunction", "InvokeServer", function(self, ...)
	return self.OnServerInvoke(H.client, ...)
end)

-- DataStore that keeps JSON, so anything that cannot be saved fails here too
local store = {}
function store:GetAsync(key)
	if H.failLoads then
		error("service unavailable")
	end
	return H.store[key] and serde.decode("json", H.store[key]) or nil
end
function store:UpdateAsync(key, fn)
	if H.failLoads then
		error("service unavailable")
	end
	local new = fn(store:GetAsync(key))
	if new ~= nil then
		H.store[key] = serde.encode("json", new)
	end
	return new
end
method("DataStoreService", "GetDataStore", function()
	return store
end)

-- sorted numbers, like the real OrderedDataStore: only whole numbers
H.top = {}
method("DataStoreService", "GetOrderedDataStore", function(_, name)
	H.top[name] = H.top[name] or {}
	local list = {}
	function list:SetAsync(key, value)
		assert(type(key) == "string" and type(value) == "number" and value % 1 == 0, "only whole numbers")
		H.top[name][key] = value
	end
	function list:GetSortedAsync(_, size)
		local page = {}
		for key, value in H.top[name] do
			table.insert(page, { key = key, value = value })
		end
		table.sort(page, function(a, b)
			return a.value > b.value
		end)
		while #page > size do
			table.remove(page)
		end
		return { GetCurrentPage = function()
			return page
		end }
	end
	return list
end)
method("Players", "GetNameFromUserIdAsync", function(_, id)
	return "User" .. id
end)

function H.Server(jobId)
	local env = Env.Open("LevelUp.rbxl")
	env.jobId = jobId
	local fastTask = table.clone(task)
	fastTask.wait = function(seconds)
		H.now += if H.freeze then 0 else seconds or 0 -- freeze: only the test moves the clock
		return task.wait()
	end
	fastTask.delay = function(_, fn, ...)
		return task.delay(0.001, fn, ...)
	end
	env.base.task = fastTask
	env.base.os = { time = function()
		return math.floor(H.now)
	end, clock = function()
		return H.now
	end }
	env.base.print = function() end
	env.game.JobId = jobId
	return env
end
function H.Start(env)
	local scripts = env.game:GetService("ServerScriptService")
	env.run(scripts:FindFirstChild("Bootstrap"), "Bootstrap")
	return env
end
function H.Character(player)
	local m = roblox.Instance.new("Model")
	local sizes = { Head = { 1.2, 1.2, 1.2 }, HumanoidRootPart = { 2, 2, 1 }, UpperTorso = { 2, 1.6, 1 }, LowerTorso = { 2, 0.4, 1 }, RightHand = { 1, 0.3, 1 } }
	for _, side in { "Left", "Right" } do
		for _, limb in { "UpperArm", "LowerArm", "UpperLeg", "LowerLeg", "Foot" } do
			sizes[side .. limb] = { 1, if limb == "Foot" then 0.3 else 1.2, 1 }
		end
	end
	for name, s in sizes do
		local p = roblox.Instance.new("Part")
		p.Name = name
		p.Size = roblox.Vector3.new(s[1], s[2], s[3])
		p.CFrame = roblox.CFrame.new(0, 4, 62)
		p.Parent = m
	end
	local humanoid = roblox.Instance.new("Humanoid")
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.Parent = m
	m.Parent = player.Parent.Parent:GetService("Workspace")
	player.Character = m
	player.CharacterAdded:Fire(m)
	return m
end
function H.Join(env, userId, name)
	local players = env.game:GetService("Players")
	local player = roblox.Instance.new("Player")
	player.Name = name
	pcall(function()
		player.UserId = userId
	end)
	player.DisplayName = name
	player.Parent = players
	players.PlayerAdded:Fire(player)
	task.wait(0.01)
	H.Character(player)
	task.wait(0.01)
	return player
end
function H.Leave(env, player)
	local players = env.game:GetService("Players")
	players.PlayerRemoving:Fire(player)
	player.Parent = nil
	task.wait(0.02)
end
-- the stand-in does not notice changed properties: tell the labels on the buttons
function H.Words(root)
	for _, b in root:GetDescendants() do
		if b:IsA("TextButton") then
			for _, name in { "Text", "TextSize", "TextColor3" } do
				b:GetPropertyChangedSignal(name):Fire()
			end
		end
	end
end
function H.Tick(env, seconds)
	local heartbeat = env.game:GetService("RunService").Heartbeat
	for _ = 1, math.ceil(seconds / 0.05) do
		H.now += 0.05
		heartbeat:Fire(0.05)
	end
	task.wait()
end
function H.Call(env, player, ...)
	return env.game:GetService("ReplicatedStorage").Remotes.RequestAction.OnServerInvoke(player, ...)
end
return H
