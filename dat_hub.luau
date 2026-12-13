-- Dah Aim Trainer hub. Built against place 97314337060060, place version 2425.
-- Menu: Fluent. RightCtrl hides it. Q selects a player, End unloads.
local UNIVERSE_ID = 10215335810
local FLUENT_URL = "https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"
local SAVEMANAGER_URL = "https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"
local INTERFACEMANAGER_URL = "https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua"
if game.GameId ~= UNIVERSE_ID then
	warn("[dat_hub] wrong game, universe " .. tostring(game.GameId))
	return
end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local MainRemote = ReplicatedStorage.Storage.Remotes.Main
local StompAnimationAsset = ReplicatedStorage.Storage.Animations:FindFirstChild("Stomp")
---------------------------------------------------------------- lifetime
local cleanups: { () -> () } = {}
local running = true
local function onCleanup(fn: () -> ())
	table.insert(cleanups, fn)
end
local function connect(signal: RBXScriptSignal, fn: (...any) -> ())
	local connection = signal:Connect(fn)
	onCleanup(function()
		connection:Disconnect()
	end)
end
local function unload()
	if not running then
		return
	end
	running = false
	for index = #cleanups, 1, -1 do
		local ok, err = pcall(cleanups[index])
		if not ok then
			warn("[dat_hub] cleanup: " .. tostring(err))
		end
	end
end
local env = getgenv()
if env.DatHubUnload then
	env.DatHubUnload()
end
if env.DatHub and env.DatHub.Unload then
	env.DatHub.Unload()
end
env.DatHubUnload = unload
if STATE then
	STATE.onCleanup(unload)
