--!strict
-- Тестовое лобби (UI v4 этап 3): простая площадка-заглушка из кода, если в Workspace нет папки Lobby.
-- Пол + подиум с кольцом, где стоит игрок, и точка LobbySpawn. Финальное лобби — работа builder: положить
-- Workspace.<MatchConfig.LobbyFolder> с BasePart <LobbySpawnName> — код площадку строить не будет.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)

local LobbyArena = {}

local function part(parent: Instance, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = MatchConfig.LobbyFolder
	local o = MatchConfig.LobbyOrigin
	local up = CFrame.Angles(0, 0, math.rad(90)) -- цилиндр Roblox лежит по X → ставим стоя
	part(folder, "Floor", Enum.PartType.Block, Vector3.new(220, 2, 220), CFrame.new(o), Color3.fromHex("#1B2236"), Enum.Material.SmoothPlastic)
	part(folder, "Glow", Enum.PartType.Cylinder, Vector3.new(0.2, 30, 30), CFrame.new(o + Vector3.new(0, 1.05, 0)) * up, Color3.fromHex("#2F7CFF"), Enum.Material.Neon)
	part(folder, "Ring", Enum.PartType.Cylinder, Vector3.new(0.4, 24, 24), CFrame.new(o + Vector3.new(0, 1.1, 0)) * up, Color3.fromHex("#E0283A"), Enum.Material.Neon)
	part(folder, "Podium", Enum.PartType.Cylinder, Vector3.new(2, 20, 20), CFrame.new(o + Vector3.new(0, 2, 0)) * up, Color3.fromHex("#2A3148"), Enum.Material.SmoothPlastic)
	-- задник за подиумом (чтобы камера лобби не смотрела в пустое небо)
	part(folder, "Backdrop", Enum.PartType.Block, Vector3.new(120, 60, 2), CFrame.new(o + Vector3.new(0, 30, -40)), Color3.fromHex("#151B2C"), Enum.Material.SmoothPlastic)
	part(folder, "Stripe", Enum.PartType.Block, Vector3.new(120, 1.2, 0.4), CFrame.new(o + Vector3.new(0, 14, -38.9)), Color3.fromHex("#2F7CFF"), Enum.Material.Neon)
	local spawn = part(folder, MatchConfig.LobbySpawnName, Enum.PartType.Block, Vector3.new(4, 1, 4), CFrame.lookAt(o + Vector3.new(0, 2.5, 0), o + Vector3.new(0, 2.5, 10)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CanTouch = false
	folder.Parent = workspace
	return folder
end

-- CFrame, где стоит игрок в лобби (верх LobbySpawn, взгляд по LookVector). Строит площадку при первом вызове.
function LobbyArena.spawnCFrame(jitter: boolean?): CFrame
	local folder = workspace:FindFirstChild(MatchConfig.LobbyFolder) or build()
	local sp = folder:FindFirstChild(MatchConfig.LobbySpawnName, true)
	if sp and sp:IsA("BasePart") then
		local top = sp.Position + Vector3.yAxis * (sp.Size.Y / 2 + MatchConfig.SpawnHeight)
		local j = MatchConfig.LobbySpawnJitter or 0
		if jitter and j > 0 then -- lobby_v3: разброс по подиуму (хаб, игроков несколько)
			local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * j
			top += Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		end
		local look = Vector3.new(sp.CFrame.LookVector.X, 0, sp.CFrame.LookVector.Z)
		if look.Magnitude < 1e-3 then
			return CFrame.new(top)
		end
		return CFrame.lookAt(top, top + look)
	end
	return CFrame.new(MatchConfig.LobbyOrigin + Vector3.yAxis * 6)
end

-- Концепты лобби v2 (lobby_v2, 23.11): Workspace-атрибут BA_LobbyVariant выбирает сцену из ServerStorage.Lobby_v2.
-- Клон помечен атрибутом LobbyVariant; прежнее (не наше) лобби уходит в Lobby_old и возвращается, когда атрибут пуст.
-- В клон кладётся папка PostFX (копия Lobby_v2.PostFX) — клиент берёт эффекты оттуда (ServerStorage ему не виден).
local OLD_NAME = MatchConfig.LobbyFolder .. "_old"
local VARIANT_TAG = "LobbyVariant"

local function variantName(): string?
	local v = workspace:GetAttribute(MatchConfig.LobbyVariantAttribute)
	if v == nil then
		v = MatchConfig.LobbyVariantDefault -- lobby_v3: по умолчанию хаб (если он есть в ServerStorage)
		local store = ServerStorage:FindFirstChild(MatchConfig.LobbyVariantsFolder)
		if not (type(v) == "string" and store and store:FindFirstChild(v)) then
			return nil
		end
	end
	if type(v) == "string" and table.find(MatchConfig.LobbyVariants, v) then
		return v
	end
	return nil
end

-- Атомарная подгрузка (StreamingEnabled): витрина и подарок приходят клиенту целиком — анимация не ловит полмодели.
local function atomic(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and (d:GetAttribute("Showcase") == true or d.Name == "Gift") then
			d.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		end
	end
end

-- Поставить сцену по атрибуту. true — Workspace.Lobby сменилось.
function LobbyArena.applyVariant(): boolean
	local name = variantName()
	local cur = workspace:FindFirstChild(MatchConfig.LobbyFolder)
	local curName = cur and cur:GetAttribute(VARIANT_TAG)
	if curName == name and (cur ~= nil or name == nil) then
		return false
	end
	local store = ServerStorage:FindFirstChild(MatchConfig.LobbyVariantsFolder)
	local src = name and store and store:FindFirstChild(name)
	if name and not src then
		warn(`[Lobby] variant {name}: нет ServerStorage.{MatchConfig.LobbyVariantsFolder}.{name}`)
		return false
	end
	-- снять текущее: наш клон — убрать (оригинал в ServerStorage), чужое лобби — в Lobby_old
	if cur then
		if curName then
			cur:Destroy()
		else
			cur.Name = OLD_NAME
		end
	end
	if src and store then
		local m = src:Clone()
		m.Name = MatchConfig.LobbyFolder
		m:SetAttribute(VARIANT_TAG, name)
		local fx = store:FindFirstChild("PostFX")
		if fx and not m:FindFirstChild("PostFX") then -- у сцены может быть свой PostFX (lobby_v3)
			fx:Clone().Parent = m
		end
		atomic(m)
		m.Parent = workspace
	else
		local old = workspace:FindFirstChild(OLD_NAME)
		if old then
			old.Name = MatchConfig.LobbyFolder
		end
	end
	return true
end

-- onChanged вызывается после смены сцены (LobbyService переставляет игроков лобби на новый подиум).
function LobbyArena.ensure(onChanged: (() -> ())?)
	LobbyArena.applyVariant()
	local cur = workspace:FindFirstChild(MatchConfig.LobbyFolder)
	if cur then
		atomic(cur)
	end
	LobbyArena.spawnCFrame()
	workspace:GetAttributeChangedSignal(MatchConfig.LobbyVariantAttribute):Connect(function()
		if LobbyArena.applyVariant() then
			LobbyArena.spawnCFrame()
			if onChanged then
				onChanged()
			end
		end
	end)
end

return LobbyArena
