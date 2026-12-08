--!strict
-- Экран конца матча (ui-victory 27.11). Референс — Deagle Arena (docs/references/ui/deagle/da_m_endmatch_summary…):
-- в RA конца матча в записи нет (RA_UI_SPEC C13). Берём из DA: 3D-подиум топ-3 в мире с карточками над головами
-- (место, ник, киллы/смерти), заголовок слева сверху, «MATCH SUMMARY» + «YOUR REWARDS» колонкой справа,
-- LOBBY / PLAY AGAIN внизу. Стиль — наш RA-кит (панели #14161B, Builder Sans ExtraBold, кнопки кита, наши 3D-иконки).
-- Подиум — client/match/VictoryStage (3D-сцена + своя камера, официальные анимации Roblox). Смена кадра матч ↔ подиум —
-- шторками (ui/ra/transition/Curtain). ОДИН адаптивный UI (HudCanvas: ПК 1:1, тач ×1,4).
-- Компонент смонтирован всегда (считает монеты матча с начала Playing), рисует только в фазе Results.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)

local LevelConfig = require(ReplicatedStorage.shared.config.LevelConfig)
local PassConfig = require(ReplicatedStorage.shared.config.PassConfig)
local PassLogic = require(ReplicatedStorage.shared.pass.PassLogic)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)
local HudCanvas = require(script.Parent.HudCanvas)
local LevelStar = require(script.Parent.Parent.lobby.parts.LevelStar)
local Curtain = require(script.Parent.Parent.transition.Curtain)

local clientRoot = script.Parent.Parent.Parent.Parent -- hud → ra → ui → client
local VictoryStage = require(clientRoot.match.VictoryStage)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

local EDGE = 22
-- ui-sizes 27.11: всё крупнее (читаемо на телефоне: тач ×1,4 → 28 px ≈ 14 pt), награды — полосой из 3 ячеек
local PANEL_W = 640
local ROW_H, ROW_GAP = 46, 4
local MAX_ROWS = 8
local PLACE_COLOR = { [1] = C.gold, [2] = Color3.fromHex("#D6DEEA"), [3] = C.bronze }
local PLACE_TEXT = { [1] = "1ST", [2] = "2ND", [3] = "3RD" }
local MODE_NAME = { FFA = "Free for All", Ranked = "Ranked" }

-- Тайминг (с от открытия шторок)
local T = {
	title = 0.15,
	cards = { [3] = 0.45, [2] = 0.6, [1] = 0.8 },
	panel = 0.4,
	rowStep = 0.04,
	rewards = 1.0,
	rewardStep = 0.12,
	buttons = 0.9,
}

export type Props = {
	state: ArenaTypes.State,
	actions: ArenaTypes.Actions,
	clock: any,
	touch: boolean,
}

local function useGui(): ScreenGui?
	local gui, setGui = React.useState(nil :: ScreenGui?)
	React.useEffect(function()
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return nil
		end
		local g = Instance.new("ScreenGui")
		g.Name = "BA_MatchEnd"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.ScreenInsets = Enum.ScreenInsets.None
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		g.DisplayOrder = 21
		g.Parent = pg
		setGui(g)
		return function()
			g:Destroy()
		end
	end, {})
	return gui
end

