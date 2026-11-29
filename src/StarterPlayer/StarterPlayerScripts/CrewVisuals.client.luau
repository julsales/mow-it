--!strict
-- The local player's heroes in the world (all harvesting stays on the
-- server). Each equipped hero is a HeroModels chibi that walks after you
-- (or stands at its station), swings its arms and legs, and plays its
-- skill when the server says it used it (CrewSkill): dashes and slash
-- trails for Line skills, a jump and shockwave for Circle, spins and pops
-- for Burst, lightning for Chain, a dome for Dome, shadow helpers for
-- Summon. Other players' heroes show only the skill's effect on the ground.
-- Also: the burst when anyone cuts Golden or Rainbow grass (RareCut).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tuning = require(Shared.Config.Progression)
local Crew = require(Shared.Config.Crew)
local SignatureGear = require(Shared.Config.SignatureGear)
local Rules = require(Shared.ProgressionRules)
local HeroModels = require(Shared.HeroModels)
local C = require(Shared.Config.Interface).Colors
local Rarity = require(Shared.Config.Interface).Backpack.Rarity
local State = require(script.Parent:WaitForChild("ClientState"))
local Sound = require(script.Parent:WaitForChild("SoundManager"))

local player = Players.LocalPlayer
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local profile = State.Get()

type Hero = {
	Model: Model,
	Def: Crew.CrewDef,
	Parts: { { Part: BasePart, Rel: CFrame, Limb: string? } },
	Position: Vector3, -- feet
	Facing: Vector3,
	Busy: number, -- os.clock() until the skill animation owns the hero
	Grow: number, -- extra size while a skill makes it giant
	Spin: number,
	Swing: number, -- arm swing 0..1 (skills)
	Lift: number, -- studs above the ground (jumps)
	NapUntil: number,
	Walk: number, -- walk cycle phase
	Tag: BillboardGui,
	Avatar: boolean, -- an R15 player avatar (HeroRigService) instead of the chibi
	Tracks: { [string]: AnimationTrack },
	Shown: number, -- grow the avatar is scaled to now
	Scale: number,
	RootHeight: number,
}

-- Roblox's default R15 animations (player walk / idle / tool slash and emotes).
local ANIMATIONS = {
	Idle = "rbxassetid://507766388", Walk = "rbxassetid://507777826", Jump = "rbxassetid://507765000",
	Slash = "rbxassetid://522635514", Lunge = "rbxassetid://522638767", Cheer = "rbxassetid://507770677",
	Point = "rbxassetid://507770453",
}
-- Which animation a skill kind plays on an avatar.
local SKILL_ANIMATION = { Line = "Slash", Circle = "Jump", Burst = "Slash", Chain = "Point", Dome = "Cheer", Summon = "Cheer" }
local heroes: { [string]: Hero } = {}

local fxFolder = Instance.new("Folder")
fxFolder.Name = "CrewFx"; fxFolder.Parent = workspace