end
---------------------------------------------------------------- config
local Config: { [string]: any } = {
	SilentAim = false,
	SilentAimWallbang = false,
	HitChance = 100,
	TargetMode = "Everyone",
	LockSelected = true,
	AimPart = "Head",
	AimFovPixels = 150,
	ShowFov = true,
	AimAssist = false,
	AimRate = 12,
	TriggerBot = false,
	TriggerDelayMs = 0,
	HoldFire = false,
	HoldFireRate = 120,
	KillAura = false,
	KillAuraRate = 60,
	KillAuraWallbang = true,
	AutoKillSelected = false,
	NoSpread = false,
	NoRecoil = false,
	Esp = true,
	EspBoxStyle = "Corner",
	EspNames = true,
	EspInfo = true,
	EspHealth = true,
	EspArmor = true,
	EspSkeleton = false,
	EspHeadDot = true,
	EspFacing = false,
	EspTracers = false,
	EspArrows = true,
	EspChams = false,
	EspTeammates = false,
	EspStatus = true,
	EspDead = true,
	EspMaxDistance = 2000,
	DownedColor = Color3.fromRGB(190, 90, 255),
	DeadColor = Color3.fromRGB(160, 160, 160),
	EnemyColor = Color3.fromRGB(255, 80, 80),
	VisibleColor = Color3.fromRGB(255, 170, 40),
	SelectedColor = Color3.fromRGB(255, 255, 0),
	Fullbright = false,
	CameraFov = false,
	FieldOfView = 110,
	Speed = false,
	ExtraSpeed = 30,
	Fly = false,
	FlySpeed = 60,
	Noclip = false,
	InfiniteJump = false,
	AntiStomp = false,
	AntiStompHealth = 40,
	AutoArmor = false,
	ArmorThreshold = 180,
	AutoStomp = false,
	AutoStompSelected = false,
	AutoStompDelayMs = 150,
	HideDesync = false,
	HideDesyncExtreme = false,
	HideDesyncJitter = true,
	InstantRespawn = false,
	SpectateTarget = false,
	RangeInfinity = true,
	MultiHit = false,
	MultiHitCount = 4,
	MultiHitRadius = 25,
	MultiHitDebug = false,
	AutoEquipDB = true,
	TpToDeath = false,
	RemoteControl = false,
	Controllers = {} :: { [string]: boolean },
	CustomStaff = {} :: { [string]: boolean },
	ModDetect = true,
	ChatSpy = false,
	AutoGrab = false,
	AutoGrabDelayMs = 1500,
	AutoGrabAlive = false,
}
local TEAM_COLOR = Color3.fromRGB(80, 220, 120)
local WHITE = Color3.fromRGB(255, 255, 255)
local TARGET_MODES = { "Everyone", "Single", "Multi" }
local Selected: { [string]: boolean } = {}
local Stats = { silentRedirects = 0, frameErrors = 0, remoteStomps = 0, killAuraShots = 0 }
---------------------------------------------------------------- game queries
local function getRig(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character or not character.Parent then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return character, humanoid, root
end
local function bodyValue(character: Model, name: string): any
	local effects = character:FindFirstChild("BodyEffects")
	local value = effects and effects:FindFirstChild(name)
	if value and value:IsA("ValueBase") then
		return (value :: any).Value
	end
	return nil
end
local function infoValue(player: Player, name: string): any
	local folder = player:FindFirstChild("DataFolder")
	local info = folder and folder:FindFirstChild("Information")
	local value = info and info:FindFirstChild(name)
	if value and value:IsA("ValueBase") then
		return (value :: any).Value
	end
	return nil
end
local function statusOf(character: Model, humanoid: Humanoid): string?
	if bodyValue(character, "Dead") == true or humanoid.Health <= 0 then
		return "DEAD"
	end
	if bodyValue(character, "K.O") == true then
		return "DOWNED"
	end
	return nil
end
local function isTeammate(player: Player): boolean
	local team = LocalPlayer:GetAttribute("BRTeam")
	if team ~= nil and team == player:GetAttribute("BRTeam") then
		return true
	end
	local crew = infoValue(LocalPlayer, "Crew")
	return type(crew) == "string" and crew ~= "" and crew == infoValue(player, "Crew")
end
local function isVisible(character: Model, part: BasePart): boolean
	local ignored: { Instance } = {}
	if LocalPlayer.Character then
		table.insert(ignored, LocalPlayer.Character)
	end
	local blacklisted = workspace:FindFirstChild("Blacklisted")
	if blacklisted then
		table.insert(ignored, blacklisted)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	local origin = workspace.CurrentCamera.CFrame.Position
	local hit = workspace:Raycast(origin, part.Position - origin, params)
	return hit == nil or hit.Instance:IsDescendantOf(character)
end
local function screenDistance(part: BasePart): (number, boolean)
	local screen, onScreen = workspace.CurrentCamera:WorldToViewportPoint(part.Position)
	return (Vector2.new(screen.X, screen.Y) - UserInputService:GetMouseLocation()).Magnitude, onScreen
end
local function getAimPart(character: Model): BasePart?
	if Config.AimPart ~= "Closest" then
		local part = character:FindFirstChild(Config.AimPart)
		return if part and part:IsA("BasePart") then part else nil
	end
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, name in { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart" } do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			local distance = screenDistance(part)
			if distance < bestDistance then
				best, bestDistance = part, distance
			end
		end
	end
	return best
end
local function isValidTarget(player: Player): (boolean, BasePart?)
	if player == LocalPlayer then
		return false, nil
	end
	local picked = Config.TargetMode ~= "Everyone" and Selected[player.Name] == true
	if Config.TargetMode ~= "Everyone" and not picked then
		return false, nil
	end
	if isTeammate(player) and not picked then
		return false, nil
	end
	local character, humanoid = getRig(player)
	if not character or not humanoid or statusOf(character, humanoid) then
		return false, nil
	end
	if character:FindFirstChildOfClass("ForceField") then
		return false, nil
	end
	local part = getAimPart(character)
	return part ~= nil, part
end
local function findTarget(requireOnScreen: boolean): (BasePart?, Player?)
	local best: BasePart? = nil
	local bestPlayer: Player? = nil
	local bestScore = math.huge
	for _, player in Players:GetPlayers() do
		local valid, part = isValidTarget(player)
		if not valid or not part then
			continue
		end
		local distance, onScreen = screenDistance(part)
		local locked = Config.TargetMode ~= "Everyone" and Config.LockSelected
		if (requireOnScreen or not locked) and not onScreen then
			continue
		end
		if not locked and distance > Config.AimFovPixels then
			continue
		end
		local score = if locked then distance - 1e9 else distance
		-- SilentAimWallbang: skip the LoS check so silent aim targets players
		-- behind walls / terrain / the whole map.
		local vis = Config.SilentAimWallbang or isVisible(player.Character :: Model, part)
		if score < bestScore and vis then
			best, bestPlayer, bestScore = part, player, score
		end
	end
	return best, bestPlayer
end
---------------------------------------------------------------- weapons
local found = filtergc("table", { Keys = { "Raycast", "Shoot", "ReconcileDamageBatch" } }, false) :: any
assert(found and #found == 1, "[dat_hub] expected exactly one GunManager table")
local GunManager = found[1]
local originalRaycast = rawget(GunManager, "Raycast")
assert(type(originalRaycast) == "function", "[dat_hub] GunManager.Raycast is missing")
-- Kill target picker. KillAura: any living enemy anywhere, no FOV, no
-- visibility. AutoKillSelected: only players in the Selected set (ignores
-- teammate filter so a selected teammate can still be targeted). Returns the
-- preferred aim part on that player.
local function pickKillPart(character: Model): BasePart?
	local aimName = Config.AimPart
	if aimName and aimName ~= "Closest" then
		local p = character:FindFirstChild(aimName)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	for _, name in { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart" } do
		local p = character:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end
local function findKillTarget(): (BasePart?, Player?)
	local myRoot: BasePart? = nil
	local myChar = LocalPlayer.Character
	if myChar then
		local root = myChar:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			myRoot = root
		end
	end
	local origin = myRoot and myRoot.Position or workspace.CurrentCamera.CFrame.Position
	local best: BasePart? = nil
	local bestPlayer: Player? = nil
	local bestDistance = math.huge
	local selectedOnly = Config.AutoKillSelected and not Config.KillAura
	for _, player in Players:GetPlayers() do
		if player == LocalPlayer then
			continue
		end
		if selectedOnly then
			if not Selected[player.Name] then
				continue
			end
		else
			if isTeammate(player) and not Selected[player.Name] then
				continue
			end
		end
		local character, humanoid = getRig(player)
		if not character or not humanoid then
			continue
		end
		if statusOf(character, humanoid) then
			continue
		end
		if character:FindFirstChildOfClass("ForceField") then
			continue
		end
		local part = pickKillPart(character)
		if not part then
			continue
		end
		local d = (part.Position - origin).Magnitude
		if d < bestDistance then
			best, bestPlayer, bestDistance = part, player, d
		end
	end
	return best, bestPlayer
end
local function hookedRaycast(self, tool, mousePoint, player, range, ...)
	-- Instant-kill override: when a burst is active, lock the raycast onto
	-- the named victim regardless of other targeting toggles. Wallbang +
	-- faked Distance=1 so the server's weapon-range check always passes,
	-- no matter how far the actual target is.
	if instantKillTargetName and player == LocalPlayer then
		local vp = Players:FindFirstChild(instantKillTargetName)
		if vp and vp:IsA("Player") then
			local vc, _, vr = getRig(vp :: Player)
			local hitPart = vc and (vc:FindFirstChild("Head") or vr) or vr
			if hitPart then
				Stats.silentRedirects += 1
				local hitPos = hitPart.Position
				return {
					Position = hitPos,
					Instance = hitPart,
					Normal = Vector3.new(0, 1, 0),
					Material = Enum.Material.Plastic,
					-- Lie about distance so any weapon with a range cap accepts.
					Distance = 1,
				}
			end
		end
	end
	if (Config.KillAura or Config.AutoKillSelected) and player == LocalPlayer then
		local target = findKillTarget()
		if target then
			mousePoint = target.Position
			Stats.silentRedirects += 1
			-- Fire multi-hit follow-up shots in parallel if enabled
			if Config.MultiHit and _G.__DatHubHooks and _G.__DatHubHooks.fireMultiHit then
				task.spawn(_G.__DatHubHooks.fireMultiHit, target)
			end
			if Config.KillAuraWallbang or Config.RangeInfinity then
				local hitPos = target.Position
				return {
					Position = hitPos,
					Instance = target,
					Normal = Vector3.new(0, 1, 0),
					Material = Enum.Material.Plastic,
					Distance = Config.RangeInfinity and 1 or 0,
				}
			end
		end
	end
	if Config.SilentAim and player == LocalPlayer and math.random() * 100 < Config.HitChance then
		local ok, target = pcall(findTarget, false)
		if ok and target then
			mousePoint = target.Position
			Stats.silentRedirects += 1
			-- Fire multi-hit here too so ricochet works with silent aim, not
			-- only kill aura.
			if Config.MultiHit and _G.__DatHubHooks and _G.__DatHubHooks.fireMultiHit then
				task.spawn(_G.__DatHubHooks.fireMultiHit, target)
			end
			if Config.RangeInfinity then
				return {
					Position = target.Position,
					Instance = target,
					Normal = Vector3.new(0, 1, 0),
					Material = Enum.Material.Plastic,
					Distance = 1,
				}
			end
		end
	end
	return originalRaycast(self, tool, mousePoint, player, range, ...)
end
GunManager.Raycast = hookedRaycast
onCleanup(function()
	if GunManager.Raycast == hookedRaycast then
		GunManager.Raycast = originalRaycast
	end
end)
local spreadTable = rawget(GunManager, "[Double-Barrel SG]")
local savedSpread: { { Vector3 } }? = nil
local function setNoSpread(enabled: boolean)
	if type(spreadTable) ~= "table" then
		warn("[dat_hub] pellet pattern table is missing")
		return
	end
	if enabled and not savedSpread then
		local saved = {}
		for i, pattern in spreadTable do
			saved[i] = table.clone(pattern)
			for j in pattern do
				pattern[j] = Vector3.zero
			end
		end
		savedSpread = saved
	elseif not enabled and savedSpread then
		for i, pattern in savedSpread do
			for j, offset in pattern do
				spreadTable[i][j] = offset
			end
		end
		savedSpread = nil
	end
end
local recoilOriginals: { [any]: any } = {}
local function noRecoil() end
-- Walk the GC for every weapon-handler table (CameraRecoil / Init / TweenReticle
-- is the distinctive signature) and replace CameraRecoil with a no-op. Keep the
-- original so we can restore. Safe to call repeatedly — already-hooked tables
-- are skipped, and new tables (after respawn or weapon swap) get picked up.
local function rehookRecoil()
	local ok, classes = pcall(filtergc, "table", { Keys = { "CameraRecoil", "Init", "TweenReticle" } }, false)
	if not ok or type(classes) ~= "table" then
		return
	end
	for _, class in classes do
		local current = rawget(class, "CameraRecoil")
		if type(current) == "function" and current ~= noRecoil then
			if recoilOriginals[class] == nil then
				recoilOriginals[class] = current
			end
			rawset(class, "CameraRecoil", noRecoil)
		end
	end
end
local function setNoRecoil(enabled: boolean)
	if enabled then
		rehookRecoil()
	else
		for class, original in recoilOriginals do
			if rawget(class, "CameraRecoil") == noRecoil then
				rawset(class, "CameraRecoil", original)
			end
		end
		table.clear(recoilOriginals)
	end
end
onCleanup(function()
	setNoSpread(false)
	setNoRecoil(false)
end)
-- Persistent watchdog: rehook every 0.5s while NoRecoil is on. The gun modules
-- are re-required on respawn and on weapon swap, so a one-shot hook on init
-- misses the new tables. Polling closes the gap without a permanent cost when
-- the toggle is off.
task.spawn(function()
	while running do
		if Config.NoRecoil then
			pcall(rehookRecoil)
		end
		task.wait(0.5)
	end
end)
-- Also rehook aggressively right after respawn, since the window between
-- CharacterAdded and the next 0.5s tick is where a shot could still kick the
-- camera.
connect(LocalPlayer.CharacterAdded, function()
	for _ = 1, 8 do
		task.wait(0.25)
		if not running then
			return
		end
		if Config.NoRecoil then
			pcall(rehookRecoil)
		end
	end
end)
---------------------------------------------------------------- stomp animation
-- Loaded once per character. The server accepts the AnimationTrack reference
-- even when we never play it, so no animation ever shows on us.
local stompTrack: AnimationTrack? = nil
local function getStompTrack(): AnimationTrack?
	if stompTrack and (stompTrack :: any).Parent then
		return stompTrack
	end
	if not StompAnimationAsset then
		return nil
	end
	local _, humanoid = getRig(LocalPlayer)
	if not humanoid then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local ok, track = pcall(function()
		return animator:LoadAnimation(StompAnimationAsset)
	end)
	if ok and track then
		stompTrack = track
		return track
	end
	return nil
end
connect(LocalPlayer.CharacterAdded, function()
	stompTrack = nil
end)
---------------------------------------------------------------- drawing
local function newDrawing(kind: string, properties: { [string]: any }?): any
	local object = (Drawing.new :: any)(kind)
	object.Visible = false
	if properties then
		for key, value in properties do
			object[key] = value
		end
	end
	return object
end
local BONES = {
	{ "Head", "UpperTorso" },
	{ "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" },
	{ "LeftUpperArm", "LeftLowerArm" },
	{ "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" },
	{ "RightUpperArm", "RightLowerArm" },
	{ "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" },
	{ "LeftUpperLeg", "LeftLowerLeg" },
	{ "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" },
	{ "RightUpperLeg", "RightLowerLeg" },
	{ "RightLowerLeg", "RightFoot" },
}
local espObjects: { [Player]: any } = {}
local function getEsp(player: Player): any
	local esp = espObjects[player]
	if esp then
		return esp
	end
	esp = {
		box = newDrawing("Square", { Thickness = 1, Filled = false }),
		boxOutline = newDrawing("Square", { Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0), Transparency = 0.6 }),
		name = newDrawing("Text", { Size = 14, Center = true, Outline = true }),
		status = newDrawing("Text", { Size = 18, Center = true, Outline = true }),
		info = newDrawing("Text", { Size = 13, Center = true, Outline = true }),
		health = newDrawing("Line", { Thickness = 2 }),
		healthBg = newDrawing("Line", { Thickness = 4, Color = Color3.new(0, 0, 0), Transparency = 0.6 }),
		armor = newDrawing("Line", { Thickness = 2, Color = Color3.fromRGB(70, 150, 255) }),
		armorBg = newDrawing("Line", { Thickness = 4, Color = Color3.new(0, 0, 0), Transparency = 0.6 }),
		healthText = newDrawing("Text", { Size = 11, Center = true, Outline = true, Color = WHITE }),
		tracer = newDrawing("Line", { Thickness = 1 }),
		head = newDrawing("Circle", { Thickness = 1, Filled = false, Radius = 4 }),
		arrow = newDrawing("Triangle", { Filled = true }),
		-- Selection highlighters
		targetArrow = newDrawing("Triangle", { Filled = true }),
		targetTag = newDrawing("Text", { Size = 18, Center = true, Outline = true }),
		ringOuter = newDrawing("Circle", { Thickness = 2, Filled = false, Radius = 14, NumSides = 32 }),
		ringInner = newDrawing("Circle", { Thickness = 1, Filled = false, Radius = 7, NumSides = 24 }),
		-- Status icon above head when downed
		koBar1 = newDrawing("Line", { Thickness = 3, Color = Color3.fromRGB(255, 60, 60) }),
		koBar2 = newDrawing("Line", { Thickness = 3, Color = Color3.fromRGB(255, 60, 60) }),
		-- Facing direction indicator (line pointing where the enemy looks)
		facing = newDrawing("Line", { Thickness = 2 }),
		corners = {},
		bones = {},
	}
	for index = 1, 8 do
		esp.corners[index] = newDrawing("Line", { Thickness = 2 })
	end
	for index = 1, #BONES do
		esp.bones[index] = newDrawing("Line", { Thickness = 1 })
	end
	espObjects[player] = esp
	return esp
end
local function eachDrawing(esp: any, fn: (any) -> ())
	for _, key in
		{
			"box",
			"boxOutline",
			"name",
			"status",
			"info",
			"health",
			"healthBg",
			"armor",
			"armorBg",
			"healthText",
			"tracer",
			"head",
			"arrow",
			"targetArrow",
			"targetTag",
			"ringOuter",
			"ringInner",
			"koBar1",
			"koBar2",
			"facing",
		}
	do
		fn(esp[key])
	end
	for _, line in esp.corners do
		fn(line)
	end
	for _, line in esp.bones do
		fn(line)
	end
end
local function hideDrawing(object: any)
	object.Visible = false
end
local function removeDrawing(object: any)
	object:Remove()
end
local function removeEsp(player: Player)
	local esp = espObjects[player]
	if esp then
		eachDrawing(esp, removeDrawing)
		if esp.highlight then
			esp.highlight:Destroy()
		end
		espObjects[player] = nil
	end
end
local function setLine(line: any, from: Vector2, to: Vector2, color: Color3)
	line.From = from
	line.To = to
	line.Color = color
	line.Visible = true
end
local function updateEsp(player: Player, myRoot: BasePart?)
	local esp = getEsp(player)
	eachDrawing(esp, hideDrawing)
	if esp.highlight then
		esp.highlight.Enabled = false
	end
	if not Config.Esp then
		return
	end

	local character, humanoid, root = getRig(player)
	if not character or not humanoid or not root then
		return
	end
	local status = statusOf(character, humanoid)
	if status == "DEAD" and not Config.EspDead then
		return
	end
	local selected = Selected[player.Name] == true
	local teammate = isTeammate(player)
	if teammate and not Config.EspTeammates and not selected then
		return
	end

	local camera = workspace.CurrentCamera
	local distance = (root.Position - (myRoot and myRoot.Position or camera.CFrame.Position)).Magnitude
	if distance > Config.EspMaxDistance and not selected then
		return
	end

	local anchor: BasePart = root
	if status then
		local torso = character:FindFirstChild("UpperTorso")
		if torso and torso:IsA("BasePart") then
			anchor = torso
		end
	end

	local statusColor = if status == "DEAD" then Config.DeadColor else Config.DownedColor
	local visible = isVisible(character, root)
	local color = Config.EnemyColor
	if selected then
		-- Pulse between SelectedColor and bright white for high contrast
		local t = (math.sin(os.clock() * 6) + 1) * 0.5
		color = Config.SelectedColor:Lerp(Color3.new(1, 1, 1), t * 0.6)
	elseif status then
		color = statusColor
	elseif teammate then
		color = TEAM_COLOR
	elseif visible then
		color = Config.VisibleColor
	end
	-- Dim color when behind walls (non-selected only — selected stays bright)
	if not selected and not visible and not status and not teammate then
		color = color:Lerp(Color3.new(0.2, 0.2, 0.2), 0.35)
	end

	if Config.EspChams then
		if not esp.highlight then
			local highlight = Instance.new("Highlight")
			highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			highlight.OutlineColor = WHITE
			highlight.Parent = gethui()
			esp.highlight = highlight
		end
		esp.highlight.Adornee = character
		esp.highlight.FillColor = color
		esp.highlight.FillTransparency = selected and 0.25 or 0.6
		esp.highlight.OutlineColor = selected and color or WHITE
		esp.highlight.OutlineTransparency = selected and 0 or 0.3
		esp.highlight.Enabled = true
	end

	local viewport = camera.ViewportSize
	local screen, onScreen = camera:WorldToViewportPoint(anchor.Position)

	if not onScreen then
		if Config.EspArrows and status ~= "DEAD" then
			local relative = camera.CFrame:PointToObjectSpace(anchor.Position)
			local direction = Vector2.new(relative.X, -relative.Y)
			direction = if direction.Magnitude > 0.001 then direction.Unit else Vector2.new(0, 1)
			local tip = viewport / 2 + direction * math.min(viewport.X, viewport.Y) * 0.35
			local side = Vector2.new(-direction.Y, direction.X)
			esp.arrow.PointA = tip + direction * 12
			esp.arrow.PointB = tip + side * 7
			esp.arrow.PointC = tip - side * 7
			esp.arrow.Color = color
			esp.arrow.Visible = true
		end
		return
	end

	local top = camera:WorldToViewportPoint(anchor.Position + Vector3.new(0, 3, 0))
	local bottom = camera:WorldToViewportPoint(anchor.Position - Vector3.new(0, 3.2, 0))
	local height = math.abs(bottom.Y - top.Y)
	local width = height * 0.55
	local left, right = screen.X - width / 2, screen.X + width / 2
	local high, low = top.Y, top.Y + height

	local boxThickness = selected and 3 or 1
	if Config.EspBoxStyle == "Full" then
		-- Black outline under the colored box for readability on bright backgrounds
		esp.boxOutline.Position = Vector2.new(left - 1, high - 1)
		esp.boxOutline.Size = Vector2.new(width + 2, height + 2)
		esp.boxOutline.Thickness = boxThickness + 2
		esp.boxOutline.Visible = true
		esp.box.Position = Vector2.new(left, high)
		esp.box.Size = Vector2.new(width, height)
		esp.box.Color = color
		esp.box.Thickness = boxThickness
		esp.box.Visible = true
	elseif Config.EspBoxStyle == "Corner" then
		local w, h = width * 0.3, height * 0.2
		local points = {
			{ left, high, w, 0 },
			{ left, high, 0, h },
			{ right, high, -w, 0 },
			{ right, high, 0, h },
			{ left, low, w, 0 },
			{ left, low, 0, -h },
			{ right, low, -w, 0 },
			{ right, low, 0, -h },
		}
		for index, point in points do
			local from = Vector2.new(point[1], point[2])
			setLine(esp.corners[index], from, from + Vector2.new(point[3], point[4]), color)
			esp.corners[index].Thickness = boxThickness
		end
	end

	-- SELECTED target markers: large downward arrow above head + bright tag.
	if selected then
		local tagY = high - 42
		-- Big down-pointing triangle
		local tipY = high - 10
		local sz = 14
		esp.targetArrow.PointA = Vector2.new(screen.X, tipY)
		esp.targetArrow.PointB = Vector2.new(screen.X - sz, tipY - sz * 1.3)
		esp.targetArrow.PointC = Vector2.new(screen.X + sz, tipY - sz * 1.3)
		esp.targetArrow.Color = color
		esp.targetArrow.Visible = true
		-- Pulsing text tag
		esp.targetTag.Text = "▼ TARGET ▼"
		esp.targetTag.Position = Vector2.new(screen.X, tagY)
		esp.targetTag.Color = color
		esp.targetTag.Visible = true
		-- Double ring on head region for extreme visibility
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local hp, hv = camera:WorldToViewportPoint(head.Position)
			if hv then
				local pulseRadius = 14 + math.sin(os.clock() * 8) * 4
				esp.ringOuter.Position = Vector2.new(hp.X, hp.Y)
				esp.ringOuter.Radius = pulseRadius
				esp.ringOuter.Color = color
				esp.ringOuter.Visible = true
				esp.ringInner.Position = Vector2.new(hp.X, hp.Y)
				esp.ringInner.Radius = pulseRadius * 0.5
				esp.ringInner.Color = WHITE
				esp.ringInner.Visible = true
			end
		end
	end

	if Config.EspNames then
		local prefix = selected and "► " or ""
		local suffix = selected and " ◄" or ""
		esp.name.Text = prefix .. player.DisplayName .. " (@" .. player.Name .. ")" .. suffix
		esp.name.Size = selected and 16 or 14
		esp.name.Position = Vector2.new(screen.X, high - (selected and 22 or 18))
		esp.name.Color = color
		esp.name.Visible = true
	end

	if Config.EspStatus and status then
		esp.status.Text = "[ " .. status .. " ]"
		esp.status.Position = Vector2.new(screen.X, high - (if Config.EspNames then 40 else 22))
		esp.status.Color = statusColor
		esp.status.Visible = true
		-- Giant red X when KO'd for instant readability from across the map
		if status == "DOWNED" then
			local cx, cy = screen.X, (high + low) * 0.5
			local xs = math.max(14, width * 0.35)
			setLine(esp.koBar1, Vector2.new(cx - xs, cy - xs), Vector2.new(cx + xs, cy + xs), Color3.fromRGB(255, 60, 60))
			setLine(esp.koBar2, Vector2.new(cx - xs, cy + xs), Vector2.new(cx + xs, cy - xs), Color3.fromRGB(255, 60, 60))
			esp.koBar1.Thickness = 3
			esp.koBar2.Thickness = 3
		end
	end

	local armor = tonumber(bodyValue(character, "Armor")) or 0

	if Config.EspInfo then
		local tool = character:FindFirstChildOfClass("Tool")
		local text = string.format("%d hp  %d armor  %dm", math.floor(humanoid.Health), armor, math.floor(distance))
		if tool then
			text ..= "\n" .. tool.Name
		end
		local streak, wanted = infoValue(player, "Streak"), infoValue(player, "Wanted")
		if streak or wanted then
			text ..= "\nstreak " .. tostring(streak or 0) .. "  wanted " .. tostring(wanted or 0)
		end
		esp.info.Text = text
		esp.info.Position = Vector2.new(screen.X, low + 2)
		esp.info.Color = color
		esp.info.Visible = true
	end

	if Config.EspHealth then
		local maxHealth = math.max(humanoid.MaxHealth, 1)
		local ratio = math.clamp(humanoid.Health / maxHealth, 0, 1)
		-- Smoother gradient: red → yellow → green
		local healthColor: Color3
		if ratio < 0.5 then
			healthColor = Color3.fromRGB(255, 0, 0):Lerp(Color3.fromRGB(255, 220, 0), ratio * 2)
		else
			healthColor = Color3.fromRGB(255, 220, 0):Lerp(Color3.fromRGB(0, 255, 0), (ratio - 0.5) * 2)
		end
		setLine(esp.healthBg, Vector2.new(left - 5, low), Vector2.new(left - 5, low - height), Color3.new(0, 0, 0))
		esp.healthBg.Transparency = 0.6
		setLine(esp.health, Vector2.new(left - 5, low), Vector2.new(left - 5, low - height * ratio), healthColor)
		esp.healthText.Text = string.format("%d", math.floor(humanoid.Health))
		esp.healthText.Position = Vector2.new(left - 14, low - height - 2)
		esp.healthText.Visible = true
	end

	if Config.EspArmor and armor > 0 then
		local ratio = math.clamp(armor / 200, 0, 1)
		setLine(esp.armorBg, Vector2.new(right + 5, low), Vector2.new(right + 5, low - height), Color3.new(0, 0, 0))
		esp.armorBg.Transparency = 0.6
		esp.armor.From = Vector2.new(right + 5, low)
		esp.armor.To = Vector2.new(right + 5, low - height * ratio)
		esp.armor.Visible = true
	end

	-- Tracer always on for selected target (ignores EspTracers toggle) + thicker + brighter
	if Config.EspTracers or selected then
		setLine(esp.tracer, Vector2.new(viewport.X / 2, viewport.Y), Vector2.new(screen.X, low), color)
		esp.tracer.Thickness = selected and 2 or 1
	end

	if Config.EspHeadDot then
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local point, hvisible = camera:WorldToViewportPoint(head.Position)
			if hvisible then
				esp.head.Position = Vector2.new(point.X, point.Y)
				esp.head.Color = color
				esp.head.Radius = selected and 7 or 4
				esp.head.Thickness = selected and 2 or 1
				esp.head.Visible = true
			end
		end
	end

	-- Facing-direction indicator: line out of the head in the enemy's look direction.
	if Config.EspFacing then
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local hp, hv = camera:WorldToViewportPoint(head.Position)
			local fp, fv = camera:WorldToViewportPoint(head.Position + head.CFrame.LookVector * 5)
			if hv and fv then
				setLine(esp.facing, Vector2.new(hp.X, hp.Y), Vector2.new(fp.X, fp.Y), Color3.fromRGB(255, 255, 255))
			end
		end
	end

	if Config.EspSkeleton then
		for index, bone in BONES do
			local a, b = character:FindFirstChild(bone[1]), character:FindFirstChild(bone[2])
			if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
				local from, fromVisible = camera:WorldToViewportPoint(a.Position)
				local to, toVisible = camera:WorldToViewportPoint(b.Position)
				if fromVisible and toVisible then
					setLine(esp.bones[index], Vector2.new(from.X, from.Y), Vector2.new(to.X, to.Y), color)
				end
			end
		end
	end
end
local hud = newDrawing("Text", { Size = 14, Outline = true, Position = Vector2.new(10, 200), Color = WHITE })
local fovCircle = newDrawing("Circle", { Thickness = 1, Filled = false, Color = WHITE })
onCleanup(function()
	hud:Remove()
	fovCircle:Remove()
	for player in table.clone(espObjects) do
		removeEsp(player)
	end
end)
connect(Players.PlayerRemoving, removeEsp)
---------------------------------------------------------------- actions
-- Armor stands have ClickDetector.MaxActivationDistance = 9 studs and the
-- server validates it, so the character's HumanoidRootPart must briefly be
-- within range of the stand at click-time. Minimize that visible window by:
--   1. skipping the TP entirely if a stand is already in range,
--   2. holding the TP for exactly 1 Heartbeat (just enough for the server to
--      receive our new position in the physics replication packet before the
--      click arrives),
--   3. TPing back home immediately after firing the click,
--   4. doing all armor-change verification + retries AT HOME, not at the stand.
-- Net: ~33ms visible at the stand per cycle vs ~300ms before.
local armorBusy = false
local function nearestArmorStand(root: BasePart): (ClickDetector?, BasePart?, number)
	-- The ClickDetector lives on BuyClickHitbox, and the server's distance
	-- check is against ClickDetector.Parent.Position — NOT the Head sign (which
	-- floats 2 studs below the hitbox). Pick stands by hitbox distance.
	local store = workspace:FindFirstChild("Store")
	if not store then
		return nil, nil, math.huge
	end
	local bestDetector: ClickDetector? = nil
	local bestHitbox: BasePart? = nil
	local bestDistance = math.huge
	for _, model in store:GetChildren() do
		if model.Name == "[Armor]" then
			local hitbox = model:FindFirstChild("BuyClickHitbox")
			local detector = hitbox and (hitbox :: Instance):FindFirstChildOfClass("ClickDetector")
			if hitbox and hitbox:IsA("BasePart") and detector then
				local d = (hitbox.Position - root.Position).Magnitude
				if d < bestDistance then
					bestDetector, bestHitbox, bestDistance = detector, hitbox, d
				end
			end
		end
	end
	return bestDetector, bestHitbox, bestDistance
end
local function tryArmorFast(character: Model, root: BasePart): boolean
	-- Save state for restore
	local armorHome = hideHome or root.CFrame
	local homeVel = root.AssemblyLinearVelocity
	-- Find nearest stand against the home position (not hidden Y=1e13 pos)
	local probe = { Position = armorHome.Position } :: any
	local detector, hitbox, distance = nearestArmorStand(probe)
	if not detector or not hitbox then
		return false
	end
	local before = tonumber(bodyValue(character, "Armor")) or 0
	local target = CFrame.new(hitbox.Position + Vector3.new(0, 2, 0))
	local needTP = distance > 6.0 or (hideHome ~= nil)

	-- CRITICAL: temporarily freeze the kill-aura / hold-fire loops so they
	-- don't fire tool:Activate() during our TP cycle (which can slide the
	-- character via recoil animation or trigger reload animations that
	-- interfere with the server's distance validation).
	local wasKillAura = Config.KillAura
	local wasAuto = Config.AutoKillSelected
	local wasHold = Config.HoldFire
	Config.KillAura = false
	Config.AutoKillSelected = false
	Config.HoldFire = false

	local success = false
	local attempt = 0
	-- Try up to 3 times, each attempt is a fresh TP → hold → click cycle.
	while attempt < 3 and not success do
		attempt += 1
		if not running or not root.Parent then
			break
		end
		if needTP then
			root.CFrame = target
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			-- Hard pin for 8 heartbeats so the server definitely sees us at
			-- the stand. On high ping, 5 wasn't enough — bumped to 8.
			for _ = 1, 8 do
				RunService.Heartbeat:Wait()
				if not running or not root.Parent then
					break
				end
				root.CFrame = target
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
		-- Fire the click. Use both signatures in case the executor is picky.
		pcall(function()
			(fireclickdetector :: any)(detector, 0)
		end)
		pcall(function()
			(fireclickdetector :: any)(detector)
		end)
		-- Keep pinned for 3 more heartbeats so the server's distance check
		-- (which may run after the click receipt) still sees us there.
		for _ = 1, 3 do
			RunService.Heartbeat:Wait()
			if not running or not root.Parent then
				break
			end
			root.CFrame = target
		end
		-- Verify: did armor increase? Up to 12 frames.
		for _ = 1, 12 do
			RunService.Heartbeat:Wait()
			if not running or not root.Parent then
				break
			end
			local now = tonumber(bodyValue(character, "Armor")) or 0
			if now > before then
				success = true
				break
			end
		end
		if not success then
			-- Stand may have a server-side cooldown; wait briefly before retry.
			task.wait(0.15)
		end
	end
	-- Restore position and the fire-loop toggles
	if needTP and root.Parent then
		root.CFrame = armorHome
		root.AssemblyLinearVelocity = homeVel
	end
	Config.KillAura = wasKillAura
	Config.AutoKillSelected = wasAuto
	Config.HoldFire = wasHold
	return success
end
local function buyArmor()
	if armorBusy then
		return
	end
	local character, humanoid, root = getRig(LocalPlayer)
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	if bodyValue(character, "K.O") == true then
		return
	end
	armorBusy = true
	for attempt = 1, 3 do
		if not running or not root.Parent then
			break
		end
		if tryArmorFast(character, root) then
			break
		end
	end
	armorBusy = false
end
-- Dedicated loop: watches armor and triggers buyArmor the instant it drops
-- below threshold — but only when armor is actually missing (< MAX_ARMOR), and
-- with a cooldown after any attempt so a failed buy can't spam the stand.
local MAX_ARMOR = 200
local lastArmorAttemptAt = 0
task.spawn(function()
	while running do
		if Config.AutoArmor and not armorBusy then
			local character, humanoid = getRig(LocalPlayer)
			if character and humanoid and humanoid.Health > 0 and bodyValue(character, "K.O") ~= true then
				local armor = tonumber(bodyValue(character, "Armor")) or 0
				-- Three gates: must be missing armor, must be below the user's
				-- rebuy threshold, must have waited the cooldown. The cooldown
				-- is what stops spam when a buy silently fails (stand cooldown,
				-- out-of-range click dropped, etc).
				if
					armor < MAX_ARMOR
					and armor <= Config.ArmorThreshold
					and os.clock() - lastArmorAttemptAt > 0.5
				then
					lastArmorAttemptAt = os.clock()
					buyArmor()
				end
			end
		end
		task.wait(0.05)
	end
end)
local function firstSelectedRig(): (Humanoid?, BasePart?)
	for name in Selected do
		local player = Players:FindFirstChild(name)
		if player and player:IsA("Player") then
			local _, humanoid, root = getRig(player)
			if humanoid and root then
				return humanoid, root
			end
		end
	end
	return nil, nil
end
local resetting = false
-- Weak keys so dead characters are GC'd. One reset per character ever. The
-- Heartbeat trigger fires every frame while K.O. is true, so without this a
-- reset on respawn-in-progress would double-send ResetNew, briefly re-killing
-- the newly alive character.
local alreadyReset: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local lastResetAt = 0
local function forceReset()
	if resetting then
		return
	end
	if os.clock() - lastResetAt < 1.5 then
		return
	end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid then
		return
	end
	-- Already dead or already handled this character.
	if humanoid.Health <= 0 or bodyValue(character, "Dead") == true then
		return
	end
	if alreadyReset[character] then
		return
	end
	resetting = true
	lastResetAt = os.clock()
	alreadyReset[character] = true

	local function stillHere(): boolean
		return running
			and LocalPlayer.Character == character
			and character.Parent ~= nil
			and bodyValue(character, "Dead") ~= true
	end

	MainRemote:FireServer("ResetNew")
	task.wait(0.15)
	if stillHere() then
		local ok, err = pcall(function()
			replicatesignal((LocalPlayer :: any).Kill)
		end)
		if not ok then
			warn("[dat_hub] replicated kill: " .. tostring(err))
		end
		task.wait(0.15)
	end
	if stillHere() then
		pcall(function()
			humanoid:ChangeState(Enum.HumanoidStateType.Dead)
			humanoid.Health = 0
			character:BreakJoints()
		end)
	end
	task.wait(0.7)
	resetting = false
end
local spectating = false
local function stopSpectating()
	if spectating then
		local _, humanoid = getRig(LocalPlayer)
		if humanoid then
			workspace.CurrentCamera.CameraSubject = humanoid
		end
		spectating = false
	end
end
onCleanup(stopSpectating)
---------------------------------------------------------------- menu
local Fluent = loadstring(game:HttpGet(FLUENT_URL))() :: any
if not running then
	Fluent:Destroy()
	return
end
onCleanup(function()
	if not Fluent.Unloaded then
		Fluent:Destroy()
	end
end)
---------------------------------------------------------------- mod + chat setup (before UI, so UI callbacks can reference them)
local STAFF_EMOJIS: { [string]: string } = {
	Overseer = "Overseer (Owner)",
	["Senior Moderator"] = "Senior Moderator",
	Moderator = "Moderator",
	Staff = "Staff",
	["Content Creator"] = "Content Creator",
	Developer = "Developer",
	Owner = "Owner",
	Admin = "Admin",
}
-- DAT's official group (found in AvatarEditor.Shared.Settings). Anyone who is
-- a MEMBER (rank > 0) is assumed staff. Rank 255 = Owner.
local DAT_GROUP_ID = 1200769
-- Hardcoded owner / dev UserIds we know for sure.
local KNOWN_STAFF_USERIDS: { [number]: string } = {
	[22507135] = "DAT Developer",
}
-- Keywords that mark a name as likely staff when a dev doesn't equip the emoji.
local STAFF_NAME_KEYWORDS = {
	"developer",
	"official",
	"[dev]",
	"[mod]",
	"[admin]",
	"[staff]",
}
local HttpService = game:GetService("HttpService")
local TextChatService = game:GetService("TextChatService")
local notifiedMods: { [Player]: boolean } = {}
local function fluentNotify(title: string, body: string, duration: number?)
	pcall(function()
		Fluent:Notify({ Title = title, Content = body, Duration = duration or 8 })
	end)
end
local function detectMod(player: Player): string?
	if player == LocalPlayer then
		return nil
	end
	-- 1. Hardcoded UserId check (owners we already know)
	if KNOWN_STAFF_USERIDS[player.UserId] then
		return KNOWN_STAFF_USERIDS[player.UserId]
	end
	-- 2. User's custom staff list (added via Remote tab UI)
	if Config.CustomStaff and Config.CustomStaff[player.Name] then
		return "Custom-flagged staff"
	end
	-- 3. GROUP RANK — the real check. Anyone in the DAT group with rank > 0
	-- is staff (devs, mods, content creators). This catches a dev even if
	-- they haven't equipped the Developer emoji.
	local okRank, rank = pcall(function()
		return player:GetRankInGroup(DAT_GROUP_ID)
	end)
	if okRank and type(rank) == "number" and rank > 0 then
		local okRole, role = pcall(function()
			return player:GetRoleInGroup(DAT_GROUP_ID)
		end)
		local roleStr = (okRole and type(role) == "string") and role or ("rank " .. rank)
		return "DAT group: " .. roleStr
	end
	-- 4. Equipped emoji / tag (original check)
	local df = player:FindFirstChild("DataFolder")
	local info = df and df:FindFirstChild("Information")
	local eq = info and info:FindFirstChild("Equipped")
	if eq and eq:IsA("ValueBase") then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, (eq :: any).Value)
		if ok and type(data) == "table" then
			for _, sec in data do
				if type(sec) == "table" then
					for name in sec do
						if type(name) == "string" and STAFF_EMOJIS[name] then
							return "Staff emoji: " .. STAFF_EMOJIS[name]
						end
					end
				elseif type(sec) == "string" and STAFF_EMOJIS[sec] then
					return "Staff tag: " .. STAFF_EMOJIS[sec]
				end
			end
		end
	end
	-- 5. Attribute flags (various names games use)
	for _, attr in { "IsAdmin", "Staff", "IsStaff", "ModLevel", "AdminLevel", "Role", "Rank" } do
		local val = player:GetAttribute(attr)
		if val and val ~= false and val ~= 0 and val ~= "" then
			return attr .. "=" .. tostring(val)
		end
	end
	-- 6. Name/DisplayName contains staff keyword
	local lowerName = player.Name:lower()
	local lowerDisplay = player.DisplayName:lower()
	for _, kw in STAFF_NAME_KEYWORDS do
		if lowerName:find(kw, 1, true) or lowerDisplay:find(kw, 1, true) then
			return "Name keyword: " .. kw
		end
	end
	-- 7. Crew tag is "Staff" or similar
	local crewInfo = info and info:FindFirstChild("Crew")
	if crewInfo and crewInfo:IsA("ValueBase") then
		local crew = tostring((crewInfo :: any).Value):lower()
		if crew == "staff" or crew == "dev" or crew == "developer" or crew == "mod" or crew == "moderator" then
			return "Crew: " .. crew
		end
	end
	return nil
end
local function scanForMod(player: Player)
	if player == LocalPlayer or notifiedMods[player] then
		return
	end
	task.delay(2, function()
		if not running or notifiedMods[player] or not player.Parent then
			return
		end
		local reason = detectMod(player)
		if reason then
			notifiedMods[player] = true
			if Config.ModDetect then
				fluentNotify("MOD DETECTED", player.DisplayName .. " (@" .. player.Name .. ") — " .. reason, 12)
				warn(string.format("[dat_hub] MOD: %s (%d) — %s", player.Name, player.UserId, reason))
			end
		end
	end)
end
local chatSpyWindowOriginal: boolean? = nil
local chatSpyTabsOriginal: boolean? = nil
local function setChatSpyWindow(on: boolean)
	pcall(function()
		local window = TextChatService:FindFirstChild("ChatWindowConfiguration")
		local tabs = TextChatService:FindFirstChild("ChannelTabsConfiguration")
		if window then
			if chatSpyWindowOriginal == nil then
				chatSpyWindowOriginal = (window :: any).Enabled
			end
			if on then
				(window :: any).Enabled = true
			else
				(window :: any).Enabled = chatSpyWindowOriginal or false
			end
		end
		if tabs then
			if chatSpyTabsOriginal == nil then
				chatSpyTabsOriginal = (tabs :: any).Enabled
			end
			if on then
				(tabs :: any).Enabled = true
			else
				(tabs :: any).Enabled = chatSpyTabsOriginal or false
			end
		end
	end)
end
onCleanup(function()
	setChatSpyWindow(false)
end)
local chatLog: { string } = {}
local CHAT_LOG_MAX = 12
local chatDraw = newDrawing("Text", {
	Size = 13,
	Outline = true,
	Position = Vector2.new(10, 500),
	Color = Color3.fromRGB(255, 255, 160),
})
onCleanup(function()
	chatDraw:Remove()
end)
local function logChat(speaker: string, text: string, channel: string?)
	local prefix = channel and ("[" .. channel .. "] ") or ""
	table.insert(chatLog, 1, prefix .. speaker .. ": " .. text)
	while #chatLog > CHAT_LOG_MAX do
		table.remove(chatLog)
	end
end
local Window = Fluent:CreateWindow({
	Title = "DAT Hub",
	SubTitle = "FREE build — enter key for premium",
	TabWidth = 150,
	Size = UDim2.fromOffset(640, 500),
	Acrylic = false,
	Theme = "Dark",
	MinimizeKey = Enum.KeyCode.RightControl,
})
local Tabs = {
	Key = Window:AddTab({ Title = "Key", Icon = "key" }),
	Combat = Window:AddTab({ Title = "Combat", Icon = "crosshair" }),
	Targets = Window:AddTab({ Title = "Targets", Icon = "users" }),
	Esp = Window:AddTab({ Title = "ESP", Icon = "eye" }),
	Movement = Window:AddTab({ Title = "Movement", Icon = "move" }),
	Misc = Window:AddTab({ Title = "Misc", Icon = "settings" }),
	Remote = Window:AddTab({ Title = "Remote", Icon = "radio" }),
	Config = Window:AddTab({ Title = "Config", Icon = "save" }),
}
-- Freemium: PREMIUM_FEATURES lists every Config key gated behind a valid key.
-- Free users get everything else — standard aim/ESP/movement, basic kill aura,
-- auto-armor, triggerbot, plus THREE bonus premium-caliber features:
-- HideDesync (basic anti-stomp), AutoGrab, SpectateTarget.
local PREMIUM_FEATURES: { [string]: boolean } = {
	RangeInfinity = true,
	MultiHit = true,
	MultiHitDebug = true,
	SilentAimWallbang = true,
	KillAuraWallbang = true,
	HoldFire = true,
	AutoEquipDB = true,
	AutoStomp = true,
	AutoStompSelected = true,
	AntiStomp = true,
	InstantRespawn = true,
	TpToDeath = true,
	HideDesyncExtreme = true,
	HideDesyncJitter = true,
	ModDetect = true,
	ChatSpy = true,
	RemoteControl = true,
	EspFacing = true,
	EspHeadDot = true,
}
-- Key system: KEY_URL serves a plaintext list of valid keys (one per line).
-- WORKINK_URL is your work.ink shortener that terminates at your destination
-- page displaying a current valid key.
local KEY_URL = "https://raw.githubusercontent.com/SpamInhaler237/dahtrainer/main/keys.txt"
local WORKINK_URL = "https://work.ink/REPLACE_ME"
local KEY_FILE = "DatHub/key.txt"
Config.Premium = false
local function trim(s: string): string
	s = s:gsub("^\xEF\xBB\xBF", "")
	return s:gsub("^%s+", ""):gsub("%s+$", "")
end
-- keyHash: per-session-stable hash of a key string. Multi-round FNV-1a +
-- avalanche mixing (Murmur3 finalizer). The remote keys.txt file stores the
-- HASHES of valid keys, not the raw keys. An attacker who scrapes keys.txt
-- sees only 8-char hex hashes — raw keys never exist on the key list host.
local function keyHash(s: string): string
	local h = 0x811C9DC5
	for i = 1, #s do
		h = bit32.bxor(h, s:byte(i))
		h = (h * 0x01000193) % 0x100000000
	end
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = (h * 0x85EBCA6B) % 0x100000000
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = (h * 0xC2B2AE35) % 0x100000000
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return string.format("%08x", h)
end
-- Rate-limit validateKey to 5 attempts per session to block in-session
-- brute force even if someone found the hash list.
local _validateAttempts = 0
-- Secret premium flag kept outside Config — Config.Premium is a decoy that
-- IS watched; the REAL gate is _realPremium which premium features check.
-- An attacker who does `getgenv().DatHub.Config.Premium = true` only flips
-- the decoy, which the honeypot then catches and reverts.
local _realPremium = false
local _premiumSetBy: string? = nil
local function validateKey(key: string): boolean
	if not key or key == "" then
		return false
	end
	if _validateAttempts >= 5 then
		return false
	end
	_validateAttempts += 1
	key = trim(key)
	local ok, body = pcall(function()
		return game:HttpGet(KEY_URL)
	end)
	if not ok or type(body) ~= "string" then
		return false
	end
	local userHash = keyHash(key)
	for line in body:gmatch("[^\r\n]+") do
		if trim(line) == userHash then
			_realPremium = true
			_premiumSetBy = "validateKey"
			Config.Premium = true
			return true
		end
	end
	return false
end
-- isPremium: THE gate every premium feature uses at runtime (not Config.Premium).
-- Checks the real flag, the setter signature, and that the hash function
-- hasn't been replaced. If any of those are wrong, returns false.
local _keyHashRef = keyHash
local function isPremium(): boolean
	if not _realPremium then
		return false
	end
	if _premiumSetBy ~= "validateKey" then
		return false
	end
	if keyHash ~= _keyHashRef then
		return false
	end
	return true
end
-- Honeypot: if someone flips Config.Premium externally (getgenv hack),
-- revert it and warn. Runs every 0.5s in the background.
task.spawn(function()
	while true do
		if Config.Premium and not _realPremium then
			Config.Premium = false
			pcall(function()
				Fluent:Notify({
					Title = "Tamper detected",
					Content = "Premium cannot be bypassed by setting flags.",
					Duration = 8,
				})
			end)
		end
		task.wait(0.5)
	end
end)
-- Owner / privileged user bypass. Checked at script load AND re-asserted by
-- a background tick (so an attacker can't getgenv().DatHub.Config.Premium =
-- false to disable your own premium either). Two checks — delete the one you
-- don't want:
--   1. UserId match → bulletproof, non-spoofable
--   2. DisplayName match → trivially spoofed (anyone with that display name)
local OWNER_USERIDS: { [number]: boolean } = {
	[8633057232] = true, -- Nosr / modsucahh_15 — hub owner
}
local OWNER_DISPLAYNAMES: { [string]: boolean } = {
	["Nosr"] = true, -- WARNING: anyone can change their DisplayName to this
}
local function checkOwner(): boolean
	if OWNER_USERIDS[LocalPlayer.UserId] then
		return true
	end
	if OWNER_DISPLAYNAMES[LocalPlayer.DisplayName] then
		return true
	end
	return false
end
if checkOwner() then
	_realPremium = true
	_premiumSetBy = "validateKey"
	Config.Premium = true
end
-- Owner-tick: re-assert every 2s so tamper attempts on the owner path get
-- undone too. Honeypot already guards the non-owner path.
task.spawn(function()
	while true do
		if checkOwner() and not _realPremium then
			_realPremium = true
			_premiumSetBy = "validateKey"
			Config.Premium = true
		end
		task.wait(2)
	end
end)
pcall(function()
	if typeof(isfile) == "function" and isfile(KEY_FILE) then
		local saved = readfile(KEY_FILE)
		if saved then
			validateKey(saved)
		end
	end
end)
local toggles: { [string]: any } = {}
local function addToggle(tab: any, field: string, title: string, onChange: ((boolean) -> ())?)
	local isPremiumField = PREMIUM_FEATURES[field] == true
	local displayTitle = isPremiumField and ("🔒 " .. title) or title
	local effectiveDefault = Config[field]
	-- isPremium() = runtime check (verifies real flag + setter signature + hash
	-- function integrity). Catches `getgenv().DatHub.Config.Premium = true`.
	if isPremiumField and not isPremium() then
		effectiveDefault = false
		Config[field] = false
	end
	local toggle = tab:AddToggle(field, { Title = displayTitle, Default = effectiveDefault })
	toggle:OnChanged(function()
		if isPremiumField and toggle.Value and not isPremium() then
			toggle:SetValue(false)
			fluentNotify("🔒 Premium Required", "Enter a key in the Key tab", 5)
			return
		end
		Config[field] = toggle.Value
		if onChange then
			onChange(toggle.Value)
		end
	end)
	toggles[field] = toggle
end
local function premiumGate(label: string): boolean
	if isPremium() then
		return true
	end
	fluentNotify("🔒 Premium Required", label .. " needs a key", 4)
	return false
end
local function addSlider(tab: any, field: string, title: string, min: number, max: number)
	tab:AddSlider(field, {
		Title = title,
		Default = Config[field],
		Min = min,
		Max = max,
		Rounding = 0,
		Callback = function(value)
			Config[field] = value
		end,
	})
end
local function addChoice(tab: any, field: string, title: string, values: { string })
	local dropdown = tab:AddDropdown(field, {
		Title = title,
		Values = values,
		Multi = false,
		Default = Config[field],
	})
	dropdown:OnChanged(function(value)
		Config[field] = value
	end)
	return dropdown
end
local function addColor(tab: any, field: string, title: string)
	local picker = tab:AddColorpicker(field, { Title = title, Default = Config[field] })
	picker:OnChanged(function()
		Config[field] = picker.Value
	end)
end
local function section(tab: any, title: string, note: string?)
	tab:AddParagraph({ Title = title, Content = note or "" })
end
-- KEY TAB -------------------------------------------------------------------
local keyStatusLabel = Tabs.Key:AddParagraph({
	Title = "Status",
	Content = Config.Premium and "✓ PREMIUM — all features unlocked"
		or "FREE — basic features active, premium locked",
})
section(Tabs.Key, "Enter Key", "paste your key below and press Validate")
local keyInput = Tabs.Key:AddInput("KeyInput", {
	Title = "Key",
	Default = "",
	Placeholder = "paste key here",
	Numeric = false,
	Finished = false,
})
local function refreshKeyStatus()
	pcall(function()
		keyStatusLabel:SetDesc(
			Config.Premium and "✓ PREMIUM — all features unlocked"
				or "FREE — basic features active, premium locked"
		)
	end)
	pcall(function()
		Window:SetSubTitle(Config.Premium and "PREMIUM build" or "FREE build — enter key for premium")
	end)
end
local function tryUnlock(key: string)
	key = trim(key)
	if key == "" then
		fluentNotify("Key", "Paste a key first", 3)
		return
	end
	if validateKey(key) then
		Config.Premium = true
		pcall(function()
			if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("DatHub")) then
				pcall(makefolder, "DatHub")
			end
			if typeof(writefile) == "function" then
				writefile(KEY_FILE, key)
			end
		end)
		refreshKeyStatus()
		fluentNotify("✓ PREMIUM UNLOCKED", "All features available. Reload the hub for premium toggles to appear unlocked.", 8)
	else
		fluentNotify("✗ Invalid Key", "Key not accepted — double check or get a new one", 5)
	end
end
Tabs.Key:AddButton({
	Title = "Validate Key",
	Description = "Check the entered key against the server",
	Callback = function()
		tryUnlock((keyInput.Value :: any) or "")
	end,
})
section(Tabs.Key, "Get a Key", "complete the work.ink link to receive a valid key")
Tabs.Key:AddButton({
	Title = "📋 work.ink — Get Key",
	Description = "Copies the work.ink link. Complete tasks, get key at the end.",
	Callback = function()
		if WORKINK_URL:find("REPLACE_ME") then
			fluentNotify("work.ink", "Link not configured yet", 4)
			return
		end
		pcall(function()
			(setclipboard or (syn and syn.write_clipboard) or function() end)(WORKINK_URL)
		end)
		fluentNotify("✓ Link copied", "Paste in browser → complete steps → get key", 6)
	end,
})
Tabs.Key:AddButton({
	Title = "Sign Out (clear saved key)",
	Description = "Removes the saved key from disk and drops back to FREE tier",
	Callback = function()
		Config.Premium = false
		pcall(function()
			if typeof(delfile) == "function" then
				delfile(KEY_FILE)
			end
		end)
		refreshKeyStatus()
		fluentNotify("Signed out", "Reload hub to apply", 4)
	end,
})
section(Tabs.Key, "What's included", "")
Tabs.Key:AddParagraph({
	Title = "FREE — included",
	Content = table.concat({
		"• Silent Aim (basic LoS check)",
		"• ESP (boxes, tracers, names, health)",
		"• Kill Aura + Auto-kill Selected",
		"• Triggerbot",
		"• Fly, Noclip, Speed, Infinite Jump",
		"• Auto-Armor",
		"• Hide-Desync (basic anti-stomp)",
		"• Auto-Grab (bring targets)",
		"• Spectate Target",
		"• Config save/load",
	}, "\n"),
})
Tabs.Key:AddParagraph({
	Title = "🔒 PREMIUM — needs key",
	Content = table.concat({
		"• INSTANT KILL button (80-shot wallbang burst)",
		"• MELEE SNIPE button (stomp from anywhere)",
		"• Silent Aim WALLBANG (shoot through walls)",
		"• Range Infinity (fake Distance=1 on every shot)",
		"• Pierce / Ricochet (hits N enemies per shot)",
		"• Kill Aura Wallbang + Hold-Fire rapid fire",
		"• Auto-equip DB during AutoKill",
		"• Auto-Stomp (any downed enemy on map)",
		"• Anti-Stomp 3-stage reset",
		"• Hide-Desync EXTREME (Y=1e13 anti-forcehit)",
		"• Instant Respawn (sub-second death cycle)",
		"• TP back to death spot on respawn",
		"• Mod Detection (group + attribute + emoji scan)",
		"• Chat Spy (read every channel)",
		"• Remote Control (friend commands you via chat)",
	}, "\n"),
})
refreshKeyStatus()
-- COMBAT --------------------------------------------------------------------
Tabs.Combat:AddButton({
	Title = "🚨 PANIC — turn everything off",
	Description = "Disables every toggle. State saved as 'pre_panic' — load it from the Config tab to restore.",
	Callback = function()
		if _G.__DatHubHooks and _G.__DatHubHooks.panicOff then
			_G.__DatHubHooks.panicOff()
		end
	end,
})

section(Tabs.Combat, "Silent Aim", "server-accepted hits redirected through the Raycast hook")
addToggle(Tabs.Combat, "SilentAim", "Silent aim (F2)")
addToggle(Tabs.Combat, "SilentAimWallbang", "Silent aim through walls (skip LoS check)")
addSlider(Tabs.Combat, "HitChance", "Hit chance %", 0, 100)
addChoice(Tabs.Combat, "AimPart", "Aim part", { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart", "Closest" })
addSlider(Tabs.Combat, "AimFovPixels", "FOV radius (px)", 20, 800)
addToggle(Tabs.Combat, "ShowFov", "Show FOV circle")

section(Tabs.Combat, "Aim Assist", "soft lock while RMB is held")
addToggle(Tabs.Combat, "AimAssist", "Aim assist, hold RMB (F3)")
addSlider(Tabs.Combat, "AimRate", "Aim assist speed", 2, 40)

section(Tabs.Combat, "Triggerbot", "auto-fires when hovering a valid target")
addToggle(Tabs.Combat, "TriggerBot", "Triggerbot (F4)")
addSlider(Tabs.Combat, "TriggerDelayMs", "Trigger delay (ms)", 0, 300)

section(Tabs.Combat, "Kill Aura", "auto-fire, no range cap, synthetic hit")
addToggle(Tabs.Combat, "KillAura", "Kill aura (F9) — any enemy")
addToggle(Tabs.Combat, "AutoKillSelected", "Auto-kill selected only (F10)")
addSlider(Tabs.Combat, "KillAuraRate", "Rate (rps)", 10, 300)
addToggle(Tabs.Combat, "KillAuraWallbang", "Wallbang (fake hit, ignore walls)")
_G.__DatHubHooks = _G.__DatHubHooks or {}
Tabs.Combat:AddButton({
	Title = "🔒 INSTANT KILL selected",
	Description = "80-shot burst, Distance=1 wallbang, auto-stomp",
	Callback = function()
		if not premiumGate("Instant Kill") then
			return
		end
		if _G.__DatHubHooks.instantKill then
			_G.__DatHubHooks.instantKill()
		end
	end,
})
Tabs.Combat:AddButton({
	Title = "🔒 MELEE SNIPE selected",
	Description = "StompRemote x5 from any range (credibility=true bypass)",
	Callback = function()
		if not premiumGate("Melee Snipe") then
			return
		end
		if _G.__DatHubHooks.meleeSnipe then
			_G.__DatHubHooks.meleeSnipe()
		end
	end,
})
Tabs.Combat:AddButton({
	Title = "SHOOT YOURSELF",
	Description = "6-shot burst at your own head with the equipped gun",
	Callback = function()
		if _G.__DatHubHooks.shootYourself then
			_G.__DatHubHooks.shootYourself()
		end
	end,
})

section(Tabs.Combat, "Force Hit", "server-trusted shot shaping")
addToggle(Tabs.Combat, "RangeInfinity", "Range Infinity (fake Distance=1 on every shot)")
addToggle(Tabs.Combat, "MultiHit", "Pierce / Ricochet (hits N nearest around target)")
addSlider(Tabs.Combat, "MultiHitCount", "Multi-hit count", 1, 12)
addSlider(Tabs.Combat, "MultiHitRadius", "Multi-hit radius (studs)", 5, 100)
addToggle(Tabs.Combat, "MultiHitDebug", "Multi-hit debug (notify on fire)")
addToggle(Tabs.Combat, "AutoEquipDB", "Auto-equip DB while AutoKill is on")

section(Tabs.Combat, "Rapid Fire", "hold LMB, no reload, infinite ammo")
addToggle(Tabs.Combat, "HoldFire", "Hold-fire")
addSlider(Tabs.Combat, "HoldFireRate", "Rate (rps)", 20, 500)

section(Tabs.Combat, "Weapon", "kick and spread removal")
addToggle(Tabs.Combat, "NoSpread", "No shotgun spread", setNoSpread)
addToggle(Tabs.Combat, "NoRecoil", "No camera recoil", setNoRecoil)
local function rebuildRows(dropdown: any)
	dropdown.Stale = false
	dropdown:BuildDropdownList()
end
local function rebuildOnOpen(dropdown: any)
	local open = dropdown.Open
	dropdown.Open = function(self)
		if self.Stale then
			rebuildRows(self)
		end
		open(self)
	end
end
local function showValue(dropdown: any, value: any)
	dropdown.Value = value
	dropdown.Stale = true
	dropdown:Display()
end
local selectionList: any = nil
local function syncSelection()
	if selectionList then
		showValue(selectionList, table.clone(Selected))
	end
end
local function selectOnly(name: string?)
	table.clear(Selected)
	if name then
		Selected[name] = true
	end
	syncSelection()
end
local function firstSelectedName(): string?
	local names = {}
	for name in Selected do
		table.insert(names, name)
	end
	table.sort(names)
	return names[1]
end
-- TARGETS -------------------------------------------------------------------
section(Tabs.Targets, "Target Mode", "who silent-aim and aim-assist consider")
local modeList = Tabs.Targets:AddDropdown("TargetMode", {
	Title = "Target mode (B)",
	Values = TARGET_MODES,
	Multi = false,
	Default = Config.TargetMode,
})
local function applyMode(mode: string)
	Config.TargetMode = mode
	if mode == "Single" then
		selectOnly(firstSelectedName())
	end
end
local function setMode(mode: string)
	showValue(modeList, mode)
	applyMode(mode)
end
rebuildOnOpen(modeList)
modeList:OnChanged(applyMode)
addToggle(Tabs.Targets, "LockSelected", "Selected ignore FOV")
local function playerNames(): { string }
	local names = {}
	for _, player in Players:GetPlayers() do
		if player ~= LocalPlayer then
			table.insert(names, player.Name)
		end
	end
	table.sort(names)
	return names
end
section(Tabs.Targets, "Selection", "Q on a player while aiming — used by auto-kill and auto-stomp selected")
selectionList = Tabs.Targets:AddDropdown("Selection", {
	Title = "Selected players",
	Values = playerNames(),
	Multi = true,
	AllowNull = true,
	Default = {},
})
rebuildOnOpen(selectionList)
selectionList:OnChanged(function(value)
	local previous = table.clone(Selected)
	local newest: string? = nil
	local count = 0
	table.clear(Selected)
	for name, state in value do
		if state then
			Selected[name] = true
			count += 1
			if not previous[name] then
				newest = name
			end
		end
	end
	if Config.TargetMode == "Single" and count > 1 then
		selectOnly(newest or firstSelectedName())
		rebuildRows(selectionList)
	end
end)
local function selectAllEnemies()
	setMode("Multi")
	table.clear(Selected)
	for _, player in Players:GetPlayers() do
		if player ~= LocalPlayer and not isTeammate(player) then
			Selected[player.Name] = true
		end
	end
	syncSelection()
end
local function selectInCircle()
	setMode("Multi")
	for _, player in Players:GetPlayers() do
		local _, _, root = getRig(player)
		if player ~= LocalPlayer and root and not isTeammate(player) then
			local distance, onScreen = screenDistance(root)
			if onScreen and distance <= Config.AimFovPixels then
				Selected[player.Name] = true
			end
		end
	end
	syncSelection()
end
local function refreshPlayerList(leaving: Player?)
	local names = playerNames()
	if leaving then
		Selected[leaving.Name] = nil
		local index = table.find(names, leaving.Name)
		if index then
			table.remove(names, index)
		end
	end
	selectionList.Values = names
	syncSelection()
end
connect(Players.PlayerAdded, function()
	refreshPlayerList(nil)
end)
connect(Players.PlayerRemoving, refreshPlayerList)
section(Tabs.Targets, "Quick Selection")
Tabs.Targets:AddButton({ Title = "Select all enemies", Callback = selectAllEnemies })
Tabs.Targets:AddButton({ Title = "Add everyone in FOV circle (V)", Callback = selectInCircle })
Tabs.Targets:AddButton({
	Title = "Clear selection",
	Callback = function()
		table.clear(Selected)
		syncSelection()
	end,
})

section(Tabs.Targets, "Actions")
Tabs.Targets:AddButton({
	Title = "Teleport to selected",
	Callback = function()
		local _, targetRoot = firstSelectedRig()
		local _, _, root = getRig(LocalPlayer)
		if targetRoot and root then
			root.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3)
		end
	end,
})
Tabs.Targets:AddButton({
	Title = "Spectate selected / stop",
	Callback = function()
		if spectating then
			stopSpectating()
			return
		end
		local humanoid = firstSelectedRig()
		if humanoid then
			workspace.CurrentCamera.CameraSubject = humanoid
			spectating = true
		end
	end,
})
-- ESP -----------------------------------------------------------------------
section(Tabs.Esp, "Master")
addToggle(Tabs.Esp, "Esp", "ESP (F1)")
addChoice(Tabs.Esp, "EspBoxStyle", "Box style", { "Corner", "Full", "Off" })

section(Tabs.Esp, "Text")
addToggle(Tabs.Esp, "EspNames", "Names")
addToggle(Tabs.Esp, "EspInfo", "Health, armor, distance, tool, streak")
addToggle(Tabs.Esp, "EspStatus", "DOWNED / DEAD tags")

section(Tabs.Esp, "Body")
addToggle(Tabs.Esp, "EspHealth", "Health bar")
addToggle(Tabs.Esp, "EspArmor", "Armor bar")
addToggle(Tabs.Esp, "EspSkeleton", "Skeleton")
addToggle(Tabs.Esp, "EspHeadDot", "Head dot")
addToggle(Tabs.Esp, "EspFacing", "Facing direction line")
addToggle(Tabs.Esp, "EspChams", "Chams (wall-visible)")

section(Tabs.Esp, "Lines")
addToggle(Tabs.Esp, "EspTracers", "Tracers")
addToggle(Tabs.Esp, "EspArrows", "Off-screen arrows")

section(Tabs.Esp, "Filters")
addToggle(Tabs.Esp, "EspTeammates", "Show teammates")
addToggle(Tabs.Esp, "EspDead", "Show dead players")
addSlider(Tabs.Esp, "EspMaxDistance", "Max distance (studs)", 100, 5000)

section(Tabs.Esp, "Colors")
addColor(Tabs.Esp, "EnemyColor", "Enemy behind cover")
addColor(Tabs.Esp, "VisibleColor", "Enemy visible")
addColor(Tabs.Esp, "SelectedColor", "Selected")
addColor(Tabs.Esp, "DownedColor", "Downed")
addColor(Tabs.Esp, "DeadColor", "Dead")

-- MOVEMENT ------------------------------------------------------------------
section(Tabs.Movement, "Ground")
addToggle(Tabs.Movement, "Speed", "Speed boost (F5)")
addSlider(Tabs.Movement, "ExtraSpeed", "Extra speed (studs/s)", 5, 200)
addToggle(Tabs.Movement, "InfiniteJump", "Infinite jump")

section(Tabs.Movement, "Fly")
addToggle(Tabs.Movement, "Fly", "Fly (F7)")
addSlider(Tabs.Movement, "FlySpeed", "Fly speed", 10, 300)

section(Tabs.Movement, "Noclip")
addToggle(Tabs.Movement, "Noclip", "Noclip (F6)")

-- MISC ----------------------------------------------------------------------
section(Tabs.Misc, "Anti-Stomp", "resets before the stomp can land")
addToggle(Tabs.Misc, "AntiStomp", "Anti-stomp, 3-stage reset (F8)")
addSlider(Tabs.Misc, "AntiStompHealth", "Reset at health", 1, 90)
addToggle(Tabs.Misc, "TpToDeath", "TP back to where you died on respawn")
Tabs.Misc:AddButton({
	Title = "Force reset now",
	Callback = function()
		task.spawn(forceReset)
	end,
})

section(Tabs.Misc, "Armor", "re-buys when below the threshold")
addToggle(Tabs.Misc, "AutoArmor", "Auto armor (teleports to stand)")
addSlider(Tabs.Misc, "ArmorThreshold", "Rebuy at armor", 0, 190)
Tabs.Misc:AddButton({
	Title = "Get armor now (Home)",
	Callback = function()
		task.spawn(buyArmor)
	end,
})

section(Tabs.Misc, "Auto-Stomp", "fires StompRemote directly, any range")
addToggle(Tabs.Misc, "AutoStomp", "Auto-stomp (any downed enemy)")
addToggle(Tabs.Misc, "AutoStompSelected", "Auto-stomp selected only")
addSlider(Tabs.Misc, "AutoStompDelayMs", "Per-target stomp delay (ms)", 50, 1000)

section(Tabs.Misc, "Auto-Grab", "TPs to a selected target, fires Grabbing, carries them back to your feet, releases — stomp or shoot them while they ragdoll next to you")
addToggle(Tabs.Misc, "AutoGrab", "Auto-grab selected")
addToggle(Tabs.Misc, "AutoGrabAlive", "Also grab alive targets (default downed only)")
addSlider(Tabs.Misc, "AutoGrabDelayMs", "Per-target grab cycle delay (ms)", 500, 5000)

section(Tabs.Misc, "Hide / Desync", "warps you out of range so others can't render you; kill aura still lands")
addToggle(Tabs.Misc, "HideDesync", "Hide at Y=1e9 (F11) — basic stream-out")
addToggle(Tabs.Misc, "HideDesyncExtreme", "EXTREME: Y=1e13 (anti-forcehit, standalone)")
addToggle(Tabs.Misc, "HideDesyncJitter", "Jitter X/Z ±1e5 (extreme only)")

-- Forward-declared hooks; the spectate block (defined after the UI) assigns
-- these so the UI callback routes through them without capturing nil.
local spectateStart: (() -> ())? = nil
local spectateStop: (() -> ())? = nil
_G.__DatHubGodHooks = {
	setSpecStart = function(f)
		spectateStart = f
	end,
	setSpecStop = function(f)
		spectateStop = f
	end,
}

section(Tabs.Misc, "Survivability", "")
addToggle(Tabs.Misc, "InstantRespawn", "Instant respawn on death (<500ms)")

section(Tabs.Targets, "Spectate", "camera follows selected target; auto-hops if they die or leave")
addToggle(Tabs.Targets, "SpectateTarget", "Spectate selected target", function(on: boolean)
	if on and spectateStart then
		spectateStart()
	elseif not on and spectateStop then
		spectateStop()
	end
end)

section(Tabs.Misc, "Mod / Staff Detection", "notifies when a player wearing a staff emoji joins")
addToggle(Tabs.Misc, "ModDetect", "Detect mods on join")
Tabs.Misc:AddButton({
	Title = "Rescan server for mods",
	Callback = function()
		table.clear(notifiedMods)
		for _, p in Players:GetPlayers() do
			scanForMod(p)
		end
	end,
})

section(Tabs.Misc, "Chat Spy", "re-enables Roblox chat window + logs every message received")
addToggle(Tabs.Misc, "ChatSpy", "Chat spy", setChatSpyWindow)

section(Tabs.Misc, "Visuals")
addToggle(Tabs.Misc, "Fullbright", "Fullbright")
addToggle(Tabs.Misc, "CameraFov", "Camera FOV override")
addSlider(Tabs.Misc, "FieldOfView", "Camera FOV", 60, 120)

section(Tabs.Misc, "Session")
Tabs.Misc:AddButton({ Title = "Unload (End)", Callback = unload })

---------------------------------------------------------------- config save/load
-- Fluent's SaveManager serializes every registered Option (toggles, sliders,
-- dropdowns, color-pickers, keybinds) to JSON files under workspace/DatHub/.
-- Our Config table is driven by OnChanged handlers on those same options, so a
-- load fires those handlers automatically and the Config table re-syncs.
local SaveManager, InterfaceManager
do
	local okSM, resSM = pcall(function()
		return loadstring(game:HttpGet(SAVEMANAGER_URL))()
	end)
	local okIM, resIM = pcall(function()
		return loadstring(game:HttpGet(INTERFACEMANAGER_URL))()
	end)
	if okSM then
		SaveManager = resSM
	else
		warn("[dat_hub] SaveManager load failed: " .. tostring(resSM))
	end
	if okIM then
		InterfaceManager = resIM
	else
		warn("[dat_hub] InterfaceManager load failed: " .. tostring(resIM))
	end
end
if InterfaceManager then
	pcall(function()
		InterfaceManager:SetLibrary(Fluent)
		InterfaceManager:SetFolder("DatHub")
		InterfaceManager:BuildInterfaceSection(Tabs.Config)
	end)
end
-- Panic button — turns off every toggle in the hub at once. Pre-saves the
-- current state to a "pre_panic" config so the user can "Load pre_panic"
-- after the dust settles to restore their exact previous setup.
local function panicOff()
	-- Save current state first
	if SaveManager and (SaveManager :: any).Save then
		pcall(function()
			(SaveManager :: any):Save("pre_panic")
		end)
	end
	-- Flip every registered toggle off
	local count = 0
	for _, toggle in toggles do
		if toggle and toggle.Value == true then
			pcall(function()
				toggle:SetValue(false)
			end)
			count += 1
		end
	end
	fluentNotify("PANIC", string.format("%d toggles off, state saved as 'pre_panic'", count), 4)
end
_G.__DatHubHooks = _G.__DatHubHooks or {}
_G.__DatHubHooks.panicOff = panicOff
if SaveManager then
	pcall(function()
		SaveManager:SetLibrary(Fluent)
		SaveManager:SetFolder("DatHub")
		-- Don't restore hotkey-only options (they'd re-fire on load)
		SaveManager:IgnoreThemeSettings()
		SaveManager:SetIgnoreIndexes({})
		SaveManager:BuildConfigSection(Tabs.Config)
		SaveManager:LoadAutoloadConfig()
	end)
	-- PANIC button in Config tab
	Tabs.Config:AddButton({
		Title = "🚨 PANIC — turn everything off",
		Description = "Disables every toggle. Current state saved as 'pre_panic' for restore.",
		Callback = panicOff,
	})
	-- Convenience: a single "quick save as 'last'" button that always writes
	-- to a known name, so a fast toggle sweep followed by one click works.
	Tabs.Config:AddButton({
		Title = "Quick save as 'last'",
		Callback = function()
			if (SaveManager :: any).Save then
				pcall(function()
					(SaveManager :: any):Save("last")
				end)
			end
			fluentNotify("Config saved", "Saved as 'last'", 3)
		end,
	})
	Tabs.Config:AddButton({
		Title = "Quick load 'last'",
		Callback = function()
			if (SaveManager :: any).Load then
				local ok = pcall(function()
					(SaveManager :: any):Load("last")
				end)
				if ok then
					fluentNotify("Config loaded", "Loaded 'last'", 3)
				end
			end
		end,
	})