local function useInLobby(): boolean
	local player = Players.LocalPlayer
	local v, setV = React.useState(player:GetAttribute("InLobby") == true)
	React.useEffect(function()
		local c = player:GetAttributeChangedSignal("InLobby"):Connect(function()
			setV(player:GetAttribute("InLobby") == true)
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	return v
end

local function usePass(): any
	local mod = clientRoot:FindFirstChild("pass") and clientRoot.pass:FindFirstChild("PassClient")
	local pc = if mod then (require(mod) :: any) else nil
	local st, setSt = React.useState(if pc then pc.getState() else nil)
	React.useEffect(function()
		if not pc then
			return nil
		end
		local c = pc.Changed:Connect(function(s)
			setSt(s)
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	return st
end

-- ── Карточка над бойцом на подиуме ──────────────────────────────────────────────────────────────
local function PodiumCard(p: { entry: ArenaTypes.ResultEntry, isYou: boolean, startAt: number, clock: any, scale: number })
	local r = p.entry
	local place = r.place
	local col = PLACE_COLOR[place] or C.white
	local t0 = p.startAt + (T.cards[place] or 0.5)
	local vis = p.clock:map(function(t: number)
		return HudKit.seg(t - t0, 0, 0.18)
	end)
	local pos = p.clock:map(function(_t: number)
		local a = VictoryStage.anchor(place)
		if not a then
			return UDim2.fromOffset(-9999, -9999)
		end
		return UDim2.fromOffset(a.X / p.scale, a.Y / p.scale)
	end)
	local pop = p.clock:map(function(t: number)
		local age = t - t0
		if age <= 0 then
			return 0.6
		end
		return 0.6 + 0.4 * HudKit.ease(age / 0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end)
	local W = if place == 1 then 250 else 220
	return e("Frame", {
		Name = "Card" .. place,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = pos,
		Size = UDim2.fromOffset(W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Tokens.C.panel,
		BackgroundTransparency = vis:map(function(v: number)
			return HudKit.tr(0.12, v)
		end),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, {
		Scale = e("UIScale", { Scale = pop }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.card) }),
		Stroke = e("UIStroke", {
			Color = col,
			Thickness = if place == 1 then 3 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Transparency = vis:map(function(v: number)
				return 1 - v
			end),
		}),
		Pad = e("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
		}),
		List = e("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		}),
		Head = e("Frame", {
			LayoutOrder = 1,
			Size = UDim2.fromOffset(0, 40),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			Crown = if place == 1
				then e("ImageLabel", {
					LayoutOrder = 1,
					Size = UDim2.fromOffset(40, 40),
					BackgroundTransparency = 1,
					Image = Tokens.Icon.crown,
					ImageTransparency = vis:map(function(v: number)
						return 1 - v
					end),
				})
				else nil,
			Place = e(HudKit.Text, {
				order = 2,
				text = PLACE_TEXT[place] or tostring(place),
				size = if place == 1 then 36 else 30,
				font = Tokens.Font.Heavy,
				color = col,
				stroke = 2.5,
				vis = vis,
			}),
		}),
		Name = e(HudKit.Text, {
			order = 2,
			text = r.name,
			size = 26,
			stroke = 2,
			vis = vis,
			box = UDim2.new(1, 0, 0, 30),
		}),
		You = if p.isYou
			then e(HudKit.Text, {
				order = 3,
				text = Tokens.spaced("YOU"),
				size = 18,
				color = C.gold,
				vis = vis,
			})
			else nil,
		Stats = e("Frame", {
			LayoutOrder = 4,
			Size = UDim2.fromOffset(0, 34),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			KIcon = e("ImageLabel", {
				LayoutOrder = 1,
				Size = UDim2.fromOffset(30, 30),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.knife,
				ImageTransparency = vis:map(function(v: number)
					return 1 - v
				end),
			}),
			K = e(HudKit.Text, { order = 2, text = tostring(r.kills), size = 26, stroke = 1.5, vis = vis }),
			Gap = e("Frame", { LayoutOrder = 3, Size = UDim2.fromOffset(10, 1), BackgroundTransparency = 1 }),
			DIcon = e("ImageLabel", {
				LayoutOrder = 4,
				Size = UDim2.fromOffset(30, 30),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.skull,
				ImageTransparency = vis:map(function(v: number)
					return 1 - v
				end),
			}),
			D = e(HudKit.Text, {
				order = 5,
				text = tostring(r.deaths),
				size = 26,
				color = Tokens.C.textSecondary,
				stroke = 1.5,
				vis = vis,
			}),
		}),
	})
end

-- ── Строка итогов ───────────────────────────────────────────────────────────────────────────────
local function Row(p: { entry: ArenaTypes.ResultEntry, index: number, isYou: boolean, t0: number, clock: any })
	local r = p.entry
	local vis = p.clock:map(function(t: number)
		return HudKit.seg(t - p.t0, 0, 0.14)
	end)
	local placeColor = PLACE_COLOR[r.place] or Tokens.C.textCaps
	return e("Frame", {
		Name = "Row" .. p.index,
		Position = vis:map(function(v: number)
			return UDim2.fromOffset(16 * (1 - v), (p.index - 1) * (ROW_H + ROW_GAP))
		end),
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = if p.isYou then C.tileYou else Color3.fromHex("#1A1D26"),
		BackgroundTransparency = vis:map(function(v: number)
			return HudKit.tr(if p.isYou then 0.1 else 0.2, v)
		end),
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
		You = if p.isYou
			then e("UIStroke", {
				Color = C.gold,
				Thickness = 2,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Transparency = vis:map(function(v: number)
					return 1 - v
				end),
			})
			else nil,
		Place = e(HudKit.Text, {
			text = tostring(r.place),
			size = 30,
			font = Tokens.Font.Heavy,
			color = placeColor,
			stroke = if r.place <= 3 then 1.5 else nil,
			vis = vis,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.new(0, 24, 0.5, 0),
		}),
		Av = e("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 48, 0.5, 0),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = Color3.fromHex("#2A2D38"),
			BackgroundTransparency = vis:map(function(v: number)
				return 1 - v
			end),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
			A = e(HudKit.Avatar, { userId = r.userId, name = r.name, size = 40, vis = vis, botKey = r.key }),
		}),
		Name = e(HudKit.Text, {
			text = r.name,
			size = 28,
			font = Tokens.Font.Bold,
			vis = vis,
			anchor = Vector2.new(0, 0.5),
			position = UDim2.new(0, 100, 0.5, 0),
			box = UDim2.new(1, -304, 0, 34),
			xAlign = Enum.TextXAlignment.Left,
		}),
		Kills = e(HudKit.Text, {
			text = tostring(r.kills),
			size = 30,
			vis = vis,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.new(1, -164, 0.5, 0),
		}),
		-- coder-hs2 (RA: колонка HS): хедшоты за матч, золото если есть
		Headshots = e(HudKit.Text, {
			text = tostring(r.headshots or 0),
			size = 30,
			color = if (r.headshots or 0) > 0 then C.goldFrame else Tokens.C.textSecondary,
			stroke = if (r.headshots or 0) > 0 then 1.5 else nil,
			vis = vis,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.new(1, -100, 0.5, 0),
		}),
		Deaths = e(HudKit.Text, {
			text = tostring(r.deaths),
			size = 30,
			font = Tokens.Font.Bold,
			color = Tokens.C.textSecondary,
			vis = vis,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.new(1, -36, 0.5, 0),
		}),
	})
end

-- ── Полоса прогресса (уровень / пасс) ───────────────────────────────────────────────────────────
local function Bar(p: { from: number, to: number, color: Color3, t0: number, clock: any, order: number })
	local fill = p.clock:map(function(t: number)
		local k = HudKit.seg(t - p.t0, 0, 0.7, Enum.EasingStyle.Quart)
		local v = p.from + (p.to - p.from) * k
		return UDim2.fromScale(math.clamp(v, 0, 1), 1)
	end)
	return e("Frame", {
		LayoutOrder = p.order,
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundColor3 = C.xpEmpty,
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Fill = e("Frame", {
			Size = fill,
			BackgroundColor3 = p.color,
			BorderSizePixel = 0,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
	})
end

-- Ячейка награды (ui-sizes 27.11): иконка + подпись сверху, крупное «+N» (докрутка), полоса снизу (необязательно)
local CELL_H = 118
local function RewardLine(p: {
	order: number,
	icon: any,
	label: string,
	amount: number,
	suffix: string,
	color: Color3,
	t0: number,
	clock: any,
	bar: any?,
})
	local vis = p.clock:map(function(t: number)
		return HudKit.seg(t - p.t0, 0, 0.16)
	end)
	local count = p.clock:map(function(t: number)
		local k = HudKit.seg(t - p.t0 - 0.1, 0, 0.6, Enum.EasingStyle.Quart)
		return "+" .. Tokens.comma(p.amount * k) .. p.suffix
	end)
	return e("Frame", {
		LayoutOrder = p.order,
		Size = UDim2.new(1 / 3, -8, 0, CELL_H),
		BackgroundColor3 = Color3.fromHex("#1A1D26"),
		BackgroundTransparency = vis:map(function(v: number)
			return HudKit.tr(0.2, v)
		end),
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
		Pad = e("UIPadding", {
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}),
		Icon = e("Frame", { Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1 }, { I = p.icon }),
		Label = e(HudKit.Text, {
			text = p.label,
			size = 28,
			font = Tokens.Font.Bold,
			color = Tokens.C.textSecondary,
			vis = vis,
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromOffset(46, 20),
			xAlign = Enum.TextXAlignment.Left,
		}),
		Amount = e(HudKit.Text, {
			text = count,
			size = 38,
			font = Tokens.Font.Heavy,
			color = p.color,
			stroke = 2,
			vis = vis,
			anchor = Vector2.new(0, 0),
			position = UDim2.fromOffset(0, 42),
			xAlign = Enum.TextXAlignment.Left,
		}),
		Bar = if p.bar
			then e("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 14),
				BackgroundTransparency = 1,
			}, { B = p.bar })
			else nil,
	})
end

local function iconImg(img: string, vis: any): any
	return e("ImageLabel", {
		Size = UDim2.fromOffset(40, 40),
		BackgroundTransparency = 1,
		Image = img,
		ImageTransparency = vis,
	})
end

-- ── Экран ───────────────────────────────────────────────────────────────────────────────────────
local function Screen(p: {
	state: ArenaTypes.State,
	results: ArenaTypes.Results,
	actions: ArenaTypes.Actions,
	clock: any,
	touch: boolean,
	coinsEarned: number,
	pass: any,
	m: HudCanvas.Metrics,
	startAt: number,
})
	local st = p.state
	local res = p.results
	local m = p.m
	local clock = p.clock
	local startAt = p.startAt
	local ready, setReady = React.useState(false)

	-- ui-sfx 01.12: звук на каждую строку YOUR REWARDS в момент её появления (один звук на строку, без наслоений):
	-- Coins → coin_land, XP → ui_tick, Battle Pass XP → ui_tick выше. Тайминг = t0 строк (rw0 + n·rewardStep).
	local coinsRef = React.useRef(p.coinsEarned)
	coinsRef.current = p.coinsEarned
	local hasPass = p.pass ~= nil and p.pass.loaded == true
	React.useEffect(function()
		local alive = true
		local rw = startAt + T.rewards
		local function at(t: number, id: string, pitch: number?)
			task.delay(math.max(0, t - os.clock()), function()
				if alive then
					Kit.Sfx.play(id, pitch)
				end
			end)
		end
		if (coinsRef.current or 0) > 0 then
			at(rw, "coin_land")
		end
		at(rw + T.rewardStep, "ui_tick")
		if hasPass then
			at(rw + 2 * T.rewardStep, "ui_tick", 1.2)
		end
		return function()
			alive = false
		end
	end, { startAt } :: { any })

	local entries = table.clone(res.entries)
	table.sort(entries, function(a, b)
		return a.place < b.place
	end)
	local me: ArenaTypes.ResultEntry? = nil
	for _, r in entries do
		if r.key == res.youKey then
			me = r
		end
	end
	local myPlace = if me then me.place else 0
	local total = #entries

	-- подиум встаёт по центру свободной зоны слева от панели
	local freeW = m.w - PANEL_W - EDGE * 2
	VictoryStage.setFocusX((EDGE + freeW / 2) / m.w)

	local c: { [string]: any } = {}

	-- Заголовок
	local titleText = if myPlace == 1 then "VICTORY!" elseif myPlace >= 2 and myPlace <= 3 then "TOP 3!" else "MATCH OVER"
	local titleColor = if myPlace == 1 then C.gold elseif myPlace <= 3 and myPlace > 0 then C.white else C.white
	local tVis = clock:map(function(t: number)
		return HudKit.seg(t - startAt - T.title, 0, 0.15)
	end)
	local tPop = clock:map(function(t: number)
		local age = t - startAt - T.title
		if age <= 0 then
			return 1.4
		end
		return 1.4 - 0.4 * HudKit.ease(age / 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end)
	local mode = MODE_NAME[st.mode] or st.mode
	local sub = if myPlace > 0 then `#{myPlace} of {total} · {mode}` else mode
	if st.mapName and st.mapName ~= "" then
		sub ..= " · " .. st.mapName
	end
	c.Title = e("Frame", {
		Name = "Title",
		Position = UDim2.fromOffset(EDGE + 10, m.topbarY + 42),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	}, {
		L = e("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
		Row = e("Frame", {
			LayoutOrder = 1,
			Size = UDim2.fromOffset(0, 92),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			Scale = e("UIScale", { Scale = tPop }),
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 10),
			}),
			Text = e(HudKit.Text, {
				order = 1,
				text = titleText,
				size = 80,
				font = Tokens.Font.Heavy,
				color = titleColor,
				stroke = 4,
				vis = tVis,
			}),
		}),
		Sub = e(HudKit.Text, {
			order = 2,
			text = sub,
			size = 30,
			stroke = 2,
			color = Tokens.C.textSecondary,
			vis = tVis,
		}),
	})

	-- Карточки над подиумом
	for _, r in entries do
		if r.place >= 1 and r.place <= 3 then
			c["Card" .. r.place] = e(PodiumCard, {
				entry = r,
				isYou = r.key == res.youKey,
				startAt = startAt,
				clock = clock,
				scale = m.scale,
			})
		end
	end

	-- Правая колонка: MATCH SUMMARY + YOUR REWARDS
	local rows = math.min(#entries, MAX_ROWS)
	-- своя строка всегда видна: если ниже 8-го — заменяет 8-ю
	local shown: { ArenaTypes.ResultEntry } = {}
	for i = 1, rows do
		shown[i] = entries[i]
	end
	if me and myPlace > MAX_ROWS then
		shown[MAX_ROWS] = me
	end
	local listH = rows * ROW_H + math.max(0, rows - 1) * ROW_GAP
	local panelT0 = startAt + T.panel
	local pVis = clock:map(function(t: number)
		return HudKit.seg(t - panelT0, 0, 0.18)
	end)
	local rowEls: { [string]: any } = {}
	for i, r in shown do
		rowEls["R" .. i] = e(Row, {
			entry = r,
			index = i,
			isYou = r.key == res.youKey,
			t0 = panelT0 + 0.08 + (i - 1) * T.rowStep,
			clock = clock,
		})
	end

	-- награды
	local placeXp = if myPlace >= 1 and myPlace <= 3 then LevelConfig.Xp.place[myPlace] else LevelConfig.Xp.finish
	local xpGain = (if me then me.kills else 0) * LevelConfig.Xp.kill + (if me then me.headshots or 0 else 0) * (LevelConfig.Xp.headshot or 0) + placeXp
	local passGain = if myPlace == 1 then PassConfig.Xp.win else PassConfig.Xp.match
	local rw0 = startAt + T.rewards
	local need = math.max(1, st.xpNeed)
	local xpTo = math.clamp(st.xp / need, 0, 1)
	local xpFrom = math.clamp((st.xp - xpGain) / need, 0, 1)
	local passXp = if p.pass and p.pass.loaded then p.pass.xp else nil
	local passLine: any = nil
	if passXp then
		local tier = PassLogic.tier(passXp, PassConfig :: any)
		local cur, to = PassLogic.progress(passXp, PassConfig :: any) -- XP внутри тира, доля 0..1
		local max = PassConfig.XpPerTier
		local from = math.max(0, cur - passGain) / max
		passLine = e(RewardLine, {
			order = 4,
			icon = iconImg(Tokens.Icon.ticket, clock:map(function(t: number)
				return 1 - HudKit.seg(t - rw0 - 2 * T.rewardStep, 0, 0.16)
			end)),
			label = `Tier {tier}`,
			amount = passGain,
			suffix = " XP",
			color = Tokens.C.hint,
			t0 = rw0 + 2 * T.rewardStep,
			clock = clock,
			bar = e(Bar, { from = from, to = to, color = Tokens.C.hint, t0 = rw0 + 2 * T.rewardStep + 0.1, clock = clock, order = 1 }),
		})
	end
	local rewardH = 10 + 32 + 8 + CELL_H + 14
	local sideH = (52 + listH + 12) + 12 + rewardH
	local sideTop = m.topbarY + 34
	-- низкий экран: колонка целиком помещается по высоте (ужимается, но не обрезается)
	local sideFit = math.min(1, (m.h - sideTop - 12) / sideH)

	c.Side = e("Frame", {
		Name = "Side",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(m.w - EDGE, sideTop),
		Size = UDim2.fromOffset(PANEL_W, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, {
		Fit = if sideFit < 1 then e("UIScale", { Scale = sideFit }) else nil,
		L = e("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }),
		Summary = e("Frame", {
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 52 + listH + 12),
			BackgroundColor3 = Tokens.C.panel,
			BackgroundTransparency = pVis:map(function(v: number)
				return HudKit.tr(0.12, v)
			end),
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.panel) }),
			Head = e(HudKit.Text, {
				text = Tokens.spaced("MATCH SUMMARY"),
				size = 30,
				vis = pVis,
				anchor = Vector2.new(0, 0.5),
				position = UDim2.fromOffset(16, 26),
			}),
			KIcon = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -176, 0, 26),
				Size = UDim2.fromOffset(34, 34),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.knife,
				ImageTransparency = pVis:map(function(v: number)
					return 1 - v
				end),
			}),
			HIcon = e("ImageLabel", { -- coder-hs2: колонка HS (мишень — наш рендер)
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -112, 0, 26),
				Size = UDim2.fromOffset(34, 34),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.target,
				ImageTransparency = pVis:map(function(v: number)
					return 1 - v
				end),
			}),
			DIcon = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -48, 0, 26),
				Size = UDim2.fromOffset(34, 34),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.skull,
				ImageTransparency = pVis:map(function(v: number)
					return 1 - v
				end),
			}),
			List = e("Frame", {
				Position = UDim2.fromOffset(12, 52),
				Size = UDim2.new(1, -24, 0, listH),
				BackgroundTransparency = 1,
			}, rowEls),
		}),
		Rewards = e("Frame", {
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, rewardH),
			BackgroundColor3 = Tokens.C.panel,
			BackgroundTransparency = clock:map(function(t: number)
				return HudKit.tr(0.12, HudKit.seg(t - rw0 + 0.1, 0, 0.18))
			end),
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.panel) }),
			Pad = e("UIPadding", {
				PaddingTop = UDim.new(0, 10),
				PaddingLeft = UDim.new(0, 16),
				PaddingRight = UDim.new(0, 16),
			}),
			Head = e(HudKit.Text, {
				order = 1,
				text = Tokens.spaced("YOUR REWARDS"),
				size = 28,
				color = Tokens.C.textCaps,
				vis = clock:map(function(t: number)
					return HudKit.seg(t - rw0 + 0.1, 0, 0.18)
				end),
				box = UDim2.new(1, 0, 0, 32),
				xAlign = Enum.TextXAlignment.Left,
			}),
			Cells = e("Frame", {
				Position = UDim2.fromOffset(0, 40),
				Size = UDim2.new(1, 0, 0, CELL_H),
				BackgroundTransparency = 1,
			}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 12),
			}),
			Coins = e(RewardLine, {
				order = 2,
				icon = iconImg(Tokens.Icon.coin, clock:map(function(t: number)
					return 1 - HudKit.seg(t - rw0, 0, 0.16)
				end)),
				label = "Coins",
				amount = p.coinsEarned,
				suffix = "",
				color = Tokens.C.coinText,
				t0 = rw0,
				clock = clock,
			}),
			Xp = e(RewardLine, {
				order = 3,
				icon = e(LevelStar.Star, { level = st.level, size = 40 }),
				label = `Level {st.level}`,
				amount = xpGain,
				suffix = " XP",
				color = Tokens.C.positive,
				t0 = rw0 + T.rewardStep,
				clock = clock,
				bar = e(Bar, { from = xpFrom, to = xpTo, color = Tokens.C.positive, t0 = rw0 + T.rewardStep + 0.1, clock = clock, order = 1 }),
			}),
			Pass = passLine,
			}),
		}),
	})

	-- Кнопки: под подиумом, по центру свободной зоны
	local bT0 = startAt + T.buttons
	local rise = function(delay: number)
		return clock:map(function(t: number)
			local k = HudKit.seg(t - bT0 - delay, 0, 0.3, Enum.EasingStyle.Back)
			return UDim2.new(0, 0, 0, 140 * (1 - k))
		end)
	end
	local left = clock:map(function(_t: number)
		local sec = math.max(0, st.endsAt - Workspace:GetServerTimeNow())
		return sec
	end)
	local BH = 72
	c.Buttons = e("Frame", {
		Name = "Buttons",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(EDGE + freeW / 2, m.h - EDGE - (if p.touch then 10 else 6)),
		Size = UDim2.fromOffset(200 + 16 + 380, BH),
		BackgroundTransparency = 1,
	}, {
		LobbyWrap = e("Frame", {
			Position = rise(0),
			Size = UDim2.fromOffset(200, BH),
			BackgroundTransparency = 1,
		}, {
			B = e(Kit.Button, {
				variant = "grey",
				size = Vector2.new(200, BH),
				text = "LOBBY",
				textSize = 30,
				icon = Tokens.Icon.exit,
				iconSize = 34,
				onClick = p.actions.toLobby,
			}),
		}),
		PlayWrap = e("Frame", {
			Position = rise(0.07):map(function(u: UDim2)
				return UDim2.new(0, 216, 0, u.Y.Offset)
			end),
			Size = UDim2.fromOffset(380, BH),
			BackgroundTransparency = 1,
		}, {
			B = e(Kit.Button, {
				variant = if ready then "blue" else "green",
				size = Vector2.new(380, BH),
				text = "",
				idleSweep = if ready then nil else 3,
				sfx = "ui_confirm",
				onClick = function()
					setReady(true)
				end,
				children = {
					Label = e(HudKit.Text, {
						text = if ready then "READY!" else "PLAY AGAIN",
						size = 32,
						font = Tokens.Font.Heavy,
						stroke = 2.5,
						anchor = Vector2.new(0, 0.5),
						position = UDim2.new(0, 22, 0.5, -2),
						z = 5,
					}),
					Count = e(HudKit.Text, {
						text = left:map(function(s: number)
							return string.format("%d", math.ceil(s))
						end),
						size = 30,
						font = Tokens.Font.Heavy,
						color = if ready then Color3.fromHex("#D6ECFF") else Color3.fromHex("#1F6A0A"),
						anchor = Vector2.new(1, 0.5),
						position = UDim2.new(1, -24, 0.5, -2),
						z = 5,
					}),
				},
			}),
		}),
	})

	return e(React.Fragment, nil, c)
