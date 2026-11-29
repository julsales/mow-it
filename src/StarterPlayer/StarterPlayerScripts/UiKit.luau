--!strict
-- Shared look of the screen UI (UI v4): flat cartoon, thick ink outlines,
-- cream panels, coloured header bars, buttons with a hard lip and no gloss.
-- Every HUD script builds from these widgets; none styles its own frames.
-- Numbers, colours and image ids live in Shared/Config/Interface.

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Interface = require(game:GetService("ReplicatedStorage").Shared.Config.Interface)

local UiKit = {}
local menuChanged = Instance.new("BindableEvent")
UiKit.MenuChanged = menuChanged.Event
UiKit.MenuOpen = false
local panels: { GuiObject } = {}

UiKit.Colors = Interface.Colors
UiKit.Theme = Interface.Theme
UiKit.Images = Interface.Images
UiKit.Hud = Interface.Hud
UiKit.MinTarget = Interface.MinTarget -- smallest button on a phone, in screen pixels
local T = Interface.Theme
local H = Interface.Hud
local LINE, RADIUS = T.Line, T.Radius

task.spawn(function()
	local ids = {}
	local function collect(values)
		for _, value in values do
			if type(value) == "table" then collect(value) elseif value ~= "" then table.insert(ids, value) end
		end
	end
	collect(Interface.Images)
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(ids) end)
end)

local MONTSERRAT = "rbxasset://fonts/families/Montserrat.json"
UiKit.Font = Font.new(MONTSERRAT, Enum.FontWeight.Heavy)
UiKit.FontBold = Font.new(MONTSERRAT, Enum.FontWeight.ExtraBold)
UiKit.FontSemi = Font.new(MONTSERRAT, Enum.FontWeight.Bold)

