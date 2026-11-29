--!strict
-- The eggs on the hatchery pedestals (Map/Bases "EggSpot" parts): each spot
-- shows its banner's egg (Standard, or the Featured egg of the moment, the
-- same on every server), bobbing and turning. Drawn on the client so the
-- Featured egg changes with the rotation without touching the map.

local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Summons = require(Shared.Config.Summons)
local SummonRules = require(Shared.SummonRules)
local EggModels = require(Shared.EggModels)

type Stand = { Spot: BasePart, Egg: Model?, BannerId: string, Parts: { { Part: BasePart, Rel: CFrame } } }
local stands: { [BasePart]: Stand } = {}

local function bannerFor(spot: BasePart)
	local id = spot:GetAttribute("Banner") :: string?
	if id == "featured" then return (SummonRules.CurrentFeatured(os.time())) end
	return (id and SummonRules.Banner(id, os.time())) or Summons.Standard
end

local function place(stand: Stand)
	local banner = bannerFor(stand.Spot)
	if stand.Egg and stand.BannerId == banner.Id then return end
	if stand.Egg then stand.Egg:Destroy() end
	local egg = EggModels.Build(banner.Egg, 1.1)
	egg.Name = "StandEgg"
	local root = egg.PrimaryPart :: BasePart
	stand.Parts = {}
	for _, piece in egg:GetDescendants() do
		if piece:IsA("BasePart") then table.insert(stand.Parts, { Part = piece, Rel = root.CFrame:ToObjectSpace(piece.CFrame) }) end
	end
	egg.Parent = workspace
	stand.Egg, stand.BannerId = egg, banner.Id
	local prompt = stand.Spot:FindFirstChild("HatchPrompt") :: ProximityPrompt?
	if prompt then prompt.ObjectText = banner.DisplayName end
end

local function add(spot: Instance)
	if spot:IsA("BasePart") and spot.Name == "EggSpot" and not stands[spot] then
		local stand: Stand = { Spot = spot, Egg = nil, BannerId = "", Parts = {} }
		stands[spot] = stand
		place(stand)
		spot.AncestryChanged:Connect(function()
			if not spot:IsDescendantOf(workspace) then
				if stand.Egg then stand.Egg:Destroy() end
				stands[spot] = nil
			end
		end)
	end
end

for _, item in workspace:GetDescendants() do add(item) end
workspace.DescendantAdded:Connect(add)

local check = 0
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	check += dt
	for _, stand in stands do
		if check > 5 then place(stand) end
		if stand.Egg then
			-- Rests on the pedestal (spot = its top) and rocks a little, like
			-- it is about to hatch.
			local base = stand.Spot.CFrame * CFrame.new(0, -0.1, 0) * CFrame.Angles(0, t * 0.6, math.sin(t * 3) * 0.06)
			for _, item in stand.Parts do item.Part.CFrame = base * item.Rel end
		end
	end
	if check > 5 then check = 0 end
end)
