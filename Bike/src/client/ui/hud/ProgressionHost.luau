--!nonstrict
-- ProgressionHost (progression 11.11): задания справа + всплывашки QUEST COMPLETE + плашка FREE REWARDS (награды за
-- время). Свои слои: «SnowQuests» (DisplayOrder 6 — над HUD лобби 4 / заезда 5, под окнами 21) и «SnowQuestToast» (31).
--   Lobby / Starting — полный список (Canvas hud, справа по центру вертикали; телефон — dense) + плашка REWARDS → окно Playtime.
--   Countdown / Riding / Crashed — полупрозрачно: ПК — 3 строки справа по центру; телефон — 1 строка справа сверху,
--     левее кнопки R (y 18..62 design; ниже начинаются BOOST (верх dh−372) и TUCK — правая половина занята тач-кнопками).
--   Results — список скрыт (окно итогов), всплывашки видны. Пока открыто окно (WindowStore) — список скрыт.
-- Данные: Client.Progression (нет — пусто, сторис дают props.mock = { quests, playtime }).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local PlaytimeConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaytimeConfig"))
local ui = script.Parent.Parent
local WindowStore = require(ui.WindowStore)
local usePhase = require(ui.hooks.usePhase)
local useSignal = require(ui.hooks.useSignal)
local useClock = require(ui.hooks.useClock)
local Canvas = require(script.Parent.Canvas)
local Layer = require(script.Parent.Layer)
local QuestList = require(script.Parent.QuestList)
local RaceStyle = require(script.Parent.Race.RaceStyle) -- ui play-race
local QuestToast = require(script.Parent.QuestToast)
local QuestDrawer = require(script.Parent.QuestDrawer) -- ui-phone v2: phone lobby = slide-out panel

local Progression = nil
do
	local client = script:FindFirstAncestor("Client")
	local m = client and client:FindFirstChild("Progression")
	local ok, res = pcall(function()
		return m and require(m) or nil
	end)
	Progression = ok and res or nil
end

local e = React.createElement