function UiKit.Corner(parent: Instance, radius: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

function UiKit.Stroke(parent: Instance, thickness: number, color: Color3?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Color = color or T.Outline
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	if parent:IsA("GuiObject") and not parent:IsA("TextLabel") then
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	stroke.Parent = parent
	return stroke
end

-- Rounded flat panel with an ink outline (chips, cards, tiles).
function UiKit.Surface(parent: Instance, color: Color3?, stroke: Color3?, radius: number?, thickness: number?): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = color or T.Surface
	frame.BorderSizePixel = 0
	frame.Parent = parent
	UiKit.Corner(frame, radius or RADIUS.Medium)
	if stroke then UiKit.Stroke(frame, thickness or LINE.Regular, stroke) end
	return frame
end

function UiKit.Card(parent: Instance, radius: number?): Frame
	return UiKit.Surface(parent, T.Card, T.CardStroke, radius or RADIUS.Medium)
end

-- Uploaded art, or nothing while the ID is still missing.
function UiKit.Icon(parent: Instance, image: string?, size: number): ImageLabel
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Image = image or ""
	icon.Size = UDim2.fromOffset(size, size)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Parent = parent
	return icon
end

function UiKit.Text(parent: Instance, value: string, size: number, color: Color3?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = UiKit.FontSemi
	label.TextColor3 = color or T.Text
	label.TextSize = size; label.Text = value; label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

-- Big headings: same text, heavier weight.
function UiKit.Heading(parent: Instance, value: string, size: number, color: Color3?): TextLabel
	local label = UiKit.Text(parent, value, size, color)
	label.FontFace = UiKit.FontBold
	return label
end

-- Ink rim around a label's letters, sized to the text.
function UiKit.Outline(label: TextLabel | TextButton, textSize: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Name = "TextStroke"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = T.Outline
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Thickness = math.clamp(math.round(textSize / 8), 2, 4)
	stroke.Parent = label
	return stroke
end

-- Text over the 3D world or on a coloured bar: white (or `color`) with an ink rim.
function UiKit.OutlinedText(parent: Instance, text: string, textSize: number, color: Color3?): TextLabel
	local label = UiKit.Heading(parent, text, textSize, color or T.HudText)
	label.FontFace = UiKit.Font
	label.TextWrapped = false
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.AutomaticSize = Enum.AutomaticSize.XY
	UiKit.Outline(label, textSize)
	return label
end

function UiKit.FitText(label: TextLabel | TextButton, minimum: number, maximum: number)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextScaled = true
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	limit.MinTextSize = minimum; limit.MaxTextSize = maximum; limit.Parent = label
end

-- Red "!" disc: something on that page is waiting for the player.
function UiKit.AlertBadge(parent: Instance): Frame
	local badge = UiKit.Surface(parent, T.Badge, T.Outline, 999, LINE.Regular)
	badge.Name = "Alert"
	badge.Size = UDim2.fromOffset(H.Badge.X, H.Badge.Y)
	badge.ZIndex = 4
	local mark = UiKit.Heading(badge, "!", 20, T.HudText)
	mark.FontFace = UiKit.Font
	mark.TextXAlignment = Enum.TextXAlignment.Center
	mark.Size = UDim2.fromScale(1, 1); mark.ZIndex = 5
	return badge
end

-- The dark strip along the bottom of a button or tile: a flat "lip"
-- instead of gloss. One rounded frame, transparent except its last rows.
local PAD = { X = 10, Top = 7, Bottom = 11 } -- a button's text padding
local function lip(parent: GuiObject, radius: number, padded: boolean?): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Lip"; frame.BackgroundColor3 = T.Outline; frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1); frame.Active = false
	if padded then -- cover the whole button, not just the area inside its UIPadding
		frame.Position = UDim2.fromOffset(-PAD.X, -PAD.Top)
		frame.Size = UDim2.new(1, PAD.X * 2, 1, PAD.Top + PAD.Bottom)
	end
	frame.Parent = parent
	UiKit.Corner(frame, radius)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.86, 1),
		NumberSequenceKeypoint.new(0.861, T.Lip), NumberSequenceKeypoint.new(1, T.Lip),
	})
	fade.Parent = frame
	return frame
end

-- Flat button: style fill, ink outline, lip. Paint() swaps style/text
-- later; inactive buttons ignore clicks. Styles: Interface.Theme.Buttons.
function UiKit.Paint(item: TextButton, style: string, value: string?, active: boolean?)
	local look = T.Buttons[style]
	item.BackgroundColor3 = look.Fill
	item.TextColor3 = look.Text
	if value then item.Text = value end
	local enabled = if active == nil then not look.Flat else active
	item.Active = enabled; item.Selectable = enabled; item.AutoButtonColor = enabled
	local rim = item:FindFirstChild("TextStroke")
	if rim then (rim :: UIStroke).Enabled = look.Outlined == true end
	local edge = item:FindFirstChild("Lip")
	if edge then (edge :: Frame).Visible = not look.Flat end
end

function UiKit.Button(parent: Instance, name: string, value: string, callback: () -> (), style: string?): TextButton
	local item = Instance.new("TextButton")
	item.Name = name; item.Text = value; item.FontFace = UiKit.Font
	item.TextSize = 17; item.TextWrapped = true
	item.Size = UDim2.new(1, 0, 0, H.ButtonHeight)
	UiKit.Corner(item, RADIUS.Medium)
	local border = UiKit.Stroke(item, LINE.Regular, T.Outline)
	border.Name = "Border"
	lip(item, RADIUS.Medium, true)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 11; limit.MaxTextSize = 17; limit.Parent = item
	item.TextScaled = true
	UiKit.Outline(item, 17)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, PAD.X); pad.PaddingRight = UDim.new(0, PAD.X)
	pad.PaddingTop = UDim.new(0, PAD.Top); pad.PaddingBottom = UDim.new(0, PAD.Bottom); pad.Parent = item
	UiKit.Paint(item, style or "Blue")
	item.Activated:Connect(function() if item.Active then callback() end end)
	item.Parent = parent
	return item
end

-- Square red button with a white, ink-rimmed cross (window headers).
function UiKit.CloseButton(parent: Instance, size: number, callback: () -> ()): TextButton
	local close = UiKit.Button(parent, "Close", "", callback, "Close")
	close.Size = UDim2.fromOffset(size, size)
	for _, angle in { 45, -45 } do
		local bar = UiKit.Surface(close, T.HudText, T.Outline, 3, LINE.Thin)
		bar.Name = "Bar"; bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5); bar.Size = UDim2.fromOffset(math.round(size * 0.5), 7)
		bar.Rotation = angle; bar.ZIndex = 3 - math.sign(angle)
	end
	return close
end

export type ProgressBar = {
	Frame: Frame,
	Set: (ratio: number, animate: boolean?) -> (),
}

-- Rounded track with an ink outline and a green fill. Set(0..1) moves the
-- fill (tweened unless animate is false).
function UiKit.ProgressBar(parent: Instance, size: UDim2): ProgressBar
	local frame = UiKit.Surface(parent, T.Track, T.Outline, 999, LINE.Regular)
	frame.Size = size
	local fill = UiKit.Surface(frame, T.Fill, nil, 999)
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	local function set(ratio: number, animate: boolean?)
		local goal = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		if animate == false then
			fill.Size = goal
		else
			TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = goal }):Play()
		end
	end
	return { Frame = frame, Set = set }
