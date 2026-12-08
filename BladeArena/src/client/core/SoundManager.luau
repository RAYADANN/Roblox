--!strict
-- Звуки UI и экономики по eventId из SoundDatabase (бой — client/audio/CombatAudio). См. audio.mdc.
-- Каждый вызов — отдельный Sound (тики рулетки перекрываются), группа BladeUi / BladeSfx / BladeHit (SoundGroups из
-- Settings: Master × Effects / Hit sounds), start/length/pitch из записи, окно dedupe против двойного клика.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SoundDatabase = require(ReplicatedStorage.shared.data.SoundDatabase)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local SoundManager = {}

local FADE = 0.08
local DEDUPE_WINDOW = 0.07
local rng = Random.new()
local _volumes: { [string]: number } = {
	sfx = 1,
	ui = 1,
	music = 1,
}
local _lastDedupe: { [string]: number } = {}
local _preloaded = false
local _lastUiAt = -1 -- время последнего UI-звука (кроме hover): глобальный клик не дублирует уже сыгранный звук кнопки
local _clickHooked = false

local HIT_IDS: { [string]: boolean } = { blade_hit = true, blade_hit_confirm = true, blade_kill_chime = true }
local UI_PREFIXES = { "ui_", "case_", "reveal_", "coin_", "sell_" }

local function isUi(eventId: string): boolean
	for _, p in UI_PREFIXES do
		if string.sub(eventId, 1, #p) == p then
			return true
		end
	end
	return false
end

local function resolveCategory(eventId: string): string
	return if isUi(eventId) then "ui" else "sfx"
end

local function groupFor(eventId: string): SoundGroup?
	local name = if HIT_IDS[eventId] then "BladeHit" elseif isUi(eventId) then "BladeUi" else "BladeSfx"
	local g = SoundService:FindFirstChild(name)
	if g and g:IsA("SoundGroup") then
		return g
	end
	return nil
end

function SoundManager.play(eventId: string)
	SoundManager.playWithPitch(eventId, 1)
end

function SoundManager.playWithPitch(eventId: string, pitch: number)
	local entry = SoundDatabase[eventId]
	if not entry or entry.id == "rbxassetid://0" then
		return
	end
	if eventId ~= "ui_hover" and isUi(eventId) then
		_lastUiAt = os.clock()
	end
	if entry.dedupe then
		local now = os.clock()
		if now - (_lastDedupe[entry.dedupe] or -1) < DEDUPE_WINDOW then
			return
		end
		_lastDedupe[entry.dedupe] = now
	end

	local ok, err = pcall(function()
		local sound = Instance.new("Sound")
		local group = groupFor(eventId)
		sound.SoundId = entry.id
		-- Если группы Settings уже есть — громкость группы (Master × Effects) применяет движок; иначе — свой множитель.
		sound.Volume = entry.volume * (if group then 1 else (_volumes[resolveCategory(eventId)] or 1))
		sound.PlaybackSpeed = math.clamp(rng:NextNumber(entry.pitchMin or 1, entry.pitchMax or entry.pitchMin or 1) * pitch, 0.5, 2)
		sound.TimePosition = entry.start or 0
		if group then
			sound.SoundGroup = group
		end
		sound.Parent = SoundService
		sound:Play()
		local length = entry.length
		if length then
			local vol = sound.Volume
			task.delay(math.max(0, length / sound.PlaybackSpeed - FADE), function()
				if sound.Parent and vol > 0 then
					TweenService:Create(sound, TweenInfo.new(FADE), { Volume = 0 }):Play()
				end
			end)
			task.delay(length / sound.PlaybackSpeed + 0.02, function()
				if sound.Parent then
					sound:Destroy()
				end
			end)
		else
			sound.Ended:Once(function()
				sound:Destroy()
			end)
			task.delay(8, function()
				if sound.Parent then
					sound:Destroy()
				end
			end)
		end
	end)

	if not ok then
		Logger.warn("SoundManager", `play failed {eventId}: {err}`)
	end
end

-- Заранее грузит UI-звуки (первый тик рулетки и reveal не запаздывают).
function SoundManager.preloadUi()
	if _preloaded then
		return
	end
	_preloaded = true
	SoundManager.hookGlobalClick()
	task.spawn(function()
		local list = {}
		for id, entry in SoundDatabase do
			if isUi(id) and entry.id ~= "rbxassetid://0" then
				local s = Instance.new("Sound")
				s.SoundId = entry.id
				table.insert(list, s)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
		for _, s in list do
			s:Destroy()
		end
	end)
end

-- Единый клик: любая GuiButton в PlayerGui (в т.ч. не из RA-кита) при Activated без собственного UI-звука
-- в течение 0,06 с играет ui_click. Кнопки кита и так играют свой звук (он помечает _lastUiAt) — дубля нет.
function SoundManager.hookGlobalClick()
	if _clickHooked then
		return
	end
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	_clickHooked = true
	local function hook(d: Instance)
		if d:IsA("GuiButton") then
			d.Activated:Connect(function()
				local t0 = os.clock()
				task.delay(0.06, function()
					if _lastUiAt < t0 then
						SoundManager.play("ui_click")
					end
				end)
			end)
		end
	end
	for _, d in pg:GetDescendants() do
		hook(d)
	end
	pg.DescendantAdded:Connect(hook)
end

function SoundManager.setVolume(category: string, volume: number)
	_volumes[category] = math.clamp(volume, 0, 1)
end

return SoundManager
