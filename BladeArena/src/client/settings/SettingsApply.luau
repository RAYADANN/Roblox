--!strict
-- Применение настроек к игре (UI v4 этап 4, ui-settings 22.11). Только клиент, только локально.
--   General  — FirstPersonCamera: чувствительность мыши/тача, FOV, инверсия Y. Язык — заготовка (сохраняется).
--   Sound    — SoundGroups в SoundService: BladeSfx/BladeUi = Master × Effects, BladeHit = Master × Hit sounds,
--              BladeMusic = Master × Music (группы создаёт CombatAudio / здесь); SoundManager — те же множители.
--   Graphics — Quality (Low/Medium/High: отражения окружения, тени на Low выкл.), Shadows (Lighting.GlobalShadows),
--              Particles (ParticleEmitter.LocalTransparencyModifier = 1), Tracers (след ножа KnifePool.tracers),
--              Screen effects (Bloom / SunRays / ColorCorrection / DepthOfField в Lighting, кроме RAKit_*),
--              Ragdolls (OFF: тело погибшего исчезает локально через 1,5 с, после Kill FX).
--   Effects  — Skin effects → KnifeFxBind.setMode (All/Mine/Off); Kill effects → CombatFx.killFxMode (All/Mine/Simple).
--   Friends  — Join my friends: при входе в игру — телепорт к другу на другом сервере этого place (не в Studio).
-- HUD-тумблеры и прицел читает сам HUD (ui/ra/hud через ui/ra/settings/useSettings).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)
local KnifeFxBind = require(ReplicatedStorage.shared.vfx.KnifeFxBind)

local client = script.Parent.Parent

local SettingsApply = {}

local function softRequire(path: { string }): any
	local node: Instance? = client
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	if node and node:IsA("ModuleScript") then
		local ok, result = pcall(require, node)
		if ok then
			return result
		end
		warn(`[Settings] {table.concat(path, ".")}: {result}`)
	end
	return nil
end

local Camera: any = nil
local SoundManager: any = nil
local KnifePool: any = nil
local CombatFx: any = nil
local cur: SettingsSchema.Settings? = nil

-- ===== Sound =====
local function group(name: string, create: boolean): SoundGroup?
	local g = SoundService:FindFirstChild(name)
	if g and g:IsA("SoundGroup") then
		return g
	end
	if not create then
		return nil
	end
	local ng = Instance.new("SoundGroup")
	ng.Name = name
	ng.Parent = SoundService
	return ng
end

local function applySound(s: SettingsSchema.Settings)
	local v = SettingsSchema.volume
	local master = v(s.sound.master)
	local fx = master * v(s.sound.effects)
	for _, name in { "BladeSfx", "BladeUi" } do
		local g = group(name, false)
		if g then
			g.Volume = fx
		end
	end
	local hit = group("BladeHit", true)
	if hit then
		hit.Volume = master * v(s.sound.hits)
	end
	local music = group("BladeMusic", true)
	if music then
		music.Volume = master * v(s.sound.music)
	end
	if SoundManager then
		SoundManager.setVolume("sfx", fx)
		SoundManager.setVolume("ui", fx)
		SoundManager.setVolume("music", master * v(s.sound.music))
	end
end

-- ===== Graphics =====
local base = {
	diffuse = Lighting.EnvironmentDiffuseScale,
	specular = Lighting.EnvironmentSpecularScale,
	shadows = Lighting.GlobalShadows,
}
local QUALITY_ENV = { Low = 0, Medium = 0.6, High = 1 }
local SCREEN_FX = { "BloomEffect", "SunRaysEffect", "ColorCorrectionEffect", "DepthOfFieldEffect" }
local screenOff: { [PostEffect]: boolean } = {} -- выключенные нами эффекты → их исходный Enabled
local screenConn: RBXScriptConnection? = nil

local function isScreenFx(d: Instance): boolean
	if string.sub(d.Name, 1, 6) == "RAKit_" then
		return false -- размытие/затемнение страниц меню (кит)
	end
	for _, c in SCREEN_FX do
		if d:IsA(c) then
			return true
		end
	end
	return false
end

local function setScreenFx(on: boolean)
	if on then
		if screenConn then
			screenConn:Disconnect()
			screenConn = nil
		end
		for fx, was in screenOff do
			if fx.Parent then
				fx.Enabled = was
			end
		end
		table.clear(screenOff)
		return
	end
	local function off(d: Instance)
		if isScreenFx(d) and screenOff[d :: PostEffect] == nil then
			local fx = d :: PostEffect
			screenOff[fx] = fx.Enabled
			fx.Enabled = false
		end
	end
	for _, d in Lighting:GetChildren() do
		off(d)
	end
	if not screenConn then
		screenConn = Lighting.ChildAdded:Connect(function(d)
			task.defer(off, d)
		end)
	end
end

local particleConn: RBXScriptConnection? = nil
local function setParticles(on: boolean)
	local function apply(d: Instance)
		if d:IsA("ParticleEmitter") then
			d.LocalTransparencyModifier = if on then 0 else 1
		end
	end
	if particleConn then
		particleConn:Disconnect()
		particleConn = nil
	end
	for _, d in Workspace:GetDescendants() do
		apply(d)
	end
	if not on then
		particleConn = Workspace.DescendantAdded:Connect(apply)
	end
end