end

export type Pill = { Frame: Frame, Icon: ImageLabel, Value: TextLabel }

-- Small HUD chip (weather, fuel, a window's balance): cream, ink outline,
-- icon inside on the left, ink value.
function UiKit.Pill(parent: Instance, name: string, image: string?, size: Vector2, iconSize: number, textSize: number, color: Color3?): Pill
	local frame = UiKit.Surface(parent, T.Surface, T.SurfaceStroke, RADIUS.Medium)
	frame.Name = name
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	local icon = UiKit.Icon(frame, image, iconSize)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 6, 0.5, 0)
	local value = UiKit.Heading(frame, "", textSize, color)
	value.Name = "Value"
	value.TextWrapped = false
	local left = iconSize + 12
	value.Position = UDim2.fromOffset(left, 0)
	value.Size = UDim2.new(1, -left - 8, 1, 0)
	UiKit.FitText(value, 12, textSize)
	return { Frame = frame, Icon = icon, Value = value }
end

-- HUD readout with no box: icon and a big outlined value (coins, clovers,
-- grass). The number is what the player reads, so nothing frames it.
function UiKit.Stat(parent: Instance, name: string, image: string?, size: Vector2, iconSize: number, textSize: number, color: Color3?): Pill
	local frame = Instance.new("Frame")
	frame.Name = name; frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.Parent = parent
	local icon = UiKit.Icon(frame, image, iconSize)
	icon.AnchorPoint = Vector2.new(0, 0.5); icon.Position = UDim2.new(0, 0, 0.5, 0)
	local value = UiKit.OutlinedText(frame, "", textSize, color)
	value.Name = "Value"
	value.TextXAlignment = Enum.TextXAlignment.Left
	-- Fixed size, growing to the right: scaled text with a rim renders
	-- short values (a lone "0") far too small.
	value.AutomaticSize = Enum.AutomaticSize.X
	value.Position = UDim2.fromOffset(iconSize + 10, 0)
	value.Size = UDim2.new(0, 0, 1, 0)
	return { Frame = frame, Icon = icon, Value = value }
end

-- Square menu tile: flat colour, ink outline, lip, icon, outlined label.
function UiKit.NavTile(parent: Instance, def, callback: () -> ()): TextButton
	local tile = Instance.new("TextButton")
	tile.Name = def.Page; tile.Text = ""; tile.BackgroundColor3 = def.Tint
	tile.Size = UDim2.fromOffset(H.Tile, H.Tile)
	tile.Selectable = true; tile.AutoButtonColor = false
	tile.Parent = parent
	UiKit.Corner(tile, RADIUS.Large - 4)
	UiKit.Stroke(tile, LINE.Heavy, T.Outline)
	lip(tile, RADIUS.Large - 4)
	local icon = UiKit.Icon(tile, Interface.Images[def.Icon], H.TileIcon)
	icon.AnchorPoint = Vector2.new(0.5, 0); icon.Position = UDim2.new(0.5, 0, 0, 3)
	local label = UiKit.OutlinedText(tile, def.Label, 16)
	label.AnchorPoint = Vector2.new(0.5, 1); label.Position = UDim2.new(0.5, 0, 1, -10)
	label.Size = UDim2.new(1, -8, 0, 20)
	UiKit.FitText(label, 10, 16)
	tile.Activated:Connect(callback)
	local scale = Instance.new("UIScale")
	scale.Parent = tile
	tile.MouseEnter:Connect(function() TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.05 }):Play() end)
	tile.MouseLeave:Connect(function() TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play() end)
	return tile
end

-- Light rays behind a hatched hero (Crew art, CrewImages.Rays).
function UiKit.Rays(parent: Instance, transparency: number): ImageLabel
	local rays = UiKit.Icon(parent, Interface.Images.Rays, 0)
	rays.Name = "Rays"
	rays.ImageTransparency = transparency
	rays.ScaleType = Enum.ScaleType.Crop
	return rays
end

