--!nonstrict
-- Three big boards in the village: most gold per second, most time played, most Robux spent in this game.
-- All servers share them (OrderedDataStore). Without saving (Studio test) they show only the players of this server.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Formulas = require(Shared.Util.Formulas)
local Rules = require(script.Parent.Rules)
local DataStore = require(script.Parent.DataStore)

local SHOWN, READ, WRITE = 10, 120, 300 -- rows, seconds between reading, seconds between writing one player
local Leaderboards = {}
-- Value: whole numbers only, so gold per second is counted in hundredths
local LISTS = {
	Rate = { Value = function(p) -- without paid extras, so that it stays fair
		return math.floor(Rules.BaseRate(p) * 100 + 0.5)
	end, Show = function(value)
		return string.format("%g", value / 100) .. " gold/s"
	end },
	Time = { Value = function(p)
		return math.floor(p.Counters.Seconds or 0)
	end, Show = function(value)
		return if value >= 3600 then `{Formulas.Comma(value // 3600)} h {value % 3600 // 60} min` else `{value // 60} min`
	end },
	Robux = { Value = function(p)
		return math.floor(p.Counters.Robux or 0)
	end, Show = function(value)
		return `{utf8.char(0xE002)} {Formulas.Comma(value)}`
	end },
}
local stores, saved, names, lastRead = {}, {}, {}, -math.huge

local function store(id)
	if DataStore.Memory then
		return nil
	elseif not stores[id] then
		local ok, result = pcall(function()
			return DataStoreService:GetOrderedDataStore(`LevelUp_Top_{id}_{if RunService:IsStudio() then "Dev" else "Live"}_v1`)
		end)
		stores[id] = if ok then result else nil
	end
	return stores[id]
end
local function nameOf(userId)
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if not ok then
			return "Player"
		end
		names[userId] = name
	end
	return names[userId]
end
local function read()
	for id in LISTS do
		local from = store(id)
		local ok, page = pcall(function()
			return if from then from:GetSortedAsync(false, SHOWN):GetCurrentPage() else nil
		end)
		if ok and page then
			saved[id] = {}
			for _, entry in page do
				saved[id][tonumber(entry.key) or 0] = entry.value
			end
		end
	end
end
-- stores the numbers of one player; only when they changed and not too often
function Leaderboards.Submit(session, leaving)
	if not leaving and os.clock() - (session.TopAt or -math.huge) < WRITE then
		return
	end
	session.TopAt = os.clock()
	session.TopSent = session.TopSent or {}
	for id, list in LISTS do
		local value, to = list.Value(session.Profile), store(id)
		if to and value > 0 and session.TopSent[id] ~= value then
			if pcall(to.SetAsync, to, tostring(session.Player.UserId), value) then
				session.TopSent[id] = value
			end
			saved[id] = saved[id] or {}
			saved[id][session.Player.UserId] = value
		end
	end
end
-- the saved numbers together with the newest numbers of the players who are here
function Leaderboards.Top(id, sessions)
	local all, list = table.clone(saved[id] or {}), {}
	for _, session in sessions do
		all[session.Player.UserId] = LISTS[id].Value(session.Profile)
		names[session.Player.UserId] = session.Player.Name
	end
	for userId, value in all do
		if value > 0 then
			table.insert(list, { UserId = userId, Value = value })
		end
	end
	table.sort(list, function(a, b)
		return if a.Value == b.Value then a.UserId < b.UserId else a.Value > b.Value
	end)
	return list
end
function Leaderboards.Draw(hub, sessions)
	if os.clock() - lastRead >= READ then
		lastRead = os.clock()
		read()
	end
	for id, list in LISTS do
		local sign = hub.Leaderboards:FindFirstChild(id)
		local top = Leaderboards.Top(id, table.clone(sessions))
		for i = 1, SHOWN do
			local row, entry = sign.Words["Row" .. i], top[i]
			row.Who.Text = if entry then nameOf(entry.UserId) else "-"
			row.Value.Text = if entry then list.Show(entry.Value) else ""
		end
		sign.Words.Where.Text = if DataStore.Memory then "Players on this server" else "Best players of all servers"
	end
end
return Leaderboards
