--!strict
-- The hatch animation (spec: crew-summons): what plays after a summon or a
-- shining tuft. Built only from UiKit pieces and the shared 3D builders
-- (EggModels, HeroModels), so the UI theme applies.
--
-- One egg (1x / tuft): the banner's egg wobbles over a classic roulette
-- strip of hero cards that spins and slows down onto the winner, then the
-- egg cracks, a burst in the rarity's color, and the hero turns round with
-- its name, rarity, skill and NEW / SHINY tags.
-- Ten eggs (10x): a grid of eggs that crack one after another, fast.
--
-- Speed: a player's first hatches are very quick (Hatch.FastFirst), and a
-- tap anywhere skips to the result.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crew = require(Shared.Config.Crew)
local Summons = require(Shared.Config.Summons)
local SummonRules = require(Shared.SummonRules)
local EggModels = require(Shared.EggModels)
local HeroModels = require(Shared.HeroModels)
local Odds = require(Shared.Odds)
local Ui = require(script.Parent:WaitForChild("UiKit"))
local Sound = require(script.Parent:WaitForChild("SoundManager"))

local HatchScreen = {}

local T = Ui.Theme
local TIMING = {
	FastFirst = 3, -- this many hatches at the fast speed
	Roulette = 3.2, -- seconds the strip spins (normal)
	FastRoulette = 1.1,
	Reveal = 2.4, -- seconds the hero stays before it closes by itself
	MultiStep = 0.22, -- seconds between eggs in a 10x
	Cards = 42, -- cards in the roulette strip
	Card = 104, -- card width (px)
	CardGap = 8,
}

local gui = Ui.LocalGui("Hatch", 30)
gui.ScreenInsets = Enum.ScreenInsets.None
gui.Enabled = false

local backdrop = Instance.new("TextButton")
backdrop.Name = "Backdrop"; backdrop.Text = ""; backdrop.AutoButtonColor = false
backdrop.Size = UDim2.fromScale(1, 1); backdrop.BackgroundColor3 = T.Backdrop
backdrop.BackgroundTransparency = 0.25; backdrop.Parent = gui

local stage = Instance.new("Frame")
stage.Name = "Stage"; stage.BackgroundTransparency = 1
stage.AnchorPoint = Vector2.new(0.5, 0.5); stage.Position = UDim2.fromScale(0.5, 0.5)
stage.Size = UDim2.fromOffset(760, 640); stage.Parent = gui
Ui.AutoScale(gui, stage)

local skipping = false
local busy = false
local queue: { () -> () } = {}
backdrop.Activated:Connect(function() skipping = true end)

local function clear()
	for _, child in stage:GetChildren() do
		if not child:IsA("UIScale") then child:Destroy() end
	end
end

-- Waits `seconds`, or less once the player tapped to skip.
local function wait(seconds: number)
	local t = 0
	while t < seconds and not skipping do t += RunService.RenderStepped:Wait() end
end

local function label(parent: Instance, text: string, size: number, color: Color3?, y: number): TextLabel
	local item = Ui.OutlinedText(parent, text, size, color)
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Position = UDim2.new(0.5, 0, 0, y)
	item.Size = UDim2.new(1, 0, 0, size + 8)
	return item
end

-- A roulette card: rarity-colored, with the hero portrait if uploaded
-- (Interface.Images.Heroes) or the hero's 3D face for the winner.
local function card(parent: Instance, heroId: string, index: number, live: boolean): Frame
	local def = Crew.ById[heroId]
	local color = Ui.RarityColor(def.Rarity)
	local frame = Ui.Surface(parent, T.Card, color, 12, 3)
	frame.Name = "Card" .. index
	frame.Size = UDim2.fromOffset(TIMING.Card, 128)
	frame.Position = UDim2.fromOffset((index - 1) * (TIMING.Card + TIMING.CardGap), 0)
	local portraits = (Ui.Images :: any).Heroes
	local portrait = portraits and portraits[heroId]
	if portrait then
		local image = Ui.Icon(frame, portrait, 86)
		image.Position = UDim2.new(0.5, -43, 0, 6)
	elseif live then
		local view = Ui.HeroPreview(frame, heroId)
		view.Size = UDim2.fromOffset(92, 92); view.Position = UDim2.new(0.5, -46, 0, 4)
	else
		local initial = Ui.Heading(frame, string.sub(def.DisplayName, 1, 1), 54, color)
		initial.Size = UDim2.new(1, 0, 0, 90)
	end
	local name = Ui.Heading(frame, def.DisplayName, 15)
	name.Position = UDim2.new(0, 4, 1, -34); name.Size = UDim2.new(1, -8, 0, 30)
	Ui.FitText(name, 10, 15)
	local bar = Ui.Surface(frame, color, nil, 4)
	bar.Size = UDim2.new(1, -16, 0, 5); bar.Position = UDim2.new(0, 8, 1, -6)
	return frame