-- 3D thumbnail of any model, framed on its longest side from `direction`
-- (heroes, eggs, tool fallback). Returns the frame and its camera.
function UiKit.ModelPreview(parent: Instance, model: Model, direction: Vector3?, distance: number?): (ViewportFrame, Camera)
	local view = Instance.new("ViewportFrame")
	view.Name = "Preview"; view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(200, 200, 200); view.LightDirection = Vector3.new(-1, -1, -1)
	view.Parent = parent
	model.Parent = view
	local camera = Instance.new("Camera")
	local cf, size = model:GetBoundingBox()
	local radius = math.max(size.X, size.Y, size.Z) / 2
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(cf.Position + (direction or Vector3.new(1, 0.7, 1)).Unit * radius * (distance or 2.7), cf.Position)
	camera.Parent = view
	view.CurrentCamera = camera
	return view, camera
end

-- 3D thumbnail of a tool (ToolModels). Only a fallback now: tools show
-- their drawn icon (ToolIcon); 3D previews are for Crew heroes.
function UiKit.ToolPreview(parent: Instance, toolId: string): ViewportFrame
	local ToolModels = require(game:GetService("ReplicatedStorage").Shared.ToolModels)
	return (UiKit.ModelPreview(parent, ToolModels.Build(toolId)))
end

-- 3D portrait of a hero (HeroModels), from the front.
function UiKit.HeroPreview(parent: Instance, heroId: string, shiny: boolean?): ViewportFrame
	local HeroModels = require(game:GetService("ReplicatedStorage").Shared.HeroModels)
	local model = HeroModels.Get(heroId, shiny) :: Model
	return (UiKit.ModelPreview(parent, model, Vector3.new(0.35, 0.25, -1), 2.2))
end

-- Color of a rarity (Common .. Secret).
function UiKit.RarityColor(rarity: string): Color3
	return Interface.Backpack.Rarity[rarity] or T.TextMuted
end

-- A tool's drawn 2D icon (Images.Tools). Falls back to the 3D preview
-- only while a tool has no uploaded icon yet.
function UiKit.ToolIcon(parent: Instance, toolId: string): GuiObject
	local image = Interface.Images.Tools[toolId]
	if image and image ~= "" then
		local icon = UiKit.Icon(parent, image, 0)
		icon.Name = "ToolIcon"
		return icon
	end
	return UiKit.ToolPreview(parent, toolId)
end

-- Screen-height scale for HUD pieces sized in design pixels.
function UiKit.HudScale(viewport: Vector2): number
	return math.clamp(viewport.Y / H.DesignHeight, H.MinScale, 1)
end

-- Phones in landscape: the HUD switches to its compact arrangement.
function UiKit.IsCompact(viewport: Vector2): boolean
	return viewport.Y < H.CompactHeight
end

-- The screen's one banner slot: top center on every screen size.
-- Storage-full and the yard's next step share it.
function UiKit.BannerSlot(gui: LayerCollector, banner: GuiObject)
	local function place()
		banner.Position = UDim2.new(0.5, 0, 0, if UiKit.IsCompact(gui.AbsoluteSize) then H.CompactBannerTop else H.BannerTop)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
end

-- Width in design pixels: AbsoluteSize without the UIScales above it.
function UiKit.LocalWidth(object: GuiObject): number
	local width = object.AbsoluteSize.X
	local node: Instance? = object
	while node do
		local scale = node:FindFirstChildOfClass("UIScale")
		if scale and scale.Scale > 0 then width /= scale.Scale end
		node = node.Parent
	end
	return width
end

-- Keeps a UIScale on `target` matched to its ScreenGui's height. `touch`:
-- the target is a window full of buttons, so it shrinks less on phones
-- (Hud.TouchMinScale) to keep them near a finger's size.
function UiKit.AutoScale(gui: LayerCollector, target: GuiObject, onChange: ((number) -> ())?, touch: boolean?): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = target
	local floor = if touch then H.TouchMinScale else 0
	local function fit()
		scale.Scale = math.max(floor, UiKit.HudScale(gui.AbsoluteSize))
		if onChange then onChange(scale.Scale) end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return scale
end

-- One visible menu, one input shield. HUD controllers share this state.
function UiKit.OpenPanel(panel: GuiObject)
	for _, other in panels do if other ~= panel then other.Visible = false end end
	panel.Visible = true
end

