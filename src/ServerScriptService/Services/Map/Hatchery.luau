--!strict
-- Egg hatcheries (spec: crew-summons): one on every island that has an egg
-- (Config/Summons `Eggs`, `Island`). The home island's has the Farm Egg and
-- the rotating Featured egg; every later island has its own better egg,
-- reachable once the island is unlocked. A round stone floor with a grass
-- border, a wooden arch with the HATCH HEROES board, and a pedestal per egg.
-- Each pedestal top is an "EggSpot" (attribute Banner = egg id, or
-- "featured") with a "HatchPrompt": clients draw the egg there (EggStands)
-- and the prompt opens the CREW menu's eggs.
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

local function build(parent: Instance, frame: CFrame, eggs: { { Id: string, Name: string, Color: Color3 } }): Model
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
	for index, spec in eggs do
		local x = (index - (#eggs + 1) / 2) * 6.8
		Props.column("Pedestal", hatchery, cf, 2.4, 3.4, x, 0, STONE, Enum.Material.Slate, 0.5)
		Props.disc("PedestalRim", hatchery, cf, 4, 0.5, x, 0, spec.Color, Enum.Material.SmoothPlastic, 2.9)
		local spot = Props.make("EggSpot", hatchery, { Size = Vector3.new(2, 0.2, 2), CFrame = Props.at(cf, x, 3.4, 0), Color = spec.Color, Transparency = 1, Solid = false })
		spot:SetAttribute("Banner", spec.Id)
		spot.Locked = false
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "HatchPrompt"
		prompt.ActionText = "Hatch"
		prompt.ObjectText = spec.Name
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

-- A clear spot of lawn near `anchor` for a hatchery: on grass, with no
-- solid visible part within its radius. Rings outward; nil if none.
local function clearSpot(island: Model, anchor: Vector3): CFrame?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local overlap = OverlapParams.new()
	for _, distance in { 24, 30, 36, 44, 52 } do
		for step = 0, 11 do
			local angle = step * math.pi / 6
			local at = anchor + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
			local hit = Workspace:Raycast(at + Vector3.new(0, 80, 0), Vector3.new(0, -160, 0), params)
			if hit and (hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass) then
				local blocked = false
				for _, part in Workspace:GetPartBoundsInRadius(hit.Position + Vector3.new(0, 4, 0), 12, overlap) do
					if part.CanCollide and part.Transparency < 1 and not part:IsDescendantOf(Workspace.Terrain) then
						blocked = true
						break
					end
				end
				if not blocked then
					local face = Vector3.new(anchor.X, hit.Position.Y, anchor.Z)
					return CFrame.lookAt(hit.Position, face)
				end
			end
		end
	end
	return nil
end

function Hatchery.BuildIfMissing()
	local zones = Workspace:FindFirstChild("Zones")
	if not zones then return end
	for _, banner in Summons.Eggs do
		local island = zones:FindFirstChild(banner.Island)
		if not island or not island:IsA("Model") or island:FindFirstChild("Hatchery") then continue end
		local eggs = { { Id = banner.Id, Name = banner.DisplayName, Color = banner.Egg.Band } }
		if banner.Island == Summons.Featured[1].Island then
			table.insert(eggs, { Id = "featured", Name = "Featured Egg", Color = Props.Colors.Sell })
		end
		local frame = Summons.HatcheryOffsets[banner.Island] and island:GetPivot() * Summons.HatcheryOffsets[banner.Island]
		if not frame then
			local pad = island:FindFirstChild("SellPad", true)
			local anchor = if pad and pad:IsA("BasePart") then pad.Position else island:GetPivot().Position
			frame = clearSpot(island, anchor)
		end
		if frame then
			build(island, frame, eggs)
		else
			warn("[MowIt][Hatchery] no clear lawn for the hatchery on", banner.Island)
		end
	end
end

return Hatchery