end

-- A random hero for a filler card, weighted like the banner's odds.
local fillerRng = Random.new()
local function filler(banner): string
	local rows = SummonRules.RarityOdds(1, banner)
	local rarity = Odds.Roll(rows, fillerRng)
	local pool = SummonRules.Pool[rarity]
	local id = pool[fillerRng:NextInteger(1, #pool)]
	return if banner and banner.Featured and banner.Featured[rarity] then banner.Featured[rarity] else id
end

local function eggView(parent: Instance, banner, size: number): (ViewportFrame, Model)
	local egg = EggModels.Build(banner.Egg)
	local view = Ui.ModelPreview(parent, egg, Vector3.new(0, 0.15, -1), 3)
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Size = UDim2.fromOffset(size, size)
	return view, egg
end

-- Tilts the egg: wobble 0..1.
local function tilt(egg: Model, angle: number)
	local root = egg.PrimaryPart :: BasePart
	local base = root:GetAttribute("Base") :: CFrame?
	if not base then
		root:SetAttribute("Base", root.CFrame)
		base = root.CFrame
		for _, piece in egg:GetDescendants() do
			if piece:IsA("BasePart") then piece:SetAttribute("Rel", (base :: CFrame):ToObjectSpace(piece.CFrame)) end
		end
	end
	local pivot = (base :: CFrame) * CFrame.Angles(0, 0, math.rad(angle))
	for _, piece in egg:GetDescendants() do
		if piece:IsA("BasePart") then piece.CFrame = pivot * (piece:GetAttribute("Rel") :: CFrame) end
	end
end

-- The egg breaks: halves fly apart, a burst in the rarity's color.
local function crack(view: ViewportFrame, egg: Model, color: Color3, big: boolean)
	Sound.Play("EggCrack")
	for _, piece in egg:GetDescendants() do
		if piece:IsA("BasePart") then
			local up = piece.Name == "Top" or piece.Position.Y > (egg.PrimaryPart :: BasePart).Position.Y + 2
			TweenService:Create(piece, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = piece.CFrame * CFrame.new(0, if up then 3 else -1.5, 0) * CFrame.Angles(0, 0, math.rad(if up then 40 else -20)),
				Transparency = 1,
			}):Play()
		end
	end
	local burst = Ui.Surface(view.Parent :: Instance, color, nil, 999)
	burst.Name = "Burst"; burst.AnchorPoint = Vector2.new(0.5, 0.5)
	burst.Position = view.Position; burst.Size = UDim2.fromOffset(20, 20); burst.ZIndex = 0
	TweenService:Create(burst, TweenInfo.new(if big then 0.6 else 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(if big then 560 else 200, if big then 560 else 200), BackgroundTransparency = 1,
	}):Play()
	if big then
		local rays = Ui.Rays(view.Parent :: Instance, 0.4)
		rays.AnchorPoint = Vector2.new(0.5, 0.5); rays.Position = view.Position
		rays.Size = UDim2.fromOffset(520, 520); rays.ImageColor3 = color; rays.ZIndex = 0
		task.spawn(function()
			while rays.Parent do rays.Rotation += 0.6; RunService.RenderStepped:Wait() end
		end)
	end
end

-- Shows the hatched hero turning round, with its tags.
local function showHero(result, y: number, size: number, details: boolean)
	local def = Crew.ById[result.Id]
	local model = HeroModels.Get(result.Id, result.Shiny) :: Model
	local view, camera = Ui.ModelPreview(stage, model, Vector3.new(0, 0.2, -1), 2.3)
	view.AnchorPoint = Vector2.new(0.5, 0.5); view.Position = UDim2.new(0.5, 0, 0, y); view.Size = UDim2.fromOffset(size, size)
	view.ZIndex = 2
	local cf = model:GetBoundingBox()
	local distance = (camera.CFrame.Position - cf.Position).Magnitude
	task.spawn(function()
		local angle = math.pi
		while view.Parent do
			angle += RunService.RenderStepped:Wait() * 1.2
			camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(math.sin(angle), 0.2, math.cos(angle)).Unit * distance, cf.Position)
		end
	end)
	local scale = Instance.new("UIScale"); scale.Scale = 0.2; scale.Parent = view
	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	if details then
		local color = Ui.RarityColor(def.Rarity)
		label(stage, def.DisplayName, 46, color, y + size / 2 + 10)
		label(stage, string.upper(def.Rarity) .. (if result.Shiny then "  ✦ SHINY ✦" else ""), 24, color, y + size / 2 + 56)
		label(stage, def.Archetype .. " · " .. def.Skill.Name, 20, T.TextMuted, y + size / 2 + 90)
		local tags = {}
		if result.New then table.insert(tags, "NEW!") end
		if result.Featured then table.insert(tags, "FEATURED") end
		if result.Pity then table.insert(tags, "PITY") end
		if result.Equipped then table.insert(tags, "Now mowing with you") end
		if #tags > 0 then label(stage, table.concat(tags, "  ·  "), 20, T.Clovers, y + size / 2 + 122) end
	else
		local name = Ui.OutlinedText(stage, def.DisplayName, 16, Ui.RarityColor(def.Rarity))
		name.AnchorPoint = Vector2.new(0.5, 0); name.Position = UDim2.new(0.5, 0, 0, y + size / 2 - 6)
		name.Size = UDim2.fromOffset(size + 30, 20); name.Parent = view.Parent
		return view, name
	end
	return view, nil
