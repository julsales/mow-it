--!strict
-- The level-up celebration (spec: private-land-progression, "level-ups are
-- celebrated in the HUD"). The level star and XP bar live on the left rail
-- with the currencies (Resources.client).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared.Config.Zones)
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("LevelHud")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "LevelHud"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 2
gui.Parent = playerGui
-- Menus cover the HUD; the level bar would peek out under the window.
UiKit.MenuChanged:Connect(function(open) gui.Enabled = not open end)

-- Level-up celebration ------------------------------------------------------------

local CONFETTI = { UiKit.Colors.Gold, UiKit.Colors.Green, UiKit.Colors.Coral, UiKit.Colors.Cream, UiKit.Colors.Leaf }
local rng = Random.new()

local function confetti(parent: Instance, count: number)
	for _ = 1, count do
		local piece = Instance.new("Frame")
		local size = rng:NextInteger(8, 14)
		piece.Size = UDim2.fromOffset(size, size * rng:NextNumber(0.5, 1))
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromScale(0.5, 0.3)
		piece.Rotation = rng:NextInteger(0, 360)
		piece.BackgroundColor3 = CONFETTI[rng:NextInteger(1, #CONFETTI)]
		piece.BorderSizePixel = 0
		piece.ZIndex = 8
		piece.Parent = parent
		UiKit.Corner(piece, 3)
		UiKit.Stroke(piece, 1.5)
		-- Burst outward, then fall.
		local burst = Vector2.new(rng:NextNumber(-0.32, 0.32), rng:NextNumber(-0.2, 0.05))
		local time = rng:NextNumber(1.3, 2.1)
		TweenService:Create(piece, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0.5 + burst.X, 0.3 + burst.Y + 0.55),
			Rotation = piece.Rotation + rng:NextInteger(-540, 540),
		}):Play()
		TweenService:Create(piece, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, time - 0.4), {
			BackgroundTransparency = 1,
		}):Play()
		task.delay(time, function()
			piece:Destroy()
		end)
	end
end

local celebrationToken = 0

local function celebrate(level: number)
	celebrationToken += 1
	local token = celebrationToken
	local previous = gui:FindFirstChild("LevelUp")
	if previous then
		previous:Destroy()
	end

	local root = Instance.new("Frame")
	root.Name = "LevelUp"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui

	local stack = Instance.new("Frame")
	stack.AnchorPoint = Vector2.new(0.5, 0.5)
	stack.Position = UDim2.fromScale(0.5, 0.3)
	stack.Size = UDim2.fromOffset(0, 0)
	stack.AutomaticSize = Enum.AutomaticSize.XY
	stack.BackgroundTransparency = 1
	stack.ZIndex = 9
	stack.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = stack
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = stack

	local big = math.clamp(gui.AbsoluteSize.X / 12, 40, 72)
	local heading = UiKit.OutlinedText(stack, "LEVEL UP!", big, UiKit.Colors.Gold)
	heading.LayoutOrder = 1
	heading.ZIndex = 9
	local sub = UiKit.OutlinedText(stack, ("Company Level %d"):format(level), big * 0.45)
	sub.LayoutOrder = 2
	sub.ZIndex = 9
	-- Tell the player when this level opens the way to new land.
	for _, zone in Zones.List do
		if zone.RequiredLevel == level and zone.UnlockPrice > 0 then
			local unlock = UiKit.OutlinedText(stack, zone.DisplayName .. " can now be unlocked", big * 0.36, UiKit.Colors.Leaf)
			unlock.LayoutOrder = 3
			unlock.ZIndex = 9
		end
	end

	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	confetti(root, 36)

	task.delay(2.6, function()
		if celebrationToken ~= token or not root.Parent then
			return
		end
		local out = TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
		out:Play()
		out.Completed:Wait()
		if celebrationToken == token then
			root:Destroy()
		end
	end)
end

(remotes:WaitForChild("LevelUp") :: RemoteEvent).OnClientEvent:Connect(celebrate)