function UiKit.ManagePanel(panel: GuiObject)
	table.insert(panels, panel)
	local shield = Instance.new("TextButton")
	shield.Name = "MenuBackdrop"; shield.Text = ""; shield.AutoButtonColor = false
	shield.Selectable = false; shield.BackgroundColor3 = T.Backdrop
	shield.BackgroundTransparency = T.BackdropTransparency; shield.BorderSizePixel = 0
	-- Larger than the ScreenGui: it also dims the strip under Roblox's top bar.
	shield.Position = UDim2.fromOffset(-400, -400); shield.Size = UDim2.new(1, 800, 1, 800); shield.ZIndex = 1
	shield.Visible = panel.Visible; shield.Parent = panel.Parent
	panel.ZIndex = 2
	shield.Activated:Connect(function() panel.Visible = false end)
	local function changed()
		shield.Visible = panel.Visible
		local open = false
		for _, other in panels do if other.Parent and other.Visible then open = true; break end end
		UiKit.MenuOpen = open; menuChanged:Fire(open)
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(changed)
	UserInputService.InputBegan:Connect(function(input, processed)
		if panel.Visible and (input.KeyCode == Enum.KeyCode.ButtonB or (not processed and input.KeyCode == Enum.KeyCode.Escape)) then
			panel.Visible = false
			GuiService.SelectedObject = nil
		end
	end)
	changed()
end

export type Window = {
	Panel: Frame,
	Title: TextLabel,
	Icon: ImageLabel,
	Close: TextButton,
	Subtitle: TextLabel,
	Tabs: Frame,
	Body: ScrollingFrame,
	SetSubtitle: (text: string) -> (),
	SetTabs: (visible: boolean) -> (),
	SetHeader: (color: Color3) -> (),
}

