--!nonstrict
-- The eight eggs of the shop: one shape, one colour per rarity. Better eggs have more spots, rings and light.
local C = Color3.fromRGB
local GOLD, WHITE = C(255, 200, 56), C(255, 255, 255)
local LOOK = { -- shell, spots, rings, glowing spots, crown
	egg_common = { C(246, 240, 226), C(196, 176, 150), 0, false, false },
	egg_uncommon = { C(112, 222, 104), C(40, 150, 72), 0, false, false },
	egg_rare = { C(72, 158, 255), C(196, 232, 255), 1, false, false },
	egg_epic = { C(178, 98, 250), C(255, 186, 250), 1, true, false },
	egg_legendary = { C(255, 176, 40), C(255, 246, 170), 2, true, false },
	egg_mythical = { C(246, 66, 76), C(255, 176, 60), 2, true, false },
	egg_secret = { C(46, 40, 66), C(178, 110, 255), 2, true, true },
	egg_royal = { C(255, 84, 160), C(255, 226, 110), 2, true, true }, -- the Robux egg
	egg_eternal = { C(60, 214, 226), WHITE, 2, true, true },
}
local WIDE, HIGH, MIDDLE = 0.95, 1.25, 1.27
local Done = {}
for id, look in LOOK do
	local pieces = {}
	local function add(shape, size, frame, color, glow)
		table.insert(pieces, { Shape = shape, Glow = glow == true, Group = "Egg", Color = color, Frame = frame, Size = size })
	end
	add("E", Vector3.new(WIDE, HIGH, WIDE) * 2, CFrame.new(0, MIDDLE, 0), look[1])
	for i = 0, 10 do -- spots all around
		local a, up = i * 2.4, 0.86 - i * 0.16
		local flat = math.sqrt(1 - up * up)
		local x, z = math.sin(a) * flat, -math.cos(a) * flat
		local at = Vector3.new(x * WIDE, MIDDLE + up * HIGH, z * WIDE)
		local out = Vector3.new(x / WIDE, up / HIGH, z / WIDE).Unit
		local size = 0.38 + i % 3 * 0.13
		add("E", Vector3.new(size, size, 0.14), CFrame.lookAt(at, at + out), look[2], look[4])
	end
	for i = 1, look[3] do
		local y = if look[3] == 1 then 0 elseif i == 1 then -0.5 else 0.5
		add("C", Vector3.new(0.16, 1, 1) * Vector3.new(1, 1, 1) + Vector3.new(0, 1, 1) * (WIDE * 2 * math.sqrt(1 - (y / HIGH) ^ 2) - 0.94), CFrame.new(0, MIDDLE + y, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD)
	end
	if look[5] then
		for i = 0, 5 do
			add("B", Vector3.new(0.2, 0.46, 0.12), CFrame.new(0, MIDDLE + 1.12, 0) * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, 0.1, -0.44) * CFrame.Angles(0.25, 0, 0), GOLD)
		end
	end
	Done[id] = { Pieces = pieces, Joints = {} }
end
return Done