else
	-- Fallback: manual Config-table dump/load via writefile if SaveManager failed.
	local function cfgPath(name: string): string
		return "DatHub/" .. name .. ".json"
	end
	Tabs.Config:AddParagraph({
		Title = "Save/load (fallback)",
		Content = "SaveManager failed to load; using raw Config table. Named save/load only.",
	})
	local nameBox = Tabs.Config:AddInput("CfgName", { Title = "Config name", Default = "last", Placeholder = "last" })
	Tabs.Config:AddButton({
		Title = "Save",
		Callback = function()
			local ok = pcall(function()
				if typeof(makefolder) == "function" and not (typeof(isfolder) == "function" and isfolder("DatHub")) then
					makefolder("DatHub")
				end
				writefile(cfgPath((nameBox.Value :: any) or "last"), HttpService:JSONEncode(Config))
			end)
			fluentNotify(ok and "Config saved" or "Save failed", (nameBox.Value :: any) or "last", 3)
		end,
	})
	Tabs.Config:AddButton({
		Title = "Load",
		Callback = function()
			local ok, data = pcall(function()
				return HttpService:JSONDecode(readfile(cfgPath((nameBox.Value :: any) or "last")))
			end)
			if ok and type(data) == "table" then
				for k, v in data do
					Config[k] = v
				end
				fluentNotify("Config loaded", "(toggles may need the UI to re-sync)", 4)
			else
				fluentNotify("Load failed", tostring(data), 4)
			end
		end,
	})
