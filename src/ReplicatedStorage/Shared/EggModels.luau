--!strict
-- 3D summon eggs (Config/Summons `Egg` per banner): one builder, painted
-- from config. Cartoon low-poly like the heroes (Shared/HeroModels).
-- Model contract: PrimaryPart "Root" at the bottom of the egg; parts
-- "Shell" (whole egg) and "Top"/"Bottom" (the halves used when it cracks).

local Summons = require(script.Parent.Config.Summons)
local HeroModels = require(script.Parent.HeroModels)

local EggModels = {}

type Builder = { Model: Model, Scale: number, Origin: CFrame }

local function part(b: Builder, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size * b.Scale
	p.CFrame = b.Origin * CFrame.new(cf.Position * b.Scale) * cf.Rotation
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = false
	p.Parent = b.Model
	return p
end

local TOPPERS: { [string]: (Builder, Summons.Egg) -> () } = {
	sprout = function(b, egg)
		part(b, "Stem", Vector3.new(0.15, 0.6, 0.15), CFrame.new(0, 3.35, 0), egg.Spots)
		for _, side in { -1, 1 } do
			HeroModels.Blob(b :: any, "Leaf", Vector3.new(0.7, 0.14, 0.4), CFrame.new(side * 0.35, 3.6, 0) * CFrame.Angles(0, 0, side * math.rad(-25)), egg.Spots)
		end
	end,
	crown = function(b, egg)
		local ring = part(b, "Crown", Vector3.new(0.4, 1.1, 1.1), CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.rad(90)), egg.Band, Enum.Material.Metal)
		;(ring :: Part).Shape = Enum.PartType.Cylinder
		for i = 0, 4 do
			local angle = i * math.pi * 2 / 5
			part(b, "CrownPoint", Vector3.new(0.18, 0.45, 0.18), CFrame.new(math.sin(angle) * 0.45, 3.5, math.cos(angle) * 0.45), egg.Band, Enum.Material.Metal)
		end
	end,
	horns = function(b, egg)
		for _, side in { -1, 1 } do
			part(b, "Horn", Vector3.new(0.25, 0.8, 0.25), CFrame.new(side * 0.55, 3.1, 0) * CFrame.Angles(0, 0, side * math.rad(-30)), egg.Spots, Enum.Material.Neon)
		end
	end,
	moon = function(b, egg)
		local moon = part(b, "Moon", Vector3.new(0.2, 0.9, 0.9), CFrame.new(0, 3.4, 0) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(90)), egg.Band, Enum.Material.Neon)
		;(moon :: Part).Shape = Enum.PartType.Cylinder
		part(b, "MoonBite", Vector3.new(0.22, 0.7, 0.7), CFrame.new(0.25, 3.5, 0), egg.Shell)
	end,
}

-- Builds a banner's egg (about 3 studs tall at scale 1) standing at `at`.
function EggModels.Build(egg: Summons.Egg, scale: number?, at: CFrame?): Model
	local model = Instance.new("Model")
	model.Name = "Egg"
	local b: Builder = { Model = model, Scale = scale or 1, Origin = at or CFrame.new() }
	local root = part(b, "Root", Vector3.new(1, 0.1, 1), CFrame.new(0, 0.05, 0), egg.Shell)
	root.Transparency = 1
	model.PrimaryPart = root
	-- Two halves of an ellipsoid: the crack splits them.
	local bottom = HeroModels.Blob(b :: any, "Bottom", Vector3.new(2.3, 3.0, 2.3), CFrame.new(0, 1.5, 0), egg.Shell)
	local top = HeroModels.Blob(b :: any, "Top", Vector3.new(2.1, 2.2, 2.1), CFrame.new(0, 2.05, 0), egg.Shell)
	bottom:SetAttribute("Half", true); top:SetAttribute("Half", true)
	part(b, "Band", Vector3.new(0.3, 2.34, 2.34), CFrame.new(0, 1.55, 0) * CFrame.Angles(0, 0, math.rad(90)), egg.Band).Name = "Band"
	;(model:FindFirstChild("Band") :: Part).Shape = Enum.PartType.Cylinder
	-- Spots, on the visible side.
	for i, spot in { Vector3.new(-0.6, 2.2, -0.75), Vector3.new(0.55, 1.0, -0.85), Vector3.new(0.75, 2.4, -0.4), Vector3.new(-0.85, 0.9, -0.45), Vector3.new(0.05, 2.9, -0.55) } do
		HeroModels.Blob(b :: any, "Spot" .. i, Vector3.new(0.5, 0.5, 0.2), CFrame.lookAt(spot, spot * Vector3.new(2, 1, 2)), egg.Spots)
	end
	if egg.Topper and TOPPERS[egg.Topper] then TOPPERS[egg.Topper](b, egg) end
	if egg.Glow then
		local light = Instance.new("PointLight")
		light.Color = egg.Glow; light.Range = 10; light.Brightness = 1.5
		light.Parent = bottom
	end
	return model
end

return EggModels