local function fx(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = material or Enum.Material.Neon
	if shape then p.Shape = shape end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = fxFolder
	return p
end

local function fade(p: BasePart, seconds: number, goal: { [string]: any }?)
	local props: { [string]: any } = goal or {}
	props.Transparency = 1
	TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
	Debris:AddItem(p, seconds + 0.1)
end

-- Particle bursts: grass clippings flying up, a soft dust puff, sparkles.
-- One emitter of each kind lives on a hidden anchor part; Emit() at a
-- position moves the anchor there first (bursts are short and sequential).
local anchor = fx(Vector3.one * 0.2, CFrame.new(), Color3.new(), Enum.Material.SmoothPlastic)
anchor.Transparency = 1
local function emitter(texture: string, settings: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Enabled = false
	for key, value in settings do (e :: any)[key] = value end
	e.Parent = anchor
	return e
end
local EMITTERS = {
	Clippings = emitter("rbxasset://textures/particles/sparkles_main.dds", {
		Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -40, 0), Size = NumberSequence.new(0.5, 0.2), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-300, 300), EmissionDirection = Enum.NormalId.Top, LightEmission = 0,
	}),
	Dust = emitter("rbxasset://textures/particles/smoke_main.dds", {
		Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(180, 30),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(230, 220, 190)), EmissionDirection = Enum.NormalId.Top,
	}),
	Sparkle = emitter("rbxassetid://6490035152", {
		Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 1), NumberSequenceKeypoint.new(1, 0) }),
		LightEmission = 1, Acceleration = Vector3.new(0, 4, 0), Rotation = NumberRange.new(0, 360),
	}),
}
local GRASS_BITS = ColorSequence.new(Color3.fromRGB(120, 200, 70), Color3.fromRGB(70, 150, 50))
local function burst(kind: string, position: Vector3, count: number, color: Color3?)
	local e = EMITTERS[kind]
	anchor.CFrame = CFrame.new(position + Vector3.new(0, 0.5, 0))
	if kind == "Clippings" then e.Color = GRASS_BITS elseif color then e.Color = ColorSequence.new(color) end
	e:Emit(count)
end