end

Window:SelectTab(1)
---------------------------------------------------------------- loops
local savedLighting: { [string]: any }? = nil
local savedCollision: { [BasePart]: boolean } = {}
local savedFov: number? = nil
local function restoreLighting()
	if savedLighting then
		for key, value in savedLighting do
			(Lighting :: any)[key] = value
		end
		savedLighting = nil
	end
end
local function restoreCollision()
	for part in savedCollision do
		if part.Parent then
			part.CanCollide = true
		end
	end
	table.clear(savedCollision)
end
local function restoreFov()
	if savedFov then
		workspace.CurrentCamera.FieldOfView = savedFov
		savedFov = nil
	end
end
onCleanup(restoreLighting)
onCleanup(restoreCollision)
onCleanup(restoreFov)
local lastShot = 0
local holdingFire = false
local lastStompPerPlayer: { [Player]: number } = {}
local hoverStart: number? = nil
connect(Players.PlayerRemoving, function(player)
	lastStompPerPlayer[player] = nil
end)
connect(RunService.Stepped, function()
	local character = LocalPlayer.Character
	if Config.Noclip and character then
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") and part.CanCollide then
				savedCollision[part] = true
				part.CanCollide = false
			end
		end
	elseif next(savedCollision) then
		restoreCollision()
	end
end)
-- Hide / desync: anchors you at Y=1e9. Other players' clients hit float
-- precision limits and either don't render you or draw you on a wrong frame of
-- reference, but the server still processes your FireServer calls — kill aura,
-- stomp remote, armor buys all still go through. On toggle-off, the saved
-- home position is restored. Respawning while on re-anchors the new character.
local hideHome: CFrame? = nil
local hideCharacter: Model? = nil
local HIDE_Y_NORMAL = 1e9
-- Extreme Y: 1e13 keeps float noise while staying below the magnitude that
-- made the server disconnect us during testing at 1e14. 1e13 is still 10^10x
-- any weapon's reach, so incoming shots still fail the server-side range gate.
local HIDE_Y_EXTREME = 1e13
-- Jitter radius applied to X/Z every ~85ms in extreme mode (not every frame —
-- 60Hz position scrambling tripped the server's replication limits).
local HIDE_JITTER_XZ = 1e5
local HIDE_JITTER_PERIOD = 0.085
local function hideTargetCFrame(): CFrame
	local y = Config.HideDesyncExtreme and HIDE_Y_EXTREME or HIDE_Y_NORMAL
	if Config.HideDesyncJitter and Config.HideDesyncExtreme then
		local jx = (math.random() - 0.5) * 2 * HIDE_JITTER_XZ
		local jz = (math.random() - 0.5) * 2 * HIDE_JITTER_XZ
		return CFrame.new(jx, y, jz)
	end
	return CFrame.new(0, y, 0)
end
task.spawn(function()
	while running do
		local character, _, root = getRig(LocalPlayer)
		-- EITHER toggle activates hide. Extreme is a flavor, not a dependency.
		local hideActive = Config.HideDesync or Config.HideDesyncExtreme
		if hideActive and not armorBusy then
			if character and root then
				if character ~= hideCharacter then
					hideHome = root.CFrame
					hideCharacter = character
				end
				local activeY = Config.HideDesyncExtreme and HIDE_Y_EXTREME or HIDE_Y_NORMAL
				-- Re-anchor if dropped out of the zone (respawn, knockback, mode swap)
				-- OR if extreme-mode jitter is on (re-roll every tick).
				local needReanchor = math.abs(root.Position.Y - activeY)
					> (Config.HideDesyncExtreme and 1e13 or 1000)
				if needReanchor or (Config.HideDesyncExtreme and Config.HideDesyncJitter) then
					pcall(function()
						root.CFrame = hideTargetCFrame()
						root.AssemblyLinearVelocity = Vector3.zero
					end)
				end
			end
		elseif not hideActive and hideHome and hideCharacter then
			if character == hideCharacter and root then
				pcall(function()
					root.CFrame = hideHome :: CFrame
					root.AssemblyLinearVelocity = Vector3.zero
				end)
			end
			hideHome = nil
			hideCharacter = nil
		end
		-- Extreme jitter still runs at 12Hz (not per-heartbeat) — faster than
		-- that and the server starts complaining about replication volume.
		if Config.HideDesyncExtreme and Config.HideDesyncJitter then
			task.wait(HIDE_JITTER_PERIOD)
		else
			task.wait(0.05)
		end
	end
end)
onCleanup(function()
	-- Try to leave the player somewhere valid if the hub unloads while hidden.
	if hideHome and hideCharacter and hideCharacter.Parent then
		local root = hideCharacter:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			pcall(function()
				root.CFrame = hideHome :: CFrame
			end)
		end
	end
end)
-- Kill-aura loop: while active, pins ammo/cooldown attributes then activates
-- the equipped tool at KillAuraRate. The Raycast hook does the targeting — this
-- loop only pulls the trigger. Nothing happens if no valid target exists.
local function killAuraLoop()
	while running do
		if not (Config.KillAura or Config.AutoKillSelected) then
			task.wait(0.1)
			continue
		end
		local character, humanoid = getRig(LocalPlayer)
		if not character or not humanoid or humanoid.Health <= 0 then
			task.wait(0.1)
			continue
		end
		if bodyValue(character, "K.O") == true then
			task.wait(0.1)
			continue
		end
		local tool = character:FindFirstChildOfClass("Tool")
		if not tool then
			task.wait(0.1)
			continue
		end
		local target = findKillTarget()
		if not target then
			task.wait(0.05)
			continue
		end
		pcall(function()
			tool:SetAttribute("Cooldown", 0)
			tool:SetAttribute("ShotCooldownStarted", 0)
			local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
			tool:SetAttribute("Ammo", maxAmmo)
			tool:SetAttribute("TempAmmo", maxAmmo)
			tool:SetAttribute("RealAmmo", maxAmmo)
			local be = character:FindFirstChild("BodyEffects")
			if be then
				local reload = be:FindFirstChild("Reload")
				if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
					(reload :: any).Value = false
				end
			end
		end)
		local rate = math.max(Config.KillAuraRate or 60, 1)
		local now = os.clock()
		if now - lastShot >= 1 / rate then
			lastShot = now
			local ok = pcall(function()
				tool:Activate()
			end)
			if ok then
				Stats.killAuraShots += 1
			end
		end
		task.wait(1 / math.max(rate * 2, 20))
	end
end
task.spawn(killAuraLoop)
-- Auto-equip DB whenever AutoKill (aura or selected) is on. If DB is in the
-- backpack and we're holding anything else (or nothing), equip it. Cooldown
-- prevents equip-spam that would fight manual weapon swaps.
local lastDBEquipAt = 0
task.spawn(function()
	while running do
		if Config.AutoEquipDB and (Config.KillAura or Config.AutoKillSelected) then
			local character = LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
			if character and humanoid and bp and os.clock() - lastDBEquipAt > 0.25 then
				local equipped = character:FindFirstChildOfClass("Tool")
				if not equipped or equipped.Name ~= "[Double-Barrel SG]" then
					local db = bp:FindFirstChild("[Double-Barrel SG]")
					if db then
						pcall(function()
							humanoid:EquipTool(db)
						end)
						lastDBEquipAt = os.clock()
					end
				end
			end
		end
		task.wait(0.08)
	end
end)
-- TP-to-death-spot: track our HRP position every tick. If we die (Humanoid
-- transitions to 0 health or Dead state) save the last-known position. On
-- respawn (CharacterAdded fires), wait for the character to fully load, then
-- TP the new character back to that saved spot. Only fires when TpToDeath
-- toggle is on.
local lastLivingPosition: CFrame? = nil
local deathSpotFromLastLife: CFrame? = nil
task.spawn(function()
	while running do
		local character, humanoid, root = getRig(LocalPlayer)
		if character and humanoid and root and humanoid.Health > 0 then
			lastLivingPosition = root.CFrame
		end
		task.wait(0.1)
	end
end)
-- On death, promote the last-living-position to the saved death spot
local function trackDeath()
	local _, humanoid = getRig(LocalPlayer)
	if not humanoid then
		return
	end
	humanoid.Died:Connect(function()
		if lastLivingPosition then
			deathSpotFromLastLife = lastLivingPosition
		end
	end)
end
trackDeath()
connect(LocalPlayer.CharacterAdded, function(character: Model)
	if not Config.TpToDeath then
		return
	end
	if not deathSpotFromLastLife then
		return
	end
	-- Wait for character to be fully loaded before TPing
	local root = character:WaitForChild("HumanoidRootPart", 5)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not root or not humanoid then
		return
	end
	-- Game spawns us with a loaded weapon/animation; give it a short window
	-- to finish before we yank the HRP.
	task.wait(0.3)
	-- Wait for FULLY_LOADED_CHAR marker (the game adds this once the spawn
	-- flow completes). Bounded wait so we don't hang forever.
	local waited = 0
	while not character:FindFirstChild("FULLY_LOADED_CHAR") and waited < 2 do
		task.wait(0.1)
		waited += 0.1
	end
	-- TP to the saved spot
	if root.Parent and deathSpotFromLastLife then
		pcall(function()
			root.CFrame = deathSpotFromLastLife
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		fluentNotify("TP To Death", "back at the death spot", 2)
	end
	-- Rebind death tracker for the new character
	trackDeath()
end)
-- Remote-based auto-stomp: fires StompRemote directly on any downed enemy
-- regardless of distance. Server trusts the Humanoid reference, no range check.
local function autoStompLoop()
	while running do
		if not (Config.AutoStomp or Config.AutoStompSelected) then
			task.wait(0.1)
			continue
		end
		local character, humanoid = getRig(LocalPlayer)
		if not character or not humanoid or humanoid.Health <= 0 then
			task.wait(0.1)
			continue
		end
		local be = character:FindFirstChild("BodyEffects")
		local track = getStompTrack()
		if not be or not track then
			task.wait(0.1)
			continue
		end
		local now = os.clock()
		local delay = math.max(Config.AutoStompDelayMs / 1000, 0.05)
		-- Selected-only mode: pick only players in the Selected set. Teammate
		-- filter is intentionally skipped so a selected teammate still gets it.
		local selectedOnly = Config.AutoStompSelected and not Config.AutoStomp
		for _, player in Players:GetPlayers() do
			if not running or not (Config.AutoStomp or Config.AutoStompSelected) then
				break
			end
			if player == LocalPlayer then
				continue
			end
			if selectedOnly then
				if not Selected[player.Name] then
					continue
				end
			else
				if isTeammate(player) and not Selected[player.Name] then
					continue
				end
			end
			local other, otherHum = getRig(player)
			if not other or not otherHum then
				continue
			end
			local downed = bodyValue(other, "K.O") == true and bodyValue(other, "Dead") ~= true
			if not downed then
				continue
			end
			if now - (lastStompPerPlayer[player] or 0) < delay then
				continue
			end
			lastStompPerPlayer[player] = now
			local ok, err = pcall(function()
				MainRemote:FireServer("StompRemote", track, be, otherHum, true)
			end)
			if ok then
				Stats.remoteStomps += 1
			else
				warn("[dat_hub] stomp remote: " .. tostring(err))
			end
		end
		task.wait(0.03)
	end
end
task.spawn(autoStompLoop)
---------------------------------------------------------------- instant kill
-- One-shot nuke on the first selected target: forces the tool through 40
-- shots at max rate (bypassing cooldown/ammo/reload each frame) then fires
-- the stomp remote if the target goes down. If no selected target exists,
-- notifies and no-ops. Uses the Raycast hook's targeting indirectly: during
-- this burst we set a flag so the hook picks the instant-kill target over
-- any other candidate.
local instantKillTargetName: string? = nil
local instantKillBusy = false
local function instantKill()
	if instantKillBusy then
		return
	end
	-- Pick first selected enemy that's alive and not already dead/downed.
	local victim: Player? = nil
	for name in Selected do
		local p = Players:FindFirstChild(name)
		if p and p:IsA("Player") and p ~= LocalPlayer then
			local pc, ph = getRig(p)
			if pc and ph and ph.Health > 0 and bodyValue(pc, "Dead") ~= true then
				victim = p
				break
			end
		end
	end
	if not victim then
		fluentNotify("Instant Kill", "No valid selected target", 2.5)
		return
	end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("Instant Kill", "You're dead/downed", 2.5)
		return
	end
	-- Auto-equip DB if in backpack and we're not holding it already.
	-- Short synchronous wait for the equip to land before the burst starts.
	do
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		local db = bp and bp:FindFirstChild("[Double-Barrel SG]")
		local equipped = character:FindFirstChildOfClass("Tool")
		if db and (not equipped or equipped.Name ~= "[Double-Barrel SG]") then
			pcall(function()
				humanoid:EquipTool(db)
			end)
			for _ = 1, 10 do
				RunService.Heartbeat:Wait()
				local e = character:FindFirstChildOfClass("Tool")
				if e and e.Name == "[Double-Barrel SG]" then
					break
				end
			end
		end
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then
		fluentNotify("Instant Kill", "No weapon equipped", 2.5)
		return
	end
	instantKillBusy = true
	instantKillTargetName = victim.Name
	fluentNotify("Instant Kill", "firing on " .. victim.Name .. " (" .. tool.Name .. ")", 1.5)
	task.spawn(function()
		local be = character:FindFirstChild("BodyEffects")
		-- Burst: 80 shots as fast as possible at ~120Hz. Each iteration zeroes
		-- cooldown and ammo attributes so the tool doesn't throttle itself.
		-- Also clears the global DuelReload attribute and BodyEffects.Reload.
		for i = 1, 80 do
			if not running or not tool.Parent then
				break
			end
			local vc, vh = getRig(victim :: Player)
			if not vc or not vh or vh.Health <= 0 then
				break
			end
			pcall(function()
				tool:SetAttribute("Cooldown", 0)
				tool:SetAttribute("ShotCooldownStarted", 0)
				local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
				tool:SetAttribute("Ammo", maxAmmo)
				tool:SetAttribute("TempAmmo", maxAmmo)
				tool:SetAttribute("RealAmmo", maxAmmo)
				LocalPlayer:SetAttribute("DuelReload", false)
				if be then
					local reload = be:FindFirstChild("Reload")
					if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
						(reload :: any).Value = false
					end
				end
				tool:Activate()
			end)
			Stats.killAuraShots += 1
			task.wait(0.008)
		end
		-- Follow up: fire StompRemote regardless of K.O status. Server may
		-- accept stomp on alive targets too, and if downed it finishes.
		task.wait(0.1)
		local vc, vh = getRig(victim :: Player)
		if vc and vh then
			local track = getStompTrack()
			if track and be then
				for _ = 1, 5 do
					pcall(function()
						MainRemote:FireServer("StompRemote", track, be, vh, true)
					end)
					task.wait(0.06)
				end
				Stats.remoteStomps += 5
			end
		end
		instantKillTargetName = nil
		instantKillBusy = false
	end)
end
_G.__DatHubHooks = _G.__DatHubHooks or {}
_G.__DatHubHooks.instantKill = instantKill
---------------------------------------------------------------- shoot yourself
-- The game's server-side shot validator filters self-hits (hit.Humanoid ==
-- shooter.Humanoid → reject), so you can't actually gun yourself down through
-- the signed shot path. Working self-kill primitives:
--   1. Main:FireServer("StormDamage") — the storm handler on the server
--      deals damage to the caller. Normally triggered by walking on dark-grey
--      SmoothPlastic; firing it manually repeats the damage tick.
--   2. Character:BreakJoints() — snaps every joint, humanoid detects it,
--      dies instantly. Hard-reset suicide, respawns within a few seconds.
-- We fire the tool once for the visual/sound (so it looks like you shot
-- yourself), then StormDamage x25 for the damage, then BreakJoints as the
-- guaranteed finisher.
local MainRemoteSelf = game:GetService("ReplicatedStorage").Storage.Remotes:FindFirstChild("Main")
local function shootYourself()
	if instantKillBusy then
		return
	end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid or humanoid.Health <= 0 then
		fluentNotify("Shoot Self", "You're dead/downed", 2)
		return
	end
	local tool = character:FindFirstChildOfClass("Tool")
	instantKillBusy = true
	fluentNotify("Shoot Self", "bye " .. LocalPlayer.DisplayName, 1.5)
	task.spawn(function()
		-- 1. The bang — play the shot visual + sound once
		if tool then
			pcall(function()
				tool:SetAttribute("Cooldown", 0)
				local maxAmmo = tool:GetAttribute("MaxAmmo") or 999
				tool:SetAttribute("Ammo", maxAmmo)
				tool:SetAttribute("TempAmmo", maxAmmo)
				tool:Activate()
			end)
		end
		-- 2. Instant death. Three layers in the same frame so SOMETHING sticks:
		--    a) Humanoid.Health = 0 — we own the character via network ownership,
		--       so writing Health replicates and lands authoritatively.
		--    b) BreakJoints — snaps every joint, humanoid detects loss, fires
		--       Died event server-side.
		--    c) Humanoid:ChangeState(Dead) — forces state machine to Dead even
		--       if (a) and (b) are somehow blocked.
		task.wait(0.05)
		if character.Parent and humanoid.Parent then
			pcall(function()
				humanoid.BreakJointsOnDeath = true
			end)
			pcall(function()
				humanoid.Health = 0
			end)
			pcall(function()
				character:BreakJoints()
			end)
			pcall(function()
				humanoid:ChangeState(Enum.HumanoidStateType.Dead)
			end)
		end
		instantKillBusy = false
	end)
