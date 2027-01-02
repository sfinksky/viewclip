-- Runs the modules of the built place inside Lune: real Roblox datatypes, real script sources.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local taskLib = require("@lune/task")
local Env = {}

-- Lune stores a part's CFrame but does not derive Position from it (Roblox does).
-- Reads of `<expression>.Position` are therefore sent through a helper while testing.
local OPEN, CLOSE = { [")"] = "(", ["]"] = "[" }, { ["("] = true, ["["] = true }
function Env.Adapt(source)
	source = string.gsub(source, "%.AbsoluteSize%f[^%w_]", ".TestSize") -- no layout engine here
	source = string.gsub(source, "%.TouchEnabled%f[^%w_]", ".TestTouch")
	source = string.gsub(source, "%.IsPlaying%f[^%w_]", ".TestPlaying")
	source = string.gsub(source, "%.AssemblyLinearVelocity%f[^%w_]", ".TestVelocity")
	source = string.gsub(source, "%.MoveDirection%f[^%w_]", ".TestMove")
	source = string.gsub(source, "%.FloorMaterial%f[^%w_]", ".TestFloor")
	local from = 1
	while true do
		local a, b = string.find(source, "%.Position%f[^%w_]", from)
		if not a then
			return source
		end
		local assigned = string.match(source, "^%s*=[^=]", b + 1) or string.match(source, "^%s*[%+%-%*/]=", b + 1)
		local i = a - 1
		while i >= 1 do
			local ch = string.sub(source, i, i)
			if OPEN[ch] then
				local depth = 1
				while depth > 0 do
					i -= 1
					local c = string.sub(source, i, i)
					depth += if OPEN[c] then 1 elseif CLOSE[c] then -1 else 0
				end
				i -= 1
			elseif string.match(ch, "[%w_%.:]") then
				i -= 1
			else
				break
			end
		end
		if assigned then
			from = b + 1
		else
			local expression = string.sub(source, i + 1, a - 1)
			source = string.sub(source, 1, i) .. "__position(" .. expression .. ")" .. string.sub(source, b + 1)
			from = i + 1 + #"__position(" + #expression + 1
		end
	end
end
function Env.Position(x)
	if typeof(x) == "Instance" and x:IsA("BasePart") then
		return x.CFrame.Position
	end
	return x.Position
end

function Env.Open(path)
	local game = roblox.deserializePlace(fs.readFile(path))
	local self = { game = game, globals = {}, cache = {}, services = {} }
	local base = {
		__position = Env.Position, game = game, workspace = game:GetService("Workspace"), task = taskLib,
		warn = function(...)
			print("WARN", ...)
		end,
	}
	base.TweenInfo = { new = function(...)
		return { ... }
	end }
	for key, value in roblox do
		base[key] = value
	end
	self.base = base
	function self.run(instance, name)
		local env = table.clone(base)
		env.script = instance
		env.require = function(module)
			local id = module:GetFullName()
			if self.cache[id] == nil then
				self.cache[id] = self.run(module, id)
			end
			return self.cache[id]
		end
		return luau.load(Env.Adapt(instance.Source), { debugName = name or instance.Name, environment = env, injectGlobals = true })()
	end
	function self.require(instance)
		local id = instance:GetFullName()
		if self.cache[id] == nil then
			self.cache[id] = self.run(instance, id)
		end
		return self.cache[id]
	end
	return self
end
return Env