-- A soft ring on the ground that grows to `radius` and fades.
local function ring(position: Vector3, radius: number, color: Color3, seconds: number?)
	local disc = fx(Vector3.new(0.1, 1, 1), CFrame.new(position + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	disc.Transparency = 0.55
	fade(disc, seconds or 0.5, { Size = Vector3.new(0.1, radius * 2, radius * 2) })
end

-- A cut: clippings fly up where the grass falls, with a puff of dust and
-- a few sparkles in the hero's color.
local function slash(position: Vector3, _facing: Vector3, radius: number, color: Color3)
	burst("Clippings", position, math.clamp(math.floor(radius * 2), 4, 14))
	burst("Dust", position, 2)
	burst("Sparkle", position, 2, color)
end

local function bolt(from: Vector3, to: Vector3, color: Color3)
	burst("Sparkle", to, 4, color)
	local points = { from }
	for i = 1, 3 do
		table.insert(points, from:Lerp(to, i / 4) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2)
	end
	table.insert(points, to)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local piece = fx(Vector3.new(0.12, 0.12, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color)
		fade(piece, 0.3)
	end
end

local function glowOf(def: Crew.CrewDef): Color3
	return def.Look.Glow or def.Look.Accent
end

local function tag(def: Crew.CrewDef, entry, model: Model): BillboardGui
	local head = model:FindFirstChild("Head") :: BasePart
	local label = Instance.new("BillboardGui")
	label.Size = UDim2.fromOffset(160, 44); label.StudsOffset = Vector3.new(0, 1.6, 0)
	label.MaxDistance = 40; label.Adornee = head; label.Parent = head
	local text = Instance.new("TextLabel")
	text.Name = "Name"
	text.Size = UDim2.fromScale(1, 0.55); text.BackgroundTransparency = 1
	text.Text = def.DisplayName .. (if entry.Shiny then " ✦" else "") .. (if entry.Evolution > 0 then " ★" .. entry.Evolution else "")
	text.TextColor3 = Rarity[def.Rarity] or C.Cream; text.TextStrokeTransparency = 0
	text.TextStrokeColor3 = C.Ink; text.TextScaled = true
	text.Font = Enum.Font.FredokaOne; text.Parent = label
	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Position = UDim2.fromScale(0, 0.55); status.Size = UDim2.fromScale(1, 0.45); status.BackgroundTransparency = 1
	status.Text = ""; status.TextColor3 = C.Cream; status.TextStrokeTransparency = 0
	status.TextStrokeColor3 = C.Ink; status.TextScaled = true; status.Font = Enum.Font.FredokaOne; status.Parent = label
	return label
end

local function build(uid: string, entry, def: Crew.CrewDef, at: Vector3): Hero
	local model = HeroModels.Get(entry.Id, entry.Shiny, entry.Evolution) :: Model
	model.Name = "Crew_" .. uid
	local root = model.PrimaryPart :: BasePart
	local avatar = model:GetAttribute("Avatar") == true
	local parts = {}
	local tracks: { [string]: AnimationTrack } = {}
	if avatar then
		root.Anchored = true
		model.Parent = workspace
		local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		humanoid.EvaluateStateMachine = false
		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
		for name, id in ANIMATIONS do
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			local ok, track = pcall(function() return (animator :: Animator):LoadAnimation(animation) end)
			if ok then
				track.Looped = name == "Idle" or name == "Walk"
				track.Priority = if track.Looped then Enum.AnimationPriority.Movement else Enum.AnimationPriority.Action
				tracks[name] = track
			end
		end
		if tracks.Idle then tracks.Idle:Play() end
	else
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") then
				table.insert(parts, { Part = piece, Rel = root.CFrame:ToObjectSpace(piece.CFrame), Limb = piece:GetAttribute("Limb") :: string? })
			end
		end
		model.Parent = workspace
	end
	model:SetAttribute("Evolution", entry.Evolution)
	return { Model = model, Def = def, Parts = parts, Position = at, Facing = Vector3.new(0, 0, -1), Busy = 0, Grow = 0, Spin = 0,
		Swing = 0, Lift = 0, NapUntil = 0, Walk = 0, Tag = tag(def, entry, model), Avatar = avatar, Tracks = tracks, Shown = 0,
		Scale = (model:GetAttribute("Scale") :: number?) or 1, RootHeight = (model:GetAttribute("RootHeight") :: number?) or 0 }
end

-- Plays one of the avatar's animations (no-op on the chibi).
local function act(hero: Hero, name: string)
	local track = hero.Tracks[name]
	if track then track:Play(0.1) end
end

local rigs: Folder? = nil
local function refresh(data)
	profile = data
	local keep = {}
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, uid in data.EquippedCrew do
		keep[uid] = true
		local entry = data.Crew[uid]
		local def = entry and Rules.CrewDef(entry.Id)
		if not def then continue end
		local existing = heroes[uid]
		local avatarReady = rigs ~= nil and rigs:FindFirstChild(entry.Id) ~= nil
		if existing and existing.Model:GetAttribute("Evolution") == entry.Evolution and existing.Model:GetAttribute("HeroId") == entry.Id
			and (existing.Avatar or not avatarReady) then continue end
		if existing then existing.Model:Destroy() end
		local hero = build(uid, entry, def, if root then root.Position - Vector3.new(0, 3, 0) else Vector3.zero)
		heroes[uid] = hero
		-- A puff when a hero joins.
		ring(hero.Position, 4, glowOf(def), 0.6)
	end
	for uid, hero in heroes do
		if not keep[uid] then hero.Model:Destroy(); heroes[uid] = nil end
	end
end
State.Changed:Connect(refresh)
if profile then refresh(profile) end
-- The avatars arrive a little after joining: swap the chibis for them.
task.spawn(function()
	rigs = game:GetService("ReplicatedStorage"):WaitForChild("HeroRigs", 60) :: Folder?
	if rigs then
		rigs.ChildAdded:Connect(function() if profile then refresh(profile) end end)
		if profile then refresh(profile) end
	end
end)

-- Puts every part of a hero where its pose says.
local function pose(hero: Hero, t: number, moving: boolean)
	if hero.Avatar then
		local napping = os.clock() < hero.NapUntil
		if math.abs(hero.Grow - hero.Shown) > 0.02 then
			hero.Model:ScaleTo(hero.Scale * (1 + hero.Grow))
			hero.Shown = hero.Grow
		end
		local base = CFrame.lookAt(hero.Position, hero.Position + hero.Facing)
			* CFrame.new(0, hero.Lift + hero.RootHeight * (1 + hero.Grow), 0) * CFrame.Angles(0, hero.Spin, 0)
		if napping then base *= CFrame.new(0, -hero.RootHeight + 0.6, 0) * CFrame.Angles(math.rad(-85), 0, 0) end
		hero.Model:PivotTo(base)
		local walk, idle = hero.Tracks.Walk, hero.Tracks.Idle
		if walk and idle then
			if moving and not walk.IsPlaying then walk:Play(0.2); idle:Stop(0.2)
			elseif not moving and walk.IsPlaying then walk:Stop(0.2); idle:Play(0.2) end
		end
		hero.Tag.Status.Text = if napping then "Zzz..." else ""
		return
	end
	local scale = (hero.Model:GetAttribute("Scale") :: number) or 1
	local grow = 1 + hero.Grow
	local bob = if moving then math.abs(math.sin(hero.Walk)) * 0.25 else math.sin(t * 2) * 0.05
	local base = CFrame.lookAt(hero.Position, hero.Position + hero.Facing)
		* CFrame.new(0, hero.Lift + bob, 0) * CFrame.Angles(0, hero.Spin, 0)
	local napping = os.clock() < hero.NapUntil
	if napping then base *= CFrame.new(0, 0.4, 0) * CFrame.Angles(math.rad(-80), 0, 0) end
	local swing = if moving then math.sin(hero.Walk) * 0.6 else 0
	for _, item in hero.Parts do
		local rel = item.Rel
		local limb = item.Limb
		if limb then
			local pivot = HeroModels.Pivots[limb] * scale
			local angle = 0
			if limb == "LegL" then angle = swing elseif limb == "LegR" then angle = -swing
			elseif limb == "ArmL" then angle = -swing * 0.8
			elseif limb == "ArmR" then angle = swing * 0.8 - hero.Swing * 2.2 end
			rel = CFrame.new(pivot) * CFrame.Angles(angle, 0, 0) * CFrame.new(-pivot) * rel
		end
		item.Part.CFrame = base * CFrame.new(rel.Position * grow) * rel.Rotation
		if grow ~= 1 and not item.Part:GetAttribute("Size0") then item.Part:SetAttribute("Size0", item.Part.Size) end
		local size0 = item.Part:GetAttribute("Size0") :: Vector3?
		if size0 then item.Part.Size = size0 * grow end
	end
	hero.Tag.Status.Text = if napping then "Zzz..." else ""
end

-- Tweens a number field of the hero (Grow, Lift, Swing, Spin).
local function animate(hero: Hero, field: string, to: number, seconds: number, style: Enum.EasingStyle?)
	local value = Instance.new("NumberValue")
	value.Value = (hero :: any)[field]
	value.Changed:Connect(function(v) (hero :: any)[field] = v end)
	local tween = TweenService:Create(value, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = to })
	tween:Play()
	tween.Completed:Connect(function() value:Destroy() end)
end

-- One skill, on a hero model (own heroes) or just as ground effects.
local function playSkill(hero: Hero?, def: Crew.CrewDef?, kind: string, positions: { Vector3 }, radii: { number }, origin: Vector3, color: Color3)
	local first, last = positions[1], positions[#positions]
	if hero and SKILL_ANIMATION[kind] then act(hero, SKILL_ANIMATION[kind]) end
	local facing = if first and last and (last - origin).Magnitude > 0.1 then ((last - origin) * Vector3.new(1, 0, 1)).Unit else Vector3.new(0, 0, -1)
	if kind == "Line" then
		Sound.Play("SkillWhoosh")
		if hero and last then
			hero.Busy = os.clock() + 0.7
			hero.Facing = facing
			animate(hero, "Swing", 1, 0.12)
			task.delay(0.25, function() animate(hero, "Swing", 0, 0.3) end)
			local home = hero.Position
			local dash = Instance.new("Vector3Value"); dash.Value = home
			dash.Changed:Connect(function(v) hero.Position = v end)
			TweenService:Create(dash, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = Vector3.new(last.X, home.Y, last.Z) }):Play()
			Debris:AddItem(dash, 1)
		end
		for index, position in positions do
			task.delay(index * 0.03, function() slash(position, facing, radii[index] or 4, color) end)
		end
	elseif kind == "Circle" or kind == "Dome" then
		local radius = radii[1] or 8
		if kind == "Dome" then
			local dome = fx(Vector3.one * radius * 2, CFrame.new(first or origin), color, Enum.Material.ForceField, Enum.PartType.Ball)
			dome.Transparency = 0.3
			fade(dome, 2.2)
			ring(first or origin, radius, color, 0.8)
			return
		end
		if hero then
			hero.Busy = os.clock() + 1.1
			local big = (def and def.Skill.Power or 2) >= 3
			animate(hero, "Lift", 5, 0.35, Enum.EasingStyle.Quad)
			if big then animate(hero, "Grow", 0.8, 0.35) end
			task.delay(0.4, function()
				animate(hero, "Lift", 0, 0.15, Enum.EasingStyle.Quad)
				task.delay(0.15, function()
					Sound.Play("SkillBoom")
					ring(first or origin, radius, color, 0.6)
					-- Clippings fly up all round the shockwave.
					local center = first or origin
					for step = 0, 7 do
						local angle = step * math.pi / 4
						slash(center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.7, Vector3.zAxis, 4, color)
					end
					burst("Dust", center, 4)
					if big then task.delay(0.4, function() animate(hero, "Grow", 0, 0.3) end) end
				end)
			end)
		else
			ring(first or origin, radius, color, 0.6)
		end
		if def and def.Skill.Nap and hero then hero.NapUntil = os.clock() + def.Skill.Nap end
	elseif kind == "Burst" then
		Sound.Play("SkillWhoosh")
		if hero then
			hero.Busy = os.clock() + 0.6
			hero.Spin = 0
			animate(hero, "Spin", math.pi * 4, 0.5)
			task.delay(0.55, function() hero.Spin = 0 end)
		end
		for index, position in positions do
			task.delay(0.08 * index, function()
				slash(position, Vector3.zAxis, radii[index] or 4, color)
			end)
		end
	elseif kind == "Chain" then
		Sound.Play("SkillWhoosh")
		local from = (if hero then hero.Position else origin) + Vector3.new(0, 2, 0)
		if hero then animate(hero, "Swing", 1, 0.1); task.delay(0.3, function() animate(hero, "Swing", 0, 0.2) end) end
		for index, position in positions do
			task.delay(index * 0.06, function()
				bolt(from, position + Vector3.new(0, 0.6, 0), color)
				ring(position, radii[index] or 4, color, 0.3)
				from = position + Vector3.new(0, 0.6, 0)
			end)
		end
	elseif kind == "Summon" then
		-- Shadow helpers: dark see-through copies of the hero that mow and fade.
		for index, position in positions do
			local shadow = def and HeroModels.Get(def.Id) or nil
			if shadow then
				for _, piece in shadow:GetDescendants() do
					if piece:IsA("BasePart") then
						piece.Anchored = true; piece.CanCollide = false; piece.CanQuery = false
						if piece.Transparency < 1 then piece.Color = Color3.fromRGB(40, 30, 60); piece.Material = Enum.Material.SmoothPlastic; piece.Transparency = 0.35 end
					elseif piece:IsA("Decal") or piece:IsA("ParticleEmitter") or piece:IsA("Script") or piece:IsA("LocalScript") then
						piece:Destroy()
					end
				end
				shadow:ScaleTo(0.6)
				shadow:PivotTo(CFrame.new(position + Vector3.new(0, ((shadow:GetAttribute("RootHeight") :: number?) or 2) * 0.6, 0)))
				shadow.Parent = fxFolder
				task.delay(1.5, function()
					for _, piece in shadow:GetDescendants() do
						if piece:IsA("BasePart") and piece.Transparency < 1 then fade(piece, 0.4) end
					end
					Debris:AddItem(shadow, 0.6)
				end)
			end
			burst("Dust", position, 3)
			slash(position, Vector3.zAxis, radii[index] or 4, color)
		end
	end
end

;(remotes:WaitForChild("CrewSkill") :: RemoteEvent).OnClientEvent:Connect(function(owner: Player, uid: string, kind: string, positions: { Vector3 }, radii: { number })
	local character = owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local origin = if root then root.Position - Vector3.new(0, 3, 0) else (positions[1] or Vector3.zero)
	if uid == "gear" then
		local gear = SignatureGear.ById[(owner == player and profile and profile.EquippedToolId) or ""]
		playSkill(nil, nil, kind, positions, radii, origin, if gear then gear.Accent else C.Gold)
		return
	end
	local hero = if owner == player then heroes[uid] else nil
	local def = hero and hero.Def
	if not def and owner == player and profile and profile.Crew[uid] then def = Crew.ById[profile.Crew[uid].Id] end
	playSkill(hero, def, kind, positions, radii, if hero then hero.Position else origin, if def then glowOf(def) else C.Gold)
end)

-- Golden / Rainbow grass cut: a burst of color everybody nearby sees.
;(remotes:WaitForChild("RareCut") :: RemoteEvent).OnClientEvent:Connect(function(owner: Player, typeId: string, position: Vector3)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - position).Magnitude > 150 then return end
	local colors = if typeId == "rainbow"
		then { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 220, 90), Color3.fromRGB(80, 160, 255), Color3.fromRGB(190, 110, 255) }
		else { Color3.fromRGB(255, 214, 70), Color3.fromRGB(255, 240, 160) }
	for index, color in colors do
		task.delay(index * 0.06, function() ring(position, 3 + index * 1.5, color, 0.7) end)
	end
	for _, color in colors do burst("Sparkle", position, 6, color) end
	if owner == player then Sound.Play("RareCut") end
end)

