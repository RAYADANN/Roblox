--!strict
-- RA C1 + C2: таймер с песочными часами + «Free for all» (красный с пульсом < 30 с) и полоса аватаров топ-5:
-- счёт над плиткой, место #N (золото #1, бронза #3), корона и золотая рамка у лидера, огонёк серии;
-- свой игрок — синяя плитка (вне топ-5 — отдельно справа за разделителем).
-- Tab: полоса уезжает вверх и гаснет за 0,07 с; после закрытия возвращается через 0,13 с за 0,07 с.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Motion = require(script.Parent.Parent.Parent.arena.Motion)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig) -- TopCount: сколько плиток (fix_v2: 8 = весь матч)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

-- Размеры сняты с 27_match_hud.png в % высоты экрана (вьюпорт 1009 px → холст 1080): плитка 7,7 % = 84, шаг 9,4 % = 102
local TILE = 84
local STEP = 102

local function fmt(sec: number): string
	sec = math.max(0, math.ceil(sec))
	return string.format("%02d:%02d", sec // 60, sec % 60)
end

local function Timer(props: { clock: any, endsAt: number, mode: string, y: number })
	local function left(): number
		return props.endsAt - Motion.serverNow()
	end
	local red = props.clock:map(function()
		return left() < 30
	end)
	local color = red:map(function(r: boolean)
		return if r then C.redTimer else C.white
	end)
	-- пульс каждую секунду, пока < 30 с: 1,06 → 1 за 0,06 с Quad Out
	local pulse = props.clock:map(function()
		local l = left()
		if l >= 30 or l <= 0 then
			return 1
		end
		local frac = 1 - (l % 1) -- время с начала текущей секунды
		return 1 + 0.06 * (1 - HudKit.ease(frac / 0.06))
	end)
	return e("Frame", {
		Name = "Timer",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, props.y),
		Size = UDim2.fromOffset(260, 76),
		BackgroundTransparency = 1,
	}, {
		Row = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(0, 48),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			Scale = e("UIScale", { Scale = pulse }),
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Glass = e("ImageLabel", {
				Size = UDim2.fromOffset(34, 46),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.hourglass,
				ImageColor3 = red:map(function(r: boolean)
					return if r then Color3.fromHex("#FF8A96") else C.white
				end),
				ScaleType = Enum.ScaleType.Fit,
				LayoutOrder = 1,
			}),
			Time = e(HudKit.Text, {
				text = props.clock:map(function()
					return fmt(left())
				end),
				size = 42, -- RA: цифры 2,7 % высоты экрана
				font = Tokens.Font.Heavy,
				color = color,
				stroke = 3,
				order = 2,
			}),
		}),
		Mode = e(HudKit.Text, {
			text = props.mode,
			size = 19,
			font = Tokens.Font.ExtraBold,
			stroke = 2,
			anchor = Vector2.new(0.5, 0),
			position = UDim2.new(0.5, 0, 0, 46),
		}),
	})
end

type TileProps = {
	entry: ArenaTypes.ScoreEntry,
	index: number, -- позиция в ряду (0..)
	isYou: boolean,
	leader: boolean,
}

local function Tile(props: TileProps)
	local x, xM = Kit.Motion.useMotor(props.index * STEP)
	local first = React.useRef(true)
	React.useEffect(function()
		if first.current then
			first.current = false
			return
		end
		Kit.Motion.to(xM, props.index * STEP, 0.25) -- перестановка мест: 0,25 Quad Out
	end, { props.index })
	local en = props.entry
	local place = en.place
	local placeColor = if place == 1 then C.gold elseif place == 3 then C.bronze else C.white
	return e("Frame", {
		Name = "Tile_" .. en.key,
		Position = x:map(function(v: number)
			return UDim2.fromOffset(v, 34)
		end),
		Size = UDim2.fromOffset(TILE, TILE),
		BackgroundColor3 = if props.isYou then C.tileYou else C.avatarBg, -- coder-ra: без красной заливки
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
		Stroke = e("UIStroke", {
			Color = if props.leader then C.goldFrame else Color3.fromHex("#F2F2F4"),
			Thickness = if props.leader then 3 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Avatar = e(HudKit.Avatar, { userId = en.userId, name = en.name, size = TILE, botKey = en.key }),
		Score = e(HudKit.Text, {
			text = tostring(en.kills),
			size = 30,
			font = Tokens.Font.Heavy,
			stroke = 3,
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 0, -2),
			z = 3,
		}),
		Place = e(HudKit.Text, {
			text = "#" .. tostring(place),
			size = 25,
			font = Tokens.Font.Heavy,
			color = placeColor,
			stroke = 3,
			anchor = Vector2.new(1, 1),
			position = UDim2.new(1, 14, 1, 6),
			z = 3,
		}),
		Crown = if props.leader
			then e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(-2, -4),
				Size = UDim2.fromOffset(42, 42),
				Rotation = -20,
				BackgroundTransparency = 1,
				Image = Tokens.Icon.crown,
				ZIndex = 4,
			})
			else nil,
		Streak = if en.streak >= 2
			then e("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 0, 1, -8),
				Size = UDim2.fromOffset(48, 48),
				BackgroundTransparency = 1,
				ZIndex = 4,
			}, {
				Fire = e("ImageLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Image = Tokens.Icon.fire,
					ZIndex = 4,
				}),
				N = e(HudKit.Text, {
					text = tostring(en.streak),
					size = 22,
					font = Tokens.Font.Heavy,
					stroke = 2,
					anchor = Vector2.new(0.5, 0.5),
					position = UDim2.fromScale(0.5, 0.62),
					z = 5,
				}),
			})
			else nil,
	})
