--!strict
-- Heroes look like normal Roblox players (Julia, 2026-11-29): one R15
-- avatar per hero, built once per server from a HumanoidDescription (skin
-- and clothes colors and catalog hair from Config/Crew `Look`), then dressed
-- with the hero's hat, prop and back piece (HeroModels.Dress).
--
-- The avatars go to ReplicatedStorage/HeroRigs/<heroId>; clients clone them
-- (HeroModels.Get) for the Crew in the world, portraits and the hatch
-- reveal. Building them yields (catalog loads), so it runs in the
-- background at boot; until a hero is ready, clients show the code-built
-- chibi instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crew = require(Shared.Config.Crew)
local HeroModels = require(Shared.HeroModels)

local HeroRigService = {}

local function description(def: Crew.CrewDef): HumanoidDescription
	local look = def.Look
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = look.Skin
	desc.LeftArmColor, desc.RightArmColor = look.Outfit, look.Outfit
	desc.TorsoColor = look.Outfit
	desc.LeftLegColor, desc.RightLegColor = look.Pants, look.Pants
	if look.HairId then desc.HairAccessory = tostring(look.HairId) end
	desc.Face = look.FaceId or 144075659 -- Roblox "Smile"
	local scale = look.Scale or 1
	desc.HeightScale, desc.WidthScale, desc.DepthScale, desc.HeadScale = scale, scale, scale, 1.1
	return desc
end

local function build(def: Crew.CrewDef, folder: Folder)
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description(def), Enum.HumanoidRigType.R15)
	end)
	if not ok or not rig then
		-- Catalog hair gone or the web call failed: try once without hair.
		ok, rig = pcall(function()
			local desc = description(def)
			desc.HairAccessory = ""
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok or not rig then
			warn("[MowIt][Heroes] could not build", def.Id, rig)
			return
		end
	end
	local model = rig :: Model
	model.Name = def.Id
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	-- The default face reads better with the hero's own skin on the head.
	local head = model:FindFirstChild("Head") :: BasePart
	head.Color = def.Look.Skin
	-- Arms in skin below the sleeves look more like people.
	for _, name in { "LeftHand", "RightHand" } do
		local part = model:FindFirstChild(name) :: BasePart?
		if part then part.Color = def.Look.Skin end
	end
	-- Joints and accessory welds only snap into place inside the workspace:
	-- stand the avatar there (anchored, out of sight) for a moment so every
	-- part's saved position is right; ViewportFrames show those positions.
	local root0 = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root0.Anchored = true
	model:PivotTo(CFrame.new(0, 2000, 0))
	model.Parent = workspace
	task.wait(0.3)
	HeroModels.Dress(model, def.Id)
	for _, piece in model:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.CanCollide = false; piece.CanQuery = false; piece.CanTouch = false
			piece.CastShadow = false
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local _, size = model:GetBoundingBox()
	model.PrimaryPart = root
	model:SetAttribute("HeroId", def.Id)
	model:SetAttribute("RootHeight", humanoid.HipHeight + root.Size.Y / 2)
	model:SetAttribute("Height", size.Y)
	model:SetAttribute("Avatar", true)
	-- Lose the default Animate script (CrewVisuals plays the animations).
	local animate = model:FindFirstChild("Animate")
	if animate then animate:Destroy() end
	model.Parent = folder
end

function HeroRigService.Init()
	local folder = Instance.new("Folder")
	folder.Name = "HeroRigs"
	folder.Parent = ReplicatedStorage
	for _, def in Crew.List do
		task.spawn(build, def, folder)
	end
end

return HeroRigService
