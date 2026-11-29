--!strict
-- When storage is full: a big "STORAGE FULL!" banner and a glowing beam
-- from the player to the nearest place to unload ("SellPad": the baler's
-- loading deck at the base, or an island's drop-off pad) in an unlocked
-- zone. Selling is physical, so the game shows the way instead of offering
-- a sell button. Local only; hides as soon as storage has room.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GrassBag = require(ReplicatedStorage:WaitForChild("Shared").GrassBag)
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local LandState = require(script.Parent:WaitForChild("LandState"))
local Bases = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bases"))

local Guide = require(script.Parent:WaitForChild("WorldGuide"))
local Ui = require(script.Parent:WaitForChild("UiKit"))
local player = Players.LocalPlayer

-- Banner ------------------------------------------------------------------------
-- One banner and one beam, ever: drop leftovers if this script restarts.
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("SellGuide")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "SellGuide"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.Enabled = false
gui.Parent = playerGui

local banner = Instance.new("TextLabel")
banner.AnchorPoint = Vector2.new(0.5, 0)
Ui.BannerSlot(gui, banner)
banner.Size = UDim2.fromOffset(340, 56)
banner.BackgroundColor3 = Ui.Theme.Badge
banner.TextColor3 = Ui.Theme.HudText
banner.FontFace = Ui.Font
banner.TextScaled = true
banner.Text = "STORAGE FULL! Go unload"
banner.Parent = gui
do
	Ui.Corner(banner, Ui.Theme.Radius.Medium)
	local border = Ui.Stroke(banner, Ui.Theme.Line.Heavy)
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Ui.Outline(banner, 22)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = banner
end

local function nearestPad(from: Vector3): BasePart?
	local zones = Workspace:FindFirstChild("Zones")
	if not zones then
		return nil
	end
	local best: BasePart?, bestDistance = nil, math.huge
	-- The baler's loading deck on the player's own base...
	local yard = Bases.Piece(player.UserId, "HayYard")
	local deck = yard and yard:FindFirstChild("SellPad", true)
	if deck and deck:IsA("BasePart") then
		best, bestDistance = deck, (deck.Position - from).Magnitude
	end
	-- ...or a drop-off pad on an island they have unlocked.
	for _, zone in zones:GetChildren() do
		if LandState.IsUnlocked(zone.Name) then
			for _, d in zone:GetDescendants() do
				if d.Name == "SellPad" and d:IsA("BasePart") then
					local distance = (d.Position - from).Magnitude
					if distance < bestDistance then
						best, bestDistance = d, distance
					end
				end
			end
		end
	end
	return best
end

-- One banner at a time: at the yard its own hint (HayYard.client, "Step
-- onto the baler's glowing deck") says the same thing better.
local function yardHintShown(): boolean
	local hint = playerGui:FindFirstChild("HayHint")
	return hint ~= nil and (hint :: ScreenGui).Enabled
end
local active = false
local function show()
	gui.Enabled = active and not Ui.MenuOpen and not yardHintShown()
end
local function setActive(on: boolean)
	active = on
	show()
	if not on then Guide.Clear("Sell") end
end
Ui.MenuChanged:Connect(show)

ClientState.Changed:Connect(function(profile)
	setActive(GrassBag.IsFull(profile))
end)

-- Re-aim a few times a second (not every frame: pads don't move).
local nextAim = 0
RunService.Heartbeat:Connect(function()
	if not active then
		return
	end
	local now = os.clock()
	if now < nextAim then
		return
	end
	nextAim = now + 0.25
	show()
	local profile = ClientState.Get()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not profile or not root then
		return
	end
	local pad = nearestPad(root.Position)
	if not pad then
		Guide.Clear("Sell")
		return
	end
	Guide.Set("Sell", pad, 100, false)
end)

if ClientState.Get() then setActive(GrassBag.IsFull(ClientState.Get())) end
