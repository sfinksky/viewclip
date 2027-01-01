--!strict
-- Loads and saves profiles with a session lock: one profile is open on one server only.
-- If loading fails the player is asked to rejoin; saved data is never replaced by an empty profile.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Rules = require(script.Parent.Rules)

local DataStore = {}
local LOCK_SECONDS = 180 -- a crashed server frees its profiles after this time
DataStore.AutosaveSeconds = 60

local store: any = nil
DataStore.Memory = false
local jobId = if game.JobId ~= "" then game.JobId else "studio"

local function key(userId: number): string
	return "player_" .. userId
end

function DataStore.Init()
	local name = if RunService:IsStudio() then "LevelUp_Dev_v1" else "LevelUp_Live_v1"
	local ok, result = pcall(function()
		local s = DataStoreService:GetDataStore(name)
		s:GetAsync("probe")
		return s
	end)
	if ok then
		store = result
	elseif RunService:IsStudio() then
		DataStore.Memory = true
		warn("[LEVEL UP] Saving is OFF in this test: publish the place privately and allow Studio access to API services to test saving.")
	else
		-- live server without DataStore: loads below will fail and players are asked to rejoin
		warn("[LEVEL UP] DataStore is not available: " .. tostring(result))
		store = DataStoreService:GetDataStore(name)
	end
end

local function try(attempts: number, fn: () -> any): (boolean, any)
	local ok, result
	for i = 1, attempts do
		ok, result = pcall(fn)
		if ok then
			return true, result
		end
		if i < attempts then
			task.wait(2 ^ i)
		end
	end
	return false, result
end

-- returns profile, or nil + reason
function DataStore.Load(userId: number, stillHere: () -> boolean): (any, string?)
	if DataStore.Memory then
		return Rules.NewProfile(os.time())
	end
	for attempt = 1, 8 do
		local locked = false
		local ok, saved = try(3, function()
			locked = false
			return store:UpdateAsync(key(userId), function(old: any)
				local lock = old and old.Lock
				if lock and lock.Job ~= jobId and os.time() - lock.Time < LOCK_SECONDS then
					locked = true
					return nil -- leave it untouched
				end
				old = old or {}
				old.Lock = { Job = jobId, Time = os.time() }
				return old
			end)
		end)
		if not ok then
			return nil, "Your data could not be loaded. Nothing was lost - please rejoin."
		elseif not locked and saved then
			return if saved.Profile then Rules.Normalize(saved.Profile, os.time()) else Rules.NewProfile(os.time())
		elseif not stillHere() then
			return nil, "left"
		end
		if attempt < 8 then
			task.wait(6)
		end
	end
	return nil, "Your data is still open on another server. Please rejoin in a few minutes."
end

-- release = true gives the lock back (player leaves). Returns false if another server owns the data.
function DataStore.Save(userId: number, profile: any, release: boolean): (boolean, boolean)
	if DataStore.Memory then
		return true, false
	end
	local lost = false
	local ok = try(4, function()
		lost = false
		return store:UpdateAsync(key(userId), function(old: any): any
			local lock = old and old.Lock
			if lock and lock.Job ~= jobId then
				lost = true
				return nil
			end
			return { Profile = profile, Lock = if release then nil else { Job = jobId, Time = os.time() } }
		end)
	end)
	return ok and not lost, lost
end

-- The player left while loading: give the lock back without touching the profile.
function DataStore.Release(userId: number)
	if DataStore.Memory then
		return
	end
	try(3, function()
		return store:UpdateAsync(key(userId), function(old: any)
			if old and old.Lock and old.Lock.Job == jobId then
				old.Lock = nil
				return old
			end
			return nil
		end)
	end)
end

return DataStore
