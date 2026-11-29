--!strict
-- The egg hatchery (spec: crew-summons): one on the home island, where every
-- player crosses (Config/Summons `Hatchery`). A round stone floor with a
-- grass border, a wooden arch with the HATCH HEROES board, and two
-- pedestals. Each pedestal top is an "EggSpot" (attribute Banner =
-- "standard" | "featured") with a "HatchPrompt": clients draw the current
-- banner's egg there (EggStands) and the prompt opens the CREW menu's eggs.
--
-- Built only when missing, so it can be baked and moved by hand (rule 4).

local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Summons = require(Shared.Config.Summons)
local Props = require(script.Parent.Props)

local Hatchery = {}

local STONE = Color3.fromRGB(196, 186, 168)
local STONE_DARK = Color3.fromRGB(150, 140, 126)
local GRASS = Color3.fromRGB(110, 170, 70)

local function build(parent: Instance, frame: CFrame): Model
	local hatchery = Props.model("Hatchery", parent)
	-- Sit on the ground that is really there.
	local ground = frame.Position.Y
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { hatchery }
	local hit = Workspace:Raycast(frame.Position + Vector3.new(0, 60, 0), Vector3.new(0, -120, 0), params)
	if hit then ground = hit.Position.Y end
	local cf = CFrame.new(frame.Position.X, ground - 0.2, frame.Position.Z) * frame.Rotation

	-- No tall grass growing through the floor: the ground under it turns to
	-- slate (only the top layer; Decoration grass grows on grass materials).
	local corner = Vector3.new(8, 6, 8) -- inside the floor; the grass border may keep a few blades
	local region = Region3.new(cf.Position - corner, cf.Position + corner):ExpandToGrid(4)
	for _, material in { Enum.Material.Grass, Enum.Material.LeafyGrass } do
		Workspace.Terrain:ReplaceMaterial(region, 4, material, Enum.Material.Slate)
	end
	-- Floor: grass ring, stone disc, a darker inner circle under the eggs.
	Props.disc("Border", hatchery, cf, 22, 0.4, 0, 0, GRASS, Enum.Material.Grass)
	Props.disc("Floor", hatchery, cf, 20, 0.5, 0, 0, STONE, Enum.Material.Slate)
	Props.disc("Inner", hatchery, cf, 13, 0.55, 0, 0, STONE_DARK, Enum.Material.Slate)
	for index, spec in { { X = -3.4, Banner = "standard", Color = Props.Colors.Green }, { X = 3.4, Banner = "featured", Color = Props.Colors.Sell } } do
		Props.column("Pedestal", hatchery, cf, 2.4, 3.4, spec.X, 0, STONE, Enum.Material.Slate, 0.5)
		Props.disc("PedestalRim", hatchery, cf, 4, 0.5, spec.X, 0, spec.Color, Enum.Material.SmoothPlastic, 2.9)
		local spot = Props.make("EggSpot", hatchery, { Size = Vector3.new(2, 0.2, 2), CFrame = Props.at(cf, spec.X, 3.4, 0), Color = spec.Color, Transparency = 1, Solid = false })
		spot:SetAttribute("Banner", spec.Banner)
		spot.Locked = false
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "HatchPrompt"
		prompt.ActionText = "Hatch"
		prompt.ObjectText = if spec.Banner == "standard" then "Farm Egg" else "Featured Egg"
		prompt.KeyboardKeyCode = if index == 1 then Enum.KeyCode.E else Enum.KeyCode.F
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = spot
	end
	-- Arch behind the pedestals with the board on top.
	for _, x in { -7.5, 7.5 } do
		Props.column("ArchPost", hatchery, cf, 9, 1, x, 4, Props.Colors.Door, Enum.Material.Wood, 0.5)
		Props.ball("ArchKnob", hatchery, cf, 1.4, x, 9.8, 4, Props.Colors.Hay, Enum.Material.SmoothPlastic)
	end
	Props.make("ArchBeam", hatchery, { Size = Vector3.new(17, 0.8, 0.8), CFrame = Props.at(cf, 0, 9, 4), Color = Props.Colors.Door, Material = Enum.Material.Wood })
	local board = Props.make("Sign", hatchery, { Size = Vector3.new(11, 2.4, 0.4), CFrame = Props.at(cf, 0, 10.6, 4), Color = Props.Colors.BarnRed, Material = Enum.Material.WoodPlanks })
	Props.label(board, Enum.NormalId.Front, "HATCH HEROES", Props.Colors.White)
	Props.label(board, Enum.NormalId.Back, "HATCH HEROES", Props.Colors.White)
	hatchery.WorldPivot = cf
	return hatchery
end

function Hatchery.BuildIfMissing()
	local def = Summons.Hatchery
	local zones = Workspace:FindFirstChild("Zones")
	local island = zones and zones:FindFirstChild(def.Island)
	if not island or not island:IsA("Model") or island:FindFirstChild("Hatchery") then
		return
	end
	build(island, island:GetPivot() * def.Offset)
end

return Hatchery
