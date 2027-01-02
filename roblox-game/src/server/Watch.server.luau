--!nonstrict
-- Testing help: sends red error lines of the server to the screen of the owner (see Watch.client).
-- It is a script of its own, so it still works when the game script could not start.
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Problem = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Problem")

local lines = {}
local function mayRead(player)
	return RunService:IsStudio() or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId)
end
local function note(message, kind)
	if kind ~= Enum.MessageType.MessageError or #lines >= 5 then
		return
	end
	local text = string.sub(message, 1, 300)
	table.insert(lines, text)
	for _, player in Players:GetPlayers() do
		if mayRead(player) then
			Problem:FireClient(player, text)
		end
	end
end
LogService.MessageOut:Connect(note)
for _, entry in LogService:GetLogHistory() do -- what happened before this script started
	note(entry.message, entry.messageType)
end
Players.PlayerAdded:Connect(function(player)
	if mayRead(player) then
		for _, text in lines do
			Problem:FireClient(player, text)
		end
	end
end)
