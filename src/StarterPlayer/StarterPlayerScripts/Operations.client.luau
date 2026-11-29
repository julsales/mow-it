--!strict
-- Menu tiles (Crew / Shop / Quests / Rewards) and the one window they open.
-- Layout from the UI v4 canvas (tiles on the left rail, one window). Real prices and
-- rewards come from configs; page content is rendered by PassShop,
-- RewardsPanel and QuestJournal, the rest by UiKit.Row.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tuning = require(Shared.Config.Progression)
local Interface = require(Shared.Config.Interface)
local Zones = require(Shared.Config.Zones)
local Seeds = require(Shared.Config.Seeds)
local Franchise = require(Shared.Config.Franchise)
local Crew = require(Shared.Config.Crew)
local Summons = require(Shared.Config.Summons)
local Journal = require(script.Parent:WaitForChild("QuestJournal"))
local RewardsPanel = require(script.Parent:WaitForChild("RewardsPanel"))
local PassShop = require(script.Parent:WaitForChild("PassShop"))
local SummonPanel = require(script.Parent:WaitForChild("SummonPanel"))
local QuestClient = require(script.Parent:WaitForChild("QuestClient"))
local Rules = require(Shared.ProgressionRules)
local Format = require(Shared.Format)
local State = require(script.Parent:WaitForChild("ClientState"))
local Ui = require(script.Parent:WaitForChild("UiKit"))
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local H, Images = Ui.Hud, Ui.Images
local profile = State.Get()
local page = "Hatch"
local pending: { [string]: number } = {}
local offer = 0

-- Title, icon, subtitle and tab group of every page.
local PAGES = {
	Hatch = { Title = "CREW", Icon = "Crew", Header = "Crew", Tabs = { "Hatch", "Crew", "Forge" } },
	Odds = { Title = "ODDS", Icon = "Crew", Header = "Crew", Tabs = { "Hatch", "Crew", "Forge" } },
	Crew = { Title = "CREW", Icon = "Crew", Header = "Crew", Tabs = { "Hatch", "Crew", "Forge" } },
	Forge = { Title = "FORGE", Icon = "Crew", Header = "Crew", Tabs = { "Hatch", "Crew", "Forge" } },
	Shop = { Title = "PASSES", Icon = "Passes", Header = "Passes", Subtitle = "Make room for a bigger harvest." },
	Jobs = { Title = "QUESTS", Icon = "Quests", Header = "Quests", Subtitle = "Discover your neighbors, talk, then mow their lawns." },
	Rewards = { Title = "DAILY REWARDS", Icon = "Rewards", Header = "Rewards", Tabs = { "Rewards", "Garden", "Franchise" } },
	Garden = { Title = "GARDEN", Icon = "Garden", Header = "Garden", Tabs = { "Rewards", "Garden", "Franchise" } },
	Franchise = { Title = "FRANCHISE", Icon = "Franchise", Header = "Franchise", Tabs = { "Rewards", "Garden", "Franchise" } },
}

local gui = Ui.LocalGui("Operations", 8)
local window = Ui.Window(gui, "Panel", "CREW", Images.Crew)
local panel, list = window.Panel, window.Body

local function send(action: string, id: string?)
	local key = action .. (id or "")
	if (pending[key] or 0) > os.clock() then return end
	pending[key] = os.clock() + 0.5
	(remotes.GameAction :: RemoteEvent):FireServer(action, id or "")
end
local function leave() panel.Visible = false; GuiService.SelectedObject = nil end

local render: () -> ()
local renderedPage = ""
local tabs: { [string]: TextButton } = {}
for index, name in { "Hatch", "Crew", "Forge", "Rewards", "Garden", "Franchise" } do
	tabs[name] = Ui.Tab(window.Tabs, name, index, function() page = name; offer = 0; render() end)
end

local sequence = 0
local function row(title: string, detail: string, action: string?, callback: (() -> ())?, enabled: boolean?)
	sequence += 1
	local frame = Ui.Row(list, sequence, title, detail, action, callback)
	if action and enabled == false then Ui.Paint(frame:FindFirstChild("Action") :: TextButton, "Disabled") end
end

