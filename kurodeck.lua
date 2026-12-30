local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer or Players.PlayerAdded:Wait()
local playerGui = player:WaitForChild("PlayerGui")

local GUI_NAME = "kurodeck/phungminhhoa"
local MENU_BG_IMAGE_ID = "rbxassetid://95162088913233"

local oldGui = playerGui:FindFirstChild(GUI_NAME)
if oldGui then oldGui:Destroy() end

local DEFAULT_CONFIG_TEXT = [[{"GrassDetailStrands":0,"GrayCharactersOnFixLag":true,"KeepDivePortalOnFixLag":true,"VfxFolders":["PortalFX","DivePortal","Effects"]}]]

local JSON_PROFILE = {
	GrassDetailStrands = 0,
	DebugSkyGray = true,
	KeepDivePortalOnFixLag = true,
	GrayCharactersOnFixLag = true,
}

local CONFIG = {
	LockTtl = 12.0,
	MaxLocks = 2048,
	QueueBudget = 220,
	RaceInterval = 1.5,
	WaterOffsetY = -2.5,
	MinSpeed = 16,
	MaxSpeed = 120,
	DefaultSpeed = 48,
	MinJump = 50,
	MaxJump = 180,
	DefaultJump = 105,
}

local VFX_CONTAINER_HINTS = {
	effect = true, effects = true, vfx = true, fx = true,
	clienteffects = true, visuals = true, fxfolder = true,
	debris = true, aura = true, skill = true, skills = true,
	abilities = true, attacks = true, combat = true,
	hitbox = true, projectile = true, projectiles = true,
	beam = true, beams = true, rays = true, orbs = true,
	chunks = true, shockwaves = true, portal = true, portals = true,
	diveportal = true, portalfx = true,
}

local VFX_NAME_HINTS = {
	"vfx", "fx", "effect", "aura", "slash", "wave", "ring", "orb",
	"bolt", "lightning", "beam", "trail", "portal", "dome", "sphere",
	"spike", "burst", "impact", "flare", "glow", "energy", "blast", "dive",
}

local MAP_NAME_HINTS = {
	"wall", "floor", "ceiling", "roof", "door", "window", "pillar",
	"column", "arch", "stair", "stairs", "terrain", "ground", "building",
	"house", "castle", "tree", "leaf", "leaves", "crate", "barrel", "box",
}

local customVfxFolders: { [string]: boolean } = {}

local lockedColors = {
	{ Color = Color3.fromRGB(255, 255, 255), Label = "W", DarkText = true },
	{ Color = Color3.fromRGB(16, 16, 20),     Label = "B", DarkText = false },
	{ Color = Color3.fromRGB(255, 55, 65) },
	{ Color = Color3.fromRGB(255, 130, 35) },
	{ Color = Color3.fromRGB(255, 215, 50),  DarkText = true },
	{ Color = Color3.fromRGB(55, 215, 95),   DarkText = true },
	{ Color = Color3.fromRGB(45, 215, 235),  DarkText = true },
	{ Color = Color3.fromRGB(55, 125, 255) },
	{ Color = Color3.fromRGB(165, 80, 255) },
	{ Color = Color3.fromRGB(255, 80, 185) },
}

local colorPresets = {
	{ Name = "Dive Portal (BLF)", Desc = "Vàng sáng chói", Accent = Color3.fromRGB(255,235,30),  Particle = Color3.fromRGB(255,250,75), Beam = Color3.fromRGB(255,225,20), Part = Color3.fromRGB(255,255,145) },
	{ Name = "Lôi Tím",           Desc = "Tím điện neon",  Accent = Color3.fromRGB(178,70,255),  Particle = Color3.fromRGB(200,75,255), Beam = Color3.fromRGB(142,36,255), Part = Color3.fromRGB(224,102,255) },
	{ Name = "Lôi Đỏ",            Desc = "Đỏ rực tia sét", Accent = Color3.fromRGB(255,50,65),   Particle = Color3.fromRGB(255,40,60),  Beam = Color3.fromRGB(255,75,43),  Part = Color3.fromRGB(217,20,42) },
	{ Name = "Lôi Xanh Lá",       Desc = "Xanh lá neon",   Accent = Color3.fromRGB(35,225,110),  Particle = Color3.fromRGB(43,255,120), Beam = Color3.fromRGB(0,214,92),   Part = Color3.fromRGB(105,255,158) },
	{ Name = "Cầu vồng",          Desc = "Phân chi tiết",  Accent = Color3.fromRGB(120,210,255), Particle = Color3.fromRGB(255,65,95),  Beam = Color3.fromRGB(45,235,255), Part = Color3.fromRGB(185,85,255) },
}

local state = {
	applied = false,
	fixLag = false,
	walkOnWater = false,
	speedBoost = false,
	highJump = false,
	speedValue = CONFIG.DefaultSpeed,
	jumpValue = CONFIG.DefaultJump,
	autoV3 = false,
	autoV4 = false,
	activeGroup = "ParticleTrail",
	hue = 0.15,
	sat = 0.75,
	val = 1.0,
	selected = colorPresets[1].Particle,
	fixLagConfigRaw = DEFAULT_CONFIG_TEXT,
}

local addedColors: { Color3 } = {}
local confirmedColors: { Color3 } = {}
local groupAssignments = {
	ParticleTrail = colorPresets[1].Particle,
	BeamLight = colorPresets[1].Beam,
	PartMesh = colorPresets[1].Part,
}

type LockEntry = { conn: RBXScriptConnection?, expiresAt: number }
local originalProps: { [Instance]: any } = {}
local activeLocks: { [Instance]: LockEntry } = {}
local lockCount = 0
local queue: { Instance } = {}
local queuedSet: { [Instance]: boolean } = {}
local lagBackup: { [Instance]: any } = {}
local savedHumanoid: { WalkSpeed: number?, JumpPower: number?, JumpHeight: number?, UseJumpPower: boolean? } = {}
local connections: { RBXScriptConnection } = {}

local function trackConn(conn: RBXScriptConnection)
	table.insert(connections, conn)
	return conn
end

-- ==================== MOVEMENT ====================
local waterPart = Instance.new("Part")
waterPart.Name = "KuroDeckWaterFloor"
waterPart.Size = Vector3.new(28, 1, 28)
waterPart.Anchored = true
waterPart.CanCollide = false
waterPart.Transparency = 1
waterPart.Parent = workspace

local function jumpPowerToHeight(jp: number): number
	local g = workspace.Gravity > 0 and workspace.Gravity or 196.2
	return (jp * jp) / (2 * g)
end