-- Ragdolls OFF: тела погибших прячутся локально через HIDE_AFTER (успевает Kill FX).
local HIDE_AFTER = 1.5
local ragdollThread: thread? = nil
local hidden: { [Model]: boolean } = {}
local function bodies(): { Model }
	local out: { Model } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(out, p.Character)
		end
	end
	local folder = Workspace:FindFirstChild("Participants")
	if folder then
		for _, m in folder:GetChildren() do
			if m:IsA("Model") then
				table.insert(out, m)
			end
		end
	end
	return out
end
local function setBodyHidden(m: Model, on: boolean)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = if on then 1 else 0
		end
	end
end
local function setRagdolls(on: boolean)
	if on then
		if ragdollThread then
			pcall(task.cancel, ragdollThread)
			ragdollThread = nil
		end
		for m in hidden do
			if m.Parent and m ~= Players.LocalPlayer.Character then
				setBodyHidden(m, false)
			end
		end
		table.clear(hidden)
		return
	end
	if ragdollThread then
		return
	end
	ragdollThread = task.spawn(function()
		local diedAt: { [Model]: number } = {}
		while true do
			local now = os.clock()
			for _, m in bodies() do
				local h = m:FindFirstChildOfClass("Humanoid")
				if h and h.Health <= 0 then
					diedAt[m] = diedAt[m] or now
					if not hidden[m] and now - diedAt[m] >= HIDE_AFTER then
						hidden[m] = true
						setBodyHidden(m, true)
					end
				elseif h then
					diedAt[m] = nil
					if hidden[m] then
						hidden[m] = nil
						setBodyHidden(m, false) -- возродился в той же модели (бот)
					end
				end
			end
			for m in hidden do
				if not m.Parent then
					hidden[m] = nil
				end
			end
			task.wait(0.25)
		end
	end)
end

local function applyGraphics(s: SettingsSchema.Settings, prev: SettingsSchema.Settings?)
	local g = s.graphics
	local env = QUALITY_ENV[g.quality] or 1
	Lighting.EnvironmentDiffuseScale = base.diffuse * env
	Lighting.EnvironmentSpecularScale = base.specular * env
	Lighting.GlobalShadows = base.shadows and g.shadows and g.quality ~= "Low"
	Workspace:SetAttribute("BA_Quality", g.quality) -- для VFX (бюджеты по качеству — когда появятся)
	local pg = prev and prev.graphics
	if not pg or pg.particles ~= g.particles then
		setParticles(g.particles)
	end
	if not pg or pg.screenFx ~= g.screenFx then
		setScreenFx(g.screenFx)
	end
	if not pg or pg.ragdolls ~= g.ragdolls then
		setRagdolls(g.ragdolls)
	end
	if KnifePool then
		KnifePool.tracers = g.tracers
	end
end

-- ===== General / Effects =====
local function applyGeneral(s: SettingsSchema.Settings)
	if not Camera then
		return
	end
	pcall(Camera.setSensitivity, "Mouse", SettingsSchema.sens(s.general.mouseSens))
	pcall(Camera.setSensitivity, "Touch", SettingsSchema.sens(s.general.touchSens))
	pcall(Camera.setFov, SettingsSchema.fov(s.general.fov))
	if Camera.setInvertY then
		pcall(Camera.setInvertY, s.general.invertY)
	end
end

local function applyEffects(s: SettingsSchema.Settings)
	KnifeFxBind.setMode(s.effects.skin)
	if CombatFx then
		CombatFx.killFxMode = s.effects.kill
	end
end

function SettingsApply.apply(s: SettingsSchema.Settings, prev: SettingsSchema.Settings?)
	cur = s
	for name, fn in { applyGeneral, applySound, applyEffects } :: any do
		local ok, err = pcall(fn, s)
		if not ok then
			warn(`[Settings] apply {name}: {err}`)
		end
	end
	local ok, err = pcall(applyGraphics, s, if prev == s then nil else prev)
	if not ok then
		warn(`[Settings] apply graphics: {err}`)
	end
end

-- Join my friends: друг играет в этом же place на другом сервере → туда (один раз за сессию, не в Studio,
-- не если сами зашли по Join к другу или телепортом). Пустит ли — решает сервер друга (SettingsServer).
local joinTried = false
function SettingsApply.joinFriendOnce(s: SettingsSchema.Settings)
	if joinTried or not s.friends.joinFriends or RunService:IsStudio() then
		return
	end
	joinTried = true
	local me = Players.LocalPlayer
	if me.FollowUserId ~= 0 or TeleportService:GetLocalPlayerTeleportData() ~= nil then
		return
	end
	task.spawn(function()
		local ok, list = pcall(function()
			return me:GetFriendsOnline(200)
		end)
		if not ok or type(list) ~= "table" then
			return
		end
		for _, f in list do
			if f.PlaceId == game.PlaceId and type(f.GameId) == "string" and f.GameId ~= "" and f.GameId ~= game.JobId then
				pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, f.GameId, me)
				return
			end
		end
	end)
end

function SettingsApply.start()
	Camera = softRequire({ "camera", "FirstPersonCamera" })
	SoundManager = softRequire({ "core", "SoundManager" })
	KnifePool = softRequire({ "combat", "KnifePool" })
	CombatFx = softRequire({ "vfx", "CombatFx" })
	-- группы звука CombatAudio создаёт позже — применить громкость, как только появятся
	SoundService.ChildAdded:Connect(function(c)
		if c:IsA("SoundGroup") and cur then
			task.defer(applySound, cur)
		end
	end)
end

return SettingsApply