-- The modal: cream panel with an ink outline and a hard shadow, a coloured
-- header bar (page icon, outlined title, Coins/Clovers chips, close), an
-- optional subtitle and tab row, then a scrolling body. On phones the
-- header is shorter, the subtitle goes away and the tabs move into the
-- header, so the body keeps most of the screen.
function UiKit.Window(gui: LayerCollector, name: string, title: string, icon: string?, color: Color3?): Window
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.BackgroundTransparency = 1
	panel.Visible = false
	panel.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Interface.PanelMaxSize; limit.Parent = panel
	local function compact(): boolean return UiKit.IsCompact(gui.AbsoluteSize) end

	local shadow = UiKit.Surface(panel, T.Outline, nil, RADIUS.Large + 2)
	shadow.Name = "Shadow"; shadow.Position = UDim2.fromOffset(0, 8); shadow.Size = UDim2.fromScale(1, 1)
	local frame = UiKit.Surface(panel, T.Surface, T.SurfaceStroke, RADIUS.Large, LINE.Heavy)
	frame.Name = "Frame"; frame.Size = UDim2.fromScale(1, 1)

	-- Header: rounded on top, square below, with an ink rule under it.
	local header = UiKit.Surface(panel, color or T.Header, nil, RADIUS.Large)
	header.Name = "Header"
	local square = Instance.new("Frame")
	square.Name = "Square"; square.BorderSizePixel = 0; square.BackgroundColor3 = header.BackgroundColor3
	square.Position = UDim2.fromScale(0, 0.5); square.Size = UDim2.fromScale(1, 0.5); square.Parent = header
	local rule = Instance.new("Frame")
	rule.Name = "Rule"; rule.BorderSizePixel = 0; rule.BackgroundColor3 = T.Outline
	rule.AnchorPoint = Vector2.new(0, 1); rule.Position = UDim2.fromScale(0, 1); rule.Size = UDim2.new(1, 0, 0, LINE.Heavy)
	rule.ZIndex = 2; rule.Parent = header
	local badge = UiKit.Icon(header, icon, H.HeaderIcon)
	badge.Name = "HeaderIcon"; badge.AnchorPoint = Vector2.new(0, 0.5); badge.ZIndex = 2
	local heading = UiKit.OutlinedText(header, title, 32)
	heading.Name = "Title"; heading.AnchorPoint = Vector2.new(0, 0.5); heading.ZIndex = 2
	heading.TextXAlignment = Enum.TextXAlignment.Left

	-- Coins and Clovers stay in sight while a menu covers the HUD.
	local balance = Instance.new("Frame")
	balance.Name = "Balance"; balance.BackgroundTransparency = 1
	balance.AnchorPoint = Vector2.new(1, 0.5); balance.ZIndex = 2
	balance.Parent = header
	local balanceLayout = Instance.new("UIListLayout")
	balanceLayout.FillDirection = Enum.FillDirection.Horizontal
	balanceLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	balanceLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	balanceLayout.SortOrder = Enum.SortOrder.LayoutOrder
	balanceLayout.Padding = UDim.new(0, 8); balanceLayout.Parent = balance
	local chips: { [string]: Pill } = {}
	for index, def in { { "Coins", Interface.Images.Coin, T.Coins }, { "Clovers", Interface.Images.Clover, T.Clovers } } do
		local chip = UiKit.Pill(balance, def[1], def[2], Vector2.new(H.HeaderBalance / 2 - 8, 44), 30, 19, def[3])
		chip.Frame.LayoutOrder = index
		chip.Frame.ZIndex = 2; chip.Icon.ZIndex = 3; chip.Value.ZIndex = 3
		chips[def[1]] = chip
	end
	task.spawn(function()
		local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
		local State = require(script.Parent:WaitForChild("ClientState")) :: any
		local function show(profile)
			if not profile then return end
			chips.Coins.Value.Text = Format.Number(profile.Coins)
			chips.Clovers.Value.Text = Format.Number(profile.Clovers)
		end
		State.Changed:Connect(show)
		show(State.Get())
	end)
	local close = UiKit.CloseButton(header, 52, function()
		panel.Visible = false; GuiService.SelectedObject = nil
	end)
	close.AnchorPoint = Vector2.new(1, 0.5); close.ZIndex = 2

	local subtitle = UiKit.Text(panel, "", 16, T.TextMuted)
	subtitle.Name = "Subtitle"
	local tabs = Instance.new("Frame")
	tabs.Name = "Tabs"; tabs.BackgroundTransparency = 1; tabs.ZIndex = 2
	tabs.Parent = panel
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0, 8); tabLayout.Parent = tabs

	local body = Instance.new("ScrollingFrame")
	body.Name = "Body"
	body.BackgroundTransparency = 1; body.BorderSizePixel = 0
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y; body.CanvasSize = UDim2.new()
	body.ScrollBarThickness = 8; body.ScrollBarImageColor3 = T.Outline; body.ScrollBarImageTransparency = 0.35
	body.ScrollingDirection = Enum.ScrollingDirection.Y
	body.Parent = panel
	-- No scroll bar while everything fits.
	local function bar() body.ScrollBarThickness = if body.AbsoluteCanvasSize.Y > body.AbsoluteWindowSize.Y + 2 then 8 else 0 end
	body:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(bar)
	body:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(bar)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 12); layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center; layout.Parent = body
	-- Room for the cards' outlines and hard shadows, and a clear last row.
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 4); padding.PaddingRight = UDim.new(0, 14)
	padding.PaddingTop = UDim.new(0, 12); padding.PaddingBottom = UDim.new(0, 18); padding.Parent = body

	local hasSubtitle, hasTabs = false, false
	local bodyTop = 0
	-- The window is only as tall as its page needs (never taller than the
	-- screen allows): a page with one card is a short window, not an empty one.
	local function fitHeight()
		local scale = panel:FindFirstChildOfClass("UIScale")
		local factor = if scale and scale.Scale > 0 then scale.Scale else 1
		local small = compact()
		local most = gui.AbsoluteSize.Y * (if small then 0.93 else 0.9) / factor
		local wanted = bodyTop + layout.AbsoluteContentSize.Y / factor + 40 + (if small then 8 else 14)
		local width = if small then 0.985 else 0.94
		panel.Size = UDim2.new(width / factor, 0, 0, math.clamp(wanted, math.min(260, most), most))
	end
	local function arrange()
		local small = compact()
		local height = if small then H.CompactHeaderHeight else H.HeaderHeight
		local iconSize = if small then 42 else H.HeaderIcon
		local side = if small then 12 else 20
		header.Size = UDim2.new(1, 0, 0, height)
		badge.Size = UDim2.fromOffset(iconSize, iconSize); badge.Position = UDim2.new(0, side - 4, 0.5, -2)
		heading.TextSize = if small then 22 else 32
		local rim = heading:FindFirstChild("TextStroke") :: UIStroke
		rim.Thickness = if small then 3 else 4
		local scale = panel:FindFirstChildOfClass("UIScale")
		local titleWidth = heading.AbsoluteSize.X / (if scale and scale.Scale > 0 then scale.Scale else 1)
		heading.Position = UDim2.new(0, side + iconSize + 6, 0.5, -2)
		local closeSize = if small then 44 else 52
		close.Size = UDim2.fromOffset(closeSize, closeSize); close.Position = UDim2.new(1, -side + 6, 0.5, -2)
		balance.Position = UDim2.new(1, -side - closeSize - 4, 0.5, -2)
		balance.Size = UDim2.fromOffset(H.HeaderBalance, 44)
		chips.Clovers.Frame.Visible = not small
		-- Phones: tabs ride in the header after the title; the subtitle is dropped.
		subtitle.Visible = hasSubtitle and not small
		tabs.Visible = hasTabs
		local y = height + (if small then 8 else 12)
		if small then
			tabs.Parent = header
			tabs.AnchorPoint = Vector2.new(0, 0.5)
			tabs.Position = UDim2.new(0, side + iconSize + titleWidth + 22, 0.5, -2)
			tabs.Size = UDim2.new(1, -(side + iconSize + titleWidth + 22) - 190, 0, 44)
		else
			tabs.Parent = panel
			tabs.AnchorPoint = Vector2.zero
			if subtitle.Visible then
				subtitle.Position = UDim2.fromOffset(side + 2, y); subtitle.Size = UDim2.new(1, -side * 2, 0, 22)
				y += 28
			end
			tabs.Position = UDim2.fromOffset(side, y); tabs.Size = UDim2.new(1, -side * 2, 0, H.ButtonHeight)
			if hasTabs then y += H.ButtonHeight + 12 end
		end
		for _, tab in tabs:GetChildren() do
			if tab:IsA("TextButton") then tab.Size = UDim2.fromOffset(if small then 118 else 160, if small then 44 else H.ButtonHeight) end
		end
		body.Position = UDim2.fromOffset(side - 4, y)
		body.Size = UDim2.new(1, -side * 2 + 14, 1, -y - (if small then 8 else 14))
		bodyTop = y
		fitHeight()
	end
	UiKit.AutoScale(gui, panel, function() arrange() end, true)
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitHeight)
	heading:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	tabs.ChildAdded:Connect(function() task.defer(arrange) end)
	arrange()
	UiKit.ManagePanel(panel)
	return {
		Panel = panel, Title = heading, Icon = badge, Close = close,
		Subtitle = subtitle, Tabs = tabs, Body = body,
		SetSubtitle = function(text: string) subtitle.Text = text; hasSubtitle = text ~= ""; arrange() end,
		SetTabs = function(visible: boolean) hasTabs = visible; arrange() end,
		SetHeader = function(fill: Color3) header.BackgroundColor3 = fill; square.BackgroundColor3 = fill end,
	}