local function applyMovementStats(_dt: number?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end

	if savedHumanoid.WalkSpeed == nil then
		savedHumanoid.WalkSpeed = hum.WalkSpeed
		savedHumanoid.UseJumpPower = hum.UseJumpPower
		savedHumanoid.JumpPower = hum.JumpPower
		savedHumanoid.JumpHeight = hum.JumpHeight
	end

	if state.speedBoost then
		if hum.WalkSpeed ~= state.speedValue then hum.WalkSpeed = state.speedValue end
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and hum.MoveDirection.Magnitude > 0.05 then
			local currentHoriz = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
			if currentHoriz < (state.speedValue * 0.72) then
				local dir = hum.MoveDirection.Unit
				local targetVel = dir * state.speedValue
				root.AssemblyLinearVelocity = Vector3.new(targetVel.X, root.AssemblyLinearVelocity.Y, targetVel.Z)
			end
		end
	elseif savedHumanoid.WalkSpeed and hum.WalkSpeed ~= savedHumanoid.WalkSpeed then
		hum.WalkSpeed = savedHumanoid.WalkSpeed
	end

	if state.highJump then
		pcall(function() hum.UseJumpPower = true end)
		if hum.JumpPower ~= state.jumpValue then hum.JumpPower = state.jumpValue end
		pcall(function() hum.JumpHeight = jumpPowerToHeight(state.jumpValue) end)
	else
		if savedHumanoid.UseJumpPower ~= nil then pcall(function() hum.UseJumpPower = savedHumanoid.UseJumpPower end) end
		if savedHumanoid.JumpPower and hum.JumpPower ~= savedHumanoid.JumpPower then hum.JumpPower = savedHumanoid.JumpPower end
		if savedHumanoid.JumpHeight and hum.JumpHeight ~= savedHumanoid.JumpHeight then hum.JumpHeight = savedHumanoid.JumpHeight end
	end
end

trackConn(player.CharacterAdded:Connect(function()
	task.wait(0.35)
	table.clear(savedHumanoid)
	applyMovementStats()
end))

-- ==================== BỘ LỌC VFX CHIÊU ====================
local function isCharacterPart(obj: Instance): boolean
	for _, plr in ipairs(Players:GetPlayers()) do
		local c = plr.Character
		if c and obj:IsDescendantOf(c) then return true end
	end
	return false
end

local function isVfxInstance(obj: Instance): boolean
	return obj:IsA("ParticleEmitter")
		or obj:IsA("Trail")
		or obj:IsA("Beam")
		or obj:IsA("Light")
		or obj:IsA("Highlight")
end

local function isToolVfx(obj: Instance): boolean
	local char = player.Character
	local backpack = player:FindFirstChild("Backpack")
	if char and obj:IsDescendantOf(char) and obj:FindFirstAncestorOfClass("Tool") then return true end
	if backpack and obj:IsDescendantOf(backpack) and obj:FindFirstAncestorOfClass("Tool") then return true end
	return false
end

local function hasVfxAncestor(obj: Instance): boolean
	local cur = obj.Parent
	for _ = 1, 8 do
		if not cur or cur == workspace then break end
		local n = string.lower(cur.Name)
		if VFX_CONTAINER_HINTS[n] or customVfxFolders[n] then return true end
		for _, hint in ipairs(VFX_NAME_HINTS) do
			if string.find(n, hint, 1, true) then return true end
		end
		cur = cur.Parent
	end
	return false
end

local function looksLikeMapPropName(obj: Instance): boolean
	local n = string.lower(obj.Name)
	for _, hint in ipairs(MAP_NAME_HINTS) do
		if string.find(n, hint, 1, true) then return true end
	end
	return false
end

local function hasVfxChildren(obj: Instance): boolean
	for _, ch in ipairs(obj:GetChildren()) do
		if isVfxInstance(ch) or ch:IsA("Attachment") then return true end
	end
	return false
end

local function isSkillMeshOrPart(obj: Instance): boolean
	if not (obj:IsA("BasePart") or obj:IsA("MeshPart")) then return false end
	if obj == waterPart or looksLikeMapPropName(obj) then return false end
	if hasVfxAncestor(obj) or isToolVfx(obj) or hasVfxChildren(obj) then return true end

	if obj.Material == Enum.Material.Neon or obj.Material == Enum.Material.ForceField then
		if obj.Anchored and obj.Transparency == 0 and obj.Size.Magnitude > 140 then
			return false
		end
		return true
	end

	if obj:IsA("MeshPart") and (not obj.Anchored or obj.Transparency >= 0.15) then
		return true
	end
	if (not obj.Anchored) and obj.Transparency >= 0.1 then
		return true
	end
	return false
end

local function remapSequence(seq: ColorSequence, target: Color3): ColorSequence
	local kps = seq.Keypoints
	if #kps == 0 then return ColorSequence.new(target) end
	local out = table.create(#kps)
	for i, kp in ipairs(kps) do
		local lum = (kp.Value.R + kp.Value.G + kp.Value.B) / 3
		local factor = math.clamp(0.58 + lum * 0.85, 0.35, 1.35)
		out[i] = ColorSequenceKeypoint.new(kp.Time, Color3.new(
			math.clamp(target.R * factor, 0, 1),
			math.clamp(target.G * factor, 0, 1),
			math.clamp(target.B * factor, 0, 1)
		))
	end
	return ColorSequence.new(out)
end

local function isProtected(obj: Instance): boolean
	if obj == waterPart or obj:IsA("Terrain") or obj:IsDescendantOf(playerGui) then return true end
	local char = player.Character
	if char and obj:IsDescendantOf(char) then
		if obj:FindFirstAncestorOfClass("Tool") then return false end
		return not isVfxInstance(obj)
	end
	local cur = obj.Parent
	for _ = 1, 5 do
		if not cur then break end
		if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then return true end
		cur = cur.Parent
	end
	if (obj:IsA("BasePart") or obj:IsA("MeshPart")) and not isSkillMeshOrPart(obj) then
		return true
	end
	return false
end

local function getTargetProp(obj: Instance): string?
	if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Light") then return "Color" end
	if obj:IsA("Highlight") then return "FillColor" end
	if obj:IsA("SpecialMesh") and hasVfxAncestor(obj.Parent or obj) then return "VertexColor" end
	if (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) and (obj:FindFirstAncestorOfClass("BillboardGui") or obj:FindFirstAncestorOfClass("SurfaceGui")) then
		return "ImageColor3"
	end
	if isSkillMeshOrPart(obj) then return "Color" end
	return nil
end

local function backupOnce(obj: Instance)
	if originalProps[obj] then return end
	if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
		originalProps[obj] = { Kind = "Seq", Color = obj.Color, LightEmission = obj.LightEmission }
	elseif obj:IsA("Light") then
		originalProps[obj] = { Kind = "Light", Color = obj.Color, Brightness = obj.Brightness }
	elseif obj:IsA("Highlight") then
		originalProps[obj] = { Kind = "HL", Fill = obj.FillColor, Outline = obj.OutlineColor }
	elseif obj:IsA("SpecialMesh") then
		originalProps[obj] = { Kind = "Mesh", VertexColor = obj.VertexColor }
	elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
		originalProps[obj] = { Kind = "Img", ImageColor3 = obj.ImageColor3 }
	elseif isSkillMeshOrPart(obj) then
		originalProps[obj] = { Kind = "SkillPart", Color = obj.Color }
	end
end

local function paintObject(obj: Instance)
	if not state.applied or isProtected(obj) then return end
	local colP = groupAssignments.ParticleTrail or state.selected
	local colB = groupAssignments.BeamLight or state.selected
	local colM = groupAssignments.PartMesh or state.selected
	backupOnce(obj)

	if obj:IsA("ParticleEmitter") or obj:IsA("Trail") then
		obj.Color = remapSequence(obj.Color, colP)
		obj.LightEmission = math.max(obj.LightEmission, 0.72)
	elseif obj:IsA("Beam") then
		obj.Color = remapSequence(obj.Color, colB)
		obj.LightEmission = math.max(obj.LightEmission, 0.72)
	elseif obj:IsA("Light") then
		obj.Color, obj.Brightness = colB, math.max(obj.Brightness, 2)
	elseif obj:IsA("Highlight") then
		obj.FillColor, obj.OutlineColor = colP, colB
	elseif obj:IsA("SpecialMesh") then
		obj.VertexColor = Vector3.new(colM.R, colM.G, colM.B)
	elseif (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) and (obj:FindFirstAncestorOfClass("BillboardGui") or obj:FindFirstAncestorOfClass("SurfaceGui")) then
		obj.ImageColor3 = colP
	elseif isSkillMeshOrPart(obj) then
		obj.Color = colM
	end
end

local function releaseLock(obj: Instance)
	local e = activeLocks[obj]
	if not e then return end
	if e.conn then e.conn:Disconnect() end
	activeLocks[obj] = nil
	lockCount = math.max(0, lockCount - 1)
end

local function attachLock(obj: Instance)
	if activeLocks[obj] or isProtected(obj) then return end
	local prop = getTargetProp(obj)
	if not prop then return end
	local ok, sig = pcall(function() return obj:GetPropertyChangedSignal(prop) end)
	if not ok or not sig then return end
	if lockCount >= CONFIG.MaxLocks then
		for k in pairs(activeLocks) do releaseLock(k); break end
	end
	local e: LockEntry = { conn = nil, expiresAt = os.clock() + CONFIG.LockTtl }
	activeLocks[obj] = e
	lockCount += 1
	local busy = false
	e.conn = sig:Connect(function()
		if busy or not state.applied or os.clock() > e.expiresAt then return end
		busy = true; paintObject(obj); busy = false
	end)
	obj.Destroying:Once(function() releaseLock(obj) end)
end

local function enqueue(obj: Instance)
	if state.fixLag and not isCharacterPart(obj) and not isVfxInstance(obj) then
		if obj:IsA("Decal") or obj:IsA("Texture") then obj.Transparency = 1 end
	end
	if not state.applied or queuedSet[obj] or isProtected(obj) or not getTargetProp(obj) then return end
	queuedSet[obj] = true
	table.insert(queue, obj)
	for _, delaySec in ipairs({ 0.06, 0.22 }) do
		task.delay(delaySec, function()
			if state.applied and obj.Parent and not queuedSet[obj] and not isProtected(obj) then
				queuedSet[obj] = true
				table.insert(queue, obj)
			end
		end)
	end
end

local function resetColors()
	for obj in pairs(activeLocks) do releaseLock(obj) end
	table.clear(queue); table.clear(queuedSet)
	for obj, d in pairs(originalProps) do
		if obj and obj.Parent then
			if d.Kind == "Seq" then obj.Color, obj.LightEmission = d.Color, d.LightEmission
			elseif d.Kind == "Light" then obj.Color, obj.Brightness = d.Color, d.Brightness
			elseif d.Kind == "HL" then obj.FillColor, obj.OutlineColor = d.Fill, d.Outline
			elseif d.Kind == "Mesh" then obj.VertexColor = d.VertexColor
			elseif d.Kind == "Img" then obj.ImageColor3 = d.ImageColor3
			elseif d.Kind == "SkillPart" then obj.Color = d.Color end
		end
	end
	table.clear(originalProps)
end

local function sweepSeedTargets()
	local n = 0
	for _, root in ipairs({ player.Character, player:FindFirstChild("Backpack"), workspace.CurrentCamera }) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				enqueue(d); n += 1
				if n >= 700 then return end
			end
		end
	end
	for folderName in pairs(customVfxFolders) do
		local found = workspace:FindFirstChild(folderName, true)
		if found then
			for _, d in ipairs(found:GetDescendants()) do
				enqueue(d); n += 1
				if n >= 1000 then return end
			end
		end
	end
end

-- ==================== FIX LAG & PARSE CONFIG ====================
local function tintCharacterGrey(char: Model)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and not lagBackup[d] then
			lagBackup[d] = { Kind = "CharPart", Color = d.Color, Material = d.Material, CastShadow = d.CastShadow }
			local lum = (d.Color.R * 0.299 + d.Color.G * 0.587 + d.Color.B * 0.114)
			local g = math.clamp(lum * 0.75 + 0.18, 0.28, 0.72)
			d.Color = Color3.new(g, g, g)
			d.Material = Enum.Material.SmoothPlastic
			d.CastShadow = false
		elseif (d:IsA("Shirt") or d:IsA("Pants")) and not lagBackup[d] then
			lagBackup[d] = { Kind = "Cloth", Color3 = d.Color3 }
			d.Color3 = Color3.fromRGB(140, 140, 140)
		end
	end
end

local function applyLuaFixLag(enable: boolean)
	state.fixLag = enable
	if enable then
		lagBackup.GlobalShadows = Lighting.GlobalShadows
		lagBackup.FogEnd = Lighting.FogEnd
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 1e6
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			lagBackup.Decoration = terrain.Decoration
			terrain.Decoration = (JSON_PROFILE.GrassDetailStrands == 0) and false or terrain.Decoration
		end
		if JSON_PROFILE.GrayCharactersOnFixLag then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr.Character then tintCharacterGrey(plr.Character) end
			end
		end
		local budget = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if budget >= 700 then break end
			if isCharacterPart(d) or isVfxInstance(d) then continue end
			if d:IsA("BasePart") and d ~= waterPart and not lagBackup[d] then
				lagBackup[d] = { Kind = "Part", Material = d.Material, CastShadow = d.CastShadow }
				d.CastShadow = false
				if d.Material ~= Enum.Material.Neon then d.Material = Enum.Material.Plastic end
				budget += 1
			elseif (d:IsA("Texture") or d:IsA("Decal")) and not lagBackup[d] then
				lagBackup[d] = { Kind = "Decal", Transparency = d.Transparency }
				d.Transparency = 1
				budget += 1
			end
		end
		if JSON_PROFILE.KeepDivePortalOnFixLag and state.applied then sweepSeedTargets() end
	else
		if lagBackup.GlobalShadows ~= nil then Lighting.GlobalShadows = lagBackup.GlobalShadows end
		if lagBackup.FogEnd ~= nil then Lighting.FogEnd = lagBackup.FogEnd end
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain and lagBackup.Decoration ~= nil then terrain.Decoration = lagBackup.Decoration end
		for obj, data in pairs(lagBackup) do
			if typeof(obj) == "Instance" and type(data) == "table" and obj.Parent then
				if data.Kind == "CharPart" then
					(obj :: BasePart).Color, (obj :: BasePart).Material, (obj :: BasePart).CastShadow = data.Color, data.Material, data.CastShadow
				elseif data.Kind == "Cloth" then (obj :: any).Color3 = data.Color3
				elseif data.Kind == "Part" then (obj :: BasePart).Material, (obj :: BasePart).CastShadow = data.Material, data.CastShadow
				elseif data.Kind == "Decal" then (obj :: any).Transparency = data.Transparency end
			end
		end
		table.clear(lagBackup)
	end
end

local function applyFixLagConfigCode(rawText: string): (boolean, string)
	local trimmed = string.match(rawText or "", "^%s*(.-)%s*$") or ""
	if trimmed == "" then
		return false, "Code FixLag Config đang trống"
	end

	table.clear(customVfxFolders)
	local parsedJson = false
	local okDecode, decoded = pcall(function() return HttpService:JSONDecode(trimmed) end)
	if okDecode and type(decoded) == "table" then
		parsedJson = true
		if type(decoded.GrassDetailStrands) == "number" then
			JSON_PROFILE.GrassDetailStrands = decoded.GrassDetailStrands
		end
		if type(decoded.GrayCharactersOnFixLag) == "boolean" then
			JSON_PROFILE.GrayCharactersOnFixLag = decoded.GrayCharactersOnFixLag
		end
		if type(decoded.KeepDivePortalOnFixLag) == "boolean" then
			JSON_PROFILE.KeepDivePortalOnFixLag = decoded.KeepDivePortalOnFixLag
		end
		if type(decoded.VfxFolders) == "table" then
			for _, name in ipairs(decoded.VfxFolders) do
				if type(name) == "string" and name ~= "" then
					customVfxFolders[string.lower(name)] = true
				end
			end
		end
	else
		for line in string.gmatch(trimmed, "[^\r\n,]+") do
			local clean = string.match(line, "^%s*(.-)%s*$") or ""
			local k, v = string.match(clean, "^([%w_]+)%s*[:=]%s*(.+)$")
			if k and v then
				local kl = string.lower(k)
				local vl = string.lower(string.match(v, "^%s*(.-)%s*$") or "")
				if kl == "grassdetailstrands" then
					JSON_PROFILE.GrassDetailStrands = tonumber(vl) or 0
				elseif kl == "graycharacters" or kl == "graycharactersonfixlag" then
					JSON_PROFILE.GrayCharactersOnFixLag = (vl == "true" or vl == "1")
				elseif kl == "keepdiveportal" or kl == "keepdiveportalonfixlag" then
					JSON_PROFILE.KeepDivePortalOnFixLag = (vl == "true" or vl == "1")
				end
			elseif clean ~= "" then
				customVfxFolders[string.lower(clean)] = true
			end
		end
	end

	state.fixLagConfigRaw = trimmed
	if state.fixLag then
		applyLuaFixLag(false)
		applyLuaFixLag(true)
	end
	if state.applied then
		sweepSeedTargets()
	end
	return true, parsedJson and "Đã áp dụng JSON FixLag Config" or "Đã áp dụng Config (dạng dòng/folder)"
end

-- ==================== AUTO RACE V3 / V4 ====================
local function triggerRaceSkill(tier: string)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local comm = remotes and remotes:FindFirstChild("CommE")
	if comm and comm:IsA("RemoteEvent") then
		pcall(function()
			if tier == "V3" then comm:FireServer("ActivateAbility")
			elseif tier == "V4" then comm:FireServer("Awakening", "Check") end
		end)
	end
end

task.spawn(function()
	while playerGui.Parent do
		if state.autoV3 then triggerRaceSkill("V3") end
		if state.autoV4 then triggerRaceSkill("V4") end
		task.wait(CONFIG.RaceInterval)
	end
end)

-- ==================== UI GỐC KURODECK ====================
local screenGui = Instance.new("ScreenGui")
screenGui.Name, screenGui.ResetOnSpawn, screenGui.IgnoreGuiInset, screenGui.DisplayOrder = GUI_NAME, false, true, 999
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame", screenGui)
mainFrame.Size, mainFrame.Position, mainFrame.BackgroundTransparency, mainFrame.ClipsDescendants, mainFrame.Active =
	UDim2.fromOffset(720,356), UDim2.new(0.5,-360,0.5,-178), 1, true, true
mainFrame.Visible = true
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 18)

local bgImg = Instance.new("ImageLabel", mainFrame)
bgImg.Size, bgImg.BackgroundTransparency, bgImg.Image, bgImg.ScaleType, bgImg.ZIndex =
	UDim2.fromScale(1,1), 0, MENU_BG_IMAGE_ID, Enum.ScaleType.Crop, 1
Instance.new("UICorner", bgImg).CornerRadius = UDim.new(0, 18)

local overlay = Instance.new("Frame", mainFrame)
overlay.Size, overlay.BackgroundColor3, overlay.BackgroundTransparency, overlay.ZIndex =
	UDim2.fromScale(1,1), Color3.fromRGB(14,12,26), 0.85, 2
Instance.new("UICorner", overlay).CornerRadius = UDim.new(0, 18)

local mainStroke = Instance.new("UIStroke", mainFrame); mainStroke.Thickness = 2.8
local rgbGrad = Instance.new("UIGradient", mainStroke)
rgbGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255,65,155)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(65,195,255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255,235,30)),
})