render = function()
	if not panel.Visible then return end
	for _, child in list:GetChildren() do if child:IsA("GuiObject") then child:Destroy() end end
	sequence = 0
	local def = PAGES[page]
	window.Title.Text = def.Title
	window.Icon.Image = Images[def.Icon]
	window.SetHeader(Ui.Theme.Headers[def.Header])
	window.SetSubtitle(def.Subtitle or "")
	local group = def.Tabs or {}
	for name, tab in tabs do
		tab.Visible = table.find(group, name) ~= nil
		Ui.PaintTab(tab, name == page)
	end
	window.SetTabs(#group > 0)
	if renderedPage ~= page then list.CanvasPosition = Vector2.zero; renderedPage = page end
	if not profile then row("Loading", "Your saved company is loading. Please wait."); return end
	if page == "Shop" then
		PassShop.Render(list, profile)
	elseif page == "Hatch" then
		SummonPanel.RenderHatch(row, list, profile, send, function(bannerId)
			SummonPanel.OddsBanner = bannerId; page = "Odds"; render()
		end)
	elseif page == "Odds" then
		SummonPanel.RenderOdds(row, list, profile, function() page = "Hatch"; render() end)
	elseif page == "Forge" then
		SummonPanel.RenderForge(row, list, profile, send)
	elseif page == "Crew" then
		row("Your heroes", #profile.EquippedCrew .. " / " .. Rules.CrewSlots(profile) .. " mowing with you. Merge 3 matching copies to evolve.")
		local ids = {}
		for uid in profile.Crew do table.insert(ids, uid) end
		-- Equipped first, then rarest first.
		local rank = {}
		for index, rarity in Crew.Rarities do rank[rarity] = index end
		table.sort(ids, function(a, b)
			local ea, eb = table.find(profile.EquippedCrew, a) ~= nil, table.find(profile.EquippedCrew, b) ~= nil
			if ea ~= eb then return ea end
			local da, db = Rules.CrewDef(profile.Crew[a].Id), Rules.CrewDef(profile.Crew[b].Id)
			local ra, rb = da and rank[da.Rarity] or 0, db and rank[db.Rarity] or 0
			if ra ~= rb then return ra > rb end
			return tonumber(a) < tonumber(b)
		end)
		if #ids == 0 then row("No heroes yet", "Hatch an egg in HATCH. Your first hatch is free!", "Go to Hatch", function() page = "Hatch"; render() end) end
		for _, uid in ids do
			local entry = profile.Crew[uid]
			local hero = Rules.CrewDef(entry.Id)
			if not hero then continue end
			local equipped = table.find(profile.EquippedCrew, uid) ~= nil
			sequence += 1
			local frame = Ui.Row(list, sequence, hero.DisplayName .. (if entry.Shiny then " ✦" else "") .. " · " .. hero.Rarity .. (if entry.Evolution > 0 then " · ★" .. entry.Evolution else ""),
				hero.Skill.Name .. ": " .. hero.Skill.Text .. " Power " .. Format.Number(Rules.CrewPower(profile, entry)) .. " · " .. entry.Mode,
				if equipped then "Unequip" else "Equip", function() send("EquipCrew", uid) end)
			local title = frame:FindFirstChild("Title") :: TextLabel
			title.TextColor3 = Ui.RarityColor(hero.Rarity)
			title.Size = UDim2.new(1, -120, 0, 26)
			local detail = frame:FindFirstChild("Detail") :: TextLabel
			detail.Size = UDim2.new(1, -120, 0, 36)
			local portrait = Ui.HeroPreview(frame, entry.Id, entry.Shiny)
			portrait.AnchorPoint = Vector2.new(1, 0); portrait.Position = UDim2.new(1, -8, 0, 4); portrait.Size = UDim2.fromOffset(72, 72)
			if equipped then row("Work mode", "Stand in an unlocked lawn to station this hero here.", if entry.Mode == "Station" then "Follow me" else "Station here", function() send("CrewMode", uid) end) end
			local copies = 0
			for _, other in profile.Crew do if other.Id == entry.Id and other.Evolution == entry.Evolution then copies += 1 end end
			if copies >= Tuning.MergeCopies and entry.Evolution < Tuning.MaxEvolution then
				row("Evolve " .. hero.DisplayName, "Consumes 3 matching copies. Keeps one stronger hero.", "Merge copies", function() send("MergeCrew", uid) end)
			end
		end
	elseif page == "Jobs" then
		Journal.Render(list, profile, send, leave)
	elseif page == "Garden" then
		row("Planting beds", "Two beds near each lawn's edge. Walk to the beds, plant, then cut mature grass. Growth continues offline.")
		for _, plot in profile.Plots do
			local seed = Seeds.ById[plot.SeedId]
			row(seed.DisplayName, if os.time() >= plot.ReadyAt then "Ready! Cut at the bed to harvest Golden grass." else math.ceil((plot.ReadyAt - os.time()) / 60) .. " minutes until harvest.")
		end
		for _, seed in Seeds.List do
			if profile.UnlockedZoneIds[seed.Expansion] then
				row(seed.DisplayName, Zones.ById[seed.Expansion].DisplayName .. " · " .. math.ceil(seed.GrowSeconds / 60) .. " min · " .. Tuning.SeedPricePerZone * Zones.IndexById[seed.Expansion] .. " Coins", "Plant seed", function() send("Plant", seed.Id) end)
			end
		end
	elseif page == "Rewards" then
		RewardsPanel.Render(list, profile, send)
	else
		row("Your company", Format.Number(profile.RunCoins) .. " Coins earned this run · " .. profile.FranchisePoints .. " points available · " .. profile.Franchises .. " franchises.")
		if offer > 0 then
			row("Confirm Franchise for " .. offer .. " points?", "Resets Coins, tools, storage, expansions, buffs, plots and Company Level. Keeps Crew, Clovers and permanent upgrades.", "Confirm reset and Franchise", function() send("FranchiseConfirm"); offer = 0 end)
		else
			row("Start a stronger company", "Unlock Mega Fields and earn at least " .. Format.Number(Franchise.FirstPointAtLifetimeCoins) .. " Coins this run. Review the reset before confirming.", "Review Franchise", function() send("FranchisePreview") end)
		end
		for _, node in Franchise.Nodes do
			row(node.DisplayName .. " " .. (profile.FranchiseRanks[node.Id] or 0) .. "/" .. node.MaxRank, node.Effect .. " · " .. node.CostPerRank .. " points", "Buy upgrade", function() send("BuyNode", node.Id) end, profile.FranchisePoints >= node.CostPerRank and (profile.FranchiseRanks[node.Id] or 0) < node.MaxRank)
		end
	end
end

local function openPage(name: string)
	-- The CREW tile opens on the eggs when there is something to hatch.
	if name == "Crew" and profile and (next(profile.Crew) == nil or (profile.SummonTickets or 0) > 0) then name = "Hatch" end
	page = name; offer = 0; Ui.OpenPanel(panel)
	local shop = player.PlayerGui:FindFirstChild("ShopGui")
	local shopPanel = shop and shop:FindFirstChild("Shop")
	if shopPanel and shopPanel:IsA("GuiObject") then shopPanel.Visible = false end
	render()
end

-- Menu tiles: a 2x2 grid on the left rail (board 1 at 20,222).
local navigation = Instance.new("Frame")
navigation.Name = "Navigation"; navigation.BackgroundTransparency = 1
navigation.Size = UDim2.fromOffset(H.Edge + 2 * H.Tile + H.TileGap, H.RailTop + 2 * H.Tile + H.TileGap)
navigation.Parent = gui
Ui.AutoScale(gui, navigation)
-- The red "!" on a tile: there is something to do on that page.
local ALERTS: { [string]: () -> boolean } = {
	Crew = function() return (profile.SummonTickets or 0) > 0 or profile.Clovers >= Summons.Cost[1] end,
	Jobs = function() return QuestClient.Available() end,
	Rewards = function() return RewardsPanel.HasNews(profile) end,
}
local alerts: { [string]: GuiObject } = {}
for index, def in Interface.Navigation do
	local tile = Ui.NavTile(navigation, def, function()
		openPage(def.Page)
		GuiService.SelectedObject = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then window.Close else nil
	end)
	tile.LayoutOrder = index
	if ALERTS[def.Page] then
		local alert = Ui.AlertBadge(tile)
		alert.AnchorPoint = Vector2.new(1, 0)
		alert.Position = UDim2.new(1, 9, 0, -9)
		alerts[def.Page] = alert
	end
end

-- Board position on big screens; tucked under the top bar on phones.
local function placeTiles()
	local top = if Ui.IsCompact(gui.AbsoluteSize) then H.CompactRailTop else H.RailTop
	for index, def in Interface.Navigation do
		local tile = navigation:FindFirstChild(def.Page) :: GuiObject
		tile.Position = UDim2.fromOffset(H.Edge + ((index - 1) % 2) * (H.Tile + H.TileGap), top + (index - 1) // 2 * (H.Tile + H.TileGap))
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeTiles)
placeTiles()

local dirty = false
-- On join, Rewards opens by itself when a gift or a welcome-back report is
-- waiting (not for brand-new players: their first job is the lawn).
local greeted = false
local function greet()
	if greeted or not profile then return end
	greeted = true
	if profile.LifetimeGrass > 0 and RewardsPanel.HasNews(profile) and not Ui.MenuOpen then openPage("Rewards") end
end
State.Changed:Connect(function(data) profile = data; table.clear(pending); dirty = true; greet() end);
task.defer(greet);
(remotes.FranchiseOffer :: RemoteEvent).OnClientEvent:Connect(function(points) offer = points; openPage("Franchise") end)
-- The egg hatchery on every base (Map/Bases): its prompts open the eggs.
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
	if prompt.Name == "HatchPrompt" then openPage("Hatch") end
end)
task.spawn(function()
	local lastTick = 0
	while gui.Parent do
		-- The Featured banner countdown ticks while its page is open.
		if panel.Visible and page == "Hatch" and os.time() - lastTick >= 30 then lastTick = os.time(); dirty = true end
		if dirty then dirty = false; render() end
		if panel.Visible and page == "Jobs" and Journal.UpdateTimers(list) then dirty = true end
		for name, alert in alerts do alert.Visible = profile ~= nil and ALERTS[name]() end
		task.wait(1)
	end
end)
Ui.MenuChanged:Connect(function(open) navigation.Visible = not open end)
QuestClient.Offered:Connect(function(id)
	openPage("Jobs"); GuiService.SelectedObject = nil
	task.defer(function()
		local contact = list:FindFirstChild(id)
		if panel.Visible and page == "Jobs" and contact and contact:IsA("GuiObject") then
			list.CanvasPosition = Vector2.new(0, math.max(0, contact.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y))
		end
	end)
end)
for _, attribute in { "ContractId", "ContractProgress", "ContractTarget", "ContractReadyAt" } do
	player:GetAttributeChangedSignal(attribute):Connect(function() dirty = true end)
end
