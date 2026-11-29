--!strict
-- Passes page (UI v4): three tall offer cards over two wide ones, the
-- last a "More to grow" teaser. Narrow windows fall back to two columns of
-- tall cards. Checkout stays off until entitlements are verified (Passes).
local Shared = game:GetService("ReplicatedStorage").Shared
local Marketplace = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Config = require(Shared.Config.Passes)
local Interface = require(Shared.Config.Interface)
local Ui = require(script.Parent:WaitForChild("UiKit"))
local T, P, Images = Ui.Theme, Interface.Passes, Ui.Images
local Shop = {}
local prices = {}
local loading = {}

local function purchase(def)
	local info = prices[def.Id]
	if not Config.CheckoutEnabled or def.GamePassId <= 0 or not info or not info.IsForSale then return end
	pcall(function() Marketplace:PromptGamePassPurchase(Players.LocalPlayer, def.GamePassId) end)
end

local function paintPrice(button: TextButton, def, profile)
	if not Config.CheckoutEnabled or def.GamePassId <= 0 then
		Ui.Paint(button, "Purple", "COMING SOON", false)
		return
	end
	if (profile.Passes or {})[def.Id] then Ui.Paint(button, "Progress", "OWNED", false); return end
	local info = prices[def.Id]
	Ui.Paint(button, "Purple", if info and info.IsForSale then "R$ " .. tostring(info.PriceInRobux) elseif info then "OFF SALE" else "LOADING...", info ~= nil and info.IsForSale == true)
	if info or loading[def.Id] then return end
	loading[def.Id] = true
	task.spawn(function()
		local ok, result = pcall(function() return Marketplace:GetProductInfoAsync(def.GamePassId, Enum.InfoType.GamePass) end)
		loading[def.Id] = nil
		if ok then prices[def.Id] = result end
		if button.Parent then
			if ok then paintPrice(button, def, profile) else Ui.Paint(button, "Disabled", "PRICE UNAVAILABLE") end
		end
	end)
end

type Card = { Frame: Frame, Arrange: (wide: boolean) -> () }

-- One offer card. Tall: title, icon, two lines, button. Wide: icon left,
-- text right, button bottom right.
local function card(parent: Instance, def, profile): Card
	local look = T.Offers[def.Color]
	local frame = Ui.Surface(parent, look.Fill, look.Stroke, T.Radius.Large - 4, T.Line.Heavy)
	frame.Name = def.Id
	local shadow = Ui.Surface(frame, T.Outline, nil, T.Radius.Large - 2)
	shadow.Name = "Shadow"; shadow.ZIndex = 0
	shadow.Position = UDim2.fromOffset(0, 6); shadow.Size = UDim2.fromScale(1, 1)
	local face = Ui.Surface(frame, look.Fill, nil, T.Radius.Large - 4)
	face.Name = "Face"; face.Size = UDim2.fromScale(1, 1)
	-- Title band: a darker strip across the top with an ink rule under it.
	local band = Ui.Surface(frame, T.Outline, nil, T.Radius.Large - 4)
	band.Name = "Band"; band.BackgroundTransparency = 0.82; band.Size = UDim2.new(1, 0, 0, 46)
	local rule = Instance.new("Frame")
	rule.Name = "Rule"; rule.BorderSizePixel = 0; rule.BackgroundColor3 = T.Outline
	rule.Position = UDim2.fromOffset(0, 44); rule.Size = UDim2.new(1, 0, 0, T.Line.Regular); rule.Parent = frame
	-- Upper case, but "2x" keeps its small x.
	local title = Ui.OutlinedText(frame, (string.upper(def.DisplayName):gsub("^(%d+)X ", "%1x ")), 20)
	Ui.FitText(title, 12, 20)
	title.TextWrapped = false
	local icon = Ui.Icon(frame, Images[def.Icon], P.Icon)
	local text = Ui.Heading(frame, def.Description, 16, look.Text)
	text.TextYAlignment = Enum.TextYAlignment.Top
	Ui.FitText(text, 12, 16)
	local action = Ui.Button(frame, "Purchase", "", function() purchase(def) end, "Purple")
	if def.Action then Ui.Paint(action, "Disabled", string.upper(def.Action)) else paintPrice(action, def, profile) end
	local function arrange(wide: boolean)
		title.Position = UDim2.fromOffset(8, 2); title.Size = UDim2.new(1, -16, 0, 40)
		if wide then
			icon.Size = UDim2.fromOffset(P.WideIcon, P.WideIcon); icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.new(0, 16, 0.5, 22)
			text.Position = UDim2.fromOffset(P.WideIcon + 30, 60); text.Size = UDim2.new(1, -P.WideIcon - 46, 0, 44)
			text.TextXAlignment = Enum.TextXAlignment.Left
			action.AnchorPoint = Vector2.new(1, 1); action.Position = UDim2.new(1, -16, 1, -16)
			action.Size = UDim2.new(1, -P.WideIcon - 46, 0, Ui.Hud.ButtonHeight)
		else
			icon.Size = UDim2.fromOffset(P.Icon, P.Icon); icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new(0.5, 0, 0, 58)
			text.Position = UDim2.fromOffset(14, 172); text.Size = UDim2.new(1, -28, 0, 44)
			text.TextXAlignment = Enum.TextXAlignment.Center
			action.AnchorPoint = Vector2.new(0.5, 1); action.Position = UDim2.new(0.5, 0, 1, -16)
			action.Size = UDim2.new(1, -32, 0, Ui.Hud.ButtonHeight)
		end
	end
	return { Frame = frame, Arrange = arrange }
end

function Shop.Render(parent: Instance, profile)
	local grid = Instance.new("Frame")
	grid.Name = "Offers"; grid.BackgroundTransparency = 1
	grid.LayoutOrder = 1; grid.Size = UDim2.new(1, -4, 0, P.UpperHeight)
	grid.Parent = parent
	local cards: { Card } = {}
	for _, def in Config.List do table.insert(cards, card(grid, def, profile)) end
	table.insert(cards, card(grid, Config.Upcoming, profile))
	local footer = Ui.Text(parent, if Config.CheckoutEnabled then "Permanent upgrades. One purchase per pass." else "Passes will be available soon.", 15, T.TextMuted)
	footer.Name = "Footer"; footer.LayoutOrder = 2
	footer.TextXAlignment = Enum.TextXAlignment.Center
	footer.Size = UDim2.new(1, -4, 0, 24)
	local note = Ui.Text(parent, "Equipment is sold at the world stalls.", 14, T.TextMuted)
	note.Name = "Note"; note.LayoutOrder = 3
	note.TextXAlignment = Enum.TextXAlignment.Center
	note.Size = UDim2.new(1, -4, 0, 20)

	local function arrange()
		local compact = Ui.LocalWidth(grid) < P.CompactWidth
		local gap = P.Gap
		local y = 0
		local index = 1
		local rows = if compact then { 2, 2, 2 } else { P.Upper, #cards - P.Upper }
		for rowIndex, count in rows do
			if index > #cards then break end
			local wide = not compact and rowIndex > 1
			local height = if wide then P.LowerHeight else P.UpperHeight
			for column = 1, count do
				local item = cards[index]
				if not item then break end
				item.Frame.Position = UDim2.new((column - 1) / count, if column == 1 then 0 else gap * (column - 1) / count, 0, y)
				item.Frame.Size = UDim2.new(1 / count, -gap * (count - 1) / count, 0, height)
				item.Arrange(wide)
				index += 1
			end
			y += height + gap
		end
		grid.Size = UDim2.new(1, -4, 0, y - gap + 8)
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()
end

return Shop
