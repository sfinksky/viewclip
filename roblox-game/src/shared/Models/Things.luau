--!nonstrict
-- Small 3D pictures for everything in the menus that is not a gem, a weapon, a pet or an egg.
-- Drawn as on paper: x goes to the right, y goes up, z comes towards you, turn is in degrees against the clock.
local C = Color3.fromRGB
local GOLD, LIGHT, WHITE, DARK, WOOD = C(255, 190, 40), C(255, 232, 120), C(255, 255, 255), C(52, 44, 82), C(150, 94, 52)
local RED, PINK, BLUE, SKY, GREEN, VIOLET, STEEL = C(240, 62, 80), C(255, 120, 180), C(60, 130, 255), C(120, 210, 255), C(76, 206, 84), C(160, 90, 255), C(196, 204, 226)
local Done = {}
local function thing(id, draw)
	local pieces = {}
	local function add(shape, size, frame, color, glow)
		table.insert(pieces, { Shape = shape, Glow = glow == true, Group = "Thing", Color = color, Frame = frame, Size = size })
	end
	local pen = {}
	local function at(x, y, z, turn)
		return CFrame.new(-x, y, -(z or 0)) * CFrame.Angles(0, 0, math.rad(-(turn or 0)))
	end
	function pen.Box(x, y, w, h, color, z, turn, depth, glow)
		add("B", Vector3.new(w, h, depth or 0.5), at(x, y, z, turn), color, glow)
	end
	function pen.Ball(x, y, w, h, color, z, depth, glow)
		add("E", Vector3.new(w, h, depth or math.min(w, h)), at(x, y, z), color, glow)
	end
	function pen.Disc(x, y, size, color, z, depth, glow)
		add("C", Vector3.new(depth or 0.4, size, size), at(x, y, z) * CFrame.Angles(0, math.pi / 2, 0), color, glow)
	end
	function pen.Tube(x, y, long, size, color, z, turn, glow) -- a round stick
		add("C", Vector3.new(long, size, size), at(x, y, z, turn), color, glow)
	end
	draw(pen)
	Done["thing_" .. id] = { Pieces = pieces, Joints = {} }
end
local function cloud(p, color, y)
	p.Ball(-0.8, y, 1.3, 1.1, color)
	p.Ball(0.8, y, 1.4, 1.1, color)
	p.Ball(0, y + 0.35, 1.7, 1.6, color, 0.1)
	p.Box(0, y - 0.25, 1.8, 0.6, color)
end
local function star(p, x, y, size, color, z)
	p.Box(x, y, size * 0.5, size * 0.5, color, z, 45, 0.3, true)
	p.Box(x, y, size * 0.2, size * 1.3, color, z, 0, 0.2, true)
	p.Box(x, y, size * 1.3, size * 0.2, color, z, 0, 0.2, true)
end
local function person(p, x, color, z)
	p.Ball(x, 1, 0.9, 0.9, C(255, 212, 170), z)
	p.Ball(x, 1.25, 1, 0.6, C(110, 68, 44), (z or 0) - 0.1)
	p.Box(x, -0.1, 1.1, 1.2, color, z)
	p.Box(x - 0.28, -1.05, 0.45, 0.8, DARK, z)
	p.Box(x + 0.28, -1.05, 0.45, 0.8, DARK, z)
end

