--!strict
-- RA C8 «награда за уровень — рулетка» (под полосой аватаров). Шапка: «LEVEL N» 28 + 3D-кейс + имя кейса
-- (золото 20); под ней белый указатель ▼. Лента плиток 78 (UICorner 12, цвет по редкости, центральная ×1,25,
-- прозрачность по удалению 0 / 0,2 / 0,5 / 0,75). Вход fade 0,1 → прокрутка справа налево 3,2 с Quart Out →
-- выигрыш «выпрыгивает» 1 → 1,5 с наклоном −5° за 0,1 с и оседает к 1,3 за 0,15 с (Back Out), соседи гаснут
-- до 0,8, искры; подпись награды + «LEVEL N REWARD» → держится 2,8 с → блок гаснет за 0,1 с.
-- Данные — ArenaTypes.LevelUp (пока заглушка LevelLogic; настоящая награда — система уровней, этап 6).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local LevelLogic = require(script.Parent.Parent.Parent.arena.LevelLogic)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

local TILE = 78
local GAP = 12
local PITCH = TILE + GAP
local VISIBLE = 7 -- плиток видно
local SPIN = 3.2
local IN_T = 0.1
local HOLD = 2.8

local function tileIcon(t: ArenaTypes.RewardTile): string
	if t.kind == "coin" then
		return Tokens.Icon.coin
	elseif t.kind == "gem" then
		return Tokens.Icon.gem
	elseif t.kind == "case" then
		local key = LevelLogic.Cases[LevelLogic.KeyOf[t.case or "Rookie"] or "daily"]
		return (Tokens.Icon :: any)[key.icon] or Tokens.Icon.case_daily
	end
	return Tokens.Icon.knife
end

local function rewardText(t: ArenaTypes.RewardTile): string
	if t.kind == "coin" or t.kind == "gem" then
		return Kit.Tokens.comma(t.amount)
	elseif t.kind == "case" then
		local key = LevelLogic.Cases[LevelLogic.KeyOf[t.case or "Rookie"] or "daily"]
		return key.name
	end
	return "KNIFE SKIN"
end

export type Props = { levelUp: ArenaTypes.LevelUp, clock: any, y: number }

