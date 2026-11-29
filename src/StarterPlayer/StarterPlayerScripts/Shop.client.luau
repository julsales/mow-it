--!strict
-- Physical equipment shop/inventory, opened at map stalls (UI v4). Three
-- tabs of picture cards: Tools (grouped by island), Storage and Automation.
-- Each card has one button: price (buy) / EQUIP / EQUIPPED, or the island
-- that unlocks it under a padlock.
-- No emoji: the UI fonts render them as empty boxes on some clients.
-- The server validates every purchase (ShopService); buying an owned item
-- just equips it. Same window as the HUD menus (UiKit.Window).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Interface = require(Shared.Config.Interface)
local Tools = require(Shared.Config.Tools)
local Backpacks = require(Shared.Config.Backpacks)
local Buffs = require(Shared.Config.Buffs)
local Zones = require(Shared.Config.Zones)
local ClientState = require(script.Parent:WaitForChild("ClientState"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local T, Images, C = UiKit.Theme, UiKit.Images, Interface.Cards

local gui = UiKit.LocalGui("ShopGui", 5)
local window = UiKit.Window(gui, "Shop", "EQUIPMENT", Images.Equipment, T.Headers.Equipment)
local panel, list = window.Panel, window.Body
window.SetSubtitle("Tools, storage and automation for your crew.")
window.SetTabs(true)
-- Phones get shorter cards, so a full row and its buttons fit the window.
local cardHeight = if UiKit.IsCompact(workspace.CurrentCamera.ViewportSize) then C.CompactHeight else C.Height

-- Cards -------------------------------------------------------------------------

type Entry = {
	Card: UiKit.ItemCard,
	Id: string,
	Price: number,
	RequiredZone: number,
}
type Section = { Tab: string, Title: TextLabel?, Grid: UiKit.Grid, Zone: number }

local sections: { Section } = {}
local order = 0

-- A heading (the island's name) and the grid of cards under it.
local function section(tab: string, heading: string?, zone: number): Section
	order += 1
	local title: TextLabel? = nil
	if heading then
		title = UiKit.Heading(list, string.upper(heading), 15, T.TextMuted)
		local label = title :: TextLabel
		label.Name = "Section" .. order; label.LayoutOrder = order
		label.Size = UDim2.new(1, -8, 0, 20)
	end
	order += 1
	local grid = UiKit.Grid(list, tab .. order, order, C.MinWidth, cardHeight)
	local item = { Tab = tab, Title = title, Grid = grid, Zone = zone }
	table.insert(sections, item)
	return item
end

local function picture(image: string?): (Frame) -> GuiObject?
	return function(plate: Frame): GuiObject?
		return UiKit.Icon(plate, image, 0)
	end
end

local function makeCard(into: Section, index: number, id: string, name: string, stats: string, price: number, requiredZone: number, remoteName: string, fill: (Frame) -> GuiObject?): Entry
	local card = UiKit.ItemCard(into.Grid.Frame, id, index, name, fill, function()
		(remotes:WaitForChild(remoteName) :: RemoteEvent):FireServer(id)
	end)
	card.Stat.Text = stats
	return { Card = card, Id = id, Price = price, RequiredZone = requiredZone }
end

local toolCards: { Entry } = {}
do
	local byZone: { [number]: Section } = {}
	for i, def in Tools.List do
		local zone = def.RequiredZone
		if not byZone[zone] then byZone[zone] = section("Tools", Zones.List[zone].DisplayName, zone) end
		local stats = ("Power %s · Range %s"):format(Format.Number(def.Power), tostring(def.Radius))
		table.insert(toolCards, makeCard(byZone[zone], i, def.Id, def.DisplayName, stats, def.Price, zone, "BuyTool", function(plate)
			return UiKit.ToolIcon(plate, def.Id)
		end))
	end
end
local packCards: { Entry } = {}
do
	local packs = section("Storage", nil, 1)
	for i, def in Backpacks.List do
		local stats = ("Holds %s grass"):format(Format.Number(def.Capacity))
		table.insert(packCards, makeCard(packs, i, def.Id, def.DisplayName, stats, def.Price, def.RequiredZone, "BuyBackpack", picture(Images.Storage[def.Id])))
	end
end
local buffCards: { Entry } = {}
do
	order += 1
	local buffGrid = UiKit.Grid(list, "Automation" .. order, order, C.MinWidth, C.Height + 26)
	local buffs: Section = { Tab = "Automation", Title = nil, Grid = buffGrid, Zone = 1 }
	table.insert(sections, buffs)
	for i, def in Buffs.List do
		local entry = makeCard(buffs, i, def.Id, def.DisplayName, "", def.Price, def.RequiredZone, "BuyBuff", picture(Images.Buffs[def.Id]))
		-- What it does replaces the title's second line; the stat line counts stacks.
		local about = UiKit.Text(entry.Card.Frame, def.Description, 13, T.TextMuted)
		about.Name = "About"; about.TextYAlignment = Enum.TextYAlignment.Top
		about.AnchorPoint = Vector2.new(0, 1)
		about.Position = UDim2.new(0, 12, 1, -88); about.Size = UDim2.new(1, -24, 0, 50)
		UiKit.FitText(about, 11, 13)
		entry.Card.Name.Size = UDim2.new(1, -24, 0, 20)
		entry.Card.Name.Position = UDim2.new(0, 12, 1, -140)
		entry.Card.Stat.Position = UDim2.new(0, 12, 1, -66)
		entry.Card.Thumb.Size = UDim2.new(1, -20, 1, -182)
		table.insert(buffCards, entry)
	end
end

local function lockedLabel(zone: number): string
	return string.upper(Zones.List[zone].DisplayName)
end

local function paintCards(cards: { Entry }, owned: { [string]: boolean }, equipped: string, profile)
	local zone = Zones.HighestUnlockedIndex(profile.UnlockedZoneIds)
	for _, entry in cards do
		local action = entry.Card.Action
		local locked = zone < entry.RequiredZone and not owned[entry.Id]
		entry.Card.SetLocked(locked)
		entry.Card.SetActive(entry.Id == equipped)
		if entry.Id == equipped then
			UiKit.Paint(action, "Progress", "EQUIPPED", false)
		elseif owned[entry.Id] then
			UiKit.Paint(action, "Blue", "EQUIP")
		elseif locked then
			UiKit.Paint(action, "Disabled", lockedLabel(entry.RequiredZone))
		elseif profile.Coins >= entry.Price then
			UiKit.Paint(action, "Green", Format.Number(entry.Price) .. " COINS")
		else
			UiKit.Paint(action, "Poor", Format.Number(entry.Price) .. " COINS")
		end
	end
end

local showing = "Tools"
local refresh: () -> ()
local tabs: { [string]: TextButton } = {}
for index, name in { "Tools", "Storage", "Automation" } do
	tabs[name] = UiKit.Tab(window.Tabs, name, index, function()
		showing = name
		list.CanvasPosition = Vector2.zero
		refresh()
	end)
end

refresh = function()
	local profile = ClientState.Get()
	if not profile then
		return
	end
	local zone = Zones.HighestUnlockedIndex(profile.UnlockedZoneIds)
	paintCards(toolCards, profile.OwnedToolIds, profile.EquippedToolId, profile)
	paintCards(packCards, profile.OwnedBackpackIds, profile.EquippedBackpackId, profile)
	for _, entry in buffCards do
		local def = Buffs.ById[entry.Id]
		local count = profile.BuffStacks[entry.Id] or 0
		local locked = zone < entry.RequiredZone
		entry.Card.SetLocked(locked)
		entry.Card.Stat.Text = ("Owned %d of %d"):format(count, def.MaxStacks)
		if count >= def.MaxStacks then
			UiKit.Paint(entry.Card.Action, "Progress", "MAXED", false)
		elseif locked then
			UiKit.Paint(entry.Card.Action, "Disabled", lockedLabel(entry.RequiredZone))
		elseif profile.Coins >= entry.Price then
			UiKit.Paint(entry.Card.Action, "Green", Format.Number(entry.Price) .. " COINS")
		else
			UiKit.Paint(entry.Card.Action, "Poor", Format.Number(entry.Price) .. " COINS")
		end
	end
	for _, item in sections do
		local visible = item.Tab == showing
		item.Grid.Frame.Visible = visible
		if item.Title then (item.Title :: TextLabel).Visible = visible end
	end
	for name, tab in tabs do
		UiKit.PaintTab(tab, name == showing)
	end
end

-- Other scripts (shop counters, ShopDisplay.client.luau) open the panel.
local openEvent = Instance.new("BindableEvent")
openEvent.Name = "OpenShop"
openEvent.Event:Connect(function()
	local operations = player.PlayerGui:FindFirstChild("Operations")
	local other = operations and operations:FindFirstChild("Panel")
	if other and other:IsA("GuiObject") then other.Visible = false end
	UiKit.OpenPanel(panel)
	refresh()
end)
openEvent.Parent = script.Parent
ClientState.Changed:Connect(refresh)
refresh()

-- Studio-only: +1M coins to try the mowers without grinding. The server
-- creates this remote only in Studio, so the button never exists live.
if RunService:IsStudio() then
	task.spawn(function()
		local devRemote = remotes:WaitForChild("DevGiveCoins", 10) :: RemoteEvent?
		if not devRemote then
			return
		end
		-- A row of its own at the end of the list keeps it off the header.
		local dev = UiKit.Button(list, "DevCoins", "+1M COINS (STUDIO)", function() devRemote:FireServer() end, "Muted")
		dev.LayoutOrder = 999
		dev.Size = UDim2.new(1, -8, 0, 48)
	end)
end