end

export type Props = {
	clock: any,
	endsAt: number,
	mode: string,
	top: { ArenaTypes.ScoreEntry },
	you: ArenaTypes.ScoreEntry?,
	scoreboardOpen: boolean,
	y: number,
}

local function TopBar(props: Props)
	local legacyRow = game:GetService("RunService"):IsStudio()
		and (workspace:GetAttribute("BA_PerfLegacy") == true or workspace:GetAttribute("BA_PerfLegacy") == "match")
	-- Tab: 0 — на месте, 1 — уехала вверх
	local hide, hideM = Kit.Motion.useMotor(0)
	React.useEffect(function()
		if props.scoreboardOpen then
			Kit.Motion.to(hideM, 1, 0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			return nil
		end
		local th = task.delay(0.13, function()
			Kit.Motion.to(hideM, 0, 0.07)
		end)
		return function()
			task.cancel(th)
		end
	end, { props.scoreboardOpen })

	local you = props.you
	local youKey = if you then you.key else nil
	local tiles: { [string]: any } = {}
	local n = math.min(MatchConfig.TopCount, #props.top)
	local youInTop = false
	for i = 1, n do
		local en = props.top[i]
		if en.key == youKey then
			youInTop = true
		end
		tiles[en.key] = e(Tile, { entry = en, index = i - 1, isYou = en.key == youKey, leader = i == 1 and en.kills > 0 })
	end
	local count = n
	local sepX: number? = nil
	if you and not youInTop then
		sepX = n * STEP + 4
		tiles[you.key] = e(Tile, { entry = you, index = n + 0.3, isYou = true, leader = false })
		count = n + 1.3
	end
	local width = math.max(0, count * STEP - (STEP - TILE))
	if sepX then
		tiles.Sep = e("Frame", {
			Position = UDim2.fromOffset(n * STEP - 6, 52),
			Size = UDim2.fromOffset(2, 48),
			BackgroundColor3 = C.white,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
		})
	end

	return e("Frame", {
		Name = "TopBar",
		Size = UDim2.fromScale(1, 0),
		BackgroundTransparency = 1,
	}, {
		Timer = e(Timer, { clock = props.clock, endsAt = props.endsAt, mode = props.mode, y = props.y }),
		-- perf-match 30.11: был CanvasGroup (ради GroupTransparency на 0,07 с при Tab): 8 вьюпортов-аватарок
		-- перерисовывались в его текстуру при каждой смене счёта. Теперь Frame: уезжает вверх и прячется (Visible).
		-- Studio A/B: workspace.BA_PerfLegacy = true / "match" — CanvasGroup, как раньше.
		Row = e(if legacyRow then "CanvasGroup" else "Frame", {
			Name = "Avatars",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = hide:map(function(h: number)
				return UDim2.new(0.5, 0, 0, props.y + 64 - 40 * h)
			end),
			-- CanvasGroup режет всё за краем: поля под корону, «#N», огонёк серии
			Size = UDim2.fromOffset(width + 100, TILE + 70),
			GroupTransparency = if legacyRow then hide else nil,
			Visible = if legacyRow then nil else hide:map(function(h: number)
				return h < 0.99
			end),
			BackgroundTransparency = 1,
		}, {
			Inner = e("Frame", {
				Position = UDim2.fromOffset(50, 0),
				Size = UDim2.fromOffset(width, TILE + 60),
				BackgroundTransparency = 1,
			}, tiles),
		}),
	})
end

return TopBar