end

-- One row card in a window body: title and detail on the left, an optional
-- action button on the right (Crew, Garden, Franchise).
function UiKit.Row(parent: Instance, order: number, title: string, detail: string, action: string?, callback: (() -> ())?, style: string?): Frame
	local frame = UiKit.Card(parent)
	frame.Name = "Row" .. order
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, -4, 0, 86)
	local room = if action then -250 else -32
	local name = UiKit.Heading(frame, title, 19)
	name.Name = "Title"
	name.Position = UDim2.fromOffset(16, 10); name.Size = UDim2.new(1, room, 0, 26)
	UiKit.FitText(name, 13, 19)
	local text = UiKit.Text(frame, detail, 15, T.TextMuted)
	text.Name = "Detail"; text.TextYAlignment = Enum.TextYAlignment.Top
	text.Position = UDim2.fromOffset(16, 38); text.Size = UDim2.new(1, room, 0, 40)
	UiKit.FitText(text, 11, 15)
	if action then
		local item = UiKit.Button(frame, "Action", string.upper(action), callback or function() end, style or "Green")
		item.AnchorPoint = Vector2.new(1, 0.5)
		item.Position = UDim2.new(1, -16, 0.5, 0); item.Size = UDim2.fromOffset(204, H.ButtonHeight)
	end
	return frame
end

-- Tab buttons for a window's tab row: PaintTab marks the open one.
function UiKit.Tab(parent: Instance, name: string, order: number, callback: () -> ()): TextButton
	local tab = UiKit.Button(parent, name, string.upper(name), callback, "Muted")
	tab.LayoutOrder = order
	tab.Size = UDim2.fromOffset(160, H.ButtonHeight)
	return tab
end

function UiKit.PaintTab(tab: TextButton, active: boolean)
	UiKit.Paint(tab, if active then "Gold" else "Muted", nil, true)
end

export type Grid = { Frame: Frame, Layout: UIGridLayout }

