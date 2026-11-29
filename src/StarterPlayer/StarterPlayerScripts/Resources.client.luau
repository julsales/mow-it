--!strict
-- HUD readouts (UI v4): under the menu tiles on the left rail sit the
-- Company Level (star, XP bar), Coins, Clovers and the grass in storage,
-- each an icon with a big outlined number. Weather and fuel are two chips
-- top right. Phones: the four readouts become one row along the top, so
-- the bottom corners stay free for the thumbstick and the jump button.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Weather = require(Shared.Config.Weather)
local CompanyLevel = require(Shared.Config.CompanyLevel)
local GrassBag = require(Shared.GrassBag)
local Format = require(Shared.Format)
local State = require(script.Parent:WaitForChild("ClientState"))
local Ui = require(script.Parent:WaitForChild("UiKit"))
local H, T, Images = Ui.Hud, Ui.Theme, Ui.Images

local gui = Ui.LocalGui("Resources")

local function group(name: string, anchor: Vector2, position: UDim2, size: Vector2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name; frame.BackgroundTransparency = 1
	frame.AnchorPoint = anchor; frame.Position = position
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.Parent = gui
	Ui.AutoScale(gui, frame)
	return frame
end

-- Top right: weather (icon + time left) beside fuel.
local status = group("Status", Vector2.new(1, 0), UDim2.new(1, -H.Edge, 0, H.Top), Vector2.new(H.Status.X * 2 + H.StatusGap, H.Status.Y + 28))
local function statusPill(name: string, image: string, column: number): Ui.Pill
	local pill = Ui.Pill(status, name, image, H.Status, H.StatusIcon, H.StatusText)
	pill.Frame.AnchorPoint = Vector2.new(1, 0)
	pill.Frame.Position = UDim2.new(1, -column * (H.Status.X + H.StatusGap), 0, 0)
	return pill
end
local fuel = statusPill("Fuel", Images.Fuel, 0)
local sky = statusPill("Weather", Images.Weather.clear, 1)

-- Left rail under the 2x2 menu tiles (Operations): level, then currencies.
local rail = group("Currencies", Vector2.zero, UDim2.fromOffset(0, 0), Vector2.new(0, 0))
local level = Instance.new("Frame")
level.Name = "Level"; level.BackgroundTransparency = 1
level.Size = UDim2.fromOffset(H.Stat.X, H.Stat.Y)
level.Parent = rail
local star = Ui.Icon(level, Images.Level, H.StatIcon)
star.AnchorPoint = Vector2.new(0, 0.5); star.Position = UDim2.new(0, 0, 0.5, 0)
local starScale = Instance.new("UIScale")
starScale.Parent = star
local levelNumber = Ui.Heading(star, "1", 16)
levelNumber.Name = "Number"; levelNumber.FontFace = Ui.Font
levelNumber.TextXAlignment = Enum.TextXAlignment.Center; levelNumber.TextWrapped = false
levelNumber.Position = UDim2.fromOffset(0, 3); levelNumber.Size = UDim2.fromScale(1, 1)
local levelTitle = Ui.OutlinedText(level, "LEVEL 1", 18)
levelTitle.Name = "Title"; levelTitle.TextXAlignment = Enum.TextXAlignment.Left
levelTitle.Position = UDim2.fromOffset(H.StatIcon + 10, 2)
local xp = Ui.ProgressBar(level, UDim2.new(1, -H.StatIcon - 44, 0, 16))
xp.Frame.Name = "Xp"; xp.Frame.AnchorPoint = Vector2.new(0, 1)
xp.Frame.Position = UDim2.new(0, H.StatIcon + 10, 1, -4)

local function stat(name: string, image: string, color: Color3?): Ui.Pill
	return Ui.Stat(rail, name, image, H.Stat, H.StatIcon, H.StatText, color)
end
local coins = stat("Coins", Images.Coin, T.HudCoins)
local clovers = stat("Clovers", Images.Clover, T.HudClovers)
local grass = Ui.Stat(rail, "Storage", Images.Grass, H.Stat, H.StatIcon, H.StatText - 6, T.HudText)
local rows: { GuiObject } = { level, coins.Frame, clovers.Frame, grass.Frame }

local function arrange()
	local compact = Ui.IsCompact(gui.AbsoluteSize)
	local tiles = 2 * H.Tile + H.TileGap
	if compact then
		-- One row to the right of the tiles, along the top edge.
		local left = H.Edge + tiles + 22
		rail.AnchorPoint = Vector2.zero; rail.Position = UDim2.fromOffset(0, 0)
		rail.Size = UDim2.fromOffset(left + #rows * H.CompactStatWidth, H.Stat.Y + 8)
		for index, row in rows do
			row.Size = UDim2.fromOffset(H.CompactStatWidth - 10, H.Stat.Y)
			row.Position = UDim2.fromOffset(left + (index - 1) * H.CompactStatWidth, H.CompactRailTop + 2)
		end
	else
		local top = H.RailTop + 2 * H.Tile + H.TileGap + 18
		rail.AnchorPoint = Vector2.zero; rail.Position = UDim2.fromOffset(0, 0)
		rail.Size = UDim2.fromOffset(H.Edge + H.Stat.X, top + #rows * (H.Stat.Y + H.StatGap))
		for index, row in rows do
			row.Size = UDim2.fromOffset(H.Stat.X, H.Stat.Y)
			row.Position = UDim2.fromOffset(H.Edge, top + (index - 1) * (H.Stat.Y + H.StatGap))
		end
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
arrange()

local weatherName = Ui.OutlinedText(status, "", 15)
weatherName.Name = "WeatherName"; weatherName.Visible = false
weatherName.AnchorPoint = Vector2.new(1, 0)
weatherName.Position = UDim2.new(1, -4, 0, H.Status.Y + 6)
local hit = Instance.new("TextButton")
hit.Name = "WeatherInfo"; hit.Text = ""; hit.BackgroundTransparency = 1
hit.Size = UDim2.fromScale(1, 1); hit.Parent = sky.Frame
hit.MouseEnter:Connect(function() weatherName.Visible = true end)
hit.MouseLeave:Connect(function() weatherName.Visible = false end)
hit.Activated:Connect(function() weatherName.Visible = not weatherName.Visible end)

local shownLevel: number? = nil
local function showLevel(profile)
	local value: number = profile.Level or 1
	local needed = CompanyLevel.XpToNext(value)
	local maxed = needed == math.huge
	levelNumber.Text = tostring(value)
	levelNumber.TextSize = if value >= 100 then 11 elseif value >= 10 then 13 else 16
	levelTitle.Text = if maxed then "LEVEL " .. value .. " · MAX" else "LEVEL " .. value
	-- A new level starts the bar from empty instead of sliding backwards.
	if shownLevel ~= nil and value > shownLevel then
		xp.Set(0, false)
		starScale.Scale = 1.5
		game:GetService("TweenService"):Create(starScale, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	xp.Set(if maxed then 1 else (profile.Xp or 0) / needed, shownLevel ~= nil)
	shownLevel = value
end

local function update()
	gui.Enabled = not Ui.MenuOpen
	local id = workspace:GetAttribute("WeatherId") or "clear"
	local weather = Weather.ById[id] or Weather.ById.clear
	sky.Icon.Image = Images.Weather[id] or Images.Weather.clear
	weatherName.Text = weather.DisplayName
	local seconds = math.max(0, math.ceil((workspace:GetAttribute("WeatherEndsAt") or 0) - workspace:GetServerTimeNow()))
	sky.Value.Text = string.format("%d:%02d", seconds // 60, seconds % 60)
	local profile = State.Get()
	if not profile then return end
	coins.Value.Text = Format.Number(profile.Coins)
	clovers.Value.Text = Format.Number(profile.Clovers)
	fuel.Value.Text = math.floor(profile.Fuel) .. "%"
	grass.Value.Text = Format.Number(GrassBag.Total(profile)) .. " / " .. Format.Number(GrassBag.Capacity(profile))
	showLevel(profile)
end
State.Changed:Connect(update)
Ui.MenuChanged:Connect(update)
task.spawn(function() while gui.Parent do update(); task.wait(1) end end)
