--!strict
-- Quests page (UI v4). One card per neighbor in three states:
-- new contact (Show route), known contact (Accept job, rewards) and the
-- running job (progress, time left). A red "!" marks a job you can take.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config.Quests)
local Contracts = require(Shared.Config.Contracts)
local Zones = require(Shared.Config.Zones)
local Format = require(Shared.Format)
local Client = require(script.Parent:WaitForChild("QuestClient"))
local Ui = require(script.Parent:WaitForChild("UiKit"))
local T, Images = Ui.Theme, Ui.Images
local Journal = {}
local CARD_HEIGHT = 276
local CARD_MIN_WIDTH = 290

local function line(parent: Instance, value: string, y: number, size: number?, color: Color3?): TextLabel
	local label = Ui.Heading(parent, value, size or 16, color)
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Position = UDim2.fromOffset(20, y); label.Size = UDim2.new(1, -40, 0, 44)
	return label
end

local function reward(parent: Instance, image: string, value: string, color: Color3, x: number)
	local icon = Ui.Icon(parent, image, 40)
	icon.Position = UDim2.fromOffset(x, 150)
	local label = Ui.Heading(parent, value, 23, color)
	label.Position = UDim2.fromOffset(x + 48, 150); label.Size = UDim2.fromOffset(110, 40)
end

local function timeLeft(seconds: number): string
	return if seconds > 0 then Client.Clock(seconds) .. " left" else "Late · reduced reward"
end

function Journal.Render(parent: Instance, profile, send, leave)
	local grid = Instance.new("Frame")
	grid.Name = "Contacts"; grid.BackgroundTransparency = 1
	grid.LayoutOrder = 1; grid.Size = UDim2.new(1, -4, 0, CARD_HEIGHT)
	grid.Parent = parent
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.CellPadding = UDim2.fromOffset(16, 16)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = grid
	local job = Client.Job()
	local active = job.Id
	local rest = Client.Cooldown()
	local count = 0
	for index, contact in Config.List do
		if not Client.Eligible(contact.Id) then continue end
		count += 1
		local def = Contracts.Bands[index]
		local known = profile.KnownQuestContacts[contact.Id] == true
		local running = active == contact.Id
		local zone = Zones.ById[contact.ZoneId].DisplayName
		local card = Ui.Surface(grid, T.Card, T.QuestStroke, T.Radius.Large - 4)
		card.Name = contact.Id; card.LayoutOrder = index
		local icon = Ui.Icon(card, Images.Quests, 62)
		icon.Position = UDim2.fromOffset(14, 10)
		local title = Ui.Heading(card, if running then def.DisplayName elseif known then contact.NpcName else "Meet " .. contact.NpcName, 21)
		title.Position = UDim2.fromOffset(88, 22); title.Size = UDim2.new(1, -136, 0, 36)
		Ui.FitText(title, 14, 21)
		if not running and active == "" and rest == 0 then
			local alert = Ui.AlertBadge(card)
			alert.AnchorPoint = Vector2.new(1, 0); alert.Position = UDim2.new(1, 9, 0, -9)
		end
		local goal = "Mow " .. Format.Number(def.GrassTarget) .. " grass in " .. zone .. "."
		if running then
			line(card, goal, 84)
			local target = if job.Target > 0 then job.Target else def.GrassTarget
			local bar = Ui.ProgressBar(card, UDim2.new(1, -40, 0, 18))
			bar.Frame.Position = UDim2.fromOffset(20, 120); bar.Set(job.Progress / math.max(1, target), false)
			line(card, Format.Number(job.Progress) .. " / " .. Format.Number(target) .. " grass", 150, 19)
			local timer = line(card, "", 182, 17)
			timer:SetAttribute("CountdownEndsAt", job.EndsAt)
			timer.Text = timeLeft(math.ceil(job.EndsAt - workspace:GetServerTimeNow()))
		elseif known then
			-- Name and deadline on one line, so nothing sits under the button.
			line(card, def.DisplayName .. " · " .. math.ceil(def.DeadlineSeconds / 60) .. " min", 78, 16, T.TextMuted)
			line(card, goal, 102)
			reward(card, Images.Coin, Format.Number(Contracts.Coins(def)), T.Coins, 20)
			reward(card, Images.Clover, Format.Number(def.Clovers), T.Clovers, 170)
		else
			line(card, "Follow the trail to " .. contact.NpcName .. " in " .. zone .. ".", 84)
			line(card, "Talk to your neighbor to discover their local job.", 136, 16, T.TextMuted)
		end
		local accepting = known and not running and active == "" and rest == 0 and Client.Near(contact.Id)
		local action = Ui.Button(card, if accepting then "Accept" else "Talk", if accepting then "ACCEPT JOB" else "SHOW ROUTE", function()
			if accepting then send("Contract", contact.Id); Client.Clear(); leave()
			else Client.Focus(contact.Id); leave() end
		end, "Blue")
		action.AnchorPoint = Vector2.new(0, 1)
		action.Position = UDim2.new(0, 20, 1, -18); action.Size = UDim2.new(1, -40, 0, 48)
		if known and not running and rest > 0 then
			Ui.Paint(action, "Disabled", "NEXT JOB IN " .. Client.Clock(rest))
			action:SetAttribute("CooldownEndsAt", job.ReadyAt)
		end
		if running then
			-- The running job keeps its green "In progress" state; the host
			-- can still drop it from the small button beside it.
			Ui.Paint(action, "Progress", "IN PROGRESS", false)
			do
				action.Size = UDim2.new(1, -150, 0, 48)
				local abandon = Ui.Button(card, "Abandon", "ABANDON", function() send("AbandonContract") end, "Close")
				abandon.AnchorPoint = Vector2.new(1, 1)
				abandon.Position = UDim2.new(1, -20, 1, -18); abandon.Size = UDim2.fromOffset(102, 48)
			end
		end
	end
	local function arrange()
		-- As many cards per row as fit, at most three; they share the width.
		local columns = math.clamp(math.floor(Ui.LocalWidth(grid) / CARD_MIN_WIDTH), 1, 3)
		layout.CellSize = UDim2.new(1 / columns, -16 * (columns - 1) / columns, 0, CARD_HEIGHT)
		local rows = math.max(1, math.ceil(count / columns))
		grid.Size = UDim2.new(1, -4, 0, rows * CARD_HEIGHT + (rows - 1) * 16)
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()
	if count == 0 then
		grid:Destroy()
		local empty = Ui.Heading(parent, "Your neighbors have work for you. Return to your land to meet them.", 18)
		empty.Name = "Empty"; empty.LayoutOrder = 1
		empty.Size = UDim2.new(1, -4, 0, 80)
	end
end

-- Ticks the countdowns. Returns true once a neighbor's rest is over, so
-- the page is drawn again with ACCEPT JOB.
function Journal.UpdateTimers(parent: Instance): boolean
	local expired = false
	for _, child in parent:GetDescendants() do
		local deadline = child:GetAttribute("CountdownEndsAt")
		local ready = child:GetAttribute("CooldownEndsAt")
		if child:IsA("TextLabel") and type(deadline) == "number" then
			child.Text = timeLeft(math.ceil(deadline - workspace:GetServerTimeNow()))
		elseif child:IsA("TextButton") and type(ready) == "number" then
			local left = math.ceil(ready - workspace:GetServerTimeNow())
			expired = expired or left <= 0
			child.Text = "NEXT JOB IN " .. Client.Clock(math.max(0, left))
		end
	end
	return expired
end

return Journal
