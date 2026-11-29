--!strict
-- CREW window pages for summons (spec: crew-summons) and the Signature Gear
-- forge, rendered into the Operations window body like PassShop:
--   Hatch  the Standard and Featured eggs: odds button, pity bars, 1x / 10x,
--          free tickets, potions, recent hatches
--   Odds   full odds of one egg with the player's Luck applied (shown
--          before any summon, as the Roblox paid-random rules expect even
--          though summons here are only ever paid with earned Clovers)
--   Forge  Signature Gear: forge with Coins + Spirit Shards, awaken, equip
-- Also plays the hatch animation (HatchScreen) when the server sends heroes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crew = require(Shared.Config.Crew)
local Summons = require(Shared.Config.Summons)
local Luck = require(Shared.Config.Luck)
local Zones = require(Shared.Config.Zones)
local SignatureGear = require(Shared.Config.SignatureGear)
local Tools = require(Shared.Config.Tools)
local SummonRules = require(Shared.SummonRules)
local LuckRules = require(Shared.LuckRules)
local EggModels = require(Shared.EggModels)
local Format = require(Shared.Format)
local Ui = require(script.Parent:WaitForChild("UiKit"))
local Hatch = require(script.Parent:WaitForChild("HatchScreen"))
local State = require(script.Parent:WaitForChild("ClientState"))

local SummonPanel = {}
local T = Ui.Theme
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

SummonPanel.OddsBanner = "standard"
SummonPanel.Changed = Instance.new("BindableEvent") -- fire to re-render (page switch)

-- Luck as the server counts it (the server writes the total as an
-- attribute; the breakdown is rebuilt from the profile).
function SummonPanel.Luck(profile): (number, { LuckRules.Source })
	local _, sources = LuckRules.Total(profile, { Now = os.time() })
	return (player:GetAttribute("Luck") :: number?) or 1, sources
end

local function countdown(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local days, hours, minutes = seconds // 86400, seconds % 86400 // 3600, seconds % 3600 // 60
	if days > 0 then return ("%dd %dh"):format(days, hours) end
	if hours > 0 then return ("%dh %dm"):format(hours, minutes) end
	return ("%dm %ds"):format(minutes, seconds % 60)
end

-- One egg card: spinning egg, name, featured heroes, pity, buttons.
local function bannerCard(list: Instance, order: number, banner, profile, send, openOdds: (string) -> ())
	local frame = Ui.Surface(list, T.Card, T.CardStroke, 16)
	frame.Name = "Egg_" .. banner.Id
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, -4, 0, 236)
	local egg = EggModels.Build(banner.Egg)
	local view, camera = Ui.ModelPreview(frame, egg, Vector3.new(0, 0.2, -1), 2.2)
	view.Position = UDim2.fromOffset(6, 10); view.Size = UDim2.fromOffset(200, 200)
	local cf = egg:GetBoundingBox()
	local distance = (camera.CFrame.Position - cf.Position).Magnitude
	local angle = math.pi
	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		if not view.Parent then connection:Disconnect(); return end
		angle += dt * 0.8
		camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(math.sin(angle), 0.2, math.cos(angle)).Unit * distance, cf.Position)
	end)
	local x = 214
	local title = Ui.Heading(frame, banner.DisplayName, 24)
	title.Position = UDim2.fromOffset(x, 10); title.Size = UDim2.new(1, -x - 12, 0, 30)
	Ui.FitText(title, 14, 24)
	local detail
	if banner.Featured then
		local _, ends = SummonRules.CurrentFeatured(os.time())
		local names = {}
		for _, rarity in { "Legendary", "Mythic" } do
			local id = banner.Featured[rarity]
			if id then table.insert(names, Crew.ById[id].DisplayName .. " (" .. rarity .. ")") end
		end
		detail = "Featured: " .. table.concat(names, ", ") .. ". 50% when you hit that rarity, 100% the next time. Ends in " .. countdown(ends - os.time()) .. "."
	else
		local legendary = 0
		for _, row in SummonRules.RarityOdds(1, banner) do
			if SummonRules.Rank[row.Id] >= SummonRules.Rank.Legendary then legendary += row.Chance end
		end
		detail = ("Hatchery on %s. Legendary or better: %s. Every hero can hatch, Secret ones too."):format(Zones.ById[banner.Island].DisplayName, require(Shared.Odds).Percent(legendary))
	end
	local text = Ui.Text(frame, detail, 14, T.TextMuted)
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.Position = UDim2.fromOffset(x, 42); text.Size = UDim2.new(1, -x - 12, 0, 40)
	-- Pity bars.
	local counters = { Legendary = 0, Mythic = 0 }
	for index, rarity in { "Legendary", "Mythic" } do
		local need = Summons.Pity[rarity]
		local have = (((profile.Summons or {}).Pity or {})[banner.Group] or counters)[rarity] or 0
		local y = 86 + (index - 1) * 26
		local caption = Ui.Text(frame, ("%s+ in %d"):format(rarity, need - have), 13, Ui.RarityColor(rarity))
		caption.Position = UDim2.fromOffset(x, y); caption.Size = UDim2.fromOffset(150, 20)
		local bar = Ui.ProgressBar(frame, UDim2.new(1, -x - 170, 0, 12))
		bar.Frame.Position = UDim2.new(0, x + 156, 0, y + 4)
		bar.Set(have / need, false)
	end
	-- Buttons.
	local buttons = Instance.new("Frame")
	buttons.BackgroundTransparency = 1
	buttons.Position = UDim2.new(0, x, 1, -100); buttons.Size = UDim2.new(1, -x - 12, 0, 92)
	buttons.Parent = frame
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -6, 0, 42); layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Parent = buttons
	for index, count in { 1, 10 } do
		local tickets, clovers = SummonRules.Price(profile, count, banner)
		local price = if clovers == 0 then "FREE" else Format.Number(clovers) .. " Clovers"
		if tickets > 0 and clovers > 0 then price = tickets .. " free + " .. price end
		local item = Ui.Button(buttons, "Hatch" .. count, ("HATCH %dx · %s"):format(count, price), function()
			(remotes:WaitForChild("Summon") :: RemoteEvent):FireServer(banner.Id, count)
		end, if count == 10 then "Purple" else "Green")
		item.LayoutOrder = index
		if profile.Clovers < clovers then Ui.Paint(item, "Disabled") end
	end
	local odds = Ui.Button(buttons, "Odds", "ODDS & DETAILS", function() openOdds(banner.Id) end, "Muted")
	odds.LayoutOrder = 3
	return frame
