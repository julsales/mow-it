--!strict
-- Daily Rewards page (UI v4): the "welcome back" card when the yard or
-- the Crew worked while the player was away, the gift header, a week of
-- day tiles (today in green), today's Coins/Clovers with the collect
-- button, then the crew's offline harvest card.
local Shared = game:GetService("ReplicatedStorage").Shared
local Tuning = require(Shared.Config.Progression)
local Interface = require(Shared.Config.Interface)
local Format = require(Shared.Format)
local Rules = require(Shared.ProgressionRules)
local Ui = require(script.Parent:WaitForChild("UiKit"))
local T, H, Images = Ui.Theme, Interface.Hud, Ui.Images
local Rewards = {}

local function block(parent: Instance, name: string, order: number, height: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name; frame.BackgroundTransparency = 1
	frame.LayoutOrder = order; frame.Size = UDim2.new(1, -4, 0, height)
	frame.Parent = parent
	return frame
end

local function amount(parent: Instance, image: string, value: string, color: Color3, x: number): Frame
	local item = Instance.new("Frame")
	item.BackgroundTransparency = 1
	item.Position = UDim2.new(0, x, 0.5, -24); item.Size = UDim2.fromOffset(110, 48)
	item.Parent = parent
	local icon = Ui.Icon(item, image, 44)
	icon.Position = UDim2.fromOffset(0, 2)
	local label = Ui.Heading(item, value, 24, color)
	label.Position = UDim2.fromOffset(50, 0); label.Size = UDim2.new(1, -50, 1, 0)
	return item
end

-- "2h 15m" for the away card.
local function duration(seconds: number): string
	local hours, minutes = seconds // 3600, seconds % 3600 // 60
	return if hours > 0 then ("%dh %02dm"):format(hours, minutes) else ("%dm"):format(math.max(1, minutes))
end

-- True when the page has something to collect or read (the tile's "!",
-- and the reason it opens by itself on join).
function Rewards.HasNews(profile): boolean
	return (Rules.DailyStatus(profile, os.time())) or profile.OfflineGrass > 0 or (profile.AwayReport and true or false)
end

local function away(parent: Instance, report, send)
	local card = Ui.Surface(parent, T.TileActive, T.TileActiveStroke, 14)
	card.Name = "WelcomeBack"; card.LayoutOrder = 0
	card.Size = UDim2.new(1, -4, 0, 150)
	local icon = Ui.Icon(card, Images.Coins, 96)
	icon.AnchorPoint = Vector2.new(0, 0.5); icon.Position = UDim2.new(0, 14, 0.5, 0)
	local title = Ui.Heading(card, "Welcome back! You were away " .. duration(report.Seconds) .. ".", 23)
	title.Position = UDim2.fromOffset(126, 14); title.Size = UDim2.new(1, -140, 0, 30)
	Ui.FitText(title, 15, 23)
	local lines = {}
	if report.Sold > 0 then table.insert(lines, ("Customers bought %d bales: +%s Coins."):format(report.Sold, Format.Number(report.Coins)))
	elseif report.Coins > 0 then table.insert(lines, ("Customers tipped +%s Coins at your silo."):format(Format.Number(report.Coins))) end
	if report.Pressed > 0 then table.insert(lines, ("Your baler pressed %d bales."):format(report.Pressed)) end
	if report.Grass > 0 then table.insert(lines, ("Your Crew gathered %s grass. Collect it below."):format(Format.Number(report.Grass))) end
	local detail = Ui.Text(card, table.concat(lines, "\n"), 16)
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.Position = UDim2.fromOffset(126, 48); detail.Size = UDim2.new(1, -140, 0, 52)
	local ok = Ui.Button(card, "DismissAway", "NICE!", function() send("DismissAway") end, "Green")
	ok.AnchorPoint = Vector2.new(1, 1); ok.Position = UDim2.new(1, -14, 1, -12); ok.Size = UDim2.fromOffset(140, 44)
end

function Rewards.Render(parent: Instance, profile, send)
	local ready, day, nextAt = Rules.DailyStatus(profile, os.time())
	if profile.AwayReport then away(parent, profile.AwayReport, send) end

	-- Phones skip the greeting so the week and the collect button fit without scrolling.
	local compact = Ui.IsCompact(workspace.CurrentCamera.ViewportSize)
	local hero = block(parent, "DailyHarvest", 1, 104)
	hero.Visible = not compact
	local gift = Ui.Icon(hero, Images.Rewards, 100)
	gift.Position = UDim2.fromOffset(10, 0)
	local heading = Ui.Heading(hero, if ready then "Your daily harvest" else "See you tomorrow!", 29)
	heading.Position = UDim2.fromOffset(132, 14); heading.Size = UDim2.new(1, -140, 0, 36)
	Ui.FitText(heading, 18, 29)
	local line = Ui.Text(hero, if ready then "A little thank-you for tending your lawn." else "Today's gift is collected. Keep your streak growing.", 16, T.TextMuted)
	line.Position = UDim2.fromOffset(132, 54); line.Size = UDim2.new(1, -140, 0, 40)
	line.TextYAlignment = Enum.TextYAlignment.Top

	local week = block(parent, "Week", 2, H.RewardTile.Y)
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
	grid.Parent = week
	for index, coins in Tuning.DailyCoins do
		local today = index == day
		local tile = Ui.Surface(week, if today then T.TileActive else T.Tile, if today then T.TileActiveStroke else T.TileStroke, 13)
		tile.Name = "Day" .. index; tile.LayoutOrder = index
		local name = Ui.Heading(tile, "DAY " .. index, 13)
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.Position = UDim2.fromOffset(0, 12); name.Size = UDim2.new(1, 0, 0, 20)
		local coin = Ui.Icon(tile, Images.Coin, 56)
		coin.AnchorPoint = Vector2.new(0.5, 0.5); coin.Position = UDim2.fromScale(0.5, 0.5)
		local value = Ui.Heading(tile, Format.Number(coins), 17)
		value.TextXAlignment = Enum.TextXAlignment.Center
		value.AnchorPoint = Vector2.new(0, 1)
		value.Position = UDim2.new(0, 0, 1, -8); value.Size = UDim2.new(1, 0, 0, 22)
	end
	local function arrange()
		local width = Ui.LocalWidth(week)
		-- The week always spans the page: seven equal tiles, or 4 + 3 when narrow.
		local columns = if width >= 7 * (H.RewardTile.X + 4) then #Tuning.DailyCoins else 4
		local rows = math.ceil(#Tuning.DailyCoins / columns)
		local cell = math.floor((width - (columns - 1) * 10) / columns)
		grid.CellSize = UDim2.fromOffset(cell, H.RewardTile.Y)
		grid.CellPadding = UDim2.fromOffset(10, 10)
		grid.FillDirectionMaxCells = columns
		week.Size = UDim2.new(1, -4, 0, rows * H.RewardTile.Y + (rows - 1) * 10)
	end
	week:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()

	local claimRow = block(parent, "Claim", 3, 58)
	amount(claimRow, Images.Coin, Format.Number(Tuning.DailyCoins[day]), T.Coins, 4)
	amount(claimRow, Images.Clover, tostring(Tuning.DailyClovers[day]), T.Clovers, 120)
	local claim = Ui.Button(claimRow, "ClaimDaily", "COLLECT TODAY'S GIFT", function() if ready then send("Daily") end end, "Green")
	claim.AnchorPoint = Vector2.new(1, 0.5); claim.Position = UDim2.new(1, 0, 0.5, 0)
	claim.Size = UDim2.new(1, -250, 0, 52)
	if not ready then
		Ui.Paint(claim, "Disabled", "NEXT GIFT IN " .. math.max(1, math.ceil((nextAt - os.time()) / 3600)) .. "H")
	end

	local waiting = profile.OfflineGrass > 0
	local offline = Ui.Surface(parent, T.Card, T.CardStroke, 14)
	offline.Name = "OfflineHarvest"; offline.LayoutOrder = 4
	offline.Size = UDim2.new(1, -4, 0, 152)
	local grass = Ui.Icon(offline, Images.Grass, 100)
	grass.AnchorPoint = Vector2.new(0, 0.5); grass.Position = UDim2.new(0, 14, 0.5, 0)
	local title = Ui.Heading(offline, "Your crew's harvest", 23)
	title.Position = UDim2.fromOffset(136, 20); title.Size = UDim2.new(1, -150, 0, 30)
	Ui.FitText(title, 16, 23)
	local detail = Ui.Text(offline, if waiting then Format.Number(profile.OfflineGrass) .. " grass gathered while you were away." else "No offline harvest waiting.", 16)
	detail.Position = UDim2.fromOffset(136, 54); detail.Size = UDim2.new(1, -150, 0, 24)
	Ui.FitText(detail, 12, 16)
	local collect = Ui.Button(offline, "CollectOffline", "COLLECT GRASS", function() if waiting then send("CollectOffline") end end, if waiting then "Green" else "Muted")
	collect.Position = UDim2.fromOffset(136, 88); collect.Size = UDim2.new(1, -152, 0, 48)
	if not waiting then Ui.Paint(collect, "Muted", nil, false) end
end

return Rewards
