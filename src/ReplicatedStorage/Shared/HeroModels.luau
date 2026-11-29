--!strict
-- 3D heroes for the Crew (design.md Risks: "one shared chibi rig built by
-- code with per-hero accessories from config"). Like ToolModels, one
-- builder for every hero: Config/Crew `Look` picks hair, hat, prop, back
-- piece and colors. Flat cartoon look (SmoothPlastic, bold colors, big
-- head), so it matches the tools and the UI.
--
-- Model contract (CrewVisuals, the hatch screen and ViewportFrames rely on):
--   * PrimaryPart "Root" (invisible) sits on the ground under the hero,
--     front = -Z. All parts are anchored and non-colliding.
--   * Named parts: Head, Body, ArmL, ArmR, LegL, LegR, Prop (if any).
--     ArmR holds the prop: CrewVisuals swings it for skills.
--   * Attributes: HeroId, Height (studs), Shiny.

local Crew = require(script.Parent.Config.Crew)

local HeroModels = {}

type Builder = { Model: Model, Scale: number, Origin: CFrame, Limb: string?, WeldTo: BasePart? }

local INK = Color3.fromRGB(42, 32, 24)
local WHITE = Color3.fromRGB(255, 255, 255)
local METAL = Color3.fromRGB(196, 202, 212)
local WOOD = Color3.fromRGB(150, 108, 66)

local function part(b: Builder, name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, material: Enum.Material?, parent: Instance?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	if shape then p.Shape = shape end
	p.Size = size * b.Scale
	p.CFrame = b.Origin * CFrame.new(cf.Position * b.Scale) * cf.Rotation
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = false
	p.Parent = parent or b.Model
	if b.Limb then p:SetAttribute("Limb", b.Limb) end
	if b.WeldTo then
		-- Worn on an avatar: rides on the body part it is welded to.
		p.Anchored = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = b.WeldTo, p
		weld.Parent = p
	end
	return p
end

-- A Ball part stretched into an ellipsoid (eggs, hoods, hair caps).
local function blob(b: Builder, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
	local p = part(b, name, size, cf, color, nil, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
HeroModels.Blob = blob

local function cylinderY(b: Builder, name: string, height: number, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
	return part(b, name, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color, Enum.PartType.Cylinder, material)
end

local function rod(b: Builder, name: string, from: Vector3, to: Vector3, thickness: number, color: Color3, material: Enum.Material?): BasePart
	return part(b, name, Vector3.new(thickness, thickness, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), color, nil, material)
end

-- Rig heights (studs at scale 1).
local LEG, BODY, HEAD = 0.9, 1.15, 1.55
local HEAD_Y = LEG + BODY + HEAD / 2 - 0.05

-- Hair styles: what sits on the head.
local HAIR: { [string]: (Builder, Color3) -> () } = {
	bald = function() end,
	short = function(b, c)
		blob(b, "Hair", Vector3.new(1.62, 1.0, 1.62), CFrame.new(0, HEAD_Y + 0.35, 0.08), c)
	end,
	spiky = function(b, c)
		blob(b, "Hair", Vector3.new(1.6, 0.9, 1.6), CFrame.new(0, HEAD_Y + 0.38, 0.06), c)
		for i = 0, 6 do
			local angle = i * math.pi * 2 / 7
			local tilt = CFrame.Angles(math.rad(-35) * math.cos(angle), 0, math.rad(35) * math.sin(angle))
			part(b, "Spike", Vector3.new(0.38, 0.7, 0.38), CFrame.new(math.sin(angle) * 0.45, HEAD_Y + 0.85, math.cos(angle) * 0.45 + 0.05) * tilt, c)
		end
		part(b, "Spike", Vector3.new(0.4, 0.8, 0.4), CFrame.new(0, HEAD_Y + 1.0, 0), c)
	end,
	messy = function(b, c)
		blob(b, "Hair", Vector3.new(1.66, 1.05, 1.66), CFrame.new(0, HEAD_Y + 0.35, 0.06), c)
		for i = 0, 4 do
			local x = -0.5 + i * 0.25
			part(b, "Tuft", Vector3.new(0.3, 0.32, 0.3), CFrame.new(x, HEAD_Y + 0.25, -0.72) * CFrame.Angles(math.rad(30), 0, math.rad(x * 30)), c)
		end
	end,
	long = function(b, c)
		blob(b, "Hair", Vector3.new(1.64, 1.0, 1.64), CFrame.new(0, HEAD_Y + 0.35, 0.08), c)
		part(b, "HairBack", Vector3.new(1.4, 1.7, 0.3), CFrame.new(0, HEAD_Y - 0.4, 0.68), c)
	end,
	bob = function(b, c)
		blob(b, "Hair", Vector3.new(1.7, 1.1, 1.7), CFrame.new(0, HEAD_Y + 0.3, 0.06), c)
		for _, side in { -1, 1 } do
			part(b, "HairSide", Vector3.new(0.3, 0.9, 0.9), CFrame.new(side * 0.72, HEAD_Y - 0.2, 0.1), c)
		end
	end,
	hood = function(b, c)
		blob(b, "Hair", Vector3.new(1.6, 0.9, 1.6), CFrame.new(0, HEAD_Y + 0.35, 0.08), c)
	end,
}

-- Hats.
local HATS: { [string]: (Builder, Color3) -> () } = {
	sweatband = function(b, c)
		cylinderY(b, "Hat", 0.22, 1.62, CFrame.new(0, HEAD_Y + 0.25, 0), c)
	end,
	hood = function(b, c)
		blob(b, "Hat", Vector3.new(1.85, 1.75, 1.85), CFrame.new(0, HEAD_Y + 0.12, 0.16), c, Enum.Material.Fabric)
		part(b, "HoodOpening", Vector3.new(1.2, 1.1, 0.1), CFrame.new(0, HEAD_Y - 0.05, -0.76), c:Lerp(INK, 0.35))
	end,
	witch_straw = function(b, c)
		cylinderY(b, "Hat", 0.12, 2.6, CFrame.new(0, HEAD_Y + 0.55, 0), c, Enum.Material.Fabric)
		for i = 0, 3 do
			cylinderY(b, "HatCone", 0.35, 1.3 - i * 0.3, CFrame.new(0, HEAD_Y + 0.75 + i * 0.32, 0.05 * i), c, Enum.Material.Fabric)
		end
		cylinderY(b, "HatBand", 0.14, 1.34, CFrame.new(0, HEAD_Y + 0.65, 0), Color3.fromRGB(220, 60, 80))
	end,
	kasa = function(b, c)
		for i = 0, 3 do
			cylinderY(b, "Hat", 0.14, 2.8 - i * 0.65, CFrame.new(0, HEAD_Y + 0.6 + i * 0.14, 0), c, Enum.Material.Fabric)
		end
	end,
	straw_cone = function(b, c)
		for i = 0, 3 do
			cylinderY(b, "Hat", 0.16, 2.3 - i * 0.55, CFrame.new(0, HEAD_Y + 0.6 + i * 0.16, 0), c, Enum.Material.Fabric)
		end
	end,
	bandana = function(b, c)
		blob(b, "Hat", Vector3.new(1.66, 0.8, 1.66), CFrame.new(0, HEAD_Y + 0.5, 0.05), c, Enum.Material.Fabric)
		part(b, "Knot", Vector3.new(0.3, 0.3, 0.5), CFrame.new(0.2, HEAD_Y + 0.25, 0.85) * CFrame.Angles(math.rad(-30), 0, 0), c, nil, Enum.Material.Fabric)
	end,
	cap = function(b, c)
		blob(b, "Hat", Vector3.new(1.66, 0.85, 1.66), CFrame.new(0, HEAD_Y + 0.5, 0.04), c, Enum.Material.Fabric)
		part(b, "Bill", Vector3.new(1.0, 0.1, 0.7), CFrame.new(0, HEAD_Y + 0.32, -0.9), c:Lerp(INK, 0.2))
	end,
	beanie = function(b, c)
		blob(b, "Hat", Vector3.new(1.7, 1.15, 1.7), CFrame.new(0, HEAD_Y + 0.45, 0.04), c, Enum.Material.Fabric)
		cylinderY(b, "HatCuff", 0.3, 1.72, CFrame.new(0, HEAD_Y + 0.2, 0.04), c:Lerp(INK, 0.25), Enum.Material.Fabric)
	end,
	beekeeper = function(b, c)
		cylinderY(b, "Hat", 0.12, 2.5, CFrame.new(0, HEAD_Y + 0.55, 0), c, Enum.Material.Fabric)
		cylinderY(b, "HatTop", 0.5, 1.4, CFrame.new(0, HEAD_Y + 0.8, 0), c, Enum.Material.Fabric)
		-- The veil hides the eyes (no eye design copied).
		local veil = cylinderY(b, "Veil", 1.0, 1.8, CFrame.new(0, HEAD_Y + 0.05, 0), INK, Enum.Material.Fabric)
		veil.Transparency = 0.35
	end,
	elf_ears = function(b, c)
		for _, side in { -1, 1 } do
			part(b, "Ear", Vector3.new(0.7, 0.22, 0.3), CFrame.new(side * 0.95, HEAD_Y + 0.1, 0) * CFrame.Angles(0, 0, side * math.rad(25)), Color3.fromRGB(250, 228, 210))
		end
		blob(b, "Hat", Vector3.new(1.62, 1.0, 1.62), CFrame.new(0, HEAD_Y + 0.35, 0.08), Color3.fromRGB(236, 236, 240))
	end,
	straw_crown = function(b, c)
		cylinderY(b, "Hat", 0.32, 1.55, CFrame.new(0, HEAD_Y + 0.75, 0), c, Enum.Material.Fabric)
		for i = 0, 4 do
			local angle = i * math.pi * 2 / 5
			part(b, "CrownPoint", Vector3.new(0.22, 0.45, 0.22), CFrame.new(math.sin(angle) * 0.7, HEAD_Y + 1.05, math.cos(angle) * 0.7), c, nil, Enum.Material.Fabric)
		end
	end,
}

-- Props, held in the right hand (local space of the hand: tool down -Z).
local HAND = Vector3.new(0.95, LEG + 0.35, -0.2)
local PROPS: { [string]: (Builder, Color3, Color3) -> () } = {
	rake = function(b, c)
		rod(b, "Prop", HAND + Vector3.new(0, -0.6, 0), HAND + Vector3.new(0, 2.0, 0), 0.16, c)
		part(b, "PropHead", Vector3.new(1.1, 0.12, 0.14), CFrame.new(HAND + Vector3.new(0, 2.05, 0)), METAL, nil, Enum.Material.Metal)
		for i = 0, 4 do part(b, "Tine", Vector3.new(0.06, 0.3, 0.06), CFrame.new(HAND + Vector3.new(-0.45 + i * 0.225, 2.25, 0)), METAL) end
	end,
	pouch = function(b, c)
		blob(b, "Prop", Vector3.new(0.6, 0.6, 0.5), CFrame.new(HAND + Vector3.new(0, -0.2, 0)), c, Enum.Material.Fabric)
	end,
	flower_staff = function(b, c, accent)
		rod(b, "Prop", HAND + Vector3.new(0, -0.8, 0), HAND + Vector3.new(0, 1.9, 0), 0.14, c)
		blob(b, "PropHead", Vector3.new(0.6, 0.6, 0.6), CFrame.new(HAND + Vector3.new(0, 2.1, 0)), accent, Enum.Material.Neon)
	end,
	hedge_blade = function(b, c)
		rod(b, "Prop", HAND + Vector3.new(0, 0, 0.2), HAND + Vector3.new(0, 0, -0.4), 0.2, INK)
		part(b, "PropBlade", Vector3.new(0.08, 0.2, 2.0), CFrame.new(HAND + Vector3.new(0, 0, -1.4)), c, nil, Enum.Material.Metal)
	end,
	spoon = function(b, c)
		rod(b, "Prop", HAND, HAND + Vector3.new(0, 0, -1.2), 0.12, c)
		blob(b, "PropHead", Vector3.new(0.45, 0.15, 0.6), CFrame.new(HAND + Vector3.new(0, 0, -1.45)), c)
	end,
	hose = function(b, c)
		for i = 0, 5 do
			local angle = i * math.pi / 3
			part(b, i == 0 and "Prop" or "Hose", Vector3.new(0.18, 0.18, 0.5), CFrame.new(HAND + Vector3.new(math.cos(angle) * 0.35, -0.3, math.sin(angle) * 0.35)) * CFrame.Angles(0, -angle, 0), c)
		end
		part(b, "Nozzle", Vector3.new(0.2, 0.2, 0.5), CFrame.new(HAND + Vector3.new(0, 0, -0.5)), METAL, nil, Enum.Material.Metal)
	end,
	pitchfork = function(b, c)
		rod(b, "Prop", HAND + Vector3.new(0, -0.7, 0), HAND + Vector3.new(0, 2.0, 0), 0.15, c)
		for i = -1, 1 do part(b, "Tine", Vector3.new(0.07, 0.6, 0.07), CFrame.new(HAND + Vector3.new(i * 0.22, 2.3, 0)), METAL) end
		part(b, "PropHead", Vector3.new(0.6, 0.08, 0.08), CFrame.new(HAND + Vector3.new(0, 2.0, 0)), METAL)
	end,
	book = function(b, c)
		part(b, "Prop", Vector3.new(0.6, 0.8, 0.14), CFrame.new(HAND + Vector3.new(-0.35, 0.55, -0.55)) * CFrame.Angles(math.rad(-25), 0, 0), c)
	end,
	snips = function(b, c)
		for _, side in { -1, 1 } do
			part(b, side < 0 and "Prop" or "PropBlade", Vector3.new(0.08, 0.08, 0.6), CFrame.new(HAND + Vector3.new(side * 0.06, 0, -0.35)) * CFrame.Angles(0, side * math.rad(10), 0), c)
		end
	end,
	skateboard = function(b, c)
		part(b, "Prop", Vector3.new(0.7, 0.1, 1.8), CFrame.new(HAND + Vector3.new(0.1, 0, 0)) * CFrame.Angles(0, 0, math.rad(80)), c)
	end,
	dagger = function(b, c, accent)
		rod(b, "Prop", HAND, HAND + Vector3.new(0, 0, -0.3), 0.14, INK)
		local blade = part(b, "PropBlade", Vector3.new(0.06, 0.18, 0.9), CFrame.new(HAND + Vector3.new(0, 0, -0.75)), accent, nil, Enum.Material.Neon)
		blade.Transparency = 0.1
	end,
	tall_staff = function(b, c, accent)
		rod(b, "Prop", HAND + Vector3.new(0, -0.8, 0), HAND + Vector3.new(0, 2.6, 0), 0.16, c)
		cylinderY(b, "PropRing", 0.12, 0.6, CFrame.new(HAND + Vector3.new(0, 2.6, 0)) * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(230, 190, 80))
		blob(b, "PropHead", Vector3.new(0.35, 0.35, 0.35), CFrame.new(HAND + Vector3.new(0, 2.6, 0)), accent, Enum.Material.Neon)
	end,
	cleaver = function(b, c)
		rod(b, "Prop", HAND + Vector3.new(0, 0, 0.3), HAND + Vector3.new(0, 0, -0.6), 0.18, INK)
		part(b, "PropBlade", Vector3.new(0.1, 1.0, 2.4), CFrame.new(HAND + Vector3.new(0, 0.25, -1.8)), c, nil, Enum.Material.Metal)
	end,
	lantern = function(b, c, accent)
		part(b, "Prop", Vector3.new(0.5, 0.6, 0.5), CFrame.new(HAND + Vector3.new(0, -0.45, 0)), c, nil, Enum.Material.Metal)
		local glow = part(b, "PropGlow", Vector3.new(0.38, 0.4, 0.38), CFrame.new(HAND + Vector3.new(0, -0.45, 0)), accent, nil, Enum.Material.Neon)
		local light = Instance.new("PointLight"); light.Color = accent; light.Range = 8; light.Brightness = 1.2; light.Parent = glow
		-- A chess-piece top.
		blob(b, "PropTop", Vector3.new(0.3, 0.35, 0.3), CFrame.new(HAND + Vector3.new(0, -0.02, 0)), c)
	end,
	hoe = function(b, c)
		rod(b, "Prop", HAND + Vector3.new(0, -0.6, 0), HAND + Vector3.new(0, 1.9, 0), 0.15, c)
		part(b, "PropHead", Vector3.new(0.5, 0.1, 0.45), CFrame.new(HAND + Vector3.new(0, 1.9, -0.25)), METAL, nil, Enum.Material.Metal)
	end,
}

-- Back pieces.
local BACKS: { [string]: (Builder, Color3, Color3) -> () } = {
	apron = function(b, _c, accent)
		part(b, "Apron", Vector3.new(1.0, 1.25, 0.08), CFrame.new(0, LEG + 0.55, -0.46), accent)
	end,
	basket = function(b)
		part(b, "Basket", Vector3.new(1.0, 0.9, 0.6), CFrame.new(0, LEG + 0.75, 0.75), Color3.fromRGB(190, 150, 90), nil, Enum.Material.WoodPlanks)
	end,
	petal_cape = function(b, c)
		for i = 0, 4 do
			local x = -0.6 + i * 0.3
			part(b, "Cape", Vector3.new(0.34, 1.6, 0.06), CFrame.new(x, LEG + 0.35, 0.5) * CFrame.Angles(math.rad(10), 0, math.rad(x * 10)), c)
		end
	end,
	overalls = function(b, c)
		part(b, "Bib", Vector3.new(0.8, 0.7, 0.06), CFrame.new(0, LEG + 0.75, -0.45), c)
		for _, side in { -1, 1 } do part(b, "Strap", Vector3.new(0.14, 0.6, 0.86), CFrame.new(side * 0.35, LEG + 1.05, 0), c) end
	end,
	cloak = function(b, c)
		part(b, "Cape", Vector3.new(1.5, 1.9, 0.08), CFrame.new(0, LEG + 0.2, 0.48) * CFrame.Angles(math.rad(8), 0, 0), c, nil, Enum.Material.Fabric)
	end,
	scarf = function(b, c)
		cylinderY(b, "Scarf", 0.3, 1.25, CFrame.new(0, LEG + BODY - 0.05, 0), c, Enum.Material.Fabric)
		part(b, "ScarfTail", Vector3.new(0.3, 1.0, 0.08), CFrame.new(0.3, LEG + 0.6, 0.5) * CFrame.Angles(math.rad(20), 0, 0), c, nil, Enum.Material.Fabric)
	end,
}

local function bright(color: Color3, shiny: boolean): Color3
	if not shiny then return color end
	local h, s, v = color:ToHSV()
	return Color3.fromHSV((h + 0.5) % 1, math.min(1, s + 0.1), math.min(1, v + 0.15))
end

-- Where each limb turns (model space at scale 1): shoulders and hips.
HeroModels.Pivots = {
	ArmL = Vector3.new(-0.8, LEG + BODY - 0.1, 0), ArmR = Vector3.new(0.8, LEG + BODY - 0.1, 0),
	LegL = Vector3.new(-0.3, LEG, 0), LegR = Vector3.new(0.3, LEG, 0),
}

-- Builds the hero `heroId` standing at `at` (ground point, front -Z).
-- `shiny` = the alternate palette + sparkles; `evolution` grows it a bit.
function HeroModels.Build(heroId: string, shiny: boolean?, evolution: number?, at: CFrame?): Model?
	local def = Crew.ById[heroId]
	if not def then return nil end
	local look = def.Look
	local model = Instance.new("Model")
	model.Name = "Hero_" .. heroId
	local scale = (look.Scale or 1) * (1 + 0.12 * (evolution or 0))
	local b: Builder = { Model = model, Scale = scale, Origin = at or CFrame.new() }
	local isShiny = shiny == true
	local outfit, accent, hair = bright(look.Outfit, isShiny), bright(look.Accent, isShiny), bright(look.Hair, isShiny)

	local root = part(b, "Root", Vector3.new(1, 0.2, 1), CFrame.new(0, 0.1, 0), WHITE)
	root.Transparency = 1
	model.PrimaryPart = root
	-- Legs, body, arms.
	-- Limb attributes let CrewVisuals swing arms and legs (pivots in
	-- HeroModels.Pivots).
	for _, side in { -1, 1 } do
		b.Limb = if side < 0 then "LegL" else "LegR"
		part(b, if side < 0 then "LegL" else "LegR", Vector3.new(0.48, LEG, 0.52), CFrame.new(side * 0.3, LEG / 2, 0), look.Pants)
		part(b, "Shoe", Vector3.new(0.52, 0.24, 0.66), CFrame.new(side * 0.3, 0.12, -0.06), INK)
		b.Limb = if side < 0 then "ArmL" else "ArmR"
		part(b, if side < 0 then "ArmL" else "ArmR", Vector3.new(0.36, 0.95, 0.4), CFrame.new(side * 0.84, LEG + BODY - 0.5, 0) * CFrame.Angles(0, 0, side * math.rad(12)), outfit)
		blob(b, "Hand", Vector3.new(0.38, 0.38, 0.38), CFrame.new(side * 0.95, LEG + 0.3, 0), look.Skin)
		b.Limb = nil
	end
	part(b, "Body", Vector3.new(1.3, BODY, 0.85), CFrame.new(0, LEG + BODY / 2, 0), outfit)
	part(b, "Belt", Vector3.new(1.34, 0.16, 0.9), CFrame.new(0, LEG + 0.12, 0), accent)
	-- Head and face (simple dot eyes with a shine; no copied eye design).
	local head = blob(b, "Head", Vector3.new(HEAD, HEAD, HEAD), CFrame.new(0, HEAD_Y, 0), look.Skin)
	if look.Hat ~= "beekeeper" then
		for _, side in { -1, 1 } do
			blob(b, "Eye", Vector3.new(0.2, 0.3, 0.1), CFrame.new(side * 0.3, HEAD_Y + 0.02, -0.72), INK)
			blob(b, "EyeShine", Vector3.new(0.07, 0.08, 0.04), CFrame.new(side * 0.3 + 0.04, HEAD_Y + 0.1, -0.77), WHITE)
		end
		part(b, "Mouth", Vector3.new(0.28, 0.06, 0.04), CFrame.new(0, HEAD_Y - 0.3, -0.74), INK)
		for _, side in { -1, 1 } do
			local blush = blob(b, "Blush", Vector3.new(0.22, 0.12, 0.04), CFrame.new(side * 0.5, HEAD_Y - 0.17, -0.66), Color3.fromRGB(255, 150, 150))
			blush.Transparency = 0.4
		end
	end
	;(HAIR[look.HairStyle] or HAIR.short)(b, hair)
	if look.Hat and HATS[look.Hat] then HATS[look.Hat](b, look.HatColor or accent) end
	if look.Back and BACKS[look.Back] then BACKS[look.Back](b, look.Cape or outfit, accent) end
	if look.Prop and PROPS[look.Prop] then
		b.Limb = "ArmR"
		PROPS[look.Prop](b, look.PropColor or WOOD, look.Glow or accent)
		b.Limb = nil
	end

	if isShiny then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Name = "Shiny"
		sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkles.Rate = 6; sparkles.Lifetime = NumberRange.new(0.8, 1.4)
		sparkles.Speed = NumberRange.new(0.5, 1.5); sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Size = NumberSequence.new(0.35, 0)
		sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 250, 200))
		sparkles.LightEmission = 1
		sparkles.Parent = head
	end
	model:SetAttribute("HeroId", heroId)
	model:SetAttribute("Shiny", isShiny)
	model:SetAttribute("Height", (HEAD_Y + HEAD / 2 + 0.3) * scale)
	model:SetAttribute("Scale", scale)
	return model
end

-- Puts a hero's hat, prop and back piece (the same builders as above) on a
-- normal R15 avatar, welded to its head, right hand and upper torso.
-- `rig` comes from Players:CreateHumanoidModelFromDescription (HeroRigService).
function HeroModels.Dress(rig: Model, heroId: string)
	local def = Crew.ById[heroId]
	local head = rig:FindFirstChild("Head") :: BasePart?
	local hand = rig:FindFirstChild("RightHand") :: BasePart?
	local torso = rig:FindFirstChild("UpperTorso") :: BasePart?
	if not def or not head or not hand or not torso then return end
	local look = def.Look
	local accent = look.Accent
	local gear = Instance.new("Model")
	gear.Name = "HeroGear"
	gear.Parent = rig
	-- Chibi head is HEAD studs wide; scale its hat to the avatar's head.
	local headScale = head.Size.X / HEAD * 1.15
	if look.Hat and HATS[look.Hat] then
		local b: Builder = { Model = gear, Scale = headScale, Origin = head.CFrame * CFrame.new(0, -HEAD_Y * headScale, 0), WeldTo = head }
		HATS[look.Hat](b, look.HatColor or accent)
	end
	if look.Prop and PROPS[look.Prop] then
		local grip = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, 0)
		local b: Builder = { Model = gear, Scale = 1, Origin = grip * CFrame.new(-HAND), WeldTo = hand }
		PROPS[look.Prop](b, look.PropColor or WOOD, look.Glow or accent)
	end
	if look.Back and BACKS[look.Back] then
		local bodyScale = torso.Size.X / 1.3
		local b: Builder = { Model = gear, Scale = bodyScale, Origin = torso.CFrame * CFrame.new(0, -(LEG + BODY / 2) * bodyScale, 0), WeldTo = torso }
		BACKS[look.Back](b, look.Cape or look.Outfit, accent)
	end
	for _, piece in gear:GetDescendants() do
		if piece:IsA("BasePart") then piece.CanCollide = false; piece.CanQuery = false; piece.CanTouch = false end
	end
end

-- Shiny: every body part and worn piece takes the alternate palette.
local function shine(model: Model)
	for _, piece in model:GetDescendants() do
		if piece:IsA("BasePart") and piece.Name ~= "HumanoidRootPart" and piece.Transparency < 1 then
			piece.Color = bright(piece.Color, true)
		end
	end
	local head = model:FindFirstChild("Head")
	if head then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Name = "Shiny"
		sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkles.Rate = 6; sparkles.Lifetime = NumberRange.new(0.8, 1.4)
		sparkles.Speed = NumberRange.new(0.5, 1.5); sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Size = NumberSequence.new(0.35, 0)
		sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 250, 200))
		sparkles.LightEmission = 1
		sparkles.Parent = head
	end
end

-- A hero to show: the R15 avatar built by HeroRigService
-- (ReplicatedStorage/HeroRigs/<id>), or the code-built chibi while the
-- avatars are still loading. PrimaryPart is HumanoidRootPart for avatars;
-- attribute RootHeight = studs from the ground to it.
function HeroModels.Get(heroId: string, shiny: boolean?, evolution: number?): Model?
	local folder = game:GetService("ReplicatedStorage"):FindFirstChild("HeroRigs")
	local template = folder and folder:FindFirstChild(heroId)
	if not template then
		local chibi = HeroModels.Build(heroId, shiny, evolution)
		if chibi then chibi:SetAttribute("RootHeight", 0.1) end
		return chibi
	end
	local model = template:Clone() :: Model
	if shiny then shine(model) end
	model:SetAttribute("Shiny", shiny == true)
	local scale = 1 + 0.12 * (evolution or 0)
	if scale ~= 1 then
		model:ScaleTo(scale)
		model:SetAttribute("RootHeight", (model:GetAttribute("RootHeight") :: number) * scale)
		model:SetAttribute("Height", (model:GetAttribute("Height") :: number) * scale)
	end
	model:SetAttribute("Scale", scale)
	return model
end

return HeroModels
