--!strict
-- Right-side quest card (board 1): green-rimmed card with a header strip.
-- It always names what to do next, in this order: the running job's
-- progress, the current tutorial step (Config/Progression.Tutorial), the
-- neighbor's next job (or how long until they have one).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Quests)
local Contracts = require(Shared.Config.Contracts)
local Tuning = require(Shared.Config.Progression)
local Rules = require(Shared.ProgressionRules)
local Zones = require(Shared.Config.Zones)
local Format = require(Shared.Format)
local Client = require(script.Parent:WaitForChild("QuestClient"))
local State = require(script.Parent:WaitForChild("ClientState"))
local Ui = require(script.Parent:WaitForChild("UiKit"))
local T, H, Images = Ui.Theme, Ui.Hud, Ui.Images

local gui = Ui.LocalGui("QuestTracker")
local holder = Instance.new("Frame")
holder.Name = "Holder"; holder.BackgroundTransparency = 1
holder.AnchorPoint = Vector2.new(1, 0)
holder.Position = UDim2.new(1, -H.Edge, 0, 0)
holder.Size = UDim2.fromOffset(H.Tracker.X + 8, H.TrackerTop + H.Tracker.Y)
holder.Parent = gui
local hudScale = Ui.AutoScale(gui, holder)

local card = Ui.Surface(holder, T.Surface, T.TrackerStroke, 16, 2)
card.Name = "Tracker"; card.AnchorPoint = Vector2.new(1, 0)
card.Position = UDim2.new(1, 0, 0, H.TrackerTop)
card.Size = UDim2.fromOffset(H.Tracker.X, H.Tracker.Y)
local header = Ui.Surface(card, T.TrackerHeader, nil, 13)
header.Name = "Header"
header.Position = UDim2.fromOffset(3, 3); header.Size = UDim2.new(1, -6, 0, H.TrackerHeader)
local icon = Ui.Icon(card, Images.Quests, 66)
icon.Position = UDim2.fromOffset(1, -9)
local title = Ui.Heading(header, "Local jobs", 17)
title.Position = UDim2.fromOffset(64, 0); title.Size = UDim2.new(1, -96, 1, 0)
-- One line like the board (TextScaled turns wrapping on, so undo it after).
Ui.FitText(title, 11, 17)
title.TextWrapped = false
local alert = Ui.AlertBadge(card)
alert.AnchorPoint = Vector2.new(1, 0); alert.Position = UDim2.new(1, -3, 0, -12)
local objective = Ui.Heading(card, "", 17)
objective.TextYAlignment = Enum.TextYAlignment.Top
objective.Position = UDim2.fromOffset(20, 76); objective.Size = UDim2.new(1, -40, 0, 54)
Ui.FitText(objective, 12, 17)
local bar = Ui.ProgressBar(card, UDim2.new(1, -40, 0, 16))
bar.Frame.Position = UDim2.fromOffset(20, 136)
local timer = Ui.Heading(card, "", 16)
timer.Name = "Timer"; timer.Position = UDim2.fromOffset(20, 164); timer.Size = UDim2.new(1, -40, 0, 24)
local action = Ui.Button(card, "Route", "SHOW ROUTE", function()
	local id = Client.Contact()
	if id then Client.Focus(id) end
end, "Blue")
action.AnchorPoint = Vector2.new(0, 1)
action.Position = UDim2.new(0, 17, 1, -20)
-- The card shrinks with the HUD on phones; its button keeps a finger's height.
local function buttonHeight(): number
	return math.max(H.ButtonHeight, math.ceil(Ui.MinTarget / hudScale.Scale))
end
action.Size = UDim2.new(1, -34, 0, buttonHeight())

-- Phones: the card moves up under fuel and drops its description line so
-- it clears the jump button.
local compact = false

-- Card without a button: the objective, then an optional bar and one line.
local function progress(ratio: number?, line: string)
	objective.Visible = not compact
	bar.Frame.Visible = ratio ~= nil
	if ratio then bar.Set(ratio, false) end
	timer.Visible = true; timer.Text = line
	local y = if compact then 70 else 136
	bar.Frame.Position = UDim2.fromOffset(20, y)
	timer.Position = UDim2.fromOffset(20, if ratio then y + 28 else y)
	card.Size = UDim2.fromOffset(H.Tracker.X, (if ratio then y + 28 else y) + 36)
end

local function update()
	compact = Ui.IsCompact(gui.AbsoluteSize)
	card.Position = UDim2.new(1, 0, 0, if compact then H.CompactTrackerTop else H.TrackerTop)
	local profile = State.Get()
	card.Visible = profile ~= nil and not Ui.MenuOpen
	if not profile or Ui.MenuOpen then return end
	local job = Client.Job()
	local step = Rules.TutorialStep(profile)
	if job.Id ~= "" then
		local def = Contracts.ById[job.Id]
		if not def then card.Visible = false; return end
		title.Text = def.DisplayName
		local seconds = math.ceil(job.EndsAt - workspace:GetServerTimeNow())
		objective.Text = "Mow in " .. Zones.List[def.MinExpansion].DisplayName .. ": " .. Format.Number(job.Progress) .. " / " .. Format.Number(job.Target) .. " grass"
		local left = if seconds > 0 then Client.Clock(seconds) .. " left" else "Late · reduced reward"
		-- Phones: no objective line; the bar and one short line carry it.
		progress(job.Progress / math.max(1, job.Target), if compact then Format.Number(job.Progress) .. " / " .. Format.Number(job.Target) .. " · " .. left else left)
		action.Visible = false; alert.Visible = false
	elseif step and not step.Contact then
		title.Text = step.Title
		objective.Text = step.Text
		local have, need = Rules.TutorialProgress(profile, step)
		local count = ("Step %d of %d"):format(profile.TutorialStep, #Tuning.Tutorial)
		if need > 1 then
			progress(have / need, Format.Number(have) .. " / " .. Format.Number(need) .. " · " .. count)
		else
			progress(nil, count)
		end
		action.Visible = false; alert.Visible = true
	else
		local contactId = Client.Contact()
		if not contactId then card.Visible = false; return end
		local def = Config.ById[contactId]
		local known = profile.KnownQuestContacts[contactId]
		local rest = Client.Cooldown()
		if step then
			title.Text = step.Title
			objective.Text = step.Text
		else
			title.Text = (if known then "Talk to " else "Meet ") .. def.NpcName
			objective.Text = if Client.Near(contactId) then "Talk to " .. def.NpcName .. " for a local job." else "Follow the trail to your neighbor."
		end
		if rest > 0 then
			objective.Text = def.NpcName .. " is resting. Keep mowing and selling!"
			progress(nil, "Next job in " .. Client.Clock(rest))
			action.Visible = false; alert.Visible = false
		else
			bar.Frame.Visible = false; timer.Visible = false
			action.Visible = true; alert.Visible = true
			Ui.Paint(action, "Blue", if Client.Tracked() == contactId then "FOLLOWING TRAIL" else "SHOW ROUTE")
			objective.Visible = not compact
			action.Size = UDim2.new(1, -34, 0, buttonHeight())
			card.Size = UDim2.fromOffset(H.Tracker.X, if compact then H.TrackerHeader + 6 + buttonHeight() + 24 else H.Tracker.Y)
		end
	end
end
State.Changed:Connect(update)
Ui.MenuChanged:Connect(update)
task.spawn(function() while gui.Parent do update(); task.wait(0.5) end end)