local header = Instance.new("Frame", mainFrame)
header.Size, header.Position, header.BackgroundColor3, header.BackgroundTransparency, header.ZIndex =
	UDim2.new(1,-24,0,42), UDim2.fromOffset(12,10), Color3.fromRGB(26,20,46), 0.65, 4
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel", header)
title.Size, title.Position, title.BackgroundTransparency, title.Text, title.TextXAlignment =
	UDim2.new(0,220,1,0), UDim2.fromOffset(14,0), 1, GUI_NAME, Enum.TextXAlignment.Left
title.TextColor3, title.Font, title.TextSize, title.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 12, 5

local pages, tabBtns = {}, {}
local tabDefs = {
	{ Key = "Color",    Text = "Chọn màu", X = 238, W = 88 },
	{ Key = "Template", Text = "Mẫu",      X = 332, W = 68 },
	{ Key = "Movement", Text = "Movement", X = 406, W = 94 },
	{ Key = "Misc",     Text = "Misc",     X = 506, W = 72 },
}

local function switchTab(key: string)
	for k, p in pairs(pages) do p.Visible = (k == key) end
	for k, b in pairs(tabBtns) do b.BackgroundTransparency = (k == key) and 0.12 or 0.52 end
end

for _, t in ipairs(tabDefs) do
	local b = Instance.new("TextButton", header)
	b.Size, b.Position, b.BackgroundColor3 = UDim2.fromOffset(t.W,26), UDim2.new(0,t.X,0.5,-13), Color3.fromRGB(122,74,245)
	b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = t.Text, Color3.new(1,1,1), Enum.Font.GothamBold, 10.5, 5
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	tabBtns[t.Key] = b
	local p = Instance.new("ScrollingFrame", mainFrame)
	p.Size, p.Position, p.BackgroundTransparency, p.Visible, p.ZIndex = UDim2.new(1,0,1,-56), UDim2.fromOffset(0,56), 1, (t.Key == "Color"), 3
	p.ScrollBarThickness, p.CanvasSize = 4, UDim2.fromOffset(0, 420)
	pages[t.Key] = p
	b.MouseButton1Click:Connect(function() switchTab(t.Key) end)
end
switchTab("Color")

local wheelSize = 132
local wheel = Instance.new("Frame", pages.Color)
wheel.Size, wheel.Position, wheel.BackgroundColor3, wheel.ZIndex = UDim2.fromOffset(wheelSize,wheelSize), UDim2.fromOffset(18,10), Color3.new(1,1,1), 4
Instance.new("UICorner", wheel).CornerRadius = UDim.new(1, 0)
local wheelGrad = Instance.new("UIGradient", wheel)
wheelGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromHSV(0,1,1)), ColorSequenceKeypoint.new(0.25, Color3.fromHSV(0.25,1,1)),
	ColorSequenceKeypoint.new(0.50, Color3.fromHSV(0.5,1,1)),  ColorSequenceKeypoint.new(0.75, Color3.fromHSV(0.75,1,1)),
	ColorSequenceKeypoint.new(1.00, Color3.fromHSV(1,1,1)),
})
local pickerDot = Instance.new("Frame", wheel)
pickerDot.Size, pickerDot.Position, pickerDot.AnchorPoint, pickerDot.BackgroundColor3, pickerDot.ZIndex =
	UDim2.fromOffset(16,16), UDim2.fromScale(0.5,0.5), Vector2.new(0.5,0.5), state.selected, 6