end

local function playOne(result, banner, fast: boolean)
	local rank = SummonRules.Rank[result.Rarity]
	local color = Ui.RarityColor(result.Rarity)
	local view, egg = eggView(stage, banner, 300)
	view.Position = UDim2.new(0.5, 0, 0, 180)
	label(stage, banner.DisplayName, 30, T.Text, 26)
	-- Roulette strip with a center pointer.
	local window = Ui.Surface(stage, T.Surface, T.SurfaceStroke, 16, 3)
	window.Name = "Roulette"; window.ClipsDescendants = true
	window.AnchorPoint = Vector2.new(0.5, 0); window.Position = UDim2.new(0.5, 0, 0, 360)
	window.Size = UDim2.fromOffset(720, 148)
	local strip = Instance.new("Frame")
	strip.Name = "Strip"; strip.BackgroundTransparency = 1
	strip.Size = UDim2.fromOffset(TIMING.Cards * (TIMING.Card + TIMING.CardGap), 128)
	strip.Position = UDim2.fromOffset(0, 10); strip.Parent = window
	local winner = TIMING.Cards - 6
	for index = 1, TIMING.Cards do
		card(strip, if index == winner then result.Id else filler(banner), index, index == winner)
	end
	local pointer = Ui.Surface(window, T.Coins, T.Outline, 3, 2)
	pointer.AnchorPoint = Vector2.new(0.5, 0); pointer.Position = UDim2.fromScale(0.5, 0)
	pointer.Size = UDim2.new(0, 6, 1, 0); pointer.ZIndex = 3
	local step = TIMING.Card + TIMING.CardGap
	local land = 360 - ((winner - 1) * step + TIMING.Card / 2) + fillerRng:NextNumber(-30, 30)
	local duration = if fast then TIMING.FastRoulette else TIMING.Roulette
	local spin = TweenService:Create(strip, TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(land, 10) })
	spin:Play()
	local lastCard = -1
	local t = 0
	while t < duration and not skipping do
		local dt = RunService.RenderStepped:Wait()
		t += dt
		local under = math.floor((360 - strip.Position.X.Offset) / step)
		if under ~= lastCard then lastCard = under; Sound.Play("RouletteTick") end
		-- The egg wobbles harder as the strip slows down.
		local progress = t / duration
		tilt(egg, math.sin(t * (14 + progress * 10)) * (6 + progress * 16))
		if math.random() < dt * 3 then Sound.Play("EggWobble") end
	end
	spin:Cancel()
	strip.Position = UDim2.fromOffset(land, 10)
	local chosen = strip:FindFirstChild("Card" .. winner) :: Frame
	local glow = Instance.new("UIScale"); glow.Parent = chosen
	TweenService:Create(glow, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1.08 }):Play()
	skipping = false
	wait(if fast then 0.15 else 0.35)
	tilt(egg, 0)
	crack(view, egg, color, rank >= SummonRules.Rank.Epic)
	Sound.Play(if rank >= SummonRules.Rank.Legendary then "HatchRare" else "HatchReveal")
	wait(0.25)
	view:Destroy()
	window:Destroy()
	showHero(result, 220, 320, true)
	skipping = false
	wait(TIMING.Reveal + (if rank >= SummonRules.Rank.Legendary then 1.2 else 0))