thing("coin", function(p)
	p.Disc(0, 0, 2.4, GOLD)
	p.Disc(0, 0, 1.9, LIGHT, 0.1)
	p.Box(0, 0, 0.4, 1.2, C(232, 146, 20), 0.35, 0, 0.2)
end)
thing("coins", function(p)
	for i = 0, 2 do
		p.Tube(-0.6, -0.9 + i * 0.5, 0.42, 1.7, if i % 2 == 0 then GOLD else LIGHT, 0, 90)
		p.Tube(0.9, -0.9 + i * 0.25, 0.2, 1.3, if i % 2 == 0 then LIGHT else GOLD, 0.3, 90)
	end
	p.Disc(0.2, 1, 1.3, GOLD, 0.2, 0.3)
	p.Disc(0.2, 1, 0.9, LIGHT, 0.3, 0.3)
end)
thing("boot", function(p)
	p.Box(-0.3, 0.5, 1, 1.8, BLUE)
	p.Box(-0.3, 1.35, 1.2, 0.4, WHITE)
	p.Ball(0.5, -0.5, 1.5, 1, BLUE, 0, 0.9)
	p.Box(0.1, -0.5, 1.6, 0.8, BLUE)
	p.Box(0.2, -1, 2.2, 0.3, GOLD, 0, 0, 0.9)
	for i = 0, 2 do
		p.Box(-1.1 - i * 0.1, 0.9 - i * 0.4, 1.1 - i * 0.25, 0.3, WHITE, 0.3, 160, 0.2)
	end
end)
thing("shield", function(p)
	p.Box(0, 0.4, 2.1, 1.6, STEEL)
	p.Box(0, -0.45, 1.48, 1.48, STEEL, 0, 45)
	p.Box(0, 0.4, 1.7, 1.3, BLUE, 0.15)
	p.Box(0, -0.35, 1.2, 1.2, BLUE, 0.15, 45)
	p.Box(0, 0, 0.35, 1.9, GOLD, 0.35)
	p.Box(0, 0.3, 1.5, 0.35, GOLD, 0.35)
end)
thing("heart", function(p)
	p.Disc(-0.55, 0.45, 1.5, RED, 0, 0.8)
	p.Disc(0.55, 0.45, 1.5, RED, 0, 0.8)
	p.Box(0, -0.1, 1.53, 1.53, RED, 0, 45, 0.8)
	p.Ball(-0.65, 0.7, 0.4, 0.4, C(255, 190, 200), 0.35)
end)
thing("lock", function(p)
	p.Disc(0, 0.6, 1.5, STEEL, 0, 0.35)
	p.Disc(0, 0.6, 0.9, DARK, 0.05, 0.35)
	p.Box(0, -0.4, 1.9, 1.5, GOLD, 0.1, 0, 0.7)
	p.Disc(0, -0.25, 0.5, DARK, 0.4, 0.3)
	p.Box(0, -0.6, 0.22, 0.6, DARK, 0.4, 0, 0.3)
end)
thing("nest", function(p)
	for i = -1, 1 do
		p.Ball(i * 0.75, 0.2, 0.95, 1.25, if i == 0 then PINK elseif i < 0 then SKY else LIGHT, if i == 0 then 0.1 else -0.1)
	end
	p.Ball(0, -0.6, 2.9, 1.2, WOOD, 0, 1.6)
	for i = 0, 5 do
		p.Box(-1.1 + i * 0.44, -0.5, 1, 0.16, if i % 2 == 0 then C(206, 150, 84) else C(120, 74, 42), 0.75, if i % 2 == 0 then 24 else -20, 0.16)
	end
end)
thing("gift", function(p)
	p.Box(0, -0.45, 2, 1.5, RED, 0, 0, 1.6)
	p.Box(0, 0.45, 2.3, 0.5, C(255, 92, 110), 0, 0, 1.9)
	p.Box(0, -0.2, 0.45, 2, LIGHT, 0.1, 0, 1.9)
	p.Ball(-0.5, 1, 0.95, 0.6, LIGHT)
	p.Ball(0.5, 1, 0.95, 0.6, LIGHT)
	p.Ball(0, 0.9, 0.4, 0.4, GOLD, 0.2)
end)
thing("crown", function(p)
	p.Box(0, -0.7, 2.3, 0.6, GOLD)
	for i = -1, 1 do
		p.Box(i * 0.85, 0, 0.7, 1.4, GOLD, 0, 0)
		p.Box(i * 0.85, 0.7, 0.5, 0.5, GOLD, 0, 45)
		p.Ball(i * 0.85, 1.15, 0.4, 0.4, if i == 0 then RED else SKY)
		p.Ball(i * 0.75, -0.7, 0.36, 0.36, if i == 0 then BLUE else RED, 0.3)
	end
end)
thing("tag", function(p)
	p.Box(0.2, 0, 2.3, 1.2, STEEL)
	p.Box(-0.95, 0, 0.85, 0.85, STEEL, 0, 45)
	p.Disc(-0.95, 0, 0.35, DARK, 0.15)
	p.Box(0.35, 0.2, 1.5, 0.18, DARK, 0.25, 0, 0.1)
	p.Box(0.2, -0.2, 1.2, 0.18, DARK, 0.25, 0, 0.1)
end)
thing("note", function(p)
	p.Ball(-0.75, -0.8, 0.95, 0.75, VIOLET, 0, 0.5)
	p.Ball(0.75, -0.5, 0.95, 0.75, VIOLET, 0, 0.5)
	p.Box(-0.36, 0.2, 0.2, 2, VIOLET, 0, 0, 0.3)
	p.Box(1.14, 0.5, 0.2, 2, VIOLET, 0, 0, 0.3)
	p.Box(0.39, 1.3, 1.75, 0.5, PINK, 0, 11, 0.35)
end)
local function speaker(p)
	p.Box(-1, 0, 0.7, 0.9, DARK)
	p.Box(-0.5, 0, 0.6, 1.3, STEEL)
	p.Box(-0.15, 0, 0.35, 2, STEEL)