Instance.new("UICorner", pickerDot).CornerRadius = UDim.new(1, 0)

local swatch = Instance.new("Frame", pages.Color)
swatch.Size, swatch.Position, swatch.BackgroundColor3, swatch.ZIndex = UDim2.fromOffset(36,36), UDim2.fromOffset(166,10), state.selected, 4
Instance.new("UICorner", swatch).CornerRadius = UDim.new(0, 8)

local function syncColorUI()
	state.selected = Color3.fromHSV(state.hue, state.sat, state.val)
	swatch.BackgroundColor3, pickerDot.BackgroundColor3 = state.selected, state.selected
	local a = (state.hue * math.pi * 2) - math.pi
	local r = math.clamp(state.sat, 0.15, 1) * (wheelSize / 2)
	pickerDot.Position = UDim2.fromOffset(wheelSize/2 + math.cos(a)*r, wheelSize/2 + math.sin(a)*r)
end

local pickingWheel = false
wheel.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		pickingWheel = true
		local rad = wheel.AbsoluteSize.X / 2
		local d = Vector2.new(i.Position.X, i.Position.Y) - (wheel.AbsolutePosition + Vector2.new(rad, rad))
		state.sat = math.clamp(math.min(d.Magnitude, rad) / rad, 0.15, 1)
		state.hue = ((math.atan2(d.Y, d.X) + math.pi) / (math.pi * 2)) % 1
		syncColorUI()
	end
end)
trackConn(UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then pickingWheel = false end
end))

local paletteFrame = Instance.new("Frame", pages.Color)
paletteFrame.Size, paletteFrame.Position, paletteFrame.BackgroundColor3, paletteFrame.BackgroundTransparency, paletteFrame.ZIndex =
	UDim2.fromOffset(230,94), UDim2.fromOffset(214,10), Color3.fromRGB(24,19,44), 0.65, 4
Instance.new("UICorner", paletteFrame).CornerRadius = UDim.new(0, 12)
local gp = Instance.new("UIGridLayout", paletteFrame); gp.CellSize, gp.CellPadding = UDim2.fromOffset(26,26), UDim2.fromOffset(7,7)
local pp = Instance.new("UIPadding", paletteFrame); pp.PaddingTop, pp.PaddingLeft = UDim.new(0,8), UDim.new(0,8)

local function renderPalette()
	for _, c in ipairs(paletteFrame:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	for _, item in ipairs(lockedColors) do
		local d = Instance.new("TextButton", paletteFrame)
		d.BackgroundColor3, d.Text, d.ZIndex = item.Color, item.Label or "", 5
		d.TextColor3 = item.DarkText and Color3.fromRGB(20,20,20) or Color3.new(1,1,1)
		d.Font, d.TextSize = Enum.Font.GothamBold, 10
		Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
		d.MouseButton1Click:Connect(function() state.hue, state.sat, state.val = item.Color:ToHSV(); syncColorUI() end)
	end
	for _, col in ipairs(addedColors) do
		local d = Instance.new("TextButton", paletteFrame)
		d.BackgroundColor3, d.Text, d.ZIndex = col, "", 5
		Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
		d.MouseButton1Click:Connect(function() state.hue, state.sat, state.val = col:ToHSV(); syncColorUI() end)
	end
end
renderPalette()

local statusLbl = Instance.new("TextLabel", pages.Color)
statusLbl.Size, statusLbl.Position, statusLbl.BackgroundTransparency, statusLbl.TextXAlignment =
	UDim2.new(1,-36,0,24), UDim2.fromOffset(18,162), 1, Enum.TextXAlignment.Left
statusLbl.TextColor3, statusLbl.Font, statusLbl.TextSize, statusLbl.ZIndex, statusLbl.Text =
	Color3.new(1,1,1), Enum.Font.GothamBold, 12, 4, "Sẵn sàng - Có FixLag Config + 2-pass VFX"

local function makeAction(text, x, w, bg)
	local b = Instance.new("TextButton", pages.Color)
	b.Size, b.Position, b.BackgroundColor3 = UDim2.fromOffset(w,44), UDim2.fromOffset(x,240), bg
	b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = text, Color3.new(1,1,1), Enum.Font.GothamBold, 12, 4
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 9)
	return b
end

local assignBtn = makeAction("Gán nhóm", 18, 118, Color3.fromRGB(132,68,255))
local addBtn = makeAction("+ Thêm màu", 144, 118, Color3.fromRGB(78,92,245))
local confirmBtn = makeAction("Xác nhận đổi", 270, 156, Color3.fromRGB(38,175,108))
local clearBtn = makeAction("Xóa màu đổi", 434, 132, Color3.fromRGB(224,118,34))
local clearAllBtn = makeAction("Xóa tất cả", 574, 128, Color3.fromRGB(214,58,86))

assignBtn.MouseButton1Click:Connect(function() groupAssignments[state.activeGroup] = state.selected; statusLbl.Text = "Đã gán " .. state.activeGroup end)
addBtn.MouseButton1Click:Connect(function() table.insert(addedColors, state.selected); renderPalette() end)
confirmBtn.MouseButton1Click:Connect(function() state.applied = true; table.insert(confirmedColors, state.selected); resetColors(); sweepSeedTargets(); statusLbl.Text = "Đã bật đổi màu VFX" end)
clearBtn.MouseButton1Click:Connect(function() state.applied = false; table.clear(confirmedColors); resetColors(); statusLbl.Text = "Đã tắt đổi màu" end)
clearAllBtn.MouseButton1Click:Connect(function() state.applied = false; table.clear(addedColors); table.clear(confirmedColors); renderPalette(); resetColors(); statusLbl.Text = "Đã xóa tất cả" end)

local tplGrid = Instance.new("Frame", pages.Template)
tplGrid.Size, tplGrid.Position, tplGrid.BackgroundTransparency, tplGrid.ZIndex = UDim2.new(1,-36,0,220), UDim2.fromOffset(18,18), 1, 4
local tl = Instance.new("UIGridLayout", tplGrid); tl.CellSize, tl.CellPadding = UDim2.new(0.49,0,0,64), UDim2.new(0.02,0,0,10)
for _, preset in ipairs(colorPresets) do
	local card = Instance.new("TextButton", tplGrid)
	card.BackgroundColor3, card.BackgroundTransparency = Color3.fromRGB(22,18,40), 0.52
	card.Text, card.TextColor3, card.Font, card.TextSize, card.ZIndex =
		preset.Name .. " • " .. preset.Desc, Color3.new(1,1,1), Enum.Font.GothamBold, 11.5, 5
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
	Instance.new("UIStroke", card).Color = preset.Accent
	card.MouseButton1Click:Connect(function()
		groupAssignments.ParticleTrail, groupAssignments.BeamLight, groupAssignments.PartMesh = preset.Particle, preset.Beam, preset.Part
		state.hue, state.sat, state.val = preset.Particle:ToHSV(); syncColorUI()
		state.applied = true; resetColors(); sweepSeedTargets()
		statusLbl.Text = "Đang dùng: " .. preset.Name
	end)
end

local activeSliderDrag: ((number) -> ())? = nil

