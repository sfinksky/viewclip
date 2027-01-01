--!nonstrict
-- The world boss, an original design built directly from parts: dark stone, big cyan and violet
-- crystals, one glowing core. About 13 studs high, looks towards -Z.
local C = Color3.fromRGB
local STONE, DARK, CYAN, VIOLET, CORE = C(92, 102, 134), C(58, 64, 92), C(90, 225, 235), C(160, 120, 250), C(225, 255, 255)
local pieces = {}
local function add(group, shape, size, x, y, z, color, glow, rx, ry, rz)
	table.insert(pieces, { Shape = shape, Glow = glow == true, Group = group, Color = color, Size = Vector3.new(size[1], size[2], size[3]), Frame = CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0)) })
end
-- torso
add("Body", "B", { 5.2, 2.2, 3.4 }, 0, 4.9, 0, DARK)
add("Body", "B", { 7.4, 3.4, 4.4 }, 0, 7.4, 0, STONE)
add("Body", "B", { 8.4, 1.4, 4.8 }, 0, 9, 0.1, DARK)
add("Body", "B", { 2.3, 2.3, 1 }, 0, 7.4, -2.2, DARK, false, 0, 0, 45)
add("Body", "B", { 1.5, 1.5, 1.2 }, 0, 7.4, -2.5, CORE, true, 0, 0, 45)
for _, s in { -1, 1 } do
	add("Body", "W", { 2.2, 1.2, 0.6 }, s * 2.5, 6.6, -2.3, CYAN, true, 0, 0, s * 14)
	add("Body", "B", { 0.5, 1.6, 0.5 }, s * 1.5, 5.2, -1.6, VIOLET, true, 0, 45, s * 12)
	-- crystals on back and shoulders
	add("Body", "B", { 1.5, 6, 1.5 }, s * 1.5, 10.6, 2, CYAN, false, 24, 45, -s * 14)
	add("Body", "B", { 1.2, 4.4, 1.2 }, s * 3.2, 9.8, 1.9, VIOLET, false, 20, 45, -s * 30)
	add("Body", "B", { 0.9, 3, 0.9 }, s * 2.6, 7.4, 2.9, CYAN, true, 50, 45, -s * 20)
end
add("Body", "B", { 1.9, 7.4, 1.9 }, 0, 11.2, 2.3, VIOLET, false, 22, 45, 0)
-- head
add("Head", "B", { 2.8, 2.3, 2.6 }, 0, 10.9, -0.7, STONE)
add("Head", "B", { 3.1, 0.7, 2.9 }, 0, 11.6, -0.8, DARK)
add("Head", "B", { 2, 0.7, 0.5 }, 0, 9.9, -1.9, DARK)
for _, s in { -1, 1 } do
	add("Head", "B", { 0.8, 0.4, 0.3 }, s * 0.7, 11, -2, CORE, true, 0, 0, -s * 14)
	add("Head", "B", { 0.7, 2.6, 0.7 }, s * 1.2, 12.9, -0.6, CYAN, true, 0, 45, -s * 20)
end
add("Head", "B", { 0.9, 3.4, 0.9 }, 0, 13.2, -0.7, CYAN, true, -8, 45, 0)
for _, side in { { "Left", -1 }, { "Right", 1 } } do
	local name, s = side[1] :: string, side[2] :: number
	local arm, leg = name .. "Arm", name .. "Leg"
	add(arm, "B", { 3, 2.8, 3.2 }, s * 5.2, 9, 0, STONE, false, 0, 0, -s * 10)
	add(arm, "B", { 1.1, 3.4, 1.1 }, s * 5.9, 11, 0, CYAN, true, 0, 45, -s * 26)
	add(arm, "B", { 0.8, 2.4, 0.8 }, s * 5, 11, 0.9, VIOLET, false, 20, 45, -s * 8)
	add(arm, "B", { 1.9, 2.4, 1.9 }, s * 5.6, 6.9, 0, DARK)
	add(arm, "B", { 2.9, 3.2, 3 }, s * 5.9, 4.5, -0.3, STONE)
	add(arm, "B", { 3.1, 0.6, 3.2 }, s * 5.9, 5.2, -0.3, CYAN, true)
	add(arm, "B", { 3.2, 1.8, 3.4 }, s * 5.9, 2.5, -0.5, DARK)
	for k = -1, 1 do
		add(arm, "B", { 0.7, 1.1, 0.7 }, s * 5.9 + k, 1.9, -2.3, CYAN, true, 60, 45, 0)
	end
	add(leg, "B", { 2.3, 2.4, 2.5 }, s * 1.7, 3.3, 0, STONE)
	add(leg, "B", { 2.8, 2, 3 }, s * 1.8, 1.4, -0.1, DARK)
	add(leg, "B", { 3.1, 0.8, 3.8 }, s * 1.8, 0.4, -0.3, STONE)
	add(leg, "B", { 1, 1, 0.5 }, s * 1.8, 2.6, -1.5, VIOLET, true, 0, 0, 45)
end
return {
	Pieces = pieces,
	Joints = { Head = Vector3.new(0, 9.9, 0), LeftArm = Vector3.new(-5, 9, 0), RightArm = Vector3.new(5, 9, 0), LeftLeg = Vector3.new(-1.7, 4.4, 0), RightLeg = Vector3.new(1.7, 4.4, 0) },
}