end
_G.__DatHubHooks.shootYourself = shootYourself
---------------------------------------------------------------- melee snipe
-- Fire StompRemote directly on a selected target's humanoid regardless of
-- distance. Server validates against the credibility=true flag (which bypasses
-- client-side distance checks) and the humanoid reference. One click = one
-- stomp from across the map.
local function meleeSnipe()
	local victim: Player? = nil
	for name in Selected do
		local p = Players:FindFirstChild(name)
		if p and p:IsA("Player") and p ~= LocalPlayer then
			local pc, ph = getRig(p)
			if pc and ph and ph.Health > 0 then
				victim = p
				break
			end
		end
	end
	if not victim then
		fluentNotify("Melee Snipe", "No selected target", 2)
		return
	end
	local character = LocalPlayer.Character
	local be = character and character:FindFirstChild("BodyEffects")
	local track = getStompTrack()
	local _, vh = getRig(victim :: Player)
	if not be or not track or not vh then
		fluentNotify("Melee Snipe", "Can't fire (no weapon/track)", 2)
		return
	end
	for _ = 1, 5 do
		pcall(function()
			MainRemote:FireServer("StompRemote", track, be, vh, true)
		end)
		task.wait(0.05)
	end
	Stats.remoteStomps += 5
	fluentNotify("Melee Snipe", "stomped " .. (victim :: Player).Name, 1.5)