end

local function MatchEnd(props: Props)
	local state = props.state
	local gui = useGui()
	local inLobby = useInLobby()
	local pass = usePass()

	-- монеты матча: баланс на старте Playing → разница на итогах
	local coinStart = React.useRef(nil :: number?)
	local prevPhase = React.useRef(state.phase)
	if state.phase == "Playing" and (prevPhase.current ~= "Playing" or coinStart.current == nil) and state.coins then
		coinStart.current = state.coins
	end
	prevPhase.current = state.phase

	local results = state.results
	local show = state.phase == "Results" and results ~= nil and not inLobby
	local key = if show and results then results.at else nil

	-- Подиум: шторки → сцена → раздвинулись. Уход (голосование / лобби) — шторками обратно.
	local startAt, setStartAt = React.useState(nil :: number?)
	React.useEffect(function()
		if not key or not results then
			return nil
		end
		local entries = results.entries
		VictoryStage.prestage(entries :: any) -- perf v4: клоны бойцов готовятся, пока закрываются шторки
		Curtain.cover(function()
			VictoryStage.show(entries :: any)
			setStartAt(os.clock() + 0.1)
		end, "RESULTS")
		return function()
			setStartAt(nil)
			if Players.LocalPlayer:GetAttribute("InLobby") == true then
				VictoryStage.hide() -- в лобби шторки уже закрыты переходом
			else
				Curtain.cover(VictoryStage.hide)
			end
		end
	end, { key })

	if not gui or not show or not results or not startAt then
		return nil
	end
	local earned = if state.coins and coinStart.current then math.max(0, state.coins - coinStart.current) else 0
	local canvas = e(HudCanvas, {
		touch = props.touch,
		render = function(m: HudCanvas.Metrics)
			return {
				Screen = e(Screen, {
					state = state,
					results = results,
					actions = props.actions,
					clock = props.clock,
					touch = props.touch,
					coinsEarned = earned,
					pass = pass,
					m = m,
					startAt = startAt,
				}),
			}
		end,
	})
	return ReactRoblox.createPortal({ MatchEnd = canvas }, gui)
end

return MatchEnd