-- A block of equal cards that always fills the row: as many columns as
-- fit `minWidth`, each stretched to share the width. Height grows with rows.
function UiKit.Grid(parent: Instance, name: string, order: number, minWidth: number, height: number): Grid
	local gap = Interface.Cards.Gap
	local frame = Instance.new("Frame")
	frame.Name = name; frame.BackgroundTransparency = 1; frame.LayoutOrder = order
	frame.Size = UDim2.new(1, -4, 0, height)
	frame.Parent = parent
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.CellPadding = UDim2.fromOffset(gap, gap + 6)
	layout.Parent = frame
	local function arrange()
		local width = UiKit.LocalWidth(frame)
		if width <= 0 then return end
		local columns = math.max(1, math.floor((width + gap) / (minWidth + gap)))
		layout.FillDirectionMaxCells = columns
		layout.CellSize = UDim2.fromOffset(math.floor((width - gap * (columns - 1)) / columns), height)
		local count = 0
		for _, child in frame:GetChildren() do if child:IsA("GuiObject") and child.Visible then count += 1 end end
		local rows = math.max(1, math.ceil(count / columns))
		frame.Size = UDim2.new(1, -4, 0, rows * height + (rows - 1) * (gap + 6) + 6)
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	frame.ChildAdded:Connect(function() task.defer(arrange) end)
	frame.ChildRemoved:Connect(function() task.defer(arrange) end)
	task.defer(arrange)
	return { Frame = frame, Layout = layout }
end

export type ItemCard = {
	Frame: Frame,
	Thumb: Frame,
	Name: TextLabel,
	Stat: TextLabel,
	Action: TextButton,
	SetLocked: (locked: boolean) -> (),
	SetActive: (active: boolean) -> (),
}

-- Shop card: picture on a sky-blue plate, name, one stat line and one
-- action button. `fill` puts the picture in the plate (an ImageLabel, or a
-- 3D view for Crew heroes). Locked cards grey the plate and show a padlock.
function UiKit.ItemCard(parent: Instance, name: string, order: number, title: string, fill: (plate: Frame) -> GuiObject?, callback: () -> ()): ItemCard
	local frame = UiKit.Card(parent)
	frame.Name = name; frame.LayoutOrder = order
	local shadow = UiKit.Surface(frame, T.Outline, nil, RADIUS.Medium + 2)
	shadow.Name = "Shadow"; shadow.ZIndex = 0
	shadow.Position = UDim2.fromOffset(0, 5); shadow.Size = UDim2.fromScale(1, 1)
	local face = UiKit.Surface(frame, T.Card, nil, RADIUS.Medium)
	face.Name = "Face"; face.Size = UDim2.fromScale(1, 1)
	local plate = UiKit.Surface(frame, T.Thumb, T.Outline, RADIUS.Small, LINE.Thin)
	plate.Name = "Thumb"
	plate.Position = UDim2.fromOffset(10, 10); plate.Size = UDim2.new(1, -20, 1, -146)
	local picture = fill(plate)
	if picture then
		picture.AnchorPoint = Vector2.new(0.5, 0.5); picture.Position = UDim2.fromScale(0.5, 0.5)
		picture.Size = UDim2.new(1, -12, 1, -8)
	end
	local lock = UiKit.Icon(plate, Interface.Images.Lock, 44)
	lock.Name = "Lock"; lock.AnchorPoint = Vector2.new(1, 1); lock.Position = UDim2.new(1, -4, 1, -4)
	lock.Visible = false; lock.ZIndex = 3
	local label = UiKit.Heading(frame, title, 16)
	label.Name = "Title"; label.TextYAlignment = Enum.TextYAlignment.Top
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.new(0, 12, 1, -94); label.Size = UDim2.new(1, -24, 0, 38)
	UiKit.FitText(label, 11, 16)
	local stat = UiKit.Text(frame, "", 13, T.TextMuted)
	stat.Name = "Stat"; stat.AnchorPoint = Vector2.new(0, 1)
	stat.Position = UDim2.new(0, 12, 1, -70); stat.Size = UDim2.new(1, -24, 0, 20)
	UiKit.FitText(stat, 10, 13)
	local action = UiKit.Button(frame, "Action", "", callback, "Green")
	action.AnchorPoint = Vector2.new(0.5, 1)
	action.Position = UDim2.new(0.5, 0, 1, -12); action.Size = UDim2.new(1, -24, 0, H.ButtonHeight)
	return {
		Frame = frame, Thumb = plate, Name = label, Stat = stat, Action = action,
		SetLocked = function(locked: boolean)
			plate.BackgroundColor3 = if locked then T.ThumbLocked else T.Thumb
			lock.Visible = locked
			if picture and picture:IsA("ImageLabel") then picture.ImageTransparency = if locked then 0.55 else 0 end
		end,
		SetActive = function(active: boolean) face.BackgroundColor3 = if active then T.TileActive else T.Card end,
	}
end

function UiKit.LocalGui(name: string, order: number?): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order or 0
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

return UiKit