local function makeSliderBox(parent, y, labelText, minVal, maxVal, initVal, onChanged)
	local box = Instance.new("Frame", parent)
	box.Size, box.Position, box.BackgroundColor3, box.BackgroundTransparency, box.Visible, box.ZIndex =
		UDim2.new(1,-36,0,46), UDim2.fromOffset(18,y), Color3.fromRGB(18,14,34), 0.35, false, 5
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	local lbl = Instance.new("TextLabel", box)
	lbl.Size, lbl.Position, lbl.BackgroundTransparency, lbl.TextXAlignment =
		UDim2.new(1,-20,0,18), UDim2.fromOffset(10,4), 1, Enum.TextXAlignment.Left
	lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 11.5, 6
	lbl.Text = string.format("%s: %d", labelText, math.floor(initVal))
	local track = Instance.new("Frame", box)
	track.Size, track.Position, track.BackgroundColor3, track.ZIndex =
		UDim2.new(1,-20,0,8), UDim2.fromOffset(10,28), Color3.fromRGB(58,48,92), 6
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame", track)
	fill.Size, fill.BackgroundColor3, fill.ZIndex = UDim2.fromScale(0,1), Color3.fromRGB(122,74,245), 7
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local knob = Instance.new("Frame", track)
	knob.Size, knob.AnchorPoint, knob.BackgroundColor3, knob.ZIndex =
		UDim2.fromOffset(18,18), Vector2.new(0.5,0.5), Color3.new(1,1,1), 8
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
	local function setFromX(absX: number)
		local alpha = math.clamp((absX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local val = math.floor(minVal + alpha * (maxVal - minVal) + 0.5)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		lbl.Text = string.format("%s: %d", labelText, val)
		onChanged(val)
	end
	setFromX(track.AbsolutePosition.X + ((initVal - minVal) / (maxVal - minVal)) * 200)
	local hit = Instance.new("TextButton", box)
	hit.Size, hit.Position, hit.BackgroundTransparency, hit.Text, hit.ZIndex =
		UDim2.new(1,-12,0,34), UDim2.fromOffset(6,12), 1, "", 9
	hit.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			activeSliderDrag = setFromX; setFromX(inp.Position.X)
		end
	end)
	return box
end

local function makeToggle(parent, y, titleText, callback)
	local btn = Instance.new("TextButton", parent)
	btn.Size, btn.Position, btn.BackgroundColor3, btn.BackgroundTransparency =
		UDim2.new(1,-36,0,46), UDim2.fromOffset(18,y), Color3.fromRGB(26,20,46), 0.35
	btn.Text, btn.TextColor3, btn.Font, btn.TextSize, btn.ZIndex = titleText .. ": OFF", Color3.new(1,1,1), Enum.Font.GothamBold, 13, 5
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
	local enabled = false
	btn.MouseButton1Click:Connect(function()
		enabled = not enabled
		btn.Text = titleText .. ": " .. (enabled and "ON" or "OFF")
		btn.BackgroundColor3 = enabled and Color3.fromRGB(38,175,108) or Color3.fromRGB(26,20,46)
		callback(enabled)
	end)
	return btn
end

local speedSliderBox = makeSliderBox(pages.Movement, 68, "Tốc độ chạy (WalkSpeed)", CONFIG.MinSpeed, CONFIG.MaxSpeed, state.speedValue, function(v)
	state.speedValue = v; if state.speedBoost then applyMovementStats() end
end)
local jumpSliderBox = makeSliderBox(pages.Movement, 180, "Độ cao nhảy (JumpPower/Height)", CONFIG.MinJump, CONFIG.MaxJump, state.jumpValue, function(v)
	state.jumpValue = v; if state.highJump then applyMovementStats() end
end)

local speedBtn, jumpBtn, waterBtn
local function layoutMovementTab()
	local y = 14
	speedBtn.Position = UDim2.fromOffset(18, y); y += 52
	speedSliderBox.Visible = state.speedBoost
	if state.speedBoost then speedSliderBox.Position = UDim2.fromOffset(18, y); y += 54 end
	jumpBtn.Position = UDim2.fromOffset(18, y); y += 52
	jumpSliderBox.Visible = state.highJump
	if state.highJump then jumpSliderBox.Position = UDim2.fromOffset(18, y); y += 54 end
	waterBtn.Position = UDim2.fromOffset(18, y)
end

speedBtn = makeToggle(pages.Movement, 14, "Speed Boost (Chạy nhanh)", function(v) state.speedBoost = v; applyMovementStats(); layoutMovementTab() end)
jumpBtn = makeToggle(pages.Movement, 120, "High Jump (Nhảy cao)", function(v) state.highJump = v; applyMovementStats(); layoutMovementTab() end)
waterBtn = makeToggle(pages.Movement, 226, "Walk on Water (Đi trên nước)", function(v) state.walkOnWater = v; waterPart.CanCollide = v end)
layoutMovementTab()

makeToggle(pages.Misc, 14, "Auto Race V3 (Tự động bật tộc V3)", function(v) state.autoV3 = v end)
makeToggle(pages.Misc, 68, "Auto Race V4 (Tự động bật tộc V4)", function(v) state.autoV4 = v end)
makeToggle(pages.Misc, 122, "Fix Lag (Nhân vật xám + Giữ màu VFX)", function(v)
	applyLuaFixLag(v); statusLbl.Text = v and "Đã bật Fix Lag (Xám + Giữ VFX)" or "Đã tắt Fix Lag"
end)

local cfgBox = Instance.new("Frame", pages.Misc)
cfgBox.Size, cfgBox.Position, cfgBox.BackgroundColor3, cfgBox.BackgroundTransparency, cfgBox.ZIndex =
	UDim2.new(1,-36,0,152), UDim2.fromOffset(18,178), Color3.fromRGB(18,14,34), 0.35, 5
Instance.new("UICorner", cfgBox).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", cfgBox).Color = Color3.fromRGB(122,74,245)

local cfgTitle = Instance.new("TextLabel", cfgBox)
cfgTitle.Size, cfgTitle.Position, cfgTitle.BackgroundTransparency, cfgTitle.TextXAlignment =
	UDim2.new(1,-20,0,22), UDim2.fromOffset(10,6), 1, Enum.TextXAlignment.Left
cfgTitle.TextColor3, cfgTitle.Font, cfgTitle.TextSize, cfgTitle.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 12, 6
cfgTitle.Text = "FixLag Config (nhập JSON / key=value / tên folder VFX)"

local cfgInput = Instance.new("TextBox", cfgBox)
cfgInput.Size, cfgInput.Position, cfgInput.BackgroundColor3, cfgInput.BackgroundTransparency =
	UDim2.new(1,-20,0,66), UDim2.fromOffset(10,32), Color3.fromRGB(10,8,20), 0.2
cfgInput.Text, cfgInput.PlaceholderText, cfgInput.ClearTextOnFocus =
	DEFAULT_CONFIG_TEXT, "Dán code FixLag Config vào đây...", false
cfgInput.TextColor3, cfgInput.PlaceholderColor3, cfgInput.Font, cfgInput.TextSize =
	Color3.fromRGB(235,240,255), Color3.fromRGB(140,145,175), Enum.Font.Code, 11
cfgInput.TextXAlignment, cfgInput.TextYAlignment, cfgInput.TextWrapped, cfgInput.MultiLine, cfgInput.ZIndex =
	Enum.TextXAlignment.Left, Enum.TextYAlignment.Top, true, true, 6
Instance.new("UICorner", cfgInput).CornerRadius = UDim.new(0, 8)

local applyCfgBtn = Instance.new("TextButton", cfgBox)
applyCfgBtn.Size, applyCfgBtn.Position, applyCfgBtn.BackgroundColor3 =
	UDim2.fromOffset(140,36), UDim2.fromOffset(10,106), Color3.fromRGB(38,175,108)
applyCfgBtn.Text, applyCfgBtn.TextColor3, applyCfgBtn.Font, applyCfgBtn.TextSize, applyCfgBtn.ZIndex =
	"Áp dụng", Color3.new(1,1,1), Enum.Font.GothamBold, 12.5, 6
Instance.new("UICorner", applyCfgBtn).CornerRadius = UDim.new(0, 8)

local resetCfgBtn = Instance.new("TextButton", cfgBox)
resetCfgBtn.Size, resetCfgBtn.Position, resetCfgBtn.BackgroundColor3 =
	UDim2.fromOffset(132,36), UDim2.fromOffset(158,106), Color3.fromRGB(78,92,245)
resetCfgBtn.Text, resetCfgBtn.TextColor3, resetCfgBtn.Font, resetCfgBtn.TextSize, resetCfgBtn.ZIndex =
	"Mặc định", Color3.new(1,1,1), Enum.Font.GothamBold, 12, 6
Instance.new("UICorner", resetCfgBtn).CornerRadius = UDim.new(0, 8)

local cfgStatus = Instance.new("TextLabel", cfgBox)
cfgStatus.Size, cfgStatus.Position, cfgStatus.BackgroundTransparency, cfgStatus.TextXAlignment =
	UDim2.new(1,-306,0,36), UDim2.fromOffset(298,106), 1, Enum.TextXAlignment.Left
cfgStatus.TextColor3, cfgStatus.Font, cfgStatus.TextSize, cfgStatus.ZIndex, cfgStatus.TextWrapped =
	Color3.fromRGB(190,255,215), Enum.Font.GothamBold, 11, 6, true
cfgStatus.Text = "Chưa áp dụng tùy chỉnh mới"

applyCfgBtn.MouseButton1Click:Connect(function()
	local ok, msg = applyFixLagConfigCode(cfgInput.Text)
	cfgStatus.TextColor3 = ok and Color3.fromRGB(130,255,175) or Color3.fromRGB(255,125,125)
	cfgStatus.Text = msg
	statusLbl.Text = msg
end)

resetCfgBtn.MouseButton1Click:Connect(function()
	cfgInput.Text = DEFAULT_CONFIG_TEXT
	local ok, msg = applyFixLagConfigCode(cfgInput.Text)
	cfgStatus.TextColor3 = ok and Color3.fromRGB(130,255,175) or Color3.fromRGB(255,125,125)
	cfgStatus.Text = "Đã khôi phục mặc định"
	statusLbl.Text = msg
end)

applyFixLagConfigCode(DEFAULT_CONFIG_TEXT)

local miniCircle = Instance.new("TextButton", screenGui)
miniCircle.Size, miniCircle.Position, miniCircle.BackgroundColor3, miniCircle.Text, miniCircle.TextSize, miniCircle.Visible =
	UDim2.fromOffset(54,54), UDim2.new(0.5,-27,0.75,-27), Color3.fromRGB(22,16,40), "H", 22, false
miniCircle.TextColor3, miniCircle.Font, miniCircle.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 20
Instance.new("UICorner", miniCircle).CornerRadius = UDim.new(1, 0)

local minBtn = Instance.new("TextButton", header)
minBtn.Size, minBtn.Position, minBtn.BackgroundTransparency, minBtn.Text =
	UDim2.fromOffset(30,24), UDim2.new(1,-38,0.5,-12), 1, "—"
minBtn.TextColor3, minBtn.Font, minBtn.ZIndex = Color3.new(1,1,1), Enum.Font.GothamBold, 5

local function toggleMenu() mainFrame.Visible, miniCircle.Visible = not mainFrame.Visible, mainFrame.Visible end
minBtn.MouseButton1Click:Connect(toggleMenu); miniCircle.MouseButton1Click:Connect(toggleMenu)

trackConn(UserInputService.InputChanged:Connect(function(inp)
	if activeSliderDrag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
		activeSliderDrag(inp.Position.X)
	end
end))
trackConn(UserInputService.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then activeSliderDrag = nil end
end))
trackConn(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then toggleMenu() end
end))

trackConn(workspace.DescendantAdded:Connect(enqueue))
if workspace.CurrentCamera then trackConn(workspace.CurrentCamera.DescendantAdded:Connect(enqueue)) end

trackConn(RunService.RenderStepped:Connect(function(dt)
	if state.speedBoost or state.highJump then applyMovementStats(dt) end
end))

