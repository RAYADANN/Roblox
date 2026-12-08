--!strict
-- Дебаг-превью конца матча (coder-ra 27.11). ТОЛЬКО Studio (RunService:IsStudio()), в игре не стартует.
--   F6  — открыть экран конца матча (MatchEnd + подиум VictoryStage) сразу, на текущих участниках
--         (MatchClient.getScore; меньше 3 — добиваются фейковыми); повторно F6 / Esc — закрыть.
--   F7  — переключить сцену подиума ReplicatedStorage.Assets.VictoryStage_A ↔ VictoryStage_B.
-- В углу подпись, какая сцена. Работает в матче (в лобби экран итогов не рисуется — так задумано в MatchEnd).
-- Подключается из ui/arena/ArenaBridge (стор HUD): открытие = MatchState "Results" + MatchEnded с фейковыми итогами,
-- закрытие = возврат настоящей фазы MatchClient.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local MatchEndPreview = {}

local SCENES = { "VictoryStage_A", "VictoryStage_B" }
local OPEN_KEY = Enum.KeyCode.F6
local SCENE_KEY = Enum.KeyCode.F7
local FAKE = { "NinjaFox", "BladeKing", "ShadowCat" }

type Store = { dispatch: (any) -> (), getState: () -> any }

local function entriesFrom(MatchClient: any): { any }
	local top, you = MatchClient.getScore()
	local list: { any } = {}
	local seen: { [string]: boolean } = {}
	for _, s in (top or {}) :: { any } do
		if not seen[s.key] then
			seen[s.key] = true
			table.insert(list, s)
		end
	end
	if you and not seen[you.key] then
		table.insert(list, you)
	end
	table.sort(list, function(a, b)
		return (a.kills or 0) > (b.kills or 0)
	end)
	local out = {}
	for i, s in list do
		table.insert(out, {
			key = s.key, name = s.name, userId = s.userId or 0, isBot = s.isBot == true, place = i,
			kills = s.kills or 0, deaths = s.deaths or 0, bestStreak = s.streak or 0,
		})
	end
	local i = #out
	while i < 3 do -- нет участников (пустой матч) — фейковые
		i += 1
		table.insert(out, { key = "b" .. (900 + i), name = FAKE[i], userId = 0, isBot = true, place = i, kills = 10 - i * 2, deaths = i, bestStreak = 3 })
	end
	return out
end

local function makeLabel(): (ScreenGui, TextLabel)
	local gui = Instance.new("ScreenGui")
	gui.Name = "BA_DebugPodium"
	gui.DisplayOrder = 1000
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = UDim2.new(0.5, 0, 0, 6) -- верх по центру: внизу кнопки LOBBY / PLAY AGAIN
	t.Size = UDim2.fromOffset(520, 34)
	t.BackgroundColor3 = Color3.new(0, 0, 0)
	t.BackgroundTransparency = 0.35
	t.TextColor3 = Color3.fromRGB(255, 230, 90)
	t.Font = Enum.Font.GothamBold
	t.TextSize = 18
	t.TextXAlignment = Enum.TextXAlignment.Left
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.Parent = t
	t.Parent = gui
	return gui, t
end

function MatchEndPreview.start(store: Store, MatchClient: any, VictoryStage: any): RBXScriptConnection?
	if not RunService:IsStudio() then
		return nil
	end
	local open = false
	local scene = 1
	local entries: { any } = {}
	local gui: ScreenGui? = nil
	local label: TextLabel? = nil

	local function updateLabel()
		if label then
			label.Text = `DEBUG подиум: {SCENES[scene]}   [F7 — сцена, F6/Esc — закрыть]`
		end
	end

	local function close()
		if not open then
			return
		end
		open = false
		VictoryStage.SceneOverride = nil
		if gui then
			gui:Destroy()
			gui, label = nil, nil
		end
		local st = MatchClient.getState()
		if st then
			store.dispatch({ type = "MatchState", phase = st.phase, endsAt = st.endsAt, mode = st.mode, mapName = st.mapName })
		end
	end

	local function openPreview()
		open = true
		entries = entriesFrom(MatchClient)
		VictoryStage.SceneOverride = SCENES[scene]
		local s = store.getState()
		store.dispatch({ type = "MatchState", phase = "Results", endsAt = s.endsAt, mode = s.mode, mapName = s.mapName })
		store.dispatch({
			type = "MatchEnded",
			results = entries,
			winnerKey = entries[1] and entries[1].key,
			youKey = "p" .. Players.LocalPlayer.UserId,
			now = os.clock(),
		})
		local g, t = makeLabel()
		g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		gui, label = g, t
		updateLabel()
	end

	local function switchScene()
		scene = scene % #SCENES + 1
		VictoryStage.SceneOverride = SCENES[scene]
		updateLabel()
		if VictoryStage.isActive() then
			VictoryStage.show(entries) -- пересобрать сцену сразу, экран итогов остаётся
		end
	end

	-- perf-v3: то же через атрибут игрока BA_DevResults = true/false (агенты не могут нажать F6 через MCP)
	Players.LocalPlayer:GetAttributeChangedSignal("BA_DevResults"):Connect(function()
		if Players.LocalPlayer:GetAttribute("BA_DevResults") == true then
			if not open then
				openPreview()
			end
		else
			close()
		end
	end)
	print("[Debug] превью конца матча: F6 — открыть/закрыть, F7 — сцена A/B (только Studio)")
	return UserInputService.InputBegan:Connect(function(input: InputObject)
		local k = input.KeyCode
		if k == OPEN_KEY then
			if open then
				close()
			else
				openPreview()
			end
		elseif k == SCENE_KEY and open then
			switchScene()
		elseif k == Enum.KeyCode.Escape and open then
			close()
		end
	end)
end

return MatchEndPreview