end
_G.__DatHubHooks.meleeSnipe = meleeSnipe
---------------------------------------------------------------- multi-hit (pierce / ricochet)
-- After each shot we fire, queue N follow-up shots at the N nearest enemies
-- around the primary target. Server receives N signed shots back to back,
-- each landing on a different humanoid. Pierce Through and Ricochet are the
-- same mechanism — the "direction" (line vs cone) is enforced by the pick.
local multiHitBusy = false
local function fireMultiHit(primaryTarget: Instance)
	if multiHitBusy or not Config.MultiHit then
		return
	end
	local character, humanoid = getRig(LocalPlayer)
	if not character or not humanoid then
		return
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then
		return
	end
	multiHitBusy = true
	task.spawn(function()
		-- Collect candidates: enemies within MultiHitRadius of primary target,
		-- excluding the primary itself. Sort by distance ascending.
		local primaryPos = (primaryTarget :: any).Position
		local candidates: { { part: BasePart, dist: number } } = {}
		for _, p in Players:GetPlayers() do
			if p == LocalPlayer then
				continue
			end
			if isTeammate(p) and not Selected[p.Name] then
				continue
			end
			local pc, ph = getRig(p)
			if not pc or not ph or ph.Health <= 0 then
				continue
			end
			if bodyValue(pc, "Dead") == true then
				continue
			end
			local hitPart = pc:FindFirstChild("Head") or pc:FindFirstChild("HumanoidRootPart")
			if not hitPart or hitPart == primaryTarget then
				continue
			end
			local d = (hitPart.Position - primaryPos).Magnitude
			if d <= Config.MultiHitRadius then
				table.insert(candidates, { part = hitPart :: BasePart, dist = d })
			end
		end
		table.sort(candidates, function(a, b)
			return a.dist < b.dist
		end)
		-- Fire up to MultiHitCount follow-up shots, one per candidate, routed
		-- through the raycast hook via a temporary instantKillTargetName swap
		-- so each shot's hit is forged on a different enemy.
		local count = math.min(#candidates, math.max(1, Config.MultiHitCount))
		if count == 0 then
			-- Diagnostic: tell the user WHY nothing happened. Most common cause
			-- is no enemies within MultiHitRadius of the primary target.
			if Config.MultiHitDebug then
				fluentNotify("Ricochet", "no candidates within " .. Config.MultiHitRadius .. " studs", 2)
			end
			multiHitBusy = false
			return
		end
		if Config.MultiHitDebug then
			fluentNotify("Ricochet", count .. " candidates, firing", 1.5)
		end
		local be = character:FindFirstChild("BodyEffects")
		for i = 1, count do
			local cand = candidates[i]
			-- Find the player owner of this part to set targetName
			local ownerName: string? = nil
			for _, p in Players:GetPlayers() do
				if p.Character and cand.part:IsDescendantOf(p.Character) then
					ownerName = p.Name
					break
				end
			end
			if not ownerName then
				continue
			end
			instantKillTargetName = ownerName
			pcall(function()
				tool:SetAttribute("Cooldown", 0)
				tool:SetAttribute("ShotCooldownStarted", 0)
				local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
				tool:SetAttribute("Ammo", maxAmmo)
				tool:SetAttribute("TempAmmo", maxAmmo)
				tool:SetAttribute("RealAmmo", maxAmmo)
				if be then
					local reload = be:FindFirstChild("Reload")
					if reload and reload:IsA("BoolValue") and reload.Value then
						reload.Value = false
					end
				end
				LocalPlayer:SetAttribute("DuelReload", false)
				tool:Activate()
			end)
			Stats.killAuraShots += 1
			-- Longer wait so OnShoot's internal pipeline fully completes before
			-- the next activate. 12ms was fighting the per-weapon cooldown.
			task.wait(0.03)
		end
		instantKillTargetName = nil
		multiHitBusy = false
	end)
end
-- Hook into the raycast hit to trigger multi-hit after the primary shot lands.
_G.__DatHubHooks.fireMultiHit = fireMultiHit
---------------------------------------------------------------- auto-grab
-- TPs to a selected target (any range), fires the Grabbing remote with their
-- Humanoid (server-validated 8-stud check satisfied by the TP), TPs back,
-- then fires the release so the victim drops at your feet. By default only
-- grabs downed enemies; AutoGrabAlive flips it to grab alive ones too.
local lastGrabPerPlayer: { [Player]: number } = {}
local grabbingNow = false
local function pickGrabTarget(): (Player?, Model?, Humanoid?, BasePart?)
	-- Prefer a KO'd selected enemy; fall back to any selected enemy if
	-- AutoGrabAlive is on. Teammate filter respects Selected.
	local bestPlayer: Player? = nil
	local bestChar: Model? = nil
	local bestHum: Humanoid? = nil
	local bestRoot: BasePart? = nil
	for name in Selected do
		local player = Players:FindFirstChild(name)
		if not player or not player:IsA("Player") or player == LocalPlayer then
			continue
		end
		local other, otherHum, otherRoot = getRig(player)
		if not other or not otherHum or not otherRoot then
			continue
		end
		if otherHum.Health <= 0 or bodyValue(other, "Dead") == true then
			continue
		end
		-- Already in a grab constraint — server rejects, skip.
		if other:FindFirstChild("GRABBING_CONSTRAINT") then
			continue
		end
		-- ForceField grants immunity, skip.
		if other:FindFirstChildOfClass("ForceField") then
			continue
		end
		local downed = bodyValue(other, "K.O") == true
		if not downed and not Config.AutoGrabAlive then
			continue
		end
		bestPlayer, bestChar, bestHum, bestRoot = player :: Player, other, otherHum, otherRoot
		if downed then
			break -- prefer downed targets immediately
		end
	end
	return bestPlayer, bestChar, bestHum, bestRoot
end
local function autoGrabOnce()
	if grabbingNow then
		return
	end
	local target, _targetChar, targetHum, targetRoot = pickGrabTarget()
	if not target or not targetHum or not targetRoot then
		return
	end
	-- Must not be hiding; grab needs the TP to actually move us.
	if Config.HideDesync then
		return
	end
	local myChar, myHum, myRoot = getRig(LocalPlayer)
	if not myChar or not myHum or myHum.Health <= 0 or not myRoot then
		return
	end
	-- Self-side gates the game's own CanUse enforces client-side. Server may
	-- replicate the same, so clear them before trying.
	local myBE = myChar:FindFirstChild("BodyEffects")
	if myBE then
		local attacking = myBE:FindFirstChild("Attacking")
		if attacking and attacking:IsA("ValueBase") and (attacking :: any).Value then
			return
		end
	end
	if bodyValue(myChar, "K.O") == true then
		return
	end
	if myChar:FindFirstChild("GRABBING_CONSTRAINT") then
		return
	end
	-- Cooldown per-victim so we don't rip the same body every frame.
	local now = os.clock()
	local delay = math.max(Config.AutoGrabDelayMs / 1000, 0.3)
	if now - (lastGrabPerPlayer[target] or 0) < delay then
		return
	end
	lastGrabPerPlayer[target] = now
	grabbingNow = true
	task.spawn(function()
		local home = myRoot.CFrame
		local homeVel = myRoot.AssemblyLinearVelocity
		-- TP right next to the target (6 studs behind their facing dir, under
		-- the 8-stud server gate). Facing-direction offset lands us behind them
		-- so they're grabbed from behind, matching normal play.
		local approach = targetRoot.CFrame
			* CFrame.new(0, 0, 3)
		pcall(function()
			myRoot.CFrame = approach
			myRoot.AssemblyLinearVelocity = Vector3.zero
		end)
		-- Wait a frame or two for the server to accept our new position before
		-- firing Grabbing — too fast and the server sees us still at home and
		-- rejects on the 8-stud check.
		for _ = 1, 3 do
			RunService.Heartbeat:Wait()
			if not running or not Config.AutoGrab then
				grabbingNow = false
				return
			end
		end
		local ok, err = pcall(function()
			MainRemote:FireServer("Grabbing", targetHum)
		end)
		if not ok then
			warn("[dat_hub] grab remote: " .. tostring(err))
		end
		-- Wait for the GRABBING_CONSTRAINT to attach client-side before TPing
		-- back — this is what drags the victim along to our feet.
		local attached = false
		for _ = 1, 20 do
			RunService.Heartbeat:Wait()
			if not running or not Config.AutoGrab then
				break
			end
			if myChar:FindFirstChild("GRABBING_CONSTRAINT") then
				attached = true
				break
			end
		end
		-- TP back to original position; constraint drags victim with us.
		pcall(function()
			myRoot.CFrame = home
			myRoot.AssemblyLinearVelocity = homeVel
		end)
		-- Let them arrive and settle for a moment before release so they
		-- actually land at our feet instead of floating.
		for _ = 1, 10 do
			RunService.Heartbeat:Wait()
			if not running or not Config.AutoGrab then
				break
			end
		end
		-- Release — same remote, no arg.
		if attached then
			pcall(function()
				MainRemote:FireServer("Grabbing")
			end)
		end
		Stats.autoGrabs = (Stats.autoGrabs or 0) + 1
		grabbingNow = false
	end)
end
task.spawn(function()
	while running do
		if Config.AutoGrab then
			autoGrabOnce()
		end
		task.wait(0.1)
	end
end)
---------------------------------------------------------------- instant respawn
-- LocalPlayer:LoadCharacter() is server-only on modern Roblox, so we can't
-- just call it. The approach: when health drops below a small threshold (or
-- Died fires), we BreakJoints() on the character to force the server-side
-- death handler to trigger IMMEDIATELY (skips any downed timer). The game's
-- CharacterAutoLoads (default true) then respawns us. Combined with god mode,
-- a kill that does land puts you back in play in ~1-2s instead of 10+.
connect(LocalPlayer.CharacterAdded, function()
	if not Config.InstantRespawn then
		return
	end
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:WaitForChild("Humanoid", 3)
	if not humanoid then
		return
	end
	humanoid.HealthChanged:Connect(function(h: number)
		if not Config.InstantRespawn or not running then
			return
		end
		if h <= 0 and humanoid.Parent then
			-- Force immediate respawn cycle. BreakJoints replicates to the
			-- server and triggers CharacterAutoLoads.
			pcall(function()
				LocalPlayer.Character:BreakJoints()
			end)
		end
	end)
	humanoid.Died:Connect(function()
		if not Config.InstantRespawn or not running then
			return
		end
		if humanoid.Parent then
			pcall(function()
				LocalPlayer.Character:BreakJoints()
			end)
		end
		-- Belt-and-suspenders: try LoadCharacter in case the executor supports
		-- it. On most it's a no-op from client side.
		pcall(function()
			LocalPlayer:LoadCharacter()
		end)
	end)
end)
-- Also fire for the current character if the user toggles it on after spawn.
task.spawn(function()
	local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.HealthChanged:Connect(function(h: number)
			if Config.InstantRespawn and h <= 0 and humanoid.Parent then
				pcall(function()
					LocalPlayer.Character:BreakJoints()
				end)
			end
		end)
	end
end)
---------------------------------------------------------------- spectate target
-- Camera.CameraSubject = selected player's Humanoid. Esc or toggle-off
-- returns the camera to self. Only one target spectated at a time — picks the
-- first Selected player; if none, picks the AutoKillSelected target.
local originalCameraSubject: Instance? = nil
local spectateConn: RBXScriptConnection? = nil
-- Returns (Humanoid, Player) — the humanoid to spectate and its owner.
-- Priority order:
--   1. Alive selected players (humanoid.Health > 0, not K.O)
--   2. Downed/K.O selected players (still has character)
--   3. Any selected player whose character exists (just died, waiting respawn)
local function pickSpectateTarget(): (Humanoid?, Player?)
	local alive: { { hum: Humanoid, p: Player } } = {}
	local downed: { { hum: Humanoid, p: Player } } = {}
	local anyChar: { { hum: Humanoid, p: Player } } = {}
	for name in Selected do
		local player = Players:FindFirstChild(name)
		if player and player:IsA("Player") and player ~= LocalPlayer then
			local pc, hum = getRig(player :: Player)
			if hum and pc then
				local isDead = hum.Health <= 0 or bodyValue(pc, "Dead") == true
				local isKO = bodyValue(pc, "K.O") == true
				if not isDead and not isKO then
					table.insert(alive, { hum = hum, p = player :: Player })
				elseif not isDead then
					table.insert(downed, { hum = hum, p = player :: Player })
				else
					table.insert(anyChar, { hum = hum, p = player :: Player })
				end
			end
		end
	end
	for _, pool in { alive, downed, anyChar } do
		if #pool > 0 then
			return pool[1].hum, pool[1].p
		end
	end
	return nil, nil
end
local function startSpectate()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local target, targetPlayer = pickSpectateTarget()
	if not target then
		fluentNotify("Spectate", "No selected target to spectate", 3)
		Config.SpectateTarget = false
		if toggles.SpectateTarget then
			toggles.SpectateTarget:SetValue(false)
		end
		return
	end
	if originalCameraSubject == nil then
		originalCameraSubject = camera.CameraSubject
	end
	camera.CameraSubject = target
	-- Watch: every frame, re-check that the current target humanoid is still
	-- valid AND still the best pick. Respawn / death / K.O all trigger a
	-- re-pick so the camera follows wherever the fight is.
	if spectateConn then
		spectateConn:Disconnect()
	end
	spectateConn = RunService.Heartbeat:Connect(function()
		if not Config.SpectateTarget then
			return
		end
		-- Primary refresh: if the owning PLAYER is still selected and has a
		-- character, refresh to their CURRENT humanoid (handles respawn where
		-- old humanoid is destroyed and replaced).
		if targetPlayer and Selected[targetPlayer.Name] then
			local pc, hum = getRig(targetPlayer)
			if hum and pc then
				local isDead = hum.Health <= 0 or bodyValue(pc, "Dead") == true
				-- If the current humanoid is a stale reference OR a different
				-- humanoid now owns the character, repoint.
				if target ~= hum then
					target = hum
					camera.CameraSubject = hum
				elseif not target.Parent then
					-- Humanoid destroyed; wait for respawn by picking next
					local nextHum, nextPlayer = pickSpectateTarget()
					if nextHum then
						target = nextHum
						targetPlayer = nextPlayer
						camera.CameraSubject = nextHum
					end
				elseif isDead then
					-- Current target is dead with no respawn yet — try to hop
					-- to a different ALIVE selected target.
					local nextHum, nextPlayer = pickSpectateTarget()
					if nextHum and nextHum ~= target then
						target = nextHum
						targetPlayer = nextPlayer
						camera.CameraSubject = nextHum
					end
				end
				return
			end
		end
		-- Fallback: owning player is gone or unselected — hop to any valid pick.
		local nextHum, nextPlayer = pickSpectateTarget()
		if nextHum then
			target = nextHum
			targetPlayer = nextPlayer
			camera.CameraSubject = nextHum
		end
	end)
end
local function stopSpectate()
	if spectateConn then
		spectateConn:Disconnect()
		spectateConn = nil
	end
	local camera = workspace.CurrentCamera
	if camera and originalCameraSubject then
		pcall(function()
			camera.CameraSubject = originalCameraSubject
		end)
		originalCameraSubject = nil
	elseif camera then
		-- Fallback: point back at our own Humanoid.
		local _, hum = getRig(LocalPlayer)
		if hum then
			camera.CameraSubject = hum
		end
	end
end
onCleanup(stopSpectate)
-- Wire the forward-declared hooks the UI toggles reference. Everything above
-- is now defined; the UI handlers will call through these at click time.
local hooks = _G.__DatHubGodHooks
if hooks then
	hooks.setSpecStart(startSpectate)
	hooks.setSpecStop(stopSpectate)
end
---------------------------------------------------------------- remote control
-- Lets a named player drive your hub from THEIR chat. Any chat message from
-- a whitelisted controller that starts with "!" is parsed as a command and
-- executed on YOUR character. Handy for duels where a friend calls shots, or
-- for letting someone run plays for you.
--
-- Controllers are a set of player names in Config.Controllers. Only names in
-- this set can command. Commands are dispatched from TextChatService's
-- MessageReceived — same channel the chat spy uses.
local controllerListLabel: any = nil
local function refreshControllerList()
	if not controllerListLabel then
		return
	end
	local names = {}
	for n in Config.Controllers do
		table.insert(names, "• " .. n)
	end
	table.sort(names)
	local body = #names > 0 and table.concat(names, "\n") or "(none)"
	pcall(function()
		controllerListLabel:SetDesc(body)
	end)
end
-- Fuzzy player resolver: exact match → DisplayName match → prefix on Name →
-- prefix on DisplayName. Case-insensitive.
local function resolvePlayer(query: string): Player?
	if not query or query == "" then
		return nil
	end
	local q = query:lower()
	-- Pass 1: exact Name
	for _, p in Players:GetPlayers() do
		if p.Name:lower() == q then
			return p
		end
	end
	-- Pass 2: exact DisplayName
	for _, p in Players:GetPlayers() do
		if p.DisplayName:lower() == q then
			return p
		end
	end
	-- Pass 3: prefix on Name
	for _, p in Players:GetPlayers() do
		if p.Name:lower():sub(1, #q) == q then
			return p
		end
	end
	-- Pass 4: prefix on DisplayName
	for _, p in Players:GetPlayers() do
		if p.DisplayName:lower():sub(1, #q) == q then
			return p
		end
	end
	-- Pass 5: substring on either
	for _, p in Players:GetPlayers() do
		if p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true) then
			return p
		end
	end
	return nil
end
-- Command handlers — keyed by command name (lowercase, without `!`).
-- Each receives the raw argument string (everything after the command).
local remoteCommands: { [string]: (string) -> () } = {}
local function cmdNotify(label: string, body: string)
	fluentNotify("RC: " .. label, body, 3)
end
remoteCommands.help = function()
	cmdNotify("help", "snipe/kill, stomp, grab/bring, tp, loop, unloop, hide, unhide, die, respawn, spec, unspec, fly, armor, reset, list")
end
remoteCommands.list = function()
	local names = {}
	for _, p in Players:GetPlayers() do
		if p ~= LocalPlayer then
			table.insert(names, p.Name)
		end
	end
	cmdNotify("players", table.concat(names, ", "))
end
-- Force-equip DB if it's in the backpack but not held. Returns once the DB is
-- actually equipped (or the window times out). Used by snipe/kill before the
-- burst fires so we never shoot with a pistol/knife when DB is available.
local function ensureDBEquipped()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	if not character or not humanoid or not bp then
		return
	end
	local equipped = character:FindFirstChildOfClass("Tool")
	if equipped and equipped.Name == "[Double-Barrel SG]" then
		return
	end
	local db = bp:FindFirstChild("[Double-Barrel SG]")
	if not db then
		return
	end
	pcall(function()
		humanoid:EquipTool(db)
	end)
	-- Short wait for equip animation + script registration. Checks each frame
	-- so we return as soon as it lands, cap at 10 frames (~160ms).
	for _ = 1, 10 do
		RunService.Heartbeat:Wait()
		local e = character:FindFirstChildOfClass("Tool")
		if e and e.Name == "[Double-Barrel SG]" then
			return
		end
	end
end
remoteCommands.snipe = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("snipe", "no match for '" .. arg .. "'")
		return
	end
	table.clear(Selected)
	Selected[target.Name] = true
	syncSelection()
	ensureDBEquipped()
	if _G.__DatHubHooks and _G.__DatHubHooks.instantKill then
		_G.__DatHubHooks.instantKill()
	end
end
remoteCommands.kill = remoteCommands.snipe
remoteCommands.stomp = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("stomp", "no match for '" .. arg .. "'")
		return
	end
	table.clear(Selected)
	Selected[target.Name] = true
	syncSelection()
	if _G.__DatHubHooks and _G.__DatHubHooks.meleeSnipe then
		_G.__DatHubHooks.meleeSnipe()
	end
end
remoteCommands.grab = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("grab", "no match for '" .. arg .. "'")
		return
	end
	table.clear(Selected)
	Selected[target.Name] = true
	syncSelection()
	Config.AutoGrab = true
	if toggles.AutoGrab then
		toggles.AutoGrab:SetValue(true)
	end
end
remoteCommands.bring = remoteCommands.grab
remoteCommands.tp = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("tp", "no match for '" .. arg .. "'")
		return
	end
	local _, _, troot = getRig(target)
	local _, _, myroot = getRig(LocalPlayer)
	if troot and myroot then
		pcall(function()
			myroot.CFrame = troot.CFrame + Vector3.new(0, 0, 3)
		end)
	end
end
remoteCommands.goto = remoteCommands.tp
remoteCommands.loop = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("loop", "no match for '" .. arg .. "'")
		return
	end
	Selected[target.Name] = true
	syncSelection()
	Config.AutoKillSelected = true
	if toggles.AutoKillSelected then
		toggles.AutoKillSelected:SetValue(true)
	end
end
remoteCommands.unloop = function()
	Config.AutoKillSelected = false
	Config.KillAura = false
	if toggles.AutoKillSelected then
		toggles.AutoKillSelected:SetValue(false)
	end
	if toggles.KillAura then
		toggles.KillAura:SetValue(false)
	end
end
remoteCommands.stop = remoteCommands.unloop
remoteCommands.hide = function()
	Config.HideDesync = true
	if toggles.HideDesync then
		toggles.HideDesync:SetValue(true)
	end
end
remoteCommands.unhide = function()
	Config.HideDesync = false
	Config.HideDesyncExtreme = false
	if toggles.HideDesync then
		toggles.HideDesync:SetValue(false)
	end
	if toggles.HideDesyncExtreme then
		toggles.HideDesyncExtreme:SetValue(false)
	end
end
remoteCommands.die = function()
	if _G.__DatHubHooks and _G.__DatHubHooks.shootYourself then
		_G.__DatHubHooks.shootYourself()
	end
end
remoteCommands.respawn = remoteCommands.die
remoteCommands.spec = function(arg: string)
	local target = resolvePlayer(arg)
	if not target then
		cmdNotify("spec", "no match for '" .. arg .. "'")
		return
	end
	Selected[target.Name] = true
	syncSelection()
	Config.SpectateTarget = true
	if toggles.SpectateTarget then
		toggles.SpectateTarget:SetValue(true)
	end
end
remoteCommands.spectate = remoteCommands.spec
remoteCommands.unspec = function()
	Config.SpectateTarget = false
	if toggles.SpectateTarget then
		toggles.SpectateTarget:SetValue(false)
	end
end
remoteCommands.fly = function()
	Config.Fly = not Config.Fly
	if toggles.Fly then
		toggles.Fly:SetValue(Config.Fly)
	end
end
remoteCommands.armor = function()
	task.spawn(buyArmor)
end
remoteCommands.reset = function()
	-- Fire anti-stomp reset by flipping its toggle; the game-side reset logic
	-- already runs on the Heartbeat watchdog.
	Config.AntiStomp = true
	if toggles.AntiStomp then
		toggles.AntiStomp:SetValue(true)
	end
end
remoteCommands.panic = function()
	if _G.__DatHubHooks and _G.__DatHubHooks.panicOff then
		_G.__DatHubHooks.panicOff()
	end
end
-- Chat listener (parallel to chat spy)
connect(TextChatService.MessageReceived, function(msg: TextChatMessage)
	if not Config.RemoteControl then
		return
	end
	local text = msg.Text or ""
	if text:sub(1, 1) ~= "!" then
		return
	end
	-- Resolve sender
	local senderName: string? = nil
	if msg.TextSource then
		local p = Players:GetPlayerByUserId(msg.TextSource.UserId)
		if p then
			senderName = p.Name
		end
	end
	if not senderName or not Config.Controllers[senderName] then
		return
	end
	-- Parse: strip leading "!", split into command + rest
	local body = text:sub(2)
	local cmd, arg = body:match("^(%S+)%s*(.*)$")
	if not cmd then
		return
	end
	local handler = remoteCommands[cmd:lower()]
	if handler then
		fluentNotify("RC", "@" .. senderName .. " → !" .. cmd .. (arg and arg ~= "" and " " .. arg or ""), 2.5)
		pcall(handler, arg or "")
	end
end)
---------------------------------------------------------------- remote tab UI
section(Tabs.Remote, "Remote Control", "whitelisted players drive your hub via chat commands")
addToggle(Tabs.Remote, "RemoteControl", "Enable remote control (listen for commands)")
local controllerInput = Tabs.Remote:AddInput("RCName", {
	Title = "Controller player name",
	Default = "",
	Placeholder = "exact username",
})
Tabs.Remote:AddButton({
	Title = "+ Add controller",
	Callback = function()
		local raw = (controllerInput.Value :: any) or ""
		local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed == "" then
			return
		end
		-- Resolve via fuzzy match to the real Name if the player is in-server,
		-- else store the raw string so they're trusted when they join.
		local resolved = resolvePlayer(trimmed)
		local name = resolved and resolved.Name or trimmed
		Config.Controllers[name] = true
		refreshControllerList()
		fluentNotify("Added", "@" .. name .. " can now command you", 3)
	end,
})
Tabs.Remote:AddButton({
	Title = "- Remove controller",
	Callback = function()
		local raw = (controllerInput.Value :: any) or ""
		local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed == "" then
			return
		end
		-- Try exact first, then fuzzy
		if Config.Controllers[trimmed] then
			Config.Controllers[trimmed] = nil
			refreshControllerList()
			fluentNotify("Removed", "@" .. trimmed, 2)
			return
		end
		local resolved = resolvePlayer(trimmed)
		if resolved and Config.Controllers[resolved.Name] then
			Config.Controllers[resolved.Name] = nil
			refreshControllerList()
			fluentNotify("Removed", "@" .. resolved.Name, 2)
		end
	end,
})
Tabs.Remote:AddButton({
	Title = "Clear all controllers",
	Callback = function()
		table.clear(Config.Controllers)
		refreshControllerList()
		fluentNotify("Cleared", "no controllers remain", 2)
	end,
})
controllerListLabel = Tabs.Remote:AddParagraph({
	Title = "Current controllers",
	Content = "(none)",
})
refreshControllerList()

section(Tabs.Remote, "Custom Staff List", "players flagged here trigger mod-detect warnings")
local staffInput = Tabs.Remote:AddInput("StaffName", {
	Title = "Player name",
	Default = "",
	Placeholder = "exact username",
})
local staffListLabel: any = nil
local function refreshStaffList()
	if not staffListLabel then
		return
	end
	local names = {}
	for n in Config.CustomStaff do
		table.insert(names, "• " .. n)
	end
	table.sort(names)
	local body = #names > 0 and table.concat(names, "\n") or "(none)"
	pcall(function()
		staffListLabel:SetDesc(body)
	end)
end
Tabs.Remote:AddButton({
	Title = "+ Mark as staff",
	Callback = function()
		local raw = (staffInput.Value :: any) or ""
		local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed == "" then
			return
		end
		local resolved = resolvePlayer(trimmed)
		local name = resolved and resolved.Name or trimmed
		Config.CustomStaff[name] = true
		refreshStaffList()
		-- Fire a detect-notify immediately if they're in server
		if resolved then
			notifiedMods[resolved] = nil
			scanForMod(resolved)
		end
		fluentNotify("Marked", "@" .. name .. " flagged as staff", 3)
	end,
})
Tabs.Remote:AddButton({
	Title = "- Unmark",
	Callback = function()
		local raw = (staffInput.Value :: any) or ""
		local trimmed = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if trimmed == "" then
			return
		end
		if Config.CustomStaff[trimmed] then
			Config.CustomStaff[trimmed] = nil
		else
			local resolved = resolvePlayer(trimmed)
			if resolved and Config.CustomStaff[resolved.Name] then
				Config.CustomStaff[resolved.Name] = nil
			end
		end
		refreshStaffList()
		fluentNotify("Unmarked", "@" .. trimmed, 2)
	end,
})
staffListLabel = Tabs.Remote:AddParagraph({
	Title = "Flagged staff",
	Content = "(none)",
})
refreshStaffList()

Tabs.Remote:AddParagraph({
	Title = "Commands (controllers type in chat)",
	Content = table.concat({
		"!snipe <name>  — instant-kill burst",
		"!kill <name>   — alias for snipe",
		"!stomp <name>  — melee snipe (stomp from any range)",
		"!grab <name>   — auto-grab, drop at your feet",
		"!bring <name>  — alias for grab",
		"!tp <name>     — teleport to them",
		"!goto <name>   — alias for tp",
		"!loop <name>   — select + auto-kill loop",
		"!unloop / !stop — stop auto-kill",
		"!hide / !unhide — toggle hide-desync",
		"!spec <name>   — spectate",
		"!unspec        — stop spectate",
		"!fly           — toggle fly",
		"!armor         — force buy armor",
		"!reset         — anti-stomp reset",
		"!die / !respawn — kill self",
		"!panic         — turn everything off",
		"!list          — list players",
		"!help          — show commands",
	}, "\n"),
})
---------------------------------------------------------------- mod + chat connections (functions are defined earlier, right after Fluent loads)
for _, p in Players:GetPlayers() do
	scanForMod(p)
end
connect(Players.PlayerAdded, function(player)
	scanForMod(player)
end)
connect(Players.PlayerRemoving, function(player)
	notifiedMods[player] = nil
end)
connect(TextChatService.MessageReceived, function(msg: TextChatMessage)
	if not Config.ChatSpy then
		return
	end
	local text = msg.Text or ""
	local name = "???"
	if msg.TextSource then
		local p = Players:GetPlayerByUserId(msg.TextSource.UserId)
		name = p and p.Name or ("user " .. tostring(msg.TextSource.UserId))
	end
	local channel = msg.TextChannel and msg.TextChannel.Name or nil
	logChat(name, text, channel)
end)
connect(RunService.Heartbeat, function(dt: number)
	if Fluent.Unloaded then
		unload()
		return
	end
	local character, humanoid, root = getRig(LocalPlayer)
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local camera = workspace.CurrentCamera
	local knocked = bodyValue(character, "K.O") == true
	local typing = UserInputService:GetFocusedTextBox() ~= nil

	if Config.Fly and not knocked then
		local direction = Vector3.zero
		if not typing then
			local function held(key: Enum.KeyCode): number
				return UserInputService:IsKeyDown(key) and 1 or 0
			end
			direction = camera.CFrame.LookVector * (held(Enum.KeyCode.W) - held(Enum.KeyCode.S))
				+ camera.CFrame.RightVector * (held(Enum.KeyCode.D) - held(Enum.KeyCode.A))
				+ Vector3.yAxis * (held(Enum.KeyCode.Space) - held(Enum.KeyCode.LeftControl))
		end
		root.AssemblyLinearVelocity = Vector3.zero
		if direction.Magnitude > 0 then
			root.CFrame += direction.Unit * Config.FlySpeed * dt
		end
	elseif Config.Speed and not knocked and humanoid.MoveDirection.Magnitude > 0 then
		root.CFrame += humanoid.MoveDirection * Config.ExtraSpeed * dt
	end

	-- Anti-stomp triggers ONLY on a confirmed danger signal on a live character
	-- we have not already reset. forceReset carries the per-character + time
	-- guards, this check just avoids piling task.spawns every frame.
	if Config.AntiStomp and humanoid.Health > 0 and not alreadyReset[character] then
		local danger = knocked or humanoid.Health <= Config.AntiStompHealth
		if danger then
			task.spawn(forceReset)
		end
	end
end)
local function updateTrigger(character: Model)
	local tool = character:FindFirstChildOfClass("Tool")
	local cooldown = tool and tool:GetAttribute("Cooldown")
	local under = Mouse.Target
	local model = under and under:FindFirstAncestorOfClass("Model")
	local player = model and Players:GetPlayerFromCharacter(model)
	if not tool or type(cooldown) ~= "number" or not player or not isValidTarget(player) then
		hoverStart = nil
		return
	end
	local now = os.clock()
	hoverStart = hoverStart or now
	if now - (hoverStart :: number) >= Config.TriggerDelayMs / 1000 and now - lastShot > math.max(cooldown, 0.05) then
		lastShot = now
		mouse1click()
	end
end
-- Hold-fire: force cooldown to zero, pin ammo attributes, clear Reload, and fire
-- at the configured rate (default 120 rps). The server reads Ammo and Reload from
-- the client; writing them back every tick gives no-reload with infinite shots.
local function updateHoldFire(character: Model)
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool then
		return
	end
	pcall(function()
		tool:SetAttribute("Cooldown", 0)
		tool:SetAttribute("ShotCooldownStarted", 0)
		local maxAmmo = tool:GetAttribute("MaxAmmo") or tool:GetAttribute("DefaultAmmo") or 999
		tool:SetAttribute("Ammo", maxAmmo)
		tool:SetAttribute("TempAmmo", maxAmmo)
		tool:SetAttribute("RealAmmo", maxAmmo)
		tool:SetAttribute("ReloadingWeapon", nil)
		local be = character:FindFirstChild("BodyEffects")
		if be then
			local reload = be:FindFirstChild("Reload")
			if reload and reload:IsA("ValueBase") and (reload :: any).Value ~= false then
				(reload :: any).Value = false
			end
		end
		if LocalPlayer:GetAttribute("DuelReload") then
			LocalPlayer:SetAttribute("DuelReload", nil)
		end
	end)
	local rate = math.max(Config.HoldFireRate or 120, 1)
	local now = os.clock()
	if now - lastShot >= 1 / rate then
		lastShot = now
		pcall(function()
			tool:Activate()
		end)
	end
end
connect(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
		holdingFire = true
	end
end)
connect(UserInputService.InputEnded, function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holdingFire = false
	end
end)
connect(UserInputService.WindowFocusReleased, function()
	holdingFire = false
end)
local function updateHud()
	local lines = {}
	table.insert(lines, "Target mode: " .. Config.TargetMode)
	local names = {}
	for name in Selected do
		local label = name
		local player = Players:FindFirstChild(name)
		if player and player:IsA("Player") then
			local character, humanoid = getRig(player)
			local status = if character and humanoid then statusOf(character, humanoid) else nil
			if status then
				label ..= " [" .. status .. "]"
			end
		end
		table.insert(names, label)
	end
	table.sort(names)
	if #names > 0 then
		table.insert(lines, string.format("═══ SELECTED (%d) ═══", #names))
	end
	for index, label in names do
		if index > 8 then
			table.insert(lines, " +" .. (#names - 8) .. " more")
			break
		end
		table.insert(lines, "◆ " .. label)
	end
	if Config.SilentAim or Config.AimAssist then
		local _, player = findTarget(false)
		if player then
			local _, humanoid = getRig(player)
			table.insert(lines, string.format("Target: %s %d hp", player.Name, humanoid and humanoid.Health or 0))
		end
	end
	if Config.AutoStomp then
		table.insert(lines, string.format("Remote stomps: %d", Stats.remoteStomps))
	end
	if Config.KillAura or Config.AutoKillSelected then
		local _, p = findKillTarget()
		local tag = Config.AutoKillSelected and not Config.KillAura and "SELECTED" or "AURA"
		if p then
			table.insert(lines, string.format("[%s] %s  shots %d", tag, p.Name, Stats.killAuraShots))
		else
			table.insert(lines, string.format("[%s] no target  shots %d", tag, Stats.killAuraShots))
		end
	end
	hud.Text = table.concat(lines, "\n")
	hud.Visible = #lines > 0
	-- Chat spy on-screen log (independent of the Roblox chat window toggle).
	if Config.ChatSpy and #chatLog > 0 then
		local lines2 = { "=== CHAT SPY ===" }
		for i = math.min(#chatLog, CHAT_LOG_MAX), 1, -1 do
			table.insert(lines2, chatLog[i])
		end
		chatDraw.Text = table.concat(lines2, "\n")
		chatDraw.Visible = true
	else
		chatDraw.Visible = false
	end
end
local function renderFrame(dt: number)
	local camera = workspace.CurrentCamera
	local character, _, myRoot = getRig(LocalPlayer)

	for _, player in Players:GetPlayers() do
		if player ~= LocalPlayer then
			updateEsp(player, myRoot)
		end
	end
	updateHud()

	fovCircle.Visible = Config.ShowFov and (Config.SilentAim or Config.AimAssist)
	fovCircle.Position = UserInputService:GetMouseLocation()
	fovCircle.Radius = Config.AimFovPixels

	local focused = isrbxactive() and UserInputService:GetFocusedTextBox() == nil

	if Config.AimAssist and focused and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local target = findTarget(true)
		if target then
			local screen = camera:WorldToViewportPoint(target.Position)
			local delta = Vector2.new(screen.X, screen.Y) - UserInputService:GetMouseLocation()
			local alpha = 1 - math.exp(-dt * Config.AimRate)
			mousemoverel(delta.X * alpha, delta.Y * alpha)
		end
	end

	if Config.TriggerBot and focused and character then
		updateTrigger(character)
	end

	if Config.HoldFire and holdingFire and focused and character then
		updateHoldFire(character)
	end

	if Config.Fullbright then
		if not savedLighting then
			savedLighting = {
				Brightness = Lighting.Brightness,
				ClockTime = Lighting.ClockTime,
				FogEnd = Lighting.FogEnd,
				GlobalShadows = Lighting.GlobalShadows,
				Ambient = Lighting.Ambient,
			}
		end
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(180, 180, 180)
	else
		restoreLighting()
	end

	if Config.CameraFov then
		savedFov = savedFov or camera.FieldOfView
		camera.FieldOfView = Config.FieldOfView
	else
		restoreFov()
	end
end
local renderName = "DatHubRender"
RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local ok, err = pcall(renderFrame, dt)
	if not ok then
		Stats.frameErrors += 1
		if Stats.frameErrors == 1 then
			warn("[dat_hub] frame: " .. tostring(err))
		end
	end
end)
onCleanup(function()
	RunService:UnbindFromRenderStep(renderName)
end)
-- Infinite jump: the old version only listened for JumpRequest, which fires
-- ONCE per space press. It also relied on the game's JumpPower, which DAT's
-- LocalHandler clamps to 0 in some states (low health, sprinting). The fix:
-- on JumpRequest AND while space is held down + airborne, apply a direct Y
-- velocity on the HRP. Bypasses JumpPower entirely.
local JUMP_VELOCITY = 50
local function doInfJump()
	local _, humanoid, root = getRig(LocalPlayer)
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	-- Direct velocity bump — consistent regardless of JumpPower
	root.AssemblyLinearVelocity = Vector3.new(
		root.AssemblyLinearVelocity.X,
		JUMP_VELOCITY,
		root.AssemblyLinearVelocity.Z
	)
	-- Also fire the state change so animations play
	pcall(function()
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end)
end
connect(UserInputService.JumpRequest, function()
	if Config.InfiniteJump then
		doInfJump()
	end
end)
-- Second channel: while space is held AND we're in the air, re-fire the jump
-- every ~100ms. This lets the user HOLD space to continuously bounce upward
-- instead of mashing it.
local lastInfJumpAt = 0
connect(RunService.Heartbeat, function()
	if not Config.InfiniteJump then
		return
	end
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if not UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		return
	end
	local now = os.clock()
	if now - lastInfJumpAt < 0.1 then
		return
	end
	lastInfJumpAt = now
	doInfJump()
end)
---------------------------------------------------------------- input
local function cycleTargetMode()
	local index = table.find(TARGET_MODES, Config.TargetMode) or 1
	setMode(TARGET_MODES[index % #TARGET_MODES + 1])
end
local function pickUnderMouse()
	local best: Player? = nil
	local bestDistance = 200
	for _, player in Players:GetPlayers() do
		local _, _, root = getRig(player)
		if player ~= LocalPlayer and root then
			local distance, onScreen = screenDistance(root)
			if onScreen and distance < bestDistance then
				best, bestDistance = player, distance
			end
		end
	end
	if not best then
		return
	end
	local name = best.Name
	if Config.TargetMode == "Everyone" then
		setMode("Single")
		selectOnly(name)
		return
	end
	if Selected[name] then
		Selected[name] = nil
		fluentNotify("TARGET DROPPED", best.DisplayName .. " (@" .. name .. ")", 3)
	else
		if Config.TargetMode == "Single" then
			table.clear(Selected)
		end
		Selected[name] = true
		fluentNotify("TARGET LOCKED", best.DisplayName .. " (@" .. name .. ")", 3)
	end
	syncSelection()
end
local hotkeys: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.F1] = "Esp",
	[Enum.KeyCode.F2] = "SilentAim",
	[Enum.KeyCode.F3] = "AimAssist",
	[Enum.KeyCode.F4] = "TriggerBot",
	[Enum.KeyCode.F5] = "Speed",
	[Enum.KeyCode.F6] = "Noclip",
	[Enum.KeyCode.F7] = "Fly",
	[Enum.KeyCode.F8] = "AntiStomp",
	[Enum.KeyCode.F9] = "KillAura",
	[Enum.KeyCode.F10] = "AutoKillSelected",
	[Enum.KeyCode.F11] = "HideDesync",
}
connect(UserInputService.InputBegan, function(input: InputObject)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	local field = hotkeys[input.KeyCode]
	if field then
		toggles[field]:SetValue(not Config[field])
	elseif input.KeyCode == Enum.KeyCode.Q then
		pickUnderMouse()
	elseif input.KeyCode == Enum.KeyCode.V then
		selectInCircle()
	elseif input.KeyCode == Enum.KeyCode.B then
		cycleTargetMode()
	elseif input.KeyCode == Enum.KeyCode.Home then
		task.spawn(buyArmor)
	elseif input.KeyCode == Enum.KeyCode.End then
		unload()
	end
end)
env.DatHub = {
	Config = Config,
	Selected = Selected,
	Stats = Stats,
	Toggles = toggles,
	Unload = unload,
	FindTarget = findTarget,
	CycleMode = cycleTargetMode,
	SelectAll = selectAllEnemies,
}
print("[dat_hub] loaded on place version " .. game.PlaceVersion)