trackConn(RunService.Heartbeat:Connect(function()
	rgbGrad.Rotation = (rgbGrad.Rotation + 1.2) % 360
	if state.walkOnWater and player.Character then
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		if root then waterPart.Position = Vector3.new(root.Position.X, CONFIG.WaterOffsetY, root.Position.Z) end
	end
	local now = os.clock()
	for obj, e in pairs(activeLocks) do
		if (not obj.Parent) or now > e.expiresAt then releaseLock(obj) end
	end
	if not state.applied then return end
	local n = 0
	while #queue > 0 and n < CONFIG.QueueBudget do
		local obj = table.remove(queue, 1)
		queuedSet[obj] = nil
		if obj and obj.Parent then paintObject(obj); attachLock(obj) end
		n += 1
	end
end))

screenGui.Destroying:Once(function()
	state.applied = false; state.speedBoost = false; state.highJump = false; state.autoV3 = false; state.autoV4 = false
	applyMovementStats()
	if state.fixLag then applyLuaFixLag(false) end
	resetColors()
	for _, c in ipairs(connections) do c:Disconnect() end
	waterPart:Destroy()
end)

-- ==================== TÁCH TAB RIÊNG: COMBAT / ESP / DI CHUYỂN + SILENT AIM 360 ====================
do
	local RunServiceAddon = game:GetService("RunService")
	local ReplicatedStorageAddon = game:GetService("ReplicatedStorage")
	local UserInputServiceAddon = game:GetService("UserInputService")
	local PlayersAddon = game:GetService("Players")

	local addonConns: { RBXScriptConnection } = {}
	local function bindAddon(sig, fn)
		table.insert(addonConns, sig:Connect(fn))
	end

	local Config = {
		NormalInterval = 0.4,
		FastInterval = 0.12,
		NearRadius = 12,
		FarRadius = 55,
		SilentRange = 300,
		FovRadius = 150,
		AimbotFov = 180,
		AimSmooth = 0.22,
		V3Key = Enum.KeyCode.T,
		V4Key = Enum.KeyCode.Y,
		AbilityInterval = 2,
		AbilityRange = 100,
		RunSpeed = 60,
		JumpVelocity = 100,
		WaterHeight = 112,
		AttackRemote = "RE/RegisterAttack",
		HitRemote = "RE/RegisterHit",
	}

	local State = {
		TargetMode = "Player", -- "Player" | "Mob"
		Silent = false,
		Silent360 = false,
		Aimbot = false,
		Fast = false,
		Far = false,
		Attack = false,
		V3 = false,
		V4 = false,
		Speed = false,
		Jump = false,
		Water = false,
		ESP = false,
	}

	minBtn.Position = UDim2.new(1, -30, 0.5, -12)
	title.Size = UDim2.new(0, 155, 1, 0)
	tabDefs[1].X, tabDefs[1].W = 166, 70
	tabDefs[2].X, tabDefs[2].W = 240, 52
	tabDefs[3].X, tabDefs[3].W = 296, 74
	tabDefs[4].X, tabDefs[4].W = 374, 54

	for _, t in ipairs(tabDefs) do
		local b = tabBtns[t.Key]
		if b then
			b.Position = UDim2.new(0, t.X, 0.5, -13)
			b.Size = UDim2.fromOffset(t.W, 26)
		end
	end

	local extraTabs = {
		{ Key = "Combat", Text = "Combat",    X = 432, W = 74 },
		{ Key = "ESP",    Text = "ESP",       X = 510, W = 54 },
		{ Key = "MoveEx", Text = "Di chuyển", X = 568, W = 78 },
	}

	local prevSwitch = switchTab
	switchTab = function(key: string)
		prevSwitch(key)
		for _, t in ipairs(extraTabs) do
			local p = pages[t.Key]
			local b = tabBtns[t.Key]
			if p then p.Visible = (key == t.Key) end
			if b then b.BackgroundTransparency = (key == t.Key) and 0.12 or 0.52 end
		end
	end

	for _, t in ipairs(extraTabs) do
		local b = Instance.new("TextButton", header)
		b.Size, b.Position, b.BackgroundColor3 = UDim2.fromOffset(t.W, 26), UDim2.new(0, t.X, 0.5, -13), Color3.fromRGB(122, 74, 245)
		b.Text, b.TextColor3, b.Font, b.TextSize, b.ZIndex = t.Text, Color3.new(1, 1, 1), Enum.Font.GothamBold, 10, 5
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
		tabBtns[t.Key] = b

		local p = Instance.new("ScrollingFrame", mainFrame)
		p.Size, p.Position, p.BackgroundTransparency, p.Visible, p.ZIndex = UDim2.new(1, 0, 1, -56), UDim2.fromOffset(0, 56), 1, false, 3
		p.ScrollBarThickness, p.CanvasSize = 4, UDim2.fromOffset(0, 420)
		pages[t.Key] = p
		b.MouseButton1Click:Connect(function() switchTab(t.Key) end)
	end

	local function makeAddonBtn(parent, text, x, y, w)
		local btn = Instance.new("TextButton", parent)
		btn.Size, btn.Position, btn.BackgroundColor3 = UDim2.fromOffset(w, 34), UDim2.fromOffset(x, y), Color3.fromRGB(26, 20, 46)
		btn.Text, btn.TextColor3, btn.Font, btn.TextSize, btn.ZIndex = text, Color3.new(1, 1, 1), Enum.Font.GothamBold, 11.5, 5
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)
		return btn
	end

	local refreshers = {}
	local function makeAddonToggle(parent, key, label, y, onChange)
		local btn = makeAddonBtn(parent, "", 18, y, 320)
		local function refresh()
			btn.Text = label .. (State[key] and ": BẬT" or ": TẮT")
			btn.BackgroundColor3 = State[key] and Color3.fromRGB(38, 175, 98) or Color3.fromRGB(26, 20, 46)
		end
		refresh()
		refreshers[key] = refresh
		btn.MouseButton1Click:Connect(function()
			State[key] = not State[key]
			refresh()
			if onChange then onChange(State[key]) end
		end)
		return btn, refresh
	end

	local function makeAddonStepper(parent, key, label, x, y, w, step, low, high)
		local minus = makeAddonBtn(parent, "-", x, y, 34)
		local valBtn = makeAddonBtn(parent, "", x + 40, y, w - 80)
		local plus = makeAddonBtn(parent, "+", x + w - 34, y, 34)
		local function sync()
			Config[key] = math.clamp(Config[key], low, high)
			valBtn.Text = label .. ": " .. string.format("%g", Config[key])
		end
		sync()
		minus.MouseButton1Click:Connect(function() Config[key] -= step; sync() end)
		plus.MouseButton1Click:Connect(function() Config[key] += step; sync() end)
	end

	-- ==================== TAB COMBAT ====================
	local combatStatus = Instance.new("TextLabel", pages.Combat)
	combatStatus.Size, combatStatus.Position, combatStatus.BackgroundTransparency, combatStatus.TextXAlignment =
		UDim2.new(1, -36, 0, 24), UDim2.fromOffset(18, 6), 1, Enum.TextXAlignment.Left
	combatStatus.TextColor3, combatStatus.Font, combatStatus.TextSize, combatStatus.ZIndex =
		Color3.fromRGB(190, 255, 215), Enum.Font.GothamBold, 11.5, 5
	combatStatus.Text = "Combat sẵn sàng (Mục tiêu: Người)"

	local lockedTarget: Model? = nil

	local modeBtn = makeAddonBtn(pages.Combat, "Mục tiêu Silent/Aimbot: NGƯỜI", 18, 34, 320)
	modeBtn.BackgroundColor3 = Color3.fromRGB(122, 74, 245)
	modeBtn.MouseButton1Click:Connect(function()
		State.TargetMode = (State.TargetMode == "Player") and "Mob" or "Player"
		lockedTarget = nil
		modeBtn.Text = "Mục tiêu Silent/Aimbot: " .. (State.TargetMode == "Player" and "NGƯỜI" or "QUÁI")
		combatStatus.Text = "Đã đổi mục tiêu sang " .. (State.TargetMode == "Player" and "Người chơi" or "Quái")
	end)

	local function onSilentMutual(changed, other)
		if State[changed] and State[other] then
			State[other] = false
			if refreshers[other] then refreshers[other]() end
		end
		lockedTarget = nil
	end

	makeAddonToggle(pages.Combat, "Silent", "Silent Aim (FOV)", 74, function()
		onSilentMutual("Silent", "Silent360")
	end)
	makeAddonToggle(pages.Combat, "Silent360", "Silent Aim 360°", 114, function()
		onSilentMutual("Silent360", "Silent")
	end)
	makeAddonToggle(pages.Combat, "Aimbot", "Aimbot (Camera)", 154)
	makeAddonToggle(pages.Combat, "Fast", "Đánh nhanh", 194)
	makeAddonToggle(pages.Combat, "Far", "Đánh xa", 234)
	makeAddonToggle(pages.Combat, "Attack", "Tự đánh", 274)

	makeAddonStepper(pages.Combat, "SilentRange", "Tầm Silent", 350, 34, 340, 25, 50, 1000)
	makeAddonStepper(pages.Combat, "FovRadius", "FOV Silent", 350, 74, 340, 25, 50, 600)
	makeAddonStepper(pages.Combat, "FarRadius", "Tầm đánh xa", 350, 114, 340, 5, 15, 95)
	makeAddonStepper(pages.Combat, "AimbotFov", "FOV Aimbot", 350, 154, 340, 20, 50, 500)
	local hookStatusBtn = makeAddonBtn(pages.Combat, "Hook: đang kiểm tra...", 350, 194, 340)

	local recording, records, seen = false, {}, {}
	local logBtn = makeAddonBtn(pages.Combat, "Ghi log skill (15s)", 350, 234, 340)

	local function isTargetValid(model: Model?): (boolean, BasePart?)
		if not model or not model.Parent then return false, nil end
		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root or hum.Health <= 0 then return false, nil end
		if State.TargetMode == "Player" then
			local plr = PlayersAddon:GetPlayerFromCharacter(model)
			if not plr or plr == player then return false, nil end
		else
			local enemies = workspace:FindFirstChild("Enemies")
			if not enemies or model.Parent ~= enemies or PlayersAddon:GetPlayerFromCharacter(model) ~= nil then
				return false, nil
			end
		end
		return true, root
	end

	local function getCombatTargets(origin: Vector3, maxDist: number)
		local out = {}
		if State.TargetMode == "Player" then
			for _, plr in ipairs(PlayersAddon:GetPlayers()) do
				if plr ~= player and plr.Character then
					local hum = plr.Character:FindFirstChildOfClass("Humanoid")
					local root = plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if hum and root and hum.Health > 0 then
						local dist = (root.Position - origin).Magnitude
						if dist <= maxDist then
							table.insert(out, { model = plr.Character, root = root, distance = dist })
						end
					end
				end
			end
		else
			local enemies = workspace:FindFirstChild("Enemies")
			if enemies then
				for _, mob in ipairs(enemies:GetChildren()) do
					if PlayersAddon:GetPlayerFromCharacter(mob) == nil then
						local hum = mob:FindFirstChildOfClass("Humanoid")
						local root = mob:FindFirstChild("HumanoidRootPart") :: BasePart?
						if hum and root and hum.Health > 0 then
							local dist = (root.Position - origin).Magnitude
							if dist <= maxDist then
								table.insert(out, { model = mob, root = root, distance = dist })
							end
						end
					end
				end
			end
		end
		table.sort(out, function(a, b) return a.distance < b.distance end)
		return out
	end

	local mouse = player:GetMouse()
	local silentPart: BasePart? = nil
	local silentHit: CFrame? = nil

	local aimGui = Instance.new("ScreenGui")
	aimGui.Name = "kurodeckCombatOverlay"
	aimGui.ResetOnSpawn = false
	aimGui.IgnoreGuiInset = true
	aimGui.DisplayOrder = 1000
	aimGui.Parent = playerGui

	local fovCircle = Instance.new("Frame", aimGui)
	fovCircle.AnchorPoint, fovCircle.BackgroundTransparency, fovCircle.Visible = Vector2.new(0.5, 0.5), 1, false
	Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)
	local fovStroke = Instance.new("UIStroke", fovCircle)
	fovStroke.Color, fovStroke.Thickness = Color3.fromRGB(255, 55, 75), 1.5

	local tracerLine = Instance.new("Frame", aimGui)
	tracerLine.AnchorPoint, tracerLine.BackgroundColor3, tracerLine.BorderSizePixel, tracerLine.Visible =
		Vector2.new(0.5, 0.5), Color3.fromRGB(255, 55, 75), 0, false

	local function getFovCenter(cam: Camera)
		if UserInputServiceAddon.MouseEnabled then
			local loc = UserInputServiceAddon:GetMouseLocation()
			return loc.X, loc.Y
		end
		return cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2
	end

	local function screenDirection(x: number, y: number)
		local len = math.sqrt(x * x + y * y)
		if len < 0.001 then return 0, 1 end
		return x / len, -y / len
	end

	local function drawTracer(fromX: number, fromY: number, toX: number, toY: number)
		local dx, dy = toX - fromX, toY - fromY
		tracerLine.Position = UDim2.fromOffset((fromX + toX) / 2, (fromY + toY) / 2)
		tracerLine.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 2)
		tracerLine.Rotation = math.deg(math.atan2(dy, dx))
		tracerLine.Visible = true
	end

	local function updateSilentAndAimbot(root: BasePart, dt: number)
		silentPart, silentHit = nil, nil
		tracerLine.Visible = false
		fovCircle.Visible = false
		local cam = workspace.CurrentCamera
		if not cam then return end

		local cx, cy = getFovCenter(cam)
		local candidates = getCombatTargets(root.Position, Config.SilentRange)

		-- Silent Aim 360° (từ color_hub_addon (1).lua, hỗ trợ cả Người / Quái)
		if State.Silent360 then
			local targetRoot: BasePart? = nil
			local ok, validRoot = isTargetValid(lockedTarget)
			if ok and validRoot and (validRoot.Position - root.Position).Magnitude <= Config.SilentRange then
				targetRoot = validRoot
			else
				local nearest = candidates[1]
				lockedTarget = nearest and nearest.model or nil
				targetRoot = nearest and nearest.root or nil
			end

			if targetRoot then
				silentPart = targetRoot
				silentHit = targetRoot.CFrame
				local pt, onScreen = cam:WorldToViewportPoint(targetRoot.Position)
				if onScreen then
					drawTracer(cx, cy, pt.X, pt.Y)
				else
					local rel = cam.CFrame:PointToObjectSpace(targetRoot.Position)
					local dirX, dirY = screenDirection(rel.X, rel.Y)
					local reach = math.min(cam.ViewportSize.X, cam.ViewportSize.Y) * 0.4
					drawTracer(cx, cy, cx + dirX * reach, cy + dirY * reach)
				end
			end
		else
			lockedTarget = nil
			if State.Silent or State.Aimbot then
				local activeFov = State.Silent and Config.FovRadius or Config.AimbotFov
				fovCircle.Visible = true
				fovCircle.Position = UDim2.fromOffset(cx, cy)
				fovCircle.Size = UDim2.fromOffset(activeFov * 2, activeFov * 2)
			end

			local bestSilentDist = Config.FovRadius
			local bestScreenX, bestScreenY = nil, nil
			for _, entry in ipairs(candidates) do
				local pt, onScreen = cam:WorldToViewportPoint(entry.root.Position)
				if onScreen and pt.Z > 0 then
					local dx, dy = pt.X - cx, pt.Y - cy
					local d = math.sqrt(dx * dx + dy * dy)
					if State.Silent and d <= bestSilentDist then
						bestSilentDist = d
						bestScreenX, bestScreenY = pt.X, pt.Y
						silentPart = entry.root
						silentHit = entry.root.CFrame
					end
				end
			end

			if State.Silent and silentPart and bestScreenX and bestScreenY then
				drawTracer(cx, cy, bestScreenX, bestScreenY)
			end
		end

		if State.Aimbot then
			local bestAimDist = Config.AimbotFov
			local bestAimRoot: BasePart? = nil
			for _, entry in ipairs(candidates) do
				local pt, onScreen = cam:WorldToViewportPoint(entry.root.Position)
				if onScreen and pt.Z > 0 then
					local dx, dy = pt.X - cx, pt.Y - cy
					local d = math.sqrt(dx * dx + dy * dy)
					if d <= bestAimDist then
						bestAimDist = d
						bestAimRoot = entry.root
					end
				end
			end
			if bestAimRoot then
				local desired = CFrame.lookAt(cam.CFrame.Position, bestAimRoot.Position)
				cam.CFrame = cam.CFrame:Lerp(desired, math.clamp(Config.AimSmooth * (dt * 60), 0.05, 1))
			end
		end
	end

	local function describeArg(value, depth)
		local kind = typeof(value)
		if kind == "table" and depth < 2 then
			local items = {}
			for k, v in pairs(value) do
				table.insert(items, tostring(k) .. "=" .. describeArg(v, depth + 1))
				if #items >= 8 then break end
			end
			return "{" .. table.concat(items, ", ") .. "}"
		end
		if kind == "Instance" then return "Instance(" .. value.Name .. ")" end
		return kind .. "(" .. tostring(value) .. ")"
	end

	local function recordRemote(remote, method, ...)
		local path, cur = remote.Name, remote.Parent
		while cur and cur ~= game do path = cur.Name .. "." .. path; cur = cur.Parent end
		local args = table.pack(...)
		local desc = {}
		for i = 1, args.n do desc[i] = describeArg(args[i], 0) end
		local id = path .. "|" .. tostring(desc[1])
		if not seen[id] and #records < 60 then
			seen[id] = true
			table.insert(records, path .. ":" .. method .. "(" .. table.concat(desc, ", ") .. ")")
		end
	end

	logBtn.MouseButton1Click:Connect(function()
		if recording then return end
		table.clear(records); table.clear(seen); recording = true
		logBtn.Text = "Đang ghi..."
		task.delay(15, function()
			recording = false
			local txt = table.concat(records, "\n")
			print("[kurodeck combat log]\n" .. txt)
			local copied = setclipboard ~= nil and pcall(setclipboard, txt)
			logBtn.Text = #records .. " dòng (" .. (copied and "copied" or "F9") .. ")"
		end)
	end)

	local function isCharacterRemote(remote)
		local char = player.Character
		local cur = remote.Parent
		while cur do
			if cur == char then return true end
			cur = cur.Parent
		end
		return false
	end

	local hookLogged = {}
	local hookOk, hookErr = pcall(function()
		if hookmetamethod and checkcaller then
			local wrap = newcclosure or function(f) return f end
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
				if silentPart and self == mouse and not checkcaller() then
					if key == "Hit" then return silentHit
					elseif key == "Target" then return silentPart end
				end
				return oldIndex(self, key)
			end))
			hookStatusBtn.Text = "Hook chuột: có"
			if getnamecallmethod then
				local oldNamecall
				oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
					local method = getnamecallmethod()
					if recording and (method == "FireServer" or method == "InvokeServer") and not checkcaller() then
						pcall(recordRemote, self, method, ...)
					end
					if not silentPart or not silentHit or checkcaller() or (method ~= "FireServer" and method ~= "InvokeServer") then
						return oldNamecall(self, ...)
					end
					local args = table.pack(...)
					local rewrite = isCharacterRemote(self)
					local hasPos = false
					for i = 1, args.n do
						local kind = typeof(args[i])
						if kind == "Vector3" then
							hasPos = true
							if rewrite then args[i] = silentHit.Position end
						elseif kind == "CFrame" then
							hasPos = true
							if rewrite then args[i] = silentHit end
						end
					end
					if hasPos then
						local id = tostring(self.Parent) .. "." .. self.Name
						if not hookLogged[id] then
							hookLogged[id] = true
							print("[kurodeck] remote tọa độ:", id, method, rewrite and "ĐÃ SỬA" or "bỏ qua")
						end
					end
					return oldNamecall(self, table.unpack(args, 1, args.n))
				end))
				hookStatusBtn.Text = "Hook chuột + remote: có"
			end
		else
			hookStatusBtn.Text = "Executor không hỗ trợ hook"
		end
	end)
	if not hookOk then
		hookStatusBtn.Text = "Hook lỗi"
		warn("[kurodeck] hook lỗi:", hookErr)
	end

	-- ==================== TAB ESP ====================
	local espFolder = Instance.new("Folder", playerGui)
	espFolder.Name = "kurodeckEspGuis"
	local espMap: { [Player]: { gui: BillboardGui, label: TextLabel } } = {}

	local function getBountyText(plr: Player): string
		local ls = plr:FindFirstChild("leaderstats")
		if not ls then return "Bounty: -" end
		for _, name in ipairs({ "Bounty/Honor", "Bounty", "Honor", "Kills" }) do
			local v = ls:FindFirstChild(name)
			if v and v:IsA("ValueBase") then
				return name .. ": " .. tostring(v.Value)
			end
		end
		return "Bounty: -"
	end

	local function getPvpText(plr: Player): string
		local char = plr.Character
		local attr = plr:GetAttribute("PvP") or plr:GetAttribute("PVP") or (char and char:GetAttribute("PvP"))
		if type(attr) == "boolean" then
			return "PvP: " .. (attr and "BẬT" or "TẮT")
		end
		local flag = plr:FindFirstChild("PvP") or plr:FindFirstChild("PVP")
		if flag and flag:IsA("BoolValue") then
			return "PvP: " .. (flag.Value and "BẬT" or "TẮT")
		end
		return "PvP: ?"
	end

	local function clearEsp(plr: Player)
		local entry = espMap[plr]
		if entry then
			if entry.gui then entry.gui:Destroy() end
			espMap[plr] = nil
		end
	end

	local function ensureEsp(plr: Player)
		if plr == player or not State.ESP then clearEsp(plr); return end
		local char = plr.Character
		local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")) :: BasePart?
		if not head then return end

		local entry = espMap[plr]
		if not entry then
			local gui = Instance.new("BillboardGui", espFolder)
			gui.Name = "ESP_" .. plr.Name
			gui.Adornee = head
			gui.Size = UDim2.fromOffset(210, 82)
			gui.StudsOffset = Vector3.new(0, 3.2, 0)
			gui.AlwaysOnTop = true

			local lbl = Instance.new("TextLabel", gui)
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundColor3 = Color3.fromRGB(12, 10, 22)
			lbl.BackgroundTransparency = 0.35
			lbl.TextColor3 = Color3.new(1, 1, 1)
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 10.5
			lbl.TextWrapped = true
			Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 6)
			local st = Instance.new("UIStroke", lbl)
			st.Color = Color3.fromRGB(122, 74, 245)
			st.Thickness = 1.2

			entry = { gui = gui, label = lbl }
			espMap[plr] = entry
		else
			entry.gui.Adornee = head
		end

		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hpText = hum and string.format("%d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth)) or "0/0"
		local distText = (root and myRoot) and string.format("%d studs", math.floor((root.Position - myRoot.Position).Magnitude)) or "-"
		local teamText = plr.Team and plr.Team.Name or "Không team"

		entry.label.Text = string.format(
			"%s\nHP: %s | Team: %s\n%s | %s\nKhoảng cách: %s",
			plr.DisplayName,
			hpText,
			teamText,
			getBountyText(plr),
			getPvpText(plr),
			distText
		)
	end

	makeAddonToggle(pages.ESP, "ESP", "ESP Người chơi", 16, function(enabled)
		if not enabled then
			for plr in pairs(espMap) do clearEsp(plr) end
		end
	end)

	local espInfo = Instance.new("TextLabel", pages.ESP)
	espInfo.Size, espInfo.Position, espInfo.BackgroundTransparency, espInfo.TextXAlignment =
		UDim2.new(1, -36, 0, 56), UDim2.fromOffset(18, 62), 1, Enum.TextXAlignment.Left
	espInfo.TextColor3, espInfo.Font, espInfo.TextSize, espInfo.TextWrapped, espInfo.ZIndex =
		Color3.fromRGB(210, 215, 240), Enum.Font.Gotham, 12, true, 5
	espInfo.Text = "Hiển thị: Tên • Máu • Team • Bounty/Honor • PvP (nếu game có attr/flag) • Khoảng cách."

	for _, plr in ipairs(PlayersAddon:GetPlayers()) do
		if plr ~= player then
			bindAddon(plr.CharacterAdded, function() task.wait(0.25); if State.ESP then ensureEsp(plr) end end)
		end
	end
	bindAddon(PlayersAddon.PlayerRemoving, clearEsp)

	-- ==================== TAB MISC & DI CHUYỂN ====================
	makeAddonToggle(pages.Misc, "V3", "Tự bật V3 (phím T)", 338)
	makeAddonToggle(pages.Misc, "V4", "Tự bật V4 (phím Y)", 378)

	local waterPlane, waterSize = nil, nil
	local function setAddonWater(enable: boolean)
		if waterPlane then waterPlane.Size = waterSize; waterPlane = nil end
		if not enable then return end
		local map = workspace:FindFirstChild("Map")
		local plane = map and map:FindFirstChild("WaterBase-Plane")
		if plane then
			waterPlane, waterSize = plane, plane.Size
			plane.Size = Vector3.new(waterSize.X, Config.WaterHeight, waterSize.Z)
		end
	end

	makeAddonToggle(pages.MoveEx, "Speed", "Chạy nhanh (Addon)", 16)
	makeAddonStepper(pages.MoveEx, "RunSpeed", "Tốc độ", 16, 56, 320, 10, 20, 250)
	makeAddonToggle(pages.MoveEx, "Jump", "Nhảy cao (Addon)", 104)
	makeAddonStepper(pages.MoveEx, "JumpVelocity", "Lực nhảy", 104, 144, 320, 15, 50, 300)
	makeAddonToggle(pages.MoveEx, "Water", "Đi trên nước (Plane)", 192, setAddonWater)

	bindAddon(UserInputServiceAddon.JumpRequest, function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not (State.Jump and hum and root) or hum.FloorMaterial == Enum.Material.Air then return end
		task.delay(0.05, function()
			if root.Parent then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, Config.JumpVelocity, v.Z)
			end
		end)
	end)

	local lastAbility, lastAttack = 0, 0
	-- ĐÃ SỬA: Enum.KeyCode thay vì KeyCode
	local function pressAddonKey(key: Enum.KeyCode)
		pcall(function()
			local vim = game:GetService("VirtualInputManager")
			vim:SendKeyEvent(true, key, false, game)
			task.delay(0.05, function() vim:SendKeyEvent(false, key, false, game) end)
		end)
	end

	local function combatNetHit(origin: Vector3, radius: number)
		local modules = ReplicatedStorageAddon:FindFirstChild("Modules")
		local net = modules and modules:FindFirstChild("Net")
		local attack = net and net:FindFirstChild(Config.AttackRemote)
		local hit = net and net:FindFirstChild(Config.HitRemote)
		if not (attack and hit) then return end
		local targets = getCombatTargets(origin, radius)
		if #targets == 0 then return end
		local list = {}
		for _, t in ipairs(targets) do table.insert(list, { t.model, t.root }) end
		attack:FireServer(Config.FastInterval)
		hit:FireServer(targets[1].root, list)
	end

	local espTick = 0
	bindAddon(RunServiceAddon.Heartbeat, function(dt)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root or hum.Health <= 0 then
			silentPart, silentHit, tracerLine.Visible, fovCircle.Visible = nil, nil, false, false
			return
		end

		updateSilentAndAimbot(root, dt)

		if (State.V3 or State.V4) and (os.clock() - lastAbility >= Config.AbilityInterval) then
			if not UserInputServiceAddon:GetFocusedTextBox() and #getCombatTargets(root.Position, Config.AbilityRange) > 0 then
				lastAbility = os.clock()
				if State.V3 then pressAddonKey(Config.V3Key) end
				if State.V4 then pressAddonKey(Config.V4Key) end
			end
		end

		if State.Speed and Config.RunSpeed > hum.WalkSpeed then
			root.CFrame += hum.MoveDirection * (Config.RunSpeed - hum.WalkSpeed) * dt
		end

		local interval = State.Fast and Config.FastInterval or Config.NormalInterval
		if State.Attack and (os.clock() - lastAttack >= interval) then
			lastAttack = os.clock()
			local tool = char:FindFirstChildOfClass("Tool")
			if not tool then
				local bp = player:FindFirstChild("Backpack")
				if bp then
					for _, item in ipairs(bp:GetChildren()) do
						if item:IsA("Tool") and (item.ToolTip == "Melee" or item.ToolTip == "Sword") then
							hum:EquipTool(item); tool = item; break
						end
					end
				end
			end
			if tool then
				if State.Fast or State.Far then
					combatNetHit(root.Position, State.Far and Config.FarRadius or Config.NearRadius)
				else
					tool:Activate()
				end
			end
		end

		if State.ESP and (os.clock() - espTick >= 0.15) then
			espTick = os.clock()
			for _, plr in ipairs(PlayersAddon:GetPlayers()) do
				if plr ~= player then ensureEsp(plr) end
			end
		end
	end)

	screenGui.Destroying:Once(function()
		State.ESP = false; State.Silent = false; State.Silent360 = false; State.Aimbot = false; State.Attack = false
		setAddonWater(false)
		for _, c in ipairs(addonConns) do c:Disconnect() end
		espFolder:Destroy()
		aimGui:Destroy()
	end)

	switchTab("Color")
end