end
thing("speaker", function(p)
	speaker(p)
	for i, h in { 0.8, 1.4, 2 } do
		p.Box(0.2 + i * 0.4, 0, 0.2, h, GREEN, 0, 0, 0.3)
	end
end)
thing("volume", function(p)
	for i = 0, 3 do
		p.Box(-1.05 + i * 0.7, -1 + (i + 1) * 0.28, 0.5, (i + 1) * 0.56, if i < 2 then GREEN elseif i == 2 then GOLD else RED)
	end
end)
thing("sparkles", function(p)
	star(p, -0.2, 0, 1.7, LIGHT)
	star(p, 1, 0.9, 0.8, SKY, 0.2)
	star(p, 0.9, -0.9, 0.6, PINK, 0.2)
end)
thing("book", function(p)
	for side = -1, 1, 2 do
		p.Box(side * 0.68, 0, 1.4, 1.9, RED, -0.15, side * 6, 0.25)
		p.Box(side * 0.64, 0.06, 1.2, 1.65, WHITE, 0.05, side * 6, 0.3)
		for i = 0, 2 do
			p.Box(side * 0.64, 0.5 - i * 0.42, 0.8, 0.13, C(150, 160, 190), 0.25, side * 6, 0.1)
		end
	end
end)
thing("pad", function(p)
	p.Box(0, 0.1, 2, 1, C(92, 84, 140))
	p.Ball(-1, -0.15, 1.2, 1.5, C(92, 84, 140), 0, 0.6)
	p.Ball(1, -0.15, 1.2, 1.5, C(92, 84, 140), 0, 0.6)
	p.Box(-0.9, 0.1, 0.7, 0.22, WHITE, 0.35, 0, 0.2)
	p.Box(-0.9, 0.1, 0.22, 0.7, WHITE, 0.35, 0, 0.2)
	for i, color in { RED, GREEN, BLUE, GOLD } do
		local a = i * math.pi / 2
		p.Disc(0.9 + math.cos(a) * 0.3, 0.1 + math.sin(a) * 0.3, 0.3, color, 0.35, 0.2)
	end
end)
thing("shirt", function(p)
	p.Box(0, -0.2, 1.5, 2, BLUE)
	p.Box(-0.95, 0.45, 0.9, 0.7, BLUE, 0, 35)
	p.Box(0.95, 0.45, 0.9, 0.7, BLUE, 0, -35)
	p.Ball(0, 0.85, 0.8, 0.5, C(255, 226, 190), 0.1, 0.6)
	star(p, 0, -0.1, 0.7, LIGHT, 0.35)
end)
thing("fence", function(p) -- a place on the farm
	p.Box(0, -1, 2.8, 0.5, GREEN, 0, 0, 1.4)
	for i = -1, 1 do
		p.Box(i * 0.95, 0, 0.4, 1.6, C(206, 146, 84))
		p.Box(i * 0.95, 0.8, 0.29, 0.29, C(206, 146, 84), 0, 45)
	end
	p.Box(0, 0.35, 2.7, 0.28, WOOD, 0.1)
	p.Box(0, -0.35, 2.7, 0.28, WOOD, 0.1)
end)
thing("eggs", function(p) -- new eggs: an egg with arrows around it
	p.Ball(0, 0, 1.3, 1.7, C(255, 244, 222))
	p.Ball(-0.25, 0.3, 0.4, 0.4, SKY, 0.5, 0.2)
	p.Ball(0.25, -0.3, 0.45, 0.45, PINK, 0.5, 0.2)
	for side = -1, 1, 2 do
		p.Box(side * 1.15, 0, 0.26, 1.3, GREEN, 0, side * -8, 0.3)
		p.Box(side * 1.15, side * 0.75, 0.55, 0.55, GREEN, 0, 45, 0.3)
	end
end)
thing("anvil", function(p)
	p.Box(0, 0.35, 2.1, 0.7, C(104, 106, 142), 0, 0, 1)
	p.Box(1.2, 0.45, 0.8, 0.4, C(104, 106, 142))
	p.Box(0, -0.3, 0.9, 0.8, C(82, 82, 116), 0, 0, 0.7)
	p.Box(0, -0.85, 1.7, 0.45, C(104, 106, 142), 0, 0, 1)
	p.Box(-0.3, 1.3, 0.24, 1.3, WOOD, 0.3, 50, 0.24)
	p.Box(0.2, 1.7, 0.6, 1, STEEL, 0.3, 50, 0.6)
end)
thing("wheel", function(p)
	p.Disc(0, 0, 2.6, GOLD, -0.1)
	for i, color in { RED, GOLD, GREEN, SKY, BLUE, VIOLET } do
		local a = i * math.pi / 3
		p.Ball(math.cos(a) * 0.68, math.sin(a) * 0.68, 0.85, 0.85, color, 0.15, 0.3)
	end
	p.Disc(0, 0, 0.6, WHITE, 0.3, 0.3)
	p.Box(0, 1.35, 0.45, 0.45, RED, 0.3, 45, 0.3)
end)
thing("party", function(p)
	person(p, -0.75, RED, -0.3)
	person(p, 0.75, BLUE, -0.3)
	person(p, 0, GREEN, 0.5)
end)
thing("wooden", function(p) -- the first sword
	p.Box(0.45, 0.45, 0.42, 2.2, C(206, 150, 92), 0, -45, 0.25)
	p.Box(1.22, 1.22, 0.3, 0.3, C(206, 150, 92), 0, 0, 0.25)
	p.Box(-0.4, -0.4, 1.3, 0.28, C(120, 74, 42), 0.05, -45, 0.4)
	p.Box(-0.8, -0.8, 0.26, 0.9, C(92, 56, 34), 0, -45, 0.3)
	p.Ball(-1.15, -1.15, 0.42, 0.42, GOLD)
end)
thing("skull", function(p) -- monsters
	p.Ball(0, 0.3, 2, 1.8, WHITE, 0, 1.4)
	p.Box(0, -0.7, 1.1, 0.7, WHITE, 0.1)
	for side = -1, 1, 2 do
		p.Ball(side * 0.45, 0.25, 0.6, 0.65, DARK, 0.6, 0.3)
		p.Box(side * 0.28, -0.8, 0.12, 0.45, DARK, 0.4, 0, 0.1)
	end
	p.Box(0, -0.2, 0.25, 0.25, DARK, 0.7, 45, 0.15)
end)
-- weather
thing("Rain", function(p)
	cloud(p, C(176, 196, 226), 0.5)
	for i = -1, 1 do
		p.Ball(i * 0.7, -0.8 + math.abs(i) * 0.25, 0.3, 0.75, BLUE, 0, 0.3, true)
	end
end)
thing("Snow", function(p)
	for i = 0, 2 do
		p.Box(0, 0, 0.3, 2.6, C(150, 224, 255), 0, i * 60, 0.3, true)
		for side = -1, 1, 2 do
			local a = math.rad(i * 60 + 90)
			p.Box(math.cos(a) * 0.9 * side, math.sin(a) * 0.9 * side, 0.55, 0.55, WHITE, 0.05, i * 60 + 45, 0.3)
		end
	end
end)
thing("Blossom", function(p)
	for i = 0, 4 do
		local a = math.rad(90 + i * 72)
		p.Ball(math.cos(a) * 0.75, math.sin(a) * 0.75, 1.1, 1.1, C(255, 150, 200), 0, 0.4)
	end
	p.Ball(0, 0, 0.8, 0.8, LIGHT, 0.2, 0.5)
end)
thing("Sand", function(p)
	for i = 0, 4 do
		p.Ball(math.sin(i * 1.5) * 0.25, -1.1 + i * 0.55, 0.7 + i * 0.5, 0.5, if i % 2 == 0 then C(232, 186, 104) else C(206, 156, 78), 0, 0.7 + i * 0.3)
	end
end)
thing("Storm", function(p)
	cloud(p, C(112, 108, 156), 0.6)
	p.Box(0.15, -0.35, 0.4, 1, LIGHT, 0.5, -25, 0.25, true)
	p.Box(-0.15, -1.05, 0.4, 1, LIGHT, 0.5, -25, 0.25, true)
	p.Box(0, -0.7, 0.75, 0.25, LIGHT, 0.5, 10, 0.25, true)
end)
thing("Rainbow", function(p)
	for ring, color in { RED, C(255, 160, 50), LIGHT, GREEN, BLUE } do
		local radius = 1.75 - ring * 0.24
		for k = 0, 10 do
			local a = math.rad(k * 18)
			p.Box(math.cos(a) * radius, math.sin(a) * radius - 0.7, 0.26, radius * 0.36, color, 0, k * 18, 0.3)
		end
	end
	p.Ball(-1.1, -0.8, 1.1, 0.8, WHITE, 0.2)
	p.Ball(1.1, -0.8, 1.1, 0.8, WHITE, 0.2)
end)
thing("Meteor", function(p)
	for i = 1, 3 do
		p.Ball(0.35 * i, 0.35 * i, 1.5 - i * 0.3, 1.5 - i * 0.3, if i == 1 then C(255, 120, 40) elseif i == 2 then GOLD else LIGHT, -0.2, 0.6, true)
	end
	p.Ball(-0.4, -0.4, 1.5, 1.5, C(112, 72, 150))
	p.Ball(-0.6, -0.2, 0.4, 0.4, C(74, 46, 110), 0.6, 0.2)
	p.Ball(-0.15, -0.7, 0.3, 0.3, C(74, 46, 110), 0.65, 0.2)
end)
thing("Aurora", function(p)
	for i = -3, 3 do
		p.Box(i * 0.4, math.sin(i * 1.1) * 0.35, 0.34, 2, if i % 3 == 0 then C(70, 240, 180) elseif i % 3 == 1 then C(96, 200, 255) else C(190, 110, 255), 0, 0, 0.3, true)
	end
end)
thing("Eclipse", function(p)
	for i = 0, 3 do
		p.Box(0, 0, 0.3, 3, C(255, 150, 50), -0.2, i * 45, 0.2, true)
	end
	p.Disc(0, 0, 2.2, GOLD, 0, 0.3, true)
	p.Disc(0, 0, 1.8, C(36, 24, 56), 0.2)
end)
thing("Ember", function(p)
	p.Ball(0, -0.4, 1.9, 1.8, C(255, 84, 30), 0, 1)
	p.Box(0, 0.45, 1, 1, C(255, 84, 30), 0, 45, 0.7)
	p.Box(0.5, 0.2, 0.7, 0.7, C(255, 84, 30), 0, 45, 0.6)
	p.Ball(0, -0.55, 1.2, 1.2, GOLD, 0.45, 0.5, true)
	p.Ball(0, -0.7, 0.6, 0.7, LIGHT, 0.7, 0.4, true)
end)
return Done
