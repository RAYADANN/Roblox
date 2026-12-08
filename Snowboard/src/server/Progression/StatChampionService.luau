--!strict
-- StatChampionService (lb 19.11, Daniil): у табло TOP SPENDERS / MOST PLAYED на подставке стоит аватар игрока №1
-- и зацикленно танцует (стандартные R15-танцы Animate, Podium/Avatar). Пьедестал TOP RIDERS — PodiumService.
--   Точки ставит builder: BasePart с тегом `StatChampion`, атрибут Kind = "Spenders" | "Played"; аватар стоит на
--   верхней грани точки, лицом по её LookVector. Тега нет — тихо ждём (GetInstanceAddedSignal).
--   Обновление: StatBoardService.OnRefreshed (раз в 60 с и при Studio-моке) → пересборка только при смене №1;
--   №1 тот же — меняется лишь атрибут ValueText. №1 нет → модель удалена (подставка остаётся).
--   Модель: workspace.StatChampions, атрибуты UserId / PlayerName / Rank=1 / Kind / ValueText, тег ChampionStatue
--   (плашка ника — клиент ui/world/PodiumPlates, тот же стиль, что у пьедестала).
local CollectionService = game:GetService("CollectionService")

local server = script.Parent.Parent
local Avatar = require(server:WaitForChild("Podium"):WaitForChild("Avatar"))
local StatBoardService = require(script.Parent:WaitForChild("StatBoardService"))

local StatChampionService = {}
StatChampionService.Tag = "StatChampion" -- точка (подставка)
StatChampionService.ModelTag = "ChampionStatue" -- аватар (для плашки)
StatChampionService.Dance = { Spenders = Avatar.Dances.Dance, Played = Avatar.Dances.Dance2 }

type Top = { userId: number, name: string, value: number }
local spots: { [BasePart]: { model: Model?, userId: number, token: number } } = {}
local folder: Folder? = nil

local function getFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = workspace:FindFirstChild("StatChampions")
	if not (f and f:IsA("Folder")) then
		f = Instance.new("Folder")
		f.Name = "StatChampions"
		f.Parent = workspace
	end
	folder = f :: Folder
	return f :: Folder
end

-- текст 3-й строки плашки (шрифт LuckiestGuy — без значка Robux, поэтому словом)
local function valueText(kind: string, v: number): string
	v = math.max(0, math.floor(v))
	if kind == "Spenders" then
		local s = tostring(v):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
		return s .. " ROBUX"
	end
	local h, m = v // 60, v % 60
	return if h > 0 then ("%dH %02dM PLAYED"):format(h, m) else ("%dM PLAYED"):format(m)
end

local function build(kind: string, top: Top, spot: BasePart): Model?
	local m, hum, root = Avatar.Rig(top.userId, top.name)
	if not m or not hum or not root then
		return nil
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- ник рисует плашка
	Avatar.StandOn(m, hum, root, spot)
	Avatar.Seal(m, root)
	m:SetAttribute("UserId", top.userId)
	m:SetAttribute("PlayerName", top.name)
	m:SetAttribute("Rank", 1)
	m:SetAttribute("Kind", kind)
	m:SetAttribute("ValueText", valueText(kind, top.value))
	m.Parent = getFolder()
	Avatar.PlayLoop(m, StatChampionService.Dance[kind] or Avatar.Dances.Dance)
	CollectionService:AddTag(m, StatChampionService.ModelTag)
	return m
end

local function refreshSpot(spot: BasePart)
	if not spot:IsDescendantOf(workspace) then
		return
	end
	local kind = tostring(spot:GetAttribute("Kind") or "")
	local top = StatBoardService.Get(kind)[1] :: Top?
	local st = spots[spot] or { model = nil, userId = 0, token = 0 }
	spots[spot] = st
	local uid = if top then top.userId else 0
	if st.userId == uid and (uid == 0 or (st.model and st.model.Parent)) then
		if st.model and top then
			st.model:SetAttribute("PlayerName", top.name)
			st.model:SetAttribute("ValueText", valueText(kind, top.value))
		end
		return
	end
	st.userId = uid
	st.token += 1
	local my = st.token
	if st.model then
		st.model:Destroy()
		st.model = nil
	end
	if not top then
		return -- №1 нет → аватар скрыт
	end
	task.spawn(function()
		local m = build(kind, top :: Top, spot)
		if st.token ~= my then
			if m then
				m:Destroy() -- пока строили, №1 сменился
			end
			return
		end
		st.model = m
	end)
end

local function refreshKind(kind: string)
	for _, spot in CollectionService:GetTagged(StatChampionService.Tag) do
		if spot:IsA("BasePart") and spot:GetAttribute("Kind") == kind then
			refreshSpot(spot)
		end
	end
end

function StatChampionService.Start()
	StatBoardService.OnRefreshed(function(kind: string)
		refreshKind(kind)
	end)
	CollectionService:GetInstanceAddedSignal(StatChampionService.Tag):Connect(function(inst)
		if inst:IsA("BasePart") then
			refreshSpot(inst)
		end
	end)
	CollectionService:GetInstanceRemovedSignal(StatChampionService.Tag):Connect(function(inst)
		local st = spots[inst :: any]
		if st then
			st.token += 1
			if st.model then
				st.model:Destroy()
			end
			spots[inst :: any] = nil
		end
	end)
	for _, spot in CollectionService:GetTagged(StatChampionService.Tag) do
		if spot:IsA("BasePart") then
			refreshSpot(spot)
		end
	end
end

return StatChampionService
