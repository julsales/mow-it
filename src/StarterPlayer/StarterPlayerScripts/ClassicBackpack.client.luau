--!strict
-- Roblox's classic hotbar and backpack, rebuilt in the HUD's look (UI v4):
-- same behaviour (numbered slots, 1-9 to hold or put away, ` or the
-- backpack slot for the inventory, search box), drawn tool icons
-- (UiKit.ToolIcon) and filters for Tools and Crew. The core
-- backpack is turned off. Tools are the real Roblox Tools that
-- ToolBackpackService puts in the Backpack; holding one equips it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tools = require(Shared.Config.Tools)
local Interface = require(Shared.Config.Interface)
local Rules = require(Shared.ProgressionRules)
local State = require(script.Parent:WaitForChild("ClientState"))
local Ui = require(script.Parent:WaitForChild("UiKit"))
local B, T, Images = Interface.Backpack, Ui.Theme, Ui.Images
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

task.spawn(function()
	for _ = 1, 20 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false) then return end
		task.wait(0.5)
	end
end)

local ladder: { [string]: number } = {}
for index, def in Tools.List do ladder[def.Id] = index end

type Item = { Key: string, Name: string, Tool: Tool?, ToolId: string?, CrewUid: string?, Rarity: string?, Selected: boolean }

local gui = Ui.LocalGui("ClassicBackpack", 3)
local root = Instance.new("Frame")
root.Name = "Root"; root.BackgroundTransparency = 1
root.AnchorPoint = Vector2.new(0.5, 1); root.Position = UDim2.new(0.5, 0, 1, -B.Bottom)
root.Size = UDim2.fromOffset(B.Inventory.X, B.Inventory.Y + B.Slot + 22)
root.Parent = gui
Ui.AutoScale(gui, root)

local hotbar = Instance.new("Frame")
hotbar.Name = "Hotbar"; hotbar.BackgroundTransparency = 1
hotbar.AnchorPoint = Vector2.new(0.5, 1); hotbar.Position = UDim2.new(0.5, 0, 1, 0)
hotbar.Size = UDim2.new(1, 0, 0, B.Slot)
hotbar.Parent = root
local hotbarLayout = Instance.new("UIListLayout")
hotbarLayout.FillDirection = Enum.FillDirection.Horizontal
hotbarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
hotbarLayout.Padding = UDim.new(0, B.Gap); hotbarLayout.SortOrder = Enum.SortOrder.LayoutOrder
hotbarLayout.Parent = hotbar

-- Inventory panel above the hotbar: a small window in the HUD's look
-- (brown header, close button, filter tabs and search in one row).
local inventory = Ui.Surface(root, T.Surface, T.SurfaceStroke, T.Radius.Large, T.Line.Heavy)
inventory.Name = "Inventory"; inventory.Visible = false
inventory.AnchorPoint = Vector2.new(0.5, 1); inventory.Position = UDim2.new(0.5, 0, 1, -B.Slot - 22)
inventory.Size = UDim2.fromOffset(B.Inventory.X, B.Inventory.Y)
local header = Ui.Surface(inventory, T.Headers.Backpack, nil, T.Radius.Large)
header.Name = "Header"; header.Size = UDim2.new(1, 0, 0, B.Header)
local square = Instance.new("Frame")
square.Name = "Square"; square.BorderSizePixel = 0; square.BackgroundColor3 = T.Headers.Backpack
square.Position = UDim2.fromScale(0, 0.5); square.Size = UDim2.fromScale(1, 0.5); square.Parent = header
local rule = Instance.new("Frame")
rule.Name = "Rule"; rule.BorderSizePixel = 0; rule.BackgroundColor3 = T.Outline
rule.AnchorPoint = Vector2.new(0, 1); rule.Position = UDim2.fromScale(0, 1); rule.Size = UDim2.new(1, 0, 0, T.Line.Heavy); rule.Parent = header
local headerIcon = Ui.Icon(header, Images.Backpack, 44)
headerIcon.AnchorPoint = Vector2.new(0, 0.5); headerIcon.Position = UDim2.new(0, 12, 0.5, -2); headerIcon.ZIndex = 2
local headerTitle = Ui.OutlinedText(header, "BACKPACK", 24)
headerTitle.AnchorPoint = Vector2.new(0, 0.5); headerTitle.Position = UDim2.new(0, 64, 0.5, -2); headerTitle.ZIndex = 2
local refreshLater: () -> ()
local closeInventory = Ui.CloseButton(header, 44, function() inventory.Visible = false; refreshLater() end)
closeInventory.AnchorPoint = Vector2.new(1, 0.5); closeInventory.Position = UDim2.new(1, -8, 0.5, -2); closeInventory.ZIndex = 2
local filterRow = Instance.new("Frame")
filterRow.Name = "Filters"; filterRow.BackgroundTransparency = 1
filterRow.Position = UDim2.fromOffset(14, B.Header + 12); filterRow.Size = UDim2.fromOffset(#B.Filters * 108, B.FilterHeight)
filterRow.Parent = inventory
local filterLayout = Instance.new("UIListLayout")
filterLayout.FillDirection = Enum.FillDirection.Horizontal; filterLayout.Padding = UDim.new(0, 8)
filterLayout.SortOrder = Enum.SortOrder.LayoutOrder; filterLayout.Parent = filterRow
local search = Instance.new("TextBox")
search.Name = "Search"; search.PlaceholderText = "Search"; search.Text = ""; search.ClearTextOnFocus = false
search.FontFace = Ui.FontBold; search.TextSize = 16; search.TextColor3 = T.Text; search.PlaceholderColor3 = T.TextMuted
search.TextXAlignment = Enum.TextXAlignment.Left
search.BackgroundColor3 = T.Card
search.Position = UDim2.fromOffset(14 + #B.Filters * 108 + 4, B.Header + 12)
search.Size = UDim2.new(1, -(14 + #B.Filters * 108 + 4) - 14, 0, B.FilterHeight)
search.Parent = inventory
Ui.Corner(search, T.Radius.Medium); Ui.Stroke(search, T.Line.Regular, T.CardStroke)
local searchPad = Instance.new("UIPadding"); searchPad.PaddingLeft = UDim.new(0, 12); searchPad.Parent = search
local grid = Instance.new("ScrollingFrame")
grid.Name = "Grid"; grid.BackgroundTransparency = 1; grid.BorderSizePixel = 0
grid.Position = UDim2.fromOffset(10, B.Header + B.FilterHeight + 22); grid.Size = UDim2.new(1, -16, 1, -(B.Header + B.FilterHeight + 30))
grid.AutomaticCanvasSize = Enum.AutomaticSize.Y; grid.CanvasSize = UDim2.new()
grid.ScrollBarThickness = 6; grid.ScrollBarImageColor3 = T.Outline; grid.ScrollBarImageTransparency = 0.35
grid.Parent = inventory
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.fromOffset(B.Card.X, B.Card.Y); gridLayout.CellPadding = UDim2.fromOffset(B.Gap, B.Gap)
local gridPad = Instance.new("UIPadding") -- room for the cells' outlines
gridPad.PaddingLeft = UDim.new(0, 4); gridPad.PaddingTop = UDim.new(0, 4); gridPad.PaddingRight = UDim.new(0, 8); gridPad.PaddingBottom = UDim.new(0, 8)
gridPad.Parent = grid
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder; gridLayout.Parent = grid

local tooltip = Ui.OutlinedText(root, "", 15)
tooltip.Name = "Tooltip"; tooltip.Visible = false; tooltip.AnchorPoint = Vector2.new(0.5, 1); tooltip.ZIndex = 5

local filter = "All"
local refresh: () -> ()

local function heldTool(): Tool?
	return if player.Character then player.Character:FindFirstChildOfClass("Tool") else nil
end

local function activate(item: Item)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if item.Tool and humanoid then
		if heldTool() == item.Tool then humanoid:UnequipTools() else humanoid:EquipTool(item.Tool) end
	elseif item.CrewUid then
		(remotes:WaitForChild("GameAction") :: RemoteEvent):FireServer("EquipCrew", item.CrewUid)
	end
end

-- One slot: cream rounded square with an ink outline, number in the
-- corner, the item's drawn icon; green when held/equipped.
-- Backpack cells (labeled) are taller and show the name under the icon.
local function slot(parent: Instance, item: Item, number: number?, order: number, labeled: boolean?): TextButton
	local button = Instance.new("TextButton")
	button.Name = item.Key; button.Text = ""; button.LayoutOrder = order; button.AutoButtonColor = true
	button.BackgroundColor3 = if item.Selected then T.TileActive else T.Card
	button.Size = if labeled then UDim2.fromOffset(B.Card.X, B.Card.Y) else UDim2.fromOffset(B.Slot, B.Slot)
	button.Parent = parent
	Ui.Corner(button, B.Radius)
	Ui.Stroke(button, T.Line.Regular, T.Outline)
	local icon: GuiObject = if item.ToolId then Ui.ToolIcon(button, item.ToolId) else Ui.Icon(button, Images.Crew, 0)
	icon.Position = UDim2.fromOffset(6, 6)
	icon.Size = if labeled then UDim2.new(1, -12, 0, B.Card.X - 16) else UDim2.new(1, -12, 1, -12)
	if labeled then
		local name = Ui.Heading(button, item.Name, 12, if item.Rarity then B.Rarity[item.Rarity] else T.Text)
		name.Name = "Label"; name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		name.Position = UDim2.fromOffset(4, B.Card.X - 12); name.Size = UDim2.new(1, -8, 1, -B.Card.X + 8)
		Ui.FitText(name, 8, 12)
	end
	if number then
		local key = Ui.Heading(button, tostring(number), 13)
		key.Name = "Key"; key.Position = UDim2.fromOffset(6, 3); key.Size = UDim2.fromOffset(14, 16); key.ZIndex = 2
	end
	button.MouseEnter:Connect(function()
		tooltip.Text = item.Name; tooltip.Visible = true
		tooltip.Position = UDim2.fromOffset(button.AbsolutePosition.X - root.AbsolutePosition.X + button.AbsoluteSize.X / 2, button.AbsolutePosition.Y - root.AbsolutePosition.Y - 4)
		local scale = root:FindFirstChildOfClass("UIScale")
		if scale and scale.Scale > 0 then
			tooltip.Position = UDim2.fromOffset(tooltip.Position.X.Offset / scale.Scale, tooltip.Position.Y.Offset / scale.Scale)
		end
	end)
	button.MouseLeave:Connect(function() tooltip.Visible = false end)
	button.Activated:Connect(function() activate(item) end)
	return button
end

local function toolItems(): { Item }
	local items: { Item } = {}
	local held = heldTool()
	for _, container in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		for _, child in if container then container:GetChildren() else {} do
			local id = child:GetAttribute("ToolId")
			if child:IsA("Tool") and type(id) == "string" and ladder[id] then
				table.insert(items, { Key = id, Name = child.Name, Tool = child, ToolId = id, Selected = child == held })
			end
		end
	end
	table.sort(items, function(a, b) return ladder[a.ToolId :: string] < ladder[b.ToolId :: string] end)
	return items
end

local function crewItems(profile): { Item }
	local items: { Item } = {}
	if not profile then return items end
	local uids = {}
	for uid in profile.Crew do table.insert(uids, uid) end
	table.sort(uids, function(a, b) return tonumber(a) < tonumber(b) end)
	for _, uid in uids do
		local def = Rules.CrewDef(profile.Crew[uid].Id)
		if def then
			table.insert(items, { Key = "crew" .. uid, Name = def.DisplayName, CrewUid = uid, Rarity = def.Rarity,
				Selected = table.find(profile.EquippedCrew, uid) ~= nil })
		end
	end
	return items
end

local hotbarItems: { Item } = {}
local filterButtons: { [string]: TextButton } = {}
for index, name in B.Filters do
	local button = Ui.Button(filterRow, name, string.upper(name), function() filter = name; refresh() end, "Muted")
	button.LayoutOrder = index
	button.Size = UDim2.fromOffset(100, B.FilterHeight)
	filterButtons[name] = button
end

-- The backpack slot at the end of the hotbar opens the inventory.
local more = Instance.new("TextButton")
more.Name = "Open"; more.Text = ""
more.BackgroundColor3 = T.Headers.Backpack; more.LayoutOrder = 99
more.Size = UDim2.fromOffset(B.Slot, B.Slot); more.Parent = hotbar
Ui.Corner(more, B.Radius)
Ui.Stroke(more, T.Line.Regular, T.Outline)
local moreIcon = Ui.Icon(more, Images.Backpack, 0)
moreIcon.Position = UDim2.fromOffset(7, 7); moreIcon.Size = UDim2.new(1, -14, 1, -14)
more.Activated:Connect(function() inventory.Visible = not inventory.Visible; refresh() end)

refresh = function()
	gui.Enabled = not Ui.MenuOpen
	local profile = State.Get()
	local tools = toolItems()
	-- Hotbar: the best tools you own, cheapest to best, keys 1-9.
	hotbarItems = table.move(tools, math.max(1, #tools - B.HotbarSlots + 1), #tools, 1, {})
	for _, child in hotbar:GetChildren() do if child:IsA("TextButton") and child ~= more then child:Destroy() end end
	for index, item in hotbarItems do slot(hotbar, item, index, index) end
	more.BackgroundColor3 = if inventory.Visible then Ui.Theme.Buttons.Gold.Fill else T.Headers.Backpack
	if not inventory.Visible then return end
	for name, button in filterButtons do
		Ui.PaintTab(button, name == filter)
	end
	for _, child in grid:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
	local items = {}
	if filter ~= "Crew" then for _, item in tools do table.insert(items, item) end end
	if filter ~= "Tools" then for _, item in crewItems(profile) do table.insert(items, item) end end
	local query = string.lower(search.Text)
	for index, item in items do
		if query == "" or string.find(string.lower(item.Name), query, 1, true) then slot(grid, item, nil, index, true) end
	end
end

local queued = false
local function queue()
	if queued then return end
	queued = true
	task.defer(function() queued = false; refresh() end)
end
local function watch(container: Instance?)
	if not container then return end
	container.ChildAdded:Connect(queue); container.ChildRemoved:Connect(queue)
end
player.ChildAdded:Connect(function(child) if child:IsA("Backpack") then watch(child); queue() end end)
watch(player:FindFirstChildOfClass("Backpack"))
player.CharacterAdded:Connect(function(character) watch(character); queue() end)
watch(player.Character)
search:GetPropertyChangedSignal("Text"):Connect(queue)
State.Changed:Connect(queue)
Ui.MenuChanged:Connect(queue)

local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
	Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or Ui.MenuOpen then return end
	local index = table.find(KEYS, input.KeyCode)
	if index and hotbarItems[index] then activate(hotbarItems[index]) end
	if input.KeyCode == Enum.KeyCode.Backquote then inventory.Visible = not inventory.Visible; refresh() end
end)
refreshLater = function() refresh() end
refresh()