end

function SummonPanel.RenderHatch(row, list: Instance, profile, send, openOdds: (string) -> ())
	local luck, sources = SummonPanel.Luck(profile)
	local boosts = {}
	for _, source in sources do table.insert(boosts, source.Name) end
	row("Hatch heroes", ("%s Clovers · %d free hatches · %s Spirit Shards · Luck %s%s"):format(
		Format.Number(profile.Clovers), profile.SummonTickets or 0, Format.Number(profile.SpiritShards or 0), LuckRules.Text(luck),
		if #boosts > 0 then " (" .. table.concat(boosts, ", ") .. ")" else ""))
	local order = 10
	for _, banner in SummonRules.Banners(os.time()) do
		order += 1
		if SummonRules.Unlocked(profile, banner) then
			bannerCard(list, order, banner, profile, send, openOdds)
		else
			-- Locked eggs: what opens them, and a peek at the odds.
			local zone = Zones.ById[banner.Island]
			local frame = Ui.Row(list, order, banner.DisplayName .. " (locked)", "Unlock " .. zone.DisplayName .. " to hatch it at its hatchery. Better heroes, bigger price.", "Odds", function() openOdds(banner.Id) end, "Muted")
			frame.LayoutOrder = order
		end
	end
	for _, potionId in Luck.Potions do
		local owned = (profile.Potions or {})[potionId] or 0
		if owned > 0 then
			local def = Luck.BoostsById[potionId]
			row(def.DisplayName .. " x" .. owned, ("+%s Luck for %d minutes. Drink before you hatch."):format(tostring(def.Add), def.Seconds // 60), "Drink", function() send("DrinkPotion", potionId) end)
		end
	end
	local history = (profile.Summons or {}).History or {}
	if #history > 0 then
		local names = {}
		for index = 1, math.min(8, #history) do
			local entry = history[index]
			local def = Crew.ById[entry.Id]
			if def then table.insert(names, def.DisplayName .. (if entry.Shiny then " ✦" else "") .. " (" .. entry.Rarity .. ")") end
		end
		row("Recent hatches", table.concat(names, ", "))
	end
	row("Clovers are earned, never bought", "Mow grass, finish jobs and collect your daily gift. Every hatch also gives Spirit Shards for the Forge.")
end

function SummonPanel.RenderOdds(row, list: Instance, profile, back: () -> ())
	local banner = SummonRules.Banner(SummonPanel.OddsBanner, os.time()) or Summons.Standard
	local luck = SummonPanel.Luck(profile)
	row(banner.DisplayName .. " odds", ("With your Luck %s. Luck raises Rare and better (up to x10); Common gives up the difference."):format(LuckRules.Text(luck)), "Back to eggs", back)
	local base = SummonRules.Preview(banner, 1)
	for index, item in SummonRules.Preview(banner, luck) do
		local names = {}
		for _, id in item.Heroes do table.insert(names, Crew.ById[id].DisplayName .. (if id == item.Featured then " ★" else "")) end
		local was = base[index]
		local frame = Ui.Row(list, 100 + index, ("%s · %s (%s)"):format(item.Rarity, item.Percent, item.OneIn),
			(if was.Percent ~= item.Percent then "Base " .. was.Percent .. ". " else "") .. table.concat(names, ", "))
		frame.LayoutOrder = 100 + index
		local title = frame:FindFirstChild("Title") :: TextLabel
		title.TextColor3 = Ui.RarityColor(item.Rarity)
	end
	local counters = (((profile.Summons or {}).Pity or {})[banner.Group]) or { Legendary = 0, Mythic = 0 }
	row("Pity", ("Legendary or better is guaranteed by hatch %d, Mythic or better by hatch %d. You are at %d / %d. Every hero can also be Shiny (%s): x%s power."):format(
		Summons.Pity.Legendary, Summons.Pity.Mythic, counters.Legendary, counters.Mythic, tostring(Crew.Shiny.Chance * 100) .. "%", tostring(Crew.Shiny.Power)))
end

function SummonPanel.RenderForge(row, list: Instance, profile, send)
	row("Signature Gear forge", ("Hero-style tools with a special cut that fires while you mow. Forge with Coins + Spirit Shards (you have %s Shards)."):format(Format.Number(profile.SpiritShards or 0)))
	for index, gear in SignatureGear.List do
		local owned = (profile.Gear or {})[gear.Id]
		local zone = Zones.List[gear.Expansion]
		local tool = Tools.ById[gear.Id]
		local title = gear.DisplayName .. (if owned and owned.Awakened > 0 then " ★" .. owned.Awakened else "")
		local detail = ("%s: %s Power %s · %s"):format(gear.Special.Name, gear.Special.Text, Format.Number(tool.Power), zone.DisplayName)
		local frame
		if not owned then
			frame = Ui.Row(list, 200 + index, title, detail, ("Forge · %s Coins + %d Shards"):format(Format.Number(gear.ForgeCoins), gear.ForgeShards), function() send("ForgeGear", gear.Id) end)
			if not profile.UnlockedZoneIds[zone.Id] or profile.Coins < gear.ForgeCoins or (profile.SpiritShards or 0) < gear.ForgeShards then
				Ui.Paint(frame:FindFirstChild("Action") :: TextButton, "Disabled")
			end
		else
			local step = SignatureGear.Awaken[owned.Awakened + 1]
			if profile.EquippedToolId ~= gear.Id then
				frame = Ui.Row(list, 200 + index, title, detail, "Equip", function() (remotes:WaitForChild("BuyTool") :: RemoteEvent):FireServer(gear.Id) end)
			elseif step then
				frame = Ui.Row(list, 200 + index, title, detail, ("Awaken · %d Shards"):format(step.Shards), function() send("AwakenGear", gear.Id) end)
				if (profile.SpiritShards or 0) < step.Shards then Ui.Paint(frame:FindFirstChild("Action") :: TextButton, "Disabled") end
			else
				frame = Ui.Row(list, 200 + index, title, detail .. " Fully awakened.")
			end
		end
		frame.LayoutOrder = 200 + index
		local preview = Ui.ToolPreview(frame, gear.Id)
		preview.AnchorPoint = Vector2.new(1, 0); preview.Position = UDim2.new(1, -10, 0, 6); preview.Size = UDim2.fromOffset(64, 64)
		local name = frame:FindFirstChild("Title") :: TextLabel
		name.Size = UDim2.new(1, -110, 0, 26)
		local text = frame:FindFirstChild("Detail") :: TextLabel
		text.Size = UDim2.new(1, -110, 0, 36)
	end
end

-- Hatch animation when the server sends heroes.
local owned: { [string]: boolean }? = nil
local function snapshot(profile)
	if owned or not profile then return end
	owned = {}
	for _, entry in profile.Crew do (owned :: any)[entry.Id] = true end
end
snapshot(State.Get())
State.Changed:Connect(snapshot);
(remotes:WaitForChild("SummonResult") :: RemoteEvent).OnClientEvent:Connect(function(results, source, bannerId)
	local profile = State.Get()
	local before = owned or {}
	if not owned then owned = before end
	local hatches = math.max(0, ((profile and profile.Hatches) or 0) - (if source == "Summon" then #results else 0))
	Hatch.Play(results, source, bannerId, before, hatches)
end)

return SummonPanel