-- Follow / station movement and the walk cycle.
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
RunService.Heartbeat:Connect(function(dt)
	if not profile then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local ignore: { Instance } = { character :: Instance, fxFolder }
	for _, hero in heroes do table.insert(ignore, hero.Model) end
	params.FilterDescendantsInstances = ignore
	local t = os.clock()
	for index, uid in profile.EquippedCrew do
		local entry = profile.Crew[uid]
		local hero = heroes[uid]
		if not entry or not hero then continue end
		-- Beside the player, left and right in turn (never between the camera
		-- and the player).
		local side, rank = if index % 2 == 1 then -1 else 1, math.ceil(index / 2)
		local target = root.CFrame:PointToWorldSpace(Vector3.new(side * (Tuning.CrewFollowSpacing * 0.7 + rank * 1.5), 0, -0.5 * rank))
		if entry.Mode == "Station" and entry.Position then target = Vector3.new(table.unpack(entry.Position)) end
		local hit = workspace:Raycast(target + Vector3.new(0, 8, 0), Vector3.new(0, -50, 0), params)
		if hit then target = hit.Position end
		local moving = false
		if t >= hero.Busy and t >= hero.NapUntil then
			local offset = (target - hero.Position) * Vector3.new(1, 0, 1)
			if offset.Magnitude > 30 then
				hero.Position = target
			elseif offset.Magnitude > 0.6 then
				local speed = math.max(16, offset.Magnitude * 3)
				hero.Position += offset.Unit * math.min(offset.Magnitude, speed * dt)
				hero.Facing = offset.Unit
				moving = true
			elseif entry.Mode ~= "Station" then
				local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
				if look.Magnitude > 0.01 then hero.Facing = hero.Facing:Lerp(look.Unit, math.min(1, dt * 5)).Unit end
			end
			hero.Position = Vector3.new(hero.Position.X, target.Y, hero.Position.Z)
		end
		hero.Walk += dt * (if moving then 12 else 0)
		pose(hero, t, moving)
	end
end)
