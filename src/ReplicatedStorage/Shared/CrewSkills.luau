--!strict
-- Skill shapes as data (design.md D10): a hero skill or a Signature Gear
-- special cut is a Kind plus numbers (Config/Crew Skill, Config/SignatureGear
-- Special). This module turns one into the circles to cut; the caller cuts
-- them through the one shared harvest path (EconomyService.Harvest), so
-- skills never get their own grass math. The client uses the same circles
-- for the skill's effect.
--
-- Kinds:
--   Circle  one circle at the origin (Radius)
--   Line    circles along the facing (Length, Radius); Arc fans it out
--   Burst   Count small circles scattered around the origin
--   Chain   Count circles on the nearest standing grass (needs `nearest`)
--   Dome    a circle that keeps cutting for Duration seconds
--   Summon  Count helpers circling the origin for Duration seconds

local CrewSkills = {}

export type Shape = {
	Kind: string,
	Radius: number?,
	Length: number?,
	Count: number?,
	Duration: number?,
	Arc: number?,
}
export type Circle = { Position: Vector3, Radius: number }

local MAX_CIRCLES = 12

-- Skills that keep cutting after they start (the caller repeats them).
function CrewSkills.Lasts(shape: Shape): number
	return if shape.Kind == "Dome" or shape.Kind == "Summon" then shape.Duration or 0 else 0
end

-- `facing` is a flat unit vector; `t` = seconds since the skill started
-- (Summon helpers move round); `nearest(origin, count)` returns positions of
-- standing grass for Chain.
function CrewSkills.Circles(shape: Shape, origin: Vector3, facing: Vector3, rng: Random, t: number?, nearest: ((Vector3, number) -> { Vector3 })?): { Circle }
	local radius = shape.Radius or 6
	local out: { Circle } = {}
	local function add(position: Vector3, r: number)
		if #out < MAX_CIRCLES then table.insert(out, { Position = position, Radius = r }) end
	end
	local kind = shape.Kind
	if kind == "Circle" or kind == "Dome" then
		add(origin, radius)
	elseif kind == "Line" then
		local length = shape.Length or 12
		local arc = math.rad(shape.Arc or 0)
		local rays = if arc > 0 then math.clamp(math.ceil(math.deg(arc) / 30) + 1, 2, 5) else 1
		local steps = math.max(1, math.floor(MAX_CIRCLES / rays))
		local stepLength = math.max(radius * 1.2, length / steps)
		for ray = 1, rays do
			local angle = if rays > 1 then -arc / 2 + arc * (ray - 1) / (rays - 1) else 0
			local direction = (CFrame.Angles(0, angle, 0) * facing).Unit
			local distance = radius
			while distance <= length + 0.01 do
				add(origin + direction * distance, radius)
				distance += stepLength
			end
		end
	elseif kind == "Burst" then
		for _ = 1, shape.Count or 3 do
			local angle = rng:NextNumber() * math.pi * 2
			local distance = radius * (0.8 + rng:NextNumber() * 1.6)
			add(origin + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance), radius)
		end
	elseif kind == "Chain" then
		for _, position in (if nearest then nearest(origin, shape.Count or 4) else {}) do
			add(position, radius)
		end
	elseif kind == "Summon" then
		local count = shape.Count or 3
		for index = 1, count do
			local angle = (t or 0) * 1.5 + index * math.pi * 2 / count
			add(origin + Vector3.new(math.cos(angle) * radius * 1.5, 0, math.sin(angle) * radius * 1.5), radius)
		end
	end
	return out
end

return CrewSkills