end

local function playMany(results, banner)
	label(stage, banner.DisplayName .. " x" .. #results, 30, T.Text, 26)
	local columns = 5
	local size = 132
	local views = {}
	for index in results do
		local view, egg = eggView(stage, banner, size)
		local column, row = (index - 1) % columns, (index - 1) // columns
		view.Position = UDim2.new(0.5, (column - (columns - 1) / 2) * (size + 12), 0, 150 + row * (size + 70))
		views[index] = { View = view, Egg = egg }
	end
	-- Everyone wobbles, then they crack in order.
	local t = 0
	while t < 0.6 and not skipping do
		local dt = RunService.RenderStepped:Wait(); t += dt
		for _, item in views do tilt(item.Egg, math.sin(t * 20) * 10) end
	end
	local best = results[1]
	for index, result in results do
		local item = views[index]
		tilt(item.Egg, 0)
		local color = Ui.RarityColor(result.Rarity)
		crack(item.View, item.Egg, color, false)
		local position = item.View.Position
		item.View:Destroy()
		local hero, name = showHero(result, 0, size, false)
		hero.Position = position
		if name then name.Position = position + UDim2.fromOffset(0, size / 2 - 6) end
		if SummonRules.Rank[result.Rarity] > SummonRules.Rank[best.Rarity] then best = result end
		if not skipping then wait(TIMING.MultiStep) end
	end
	skipping = false
	Sound.Play(if SummonRules.Rank[best.Rarity] >= SummonRules.Rank.Legendary then "HatchRare" else "HatchReveal")
	label(stage, "Best: " .. Crew.ById[best.Id].DisplayName .. " (" .. best.Rarity .. ")", 26, Ui.RarityColor(best.Rarity), 600)
	wait(TIMING.Reveal + 0.8)
end

-- Plays the hatch for `results` (from SummonResult). `owned` = hero ids the
-- player owned before (for NEW tags); `hatches` = hatches before this one.
function HatchScreen.Play(results, source: string, bannerId: string?, owned: { [string]: boolean }, hatches: number)
	table.insert(queue, function()
		local banner = (bannerId and SummonRules.Banner(bannerId, os.time())) or Summons.Standard
		for _, result in results do result.New = not owned[result.Id]; owned[result.Id] = true end
		clear()
		skipping = false
		gui.Enabled = true
		backdrop.BackgroundTransparency = 1
		TweenService:Create(backdrop, TweenInfo.new(0.2), { BackgroundTransparency = 0.25 }):Play()
		if source == "Tuft" then label(stage, "Shining grass! A hero hatched!", 28, T.Clovers, 600) end
		if #results == 1 then
			playOne(results[1], banner, hatches < TIMING.FastFirst or source == "Tuft")
		else
			playMany(results, banner)
		end
		clear()
		gui.Enabled = false
	end)
	if busy then return end
	busy = true
	task.spawn(function()
		while #queue > 0 do table.remove(queue, 1)() end
		busy = false
	end)
end

HatchScreen.Gui = gui
return HatchScreen
