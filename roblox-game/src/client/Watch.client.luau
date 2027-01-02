--!nonstrict
-- Testing help: shows red error lines directly on the screen, so that one photo is enough to find a bug.
-- Only in Studio and for the owner of the game. Uses nothing from the other scripts.
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
if not (RunService:IsStudio() or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId)) then
	return
end
local box, lines = nil, {}
local function show(text)
	if #lines >= 6 or table.find(lines, text) then
		return
	end
	table.insert(lines, text)
	if not box then
		local gui = Instance.new("ScreenGui")
		gui.Name = "LevelUpProblems"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 100
		gui.Parent = player:WaitForChild("PlayerGui")
		box = Instance.new("TextButton")
		box.AnchorPoint = Vector2.new(0, 1)
		box.Position = UDim2.new(0, 10, 1, -40)
		box.Size = UDim2.fromScale(0.36, 0.3)
		box.BackgroundColor3 = Color3.fromRGB(120, 16, 28)
		box.TextColor3 = Color3.new(1, 1, 1)
		box.Font = Enum.Font.Code
		box.TextSize = 13
		box.TextWrapped = true
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.TextYAlignment = Enum.TextYAlignment.Top
		box.Parent = gui
		box.Activated:Connect(function() -- a click hides it
			gui:Destroy()
		end)
	end
	box.Text = "FEHLER - mach ein Foto davon (Klick = weg)\n" .. table.concat(lines, "\n")
end
local function note(message, kind)
	if kind == Enum.MessageType.MessageError then
		show("[C] " .. string.sub(message, 1, 300))
	end
end
LogService.MessageOut:Connect(note)
for _, entry in LogService:GetLogHistory() do
	note(entry.message, entry.messageType)
end
game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Problem").OnClientEvent:Connect(function(text)
	show("[S] " .. text)
end)
task.wait(20)
local ui = player.PlayerGui:FindFirstChild("LevelUpUI")
if not ui then
	show("The menu script did not start.")
elseif not ui:GetAttribute("Ready") then
	show("No answer from the server script.")
end