-- ui-phone-audit (12.11): same rule as UiRoot.useTouch (the ride HUD / touch buttons) — before, a touch device that also
-- reports a keyboard (Studio phone emulator, tablets with a keyboard) drew the 3-row PC quest list over TUCK / SWITCH
local function useIsTouch()
	local t, setT = React.useState(UserInputService.TouchEnabled)
	React.useEffect(function()
		local c = UserInputService.LastInputTypeChanged:Connect(function(kind)
			if kind == Enum.UserInputType.Touch then
				setT(true)
			elseif kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Gamepad1 then
				setT(UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
			end
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	return t
end

local function pill(pt, nowServer)
	if not pt then
		return nil
	end
	local played = PlaytimeConfig.Played(pt.seconds, pt.at, nowServer)
	local claimed = PlaytimeConfig.ClaimedSet(pt.claimed)
	local slot, ready = PlaytimeConfig.Next(played, claimed)
	if not slot then
		return { label = "ALL DONE", ready = false, count = 0 }
	end
	return {
		label = if ready then "CLAIM!" else PlaytimeConfig.Clock(PlaytimeConfig.Remaining(slot, played)),
		ready = ready,
		count = PlaytimeConfig.ReadyCount(played, claimed),
	}
end

local function Lists(props)
	local now = useClock.use() -- 1 Hz: таймеры
	local q = props.quests
	local touch = props.touch
	local phase = props.phase
	local lobby = phase == "Lobby" or phase == "Starting"
	local riding = phase == "Countdown" or phase == "Riding" or phase == "Crashed"
	if props.windowOpen or not q or not (lobby or riding) then
		return nil
	end
	if lobby then
		return e(Canvas, {
			mode = "hud", -- не «tall»: на телефоне tall даёт текст ~9 px
			render = function(dw, dh, tier)
				if tier == "phone" then
					-- ui-phone v2 (Daniil 12.11): folded into a «QUESTS (n)» tab at the right edge (under the music
					-- player), tap → the list slides out; the always-open list covered a third of the phone screen
					return {
						Drawer = e(QuestDrawer, {
							quests = q.quests,
							dayEndsAt = q.dayEndsAt,
							weekEndsAt = q.weekEndsAt,
							now = now,
							dw = dw,
							top = 66,
						}),
					}
				end
				return {
					List = e(QuestList, {
						quests = q.quests,
						dayEndsAt = q.dayEndsAt,
						weekEndsAt = q.weekEndsAt,
						now = now,
						dense = tier == "phone",
						playtime = pill(props.playtime, workspace:GetServerTimeNow()),
						onRewards = function()
							WindowStore.open("Playtime")
						end,
						-- ui-phone-audit (12.11): phone = from the top, right under the music player (≈ 62 pt): centred, the
						-- 5-row list ran down onto the Roblox JUMP button (bottom row overlapped it by ~9 pt)
						position = if tier == "phone" then UDim2.fromOffset(dw - 16, 72) else UDim2.fromOffset(dw - 16, dh * 0.5),
						anchor = if tier == "phone" then Vector2.new(1, 0) else Vector2.new(1, 0.5),
					}),
				}
			end,
		})
	end
	if RaceStyle.Active() then -- ui play-race (14.11): in a race the right side is the racers list (hud/Race/RaceHud)
		return nil
	end
	return e(Canvas, {
		mode = "hud",
		render = function(dw, dh)
			return {
				List = e(QuestList, {
					quests = q.quests,
					compact = true,
					maxRows = if touch then 1 else 3, -- телефон: справа сверху помещается 1 строка (ниже — BOOST / TUCK)
					width = if touch then 200 else 250,
					position = if touch then UDim2.fromOffset(dw - 90, 18) else UDim2.fromOffset(dw - 16, dh * 0.5),
					anchor = if touch then Vector2.new(1, 0) else Vector2.new(1, 0.5),
				}),
			}
		end,
	})
end

local function ProgressionHost(props)
	local phase = usePhase()
	local mock = props.mock
	local quests, setQuests = React.useState(function()
		return if mock then mock.quests elseif Progression then Progression.Quests() else nil
	end)
	local playtime, setPlaytime = React.useState(function()
		return if mock then mock.playtime elseif Progression then Progression.Playtime() else nil
	end)
	local toasts, setToasts = React.useState({})
	local windowOpen, setWindowOpen = React.useState(WindowStore.isOpen())
	local seq = React.useRef(0)

	useSignal(WindowStore.changed, function(id)
		setWindowOpen(id ~= nil)
	end)
	React.useEffect(function()
		if mock or not Progression then
			return nil
		end
		local c1 = Progression.QuestsChanged:Connect(setQuests)
		local c2 = Progression.PlaytimeChanged:Connect(setPlaytime)
		local c3 = Progression.QuestDone:Connect(function(q)
			seq.current += 1
			local item = table.clone(q)
			item.seq = seq.current
			setToasts(function(old)
				local n = table.clone(old)
				table.insert(n, item)
				return n
			end)
		end)
		return function()
			c1:Disconnect()
			c2:Disconnect()
			c3:Disconnect()
		end
	end, {})
	React.useEffect(function() -- сторис: всплывашки по кругу
		if not (mock and mock.toasts) then
			return nil
		end
		local alive = true
		task.spawn(function()
			while alive do
				for _, q in mock.toasts do
					seq.current += 1
					local item = table.clone(q)
					item.seq = seq.current
					setToasts(function(old)
						local n = table.clone(old)
						table.insert(n, item)
						return n
					end)
				end
				task.wait(8)
			end
		end)
		return function()
			alive = false
		end
	end, {})

	local touchNow = useIsTouch()
	local touch = if mock and mock.touch ~= nil then mock.touch else touchNow
	local shownPhase = if mock and mock.phase then mock.phase else phase
	return e(React.Fragment, nil, {
		SnowQuests = e(Layer, { name = "SnowQuests", displayOrder = 6, playerGui = props.playerGui }, {
			Lists = e(Lists, { quests = quests, playtime = playtime, phase = shownPhase, touch = touch, windowOpen = windowOpen }),
		}),
		SnowQuestToast = e(Layer, { name = "SnowQuestToast", displayOrder = 31, playerGui = props.playerGui }, {
			Canvas = #toasts > 0 and e(Canvas, {
				mode = "hud",
				render = function(dw)
					return {
						Toast = e(QuestToast, {
							queue = toasts,
							position = UDim2.fromOffset(dw - 16, 84),
							anchor = Vector2.new(1, 0),
							onDone = function(q)
								setToasts(function(old)
									local n = {}
									for _, x in old do
										if x ~= q and x.seq ~= q.seq then
											table.insert(n, x)
										end
									end
									return n
								end)
							end,
						}),
					}
				end,
			}) or nil,
		}),
	})
end

return ProgressionHost
