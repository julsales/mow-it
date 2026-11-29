--!strict
-- Presentation state only. Discovery/acceptance/rewards are server-owned.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Quests = require(Shared.Config.Quests)
local World = require(Shared.QuestWorld)
local Rules = require(Shared.ProgressionRules)
local State = require(script.Parent:WaitForChild("ClientState"))
local Land = require(script.Parent:WaitForChild("LandState"))
local Guide = require(script.Parent:WaitForChild("WorldGuide"))
local Ui = require(script.Parent:WaitForChild("UiKit"))
local Client = {}
local event = Instance.new("BindableEvent")
Client.Offered = event.Event
local focus: string? = nil
local autoStarted = false
local marker: BillboardGui? = nil
local markerRoot: BasePart? = nil
function Client.Eligible(id: string): boolean
	local def = Quests.ById[id]
	local profile = State.Get()
	return def ~= nil and profile ~= nil and profile.UnlockedZoneIds[def.ZoneId] == true and Land.IsUnlocked(def.ZoneId)
end
function Client.Contact(): string?
	if focus and Client.Eligible(focus) then return focus end
	for _, def in Quests.List do if Client.Eligible(def.Id) then return def.Id end end
	return nil
end
export type Job = { Id: string, Progress: number, Target: number, EndsAt: number, ReadyAt: number }

-- This player's own job (ContractService publishes it on the Player).
-- Id is "" when no job is running.
function Client.Job(): Job
	local player = Players.LocalPlayer
	return {
		Id = player:GetAttribute("ContractId") or "",
		Progress = player:GetAttribute("ContractProgress") or 0,
		Target = player:GetAttribute("ContractTarget") or 0,
		EndsAt = player:GetAttribute("ContractEndsAt") or 0,
		ReadyAt = player:GetAttribute("ContractReadyAt") or 0,
	}
end

-- Seconds until the next job can be taken (0 = now).
function Client.Cooldown(): number
	return math.max(0, math.ceil(Client.Job().ReadyAt - workspace:GetServerTimeNow()))
end

-- "m:ss", for job timers and cooldowns.
function Client.Clock(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- The tutorial has reached the neighbors (its job step, or it is over).
function Client.Unlocked(): boolean
	local profile = State.Get()
	local step = profile and Rules.TutorialStep(profile)
	return profile ~= nil and (not step or step.Contact == true)
end

-- A job can be taken now: none running, not resting, a neighbor to visit.
function Client.Available(): boolean
	return Client.Unlocked() and Client.Job().Id == "" and Client.Cooldown() == 0 and Client.Contact() ~= nil
end
function Client.Near(id: string): boolean
	local npc = World.Find(id)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and npc ~= nil and (root.Position - npc.Position).Magnitude <= Quests.TalkDistance
end
function Client.Focus(id: string)
	if Client.Eligible(id) then focus = id end
end
function Client.Clear() focus = nil; Guide.Clear("Quest") end
function Client.Tracked(): string? return focus end
(Shared.Parent:WaitForChild("Remotes"):WaitForChild("QuestOffer") :: RemoteEvent).OnClientEvent:Connect(function(id)
	if not Quests.ById[id] then return end
	Client.Clear()
	event:Fire(id)
end)
task.spawn(function()
	while true do
		task.wait(Quests.ScanSeconds)
		local profile = State.Get()
		-- The trail to the first neighbor starts on its tutorial step (or
		-- right away for players past the tutorial), not before the first
		-- cut and sale.
		if profile and not autoStarted and Client.Unlocked() then
			for _, def in Quests.List do
				if Client.Eligible(def.Id) then
					autoStarted = true
					if not profile.KnownQuestContacts[def.Id] then focus = def.Id; break end
				end
			end
		end
		if focus and (not Client.Eligible(focus) or Client.Job().Id ~= "") then Client.Clear() end
		local npc, pad = World.Find(focus or "")
		if focus and pad and npc then Guide.Set("Quest", pad, 10, true) else Guide.Clear("Quest") end
		if markerRoot ~= npc then
			if marker then marker:Destroy(); marker = nil end
			markerRoot = npc
			if npc and focus then
				marker = Instance.new("BillboardGui")
				marker.Name = "QuestDestination"
				marker.Size = UDim2.fromOffset(150, 76)
				marker.StudsOffsetWorldSpace = Vector3.new(0, 6.5, 0)
				marker.AlwaysOnTop = true
				marker.MaxDistance = Quests.MarkerDistance
				marker.Adornee = npc
				local alert = Ui.AlertBadge(marker)
				alert.AnchorPoint = Vector2.new(0.5, 0)
				alert.Position = UDim2.new(0.5, 0, 0, -4)
				local label = Ui.OutlinedText(marker, Quests.ById[focus].NpcName, 15)
				label.AutomaticSize = Enum.AutomaticSize.None
				label.Position = UDim2.fromOffset(0, 42); label.Size = UDim2.new(1, 0, 0, 28)
				marker.Parent = Players.LocalPlayer.PlayerGui
			end
		end
	end
end)
return Client