local function LevelRoulette(props: Props)
	local lu = props.levelUp
	local at = lu.at
	local n = #lu.tiles
	local startPos = 3 -- в начале по центру плитка №3
	local endPos = lu.win
	local function pos(now: number): number
		local a = math.clamp((now - at - IN_T) / SPIN, 0, 1)
		return startPos + (endPos - startPos) * HudKit.ease(a, Enum.EasingStyle.Quart)
	end
	local function landedAge(now: number): number
		return now - at - IN_T - SPIN
	end
	local blockVis = props.clock:map(function(now: number)
		local age = now - at
		if age < IN_T then
			return HudKit.ease(age / IN_T)
		end
		local la = landedAge(now)
		if la > HOLD then
			return 1 - HudKit.ease((la - HOLD) / 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		return 1
	end)

	-- ui-sfx 01.12: звук награды в момент, когда выигрышная плитка встала (ui_level_up играет на старте — CombatAudio)
	React.useEffect(function()
		local wait = math.max(0, at + IN_T + SPIN - os.clock())
		local alive = true
		task.delay(wait, function()
			if alive then
				Kit.Sfx.play("case_tick_final")
			end
		end)
		return function()
			alive = false
		end
	end, { lu.id } :: { any })

	local tiles: { [string]: any } = {}
	for i = 1, n do
		local t = lu.tiles[i]
		local st = Tokens.Rarity[t.rarity] or Tokens.Rarity.Rare
		local isWin = i == endPos
		local offset = props.clock:map(function(now: number)
			return i - pos(now)
		end)
		tiles["t" .. i] = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = offset:map(function(o: number)
				return UDim2.new(0.5, o * PITCH, 0.5, 0)
			end),
			Size = UDim2.fromOffset(TILE, TILE),
			Rotation = props.clock:map(function(now: number)
				if not isWin then
					return 0
				end
				local la = landedAge(now)
				if la < 0 then
					return 0
				end
				return -5 * math.min(1, la / 0.1)
			end),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = props.clock:map(function(now: number)
				local d = math.abs(i - pos(now))
				local base = if d < 0.5 then 0 elseif d < 1.5 then 0.2 elseif d < 2.5 then 0.5 elseif d < 3.5 then 0.75 else 1
				if landedAge(now) >= 0 and not isWin then
					base = math.max(base, 0.8)
				end
				local bv = 1
				local age = now - at
				if age < IN_T then
					bv = HudKit.ease(age / IN_T)
				elseif landedAge(now) > HOLD then
					bv = 1 - HudKit.ease((landedAge(now) - HOLD) / 0.1)
				end
				return HudKit.tr(base, bv)
			end),
			Visible = offset:map(function(o: number)
				return math.abs(o) < VISIBLE / 2 + 0.6
			end),
			BorderSizePixel = 0,
			ZIndex = if isWin then 3 else 2,
		}, {
			Scale = e("UIScale", {
				Scale = props.clock:map(function(now: number)
					local d = math.abs(i - pos(now))
					local s = 1 + 0.25 * math.max(0, 1 - d)
					if isWin then
						local la = landedAge(now)
						if la >= 0 and la < 0.1 then
							s = 1.25 + 0.25 * HudKit.ease(la / 0.1)
						elseif la >= 0.1 then
							s = 1.5 - 0.2 * HudKit.ease(math.min(1, (la - 0.1) / 0.15), Enum.EasingStyle.Back)
						end
					end
					return s
				end),
			}),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Grad = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(st.artTop, st.artBot) }),
			Stroke = e("UIStroke", { Color = C.outline, Thickness = 2 }),
			Icon = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.78, 0.78),
				BackgroundTransparency = 1,
				Image = tileIcon(t),
				ImageTransparency = blockVis:map(function(v: number)
					return 1 - v
				end),
				ZIndex = 4,
			}),
			Aura = if isWin
				then e("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(2.4, 2.4),
					BackgroundTransparency = 1,
					Image = Tokens.Tex.glow,
					ImageColor3 = st.labelHi,
					ImageTransparency = props.clock:map(function(now: number)
						local la = landedAge(now)
						if la < 0 or la > HOLD then
							return 1
						end
						return 0.35 + 0.1 * math.sin(now * 6)
					end),
					ZIndex = 1,
				})
				else nil,
		})
	end

	-- искры при приземлении
	local sparks: { [string]: any } = {}
	for k = 1, 6 do
		local ang = math.rad(k * 60 + 15)
		sparks["s" .. k] = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = props.clock:map(function(now: number)
				local la = math.max(0, landedAge(now))
				local r = 40 + 120 * HudKit.ease(math.min(1, la / 0.6))
				return UDim2.new(0.5, r * math.cos(ang), 0.5, r * math.sin(ang))
			end),
			Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1,
			Image = Tokens.Tex.spark,
			ImageTransparency = props.clock:map(function(now: number)
				local la = landedAge(now)
				if la < 0 or la > 0.6 then
					return 1
				end
				return la / 0.6
			end),
			ZIndex = 5,
		})
	end

	local case = LevelLogic.Cases[lu.case] or LevelLogic.Cases.royal
	local win = lu.tiles[endPos]
	local winSt = Tokens.Rarity[win.rarity] or Tokens.Rarity.Epic
	local captionVis = props.clock:map(function(now: number)
		local la = landedAge(now)
		if la < 0.1 then
			return 0
		end
		return math.min(HudKit.ease((la - 0.1) / 0.15), 1) * (if la > HOLD then 1 - HudKit.ease((la - HOLD) / 0.1) else 1)
	end)

	return e("Frame", {
		Name = "LevelRoulette",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, props.y),
		Size = UDim2.fromOffset(VISIBLE * PITCH, 250),
		BackgroundTransparency = 1,
	}, {
		Header = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(0, 44),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 10),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Lv = e(HudKit.Text, { text = `LEVEL {lu.level}`, size = 30, font = Tokens.Font.Heavy, stroke = 3, vis = blockVis, order = 1 }),
			Case = e("ImageLabel", {
				Size = UDim2.fromOffset(48, 48),
				BackgroundTransparency = 1,
				Image = (Tokens.Icon :: any)[case.icon],
				ImageTransparency = blockVis:map(function(v: number)
					return 1 - v
				end),
				LayoutOrder = 2,
			}),
			CaseName = e(HudKit.Text, { text = case.name, size = 21, color = C.goldFrame, stroke = 2.5, vis = blockVis, order = 3 }),
		}),
		Pointer = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 56),
			Size = UDim2.fromOffset(14, 14),
			Rotation = 45,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = blockVis:map(function(v: number)
				return 1 - v
			end),
			BorderSizePixel = 0,
			ZIndex = 6,
		}, { S = e("UIStroke", { Color = C.outline, Thickness = 2, Transparency = blockVis:map(function(v: number)
			return 1 - v
		end) }) }),
		Tape = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 120),
			Size = UDim2.fromOffset(VISIBLE * PITCH, TILE * 1.6),
			BackgroundTransparency = 1,
			ClipsDescendants = false,
		}, { Tiles = e(React.Fragment, nil, tiles), Sparks = e(React.Fragment, nil, sparks) }),
		Caption = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 186),
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			I = e("ImageLabel", {
				Size = UDim2.fromOffset(28, 28),
				BackgroundTransparency = 1,
				Image = tileIcon(win),
				ImageTransparency = captionVis:map(function(v: number)
					return 1 - v
				end),
				LayoutOrder = 1,
			}),
			T = e(HudKit.Text, {
				text = rewardText(win),
				size = 24,
				font = Tokens.Font.Heavy,
				color = winSt.labelHi,
				stroke = 2.5,
				strokeColor = Color3.new(1, 1, 1),
				vis = captionVis,
				order = 2,
			}),
		}),
		Sub = e(HudKit.Text, {
			text = `LEVEL {lu.level} REWARD`,
			size = 12,
			stroke = 2,
			vis = captionVis,
			anchor = Vector2.new(0.5, 0),
			position = UDim2.new(0.5, 0, 0, 218),
		}),
	})
end

return LevelRoulette
