--!strict
-- Голосование за следующую карту после итогов матча (ui-vote 30.11) — 1:1 как в Revolver Arena
-- (docs/references/ui/ra_full/01_lobby.png, RA_UI_SPEC B1; кадр: tools/ui_vote/frames/ra_vote_crop.png):
-- тёмная таблетка «VOTE NEXT MAP» + жёлтый таймер; 3 карточки-превью карты (белая рамка, номер в белом чипе,
-- имя ExtraBold с обводкой снизу слева), на превью — квадратные аватарки проголосовавших (белая плитка,
-- лёгкий наклон, «рассыпаны» по карте); под карточкой жёлтая полоса доли голосов. У нас сверх RA: счётчик
-- голосов в углу, зелёная рамка своего выбора, итог (выбранная карта крупнее, золотая рамка, остальные гаснут).
-- ОДИН адаптивный UI (HudCanvas: 1080p design px, ПК 1:1, тач ×1,4). Клик/тап или 1–3 (ArenaBridge) — голос.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local ArenaMotion = require(script.Parent.Parent.Parent.arena.Motion)
local UiConfig = require(script.Parent.Parent.Parent.arena.UiConfig)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)
local HudCanvas = require(script.Parent.HudCanvas)

local e = React.createElement
local Tokens = Kit.Tokens
local Sfx = Kit.Sfx

local C = {
	pill = Color3.fromHex("#121318"),
	timer = Color3.fromHex("#FFD647"), -- RA: жёлтая таблетка таймера
	timerInk = Color3.fromHex("#2A1A00"),
	bar = Color3.fromHex("#FED445"), -- RA: полоса голосов
	track = Color3.fromHex("#2A2D36"),
	card = Color3.fromHex("#2A3350"),
	white = Color3.new(1, 1, 1),
	ink = Color3.fromHex("#1B1D24"),
	mine = Tokens.C.equipped, -- зелёный «выбрано» кита
	gold = Color3.fromHex("#FFD647"),
	dim = Color3.new(0, 0, 0),
}

local EDGE = 40
local GAP = 24
local HEADER_H = 64
local BAR_H = 10

-- Места аватарок на превью (доля ширины/высоты, центр плитки): как в RA — вразброс по карте, мимо номера
-- (слева сверху) и имени (слева снизу). Больше мест — плитки идут вторым слоем со сдвигом.
local SLOTS = {
	Vector2.new(0.42, 0.36),
	Vector2.new(0.66, 0.55),
	Vector2.new(0.85, 0.30),
	Vector2.new(0.25, 0.42),
	Vector2.new(0.52, 0.62),
	Vector2.new(0.80, 0.70),
	Vector2.new(0.62, 0.22),
	Vector2.new(0.38, 0.58),
}

-- Стабильный наклон плитки по ключу участника (RA: ±10–15°)
local function tilt(key: string): number
	local h = 0
	for i = 1, #key do
		h = (h * 31 + string.byte(key, i)) % 1000
	end
	return (h % 29) - 14
end

local function ease(x: number): number
	return HudKit.ease(math.clamp(x, 0, 1), Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end

local function backOut(x: number): number
	return HudKit.ease(math.clamp(x, 0, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

local function mmss(sec: number): string
	sec = math.max(0, math.ceil(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end

-- Аватарка проголосовавшего: белая квадратная плитка, внутри headshot (игрок) или бюст наряда (бот).
local function VoterTile(p: { voter: ArenaTypes.VoteVoter, size: number, pos: Vector2, clock: any, seenAt: number })
	local seenAt = p.seenAt
	local rot = tilt(p.voter.key)
	local pop = p.clock:map(function(t: number)
		return backOut((t - seenAt) / 0.32)
	end)
	return e("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(p.pos.X, p.pos.Y),
		Size = UDim2.fromOffset(p.size, p.size),
		BackgroundColor3 = C.white,
		BorderSizePixel = 0,
		Rotation = pop:map(function(a: number)
			return rot + (1 - a) * 25
		end),
		ZIndex = 3,
	}, {
		S = e("UIScale", { Scale = pop }),
		C = e("UICorner", { CornerRadius = UDim.new(0, math.floor(p.size * 0.18)) }),
		Img = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -6, 1, -6),
			BackgroundColor3 = HudKit.C.avatarBg,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, math.floor(p.size * 0.14)) }),
			A = e(HudKit.Avatar, {
				userId = p.voter.userId,
				name = p.voter.name,
				size = p.size - 6,
				z = 4,
				corner = math.floor(p.size * 0.14),
				botKey = if p.voter.userId > 0 then nil else p.voter.key,
			}),
		}),
	})
end

type CardProps = {
	i: number,
	opt: ArenaTypes.MapOption,
	count: number,
	total: number,
	leader: boolean,
	mine: boolean,
	winner: number?,
	wonAt: number?,
	voters: { ArenaTypes.VoteVoter },
	seen: { [string]: number },
	w: number,
	h: number,
	touch: boolean,
	clock: any,
	startAt: number,
	k: number?, -- масштаб деталей карточки (лобби: узкие карты) — по умолчанию 1
	onVote: (number) -> (),
}

local function Card(p: CardProps)
	-- (экспортируется: лобби-голосование использует ту же карточку)
	local hov, hovM = Kit.Motion.useMotor(0)
	local press, pressM = Kit.Motion.useMotor(0)
	-- полоса доли голосов: плавно к новому значению
	local share = if p.total > 0 then p.count / p.total else 0
	local fill, fillM = Kit.Motion.useMotor(share)
	React.useEffect(function()
		Kit.Motion.to(fillM, share, Kit.Motion.D.fill * 2)
	end, { share })
	-- «перевес»: счётчик подпрыгивает при каждом новом голосе
	local bumpAt = React.useRef(0)
	local lastCount = React.useRef(p.count)
	if lastCount.current ~= p.count then
		if p.count > (lastCount.current :: number) then
			bumpAt.current = os.clock()
		end
		lastCount.current = p.count
	end
	local bump0 = bumpAt.current :: number

	local W, H = p.w, p.h
	local k = p.k or 1
	local isWinner = p.winner == p.i
	local lost = p.winner ~= nil and not isWinner
	local wonAt = p.wonAt or 0
	local startAt = p.startAt
	local thumb = (UiConfig.MapThumbs :: any)[p.opt.mapId]

	local scale = p.clock:map(function(t: number)
		local s = 0.86 + 0.14 * backOut((t - startAt) / 0.34)
		if p.winner ~= nil then
			local k = ease((t - wonAt) / 0.4)
			s *= if isWinner then 1 + 0.06 * k else 1 - 0.06 * k
		end
		return s
	end)
	local shade = p.clock:map(function(t: number)
		return if lost then 1 - 0.55 * ease((t - wonAt) / 0.4) else 1
	end)
	local rise = p.clock:map(function(t: number)
		return 24 * (1 - ease((t - startAt) / 0.34))
	end)

	local stroke = if isWinner then C.gold elseif p.mine then C.mine else C.white
	local strokeW = if isWinner then 7 elseif p.mine then 6 else 5

	-- аватарки (порядок подачи → места SLOTS; сверх 8 — второй слой со сдвигом)
	local tiles: { [string]: any } = {}
	local tileSize = math.floor(W * 0.17)
	for j, v in p.voters do
		local base = SLOTS[(j - 1) % #SLOTS + 1]
		local layer = (j - 1) // #SLOTS
		local pos = base + Vector2.new(0.05 * layer, -0.08 * layer)
		tiles["V" .. v.key] = e(VoterTile, {
			voter = v,
			size = tileSize,
			pos = pos,
			clock = p.clock,
			seenAt = p.seen[v.key .. "@" .. p.i] or 0,
		})
	end

	local countText = if p.count == 1 then "1 VOTE" else `{p.count} VOTES`
	local nameSize = math.clamp(math.floor(W * 0.1), math.floor(24 * k), 46)

	return e("TextButton", {
		Name = "Map" .. p.i,
		Size = UDim2.fromOffset(W, H + BAR_H + 12),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Selectable = p.winner == nil,
		LayoutOrder = p.i,
		[React.Event.MouseEnter] = function()
			if p.winner == nil and not p.touch then
				Kit.Motion.to(hovM, 1, Kit.Motion.D.cardHover)
				Sfx.hover()
			end
		end,
		[React.Event.MouseLeave] = function()
			Kit.Motion.to(hovM, 0, Kit.Motion.D.cardHover)
			Kit.Motion.to(pressM, 0, Kit.Motion.D.release)
		end,
		[React.Event.MouseButton1Down] = function()
			if p.winner == nil then
				Kit.Motion.to(pressM, 1, Kit.Motion.D.press)
			end
		end,
		[React.Event.MouseButton1Up] = function()
			Kit.Motion.to(pressM, 0, Kit.Motion.D.release)
		end,
		[React.Event.Activated] = function()
			if p.winner == nil then
				Kit.Motion.to(pressM, 0, Kit.Motion.D.release)
				Sfx.click()
				p.onVote(p.i)
			end
		end,
	}, {
		Scale = e("UIScale", {
			Scale = React.joinBindings({ s = scale, pr = press }):map(function(b: any)
				return b.s * (1 - 0.04 * b.pr)
			end),
		}),
		Card = e("Frame", {
			Position = React.joinBindings({ h = hov, r = rise }):map(function(b: any)
				return UDim2.fromOffset(0, b.r - 6 * b.h)
			end),
			Size = UDim2.fromOffset(W, H),
			BackgroundColor3 = C.card,
			BorderSizePixel = 0,
		}, {
			-- итог: проигравшие карточки гаснут (тёмная вуаль поверх превью и аватарок)
			Shade = e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = C.dim,
				BackgroundTransparency = shade,
				BorderSizePixel = 0,
				ZIndex = 7,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0, 14) }) }),
			C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			Img = if thumb
				then e("ImageLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Image = thumb,
					ScaleType = Enum.ScaleType.Crop,
				}, { C = e("UICorner", { CornerRadius = UDim.new(0, 14) }) })
				else nil,
			Num = e("Frame", {
				Position = UDim2.fromOffset(math.floor(14 * k), math.floor(14 * k)),
				Size = UDim2.fromOffset(math.floor(44 * k), math.floor(34 * k)),
				BackgroundColor3 = C.white,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
				T = e(HudKit.Text, { text = tostring(p.i), size = math.floor(22 * k), color = C.ink, box = UDim2.fromScale(1, 1), z = 2 }),
			}),
			Count = if p.count > 0
				then e("Frame", {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -math.floor(14 * k), 0, math.floor(14 * k)),
					Size = UDim2.fromOffset(0, math.floor(34 * k)),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = if p.leader then C.timer else C.pill,
					BackgroundTransparency = if p.leader then 0 else 0.15,
					BorderSizePixel = 0,
					ZIndex = 2,
				}, {
					C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
					P = e("UIPadding", { PaddingLeft = UDim.new(0, math.floor(12 * k)), PaddingRight = UDim.new(0, math.floor(12 * k)) }),
					S = e("UIScale", {
						Scale = p.clock:map(function(t: number)
							local a = (t - bump0) / 0.3
							return if a >= 0 and a < 1 then 1 + 0.25 * math.sin(a * math.pi) else 1
						end),
					}),
					T = e(HudKit.Text, {
						text = countText,
						size = math.floor(20 * k),
						color = if p.leader then C.timerInk else C.white,
						box = UDim2.new(0, 0, 1, 0),
						z = 2,
					}),
				})
				else nil,
			Tiles = e(React.Fragment, nil, tiles),
			Name = e(HudKit.Text, {
				text = string.upper(p.opt.name),
				size = nameSize,
				stroke = 3,
				box = UDim2.new(1, -28, 0, nameSize + 8),
				anchor = Vector2.new(0, 1),
				position = UDim2.new(0, 16, 1, -10),
				xAlign = Enum.TextXAlignment.Left,
				z = 5,
			}),
		}),
		Stroke = e("Frame", {
			Position = React.joinBindings({ h = hov, r = rise }):map(function(b: any)
				return UDim2.fromOffset(0, b.r - 6 * b.h)
			end),
			Size = UDim2.fromOffset(W, H),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			S = e("UIStroke", {
				Color = stroke,
				Thickness = strokeW,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}),
		Bar = e("Frame", {
			Position = UDim2.fromOffset(0, H + 10),
			Size = UDim2.fromOffset(W, BAR_H),
			BackgroundColor3 = C.track,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			F = e("Frame", {
				Size = fill:map(function(f: number)
					return UDim2.fromScale(math.clamp(f, 0, 1), 1)
				end),
				BackgroundColor3 = if isWinner then C.gold else C.bar,
				BorderSizePixel = 0,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
		}),
	})
end

-- Раскладка проголосовавших по карточкам + «когда аватарка впервые появилась» (seen: ключ@вариант → os.clock).
-- Общая для HUD-голосования и голосования в лобби.
local function groupVoters(vote: { options: { any }, voters: { ArenaTypes.VoteVoter }? }, seen: { [string]: number }): { { ArenaTypes.VoteVoter } }
	local byOption: { { ArenaTypes.VoteVoter } } = {}
	for i = 1, #vote.options do
		byOption[i] = {}
	end
	local now = os.clock()
	local present: { [string]: boolean } = {}
	for _, voter in vote.voters or {} do
		local list = byOption[voter.option]
		if list then
			table.insert(list, voter)
			local id = voter.key .. "@" .. voter.option
			present[id] = true
			if not seen[id] then
				seen[id] = now
			end
		end
	end
	for id in seen do
		if not present[id] then
			seen[id] = nil -- ушёл с карточки: при возврате снова «влетит»
		end
	end
	return byOption
end

local function Header(p: { vote: ArenaTypes.Vote, clock: any })
	local v = p.vote
	local offset = ArenaMotion.serverNow() - os.clock()
	local at = v.at
	local won = v.winner ~= nil
	local winnerName = if v.winner and v.options[v.winner] then string.upper(v.options[v.winner].name) else ""
	local appear = p.clock:map(function(t: number)
		return ease((t - at) / 0.3)
	end)
	return e("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = appear:map(function(a: number)
			return UDim2.new(0.5, 0, 0, -16 * (1 - a))
		end),
		Size = UDim2.fromOffset(0, HEADER_H),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.pill,
		BackgroundTransparency = appear:map(function(a: number)
			return 1 - 0.92 * a
		end),
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
		P = e("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 8) }),
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 40),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Title = e(HudKit.Text, {
			text = if won then "NEXT MAP" else "VOTE NEXT MAP",
			size = 30,
			vis = appear,
			order = 1,
		}),
		Pill = e("Frame", {
			Size = UDim2.fromOffset(if won then 0 else 108, 48),
			AutomaticSize = if won then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
			BackgroundColor3 = C.timer,
			BackgroundTransparency = appear:map(function(a: number)
				return 1 - a
			end),
			BorderSizePixel = 0,
			LayoutOrder = 2,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
			P = e("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }),
			S = e("UIScale", {
				-- последние 5 с: таймер «тикает» (короткий пульс на каждой секунде)
				Scale = p.clock:map(function(t: number)
					if won then
						return 1 + 0.12 * math.max(0, 1 - (t - (v.wonAt or 0)) / 0.3)
					end
					local left = v.endsAt - (t + offset)
					if left > 5 or left <= 0 then
						return 1
					end
					local frac = left - math.floor(left)
					return 1 + 0.1 * math.max(0, frac - 0.7) / 0.3
				end),
			}),
			T = e(HudKit.Text, {
				text = if won then winnerName else p.clock:map(function(t: number)
					return mmss(v.endsAt - (t + offset))
				end),
				size = 28,
				color = C.timerInk,
				vis = appear,
				box = if won then UDim2.new(0, 0, 1, 0) else UDim2.fromScale(1, 1),
			}),
		}),
	})
end

export type Props = {
	vote: ArenaTypes.Vote,
	clock: any,
	touch: boolean,
	onVote: (number) -> (),
}

local function VoteBoard(props: Props)
	local v = props.vote
	-- когда аватарка впервые появилась на карточке (ключ@вариант → os.clock): анимация появления/переезда
	local seenRef = React.useRef({} :: { [string]: number })
	local seen = seenRef.current :: { [string]: number }
	local byOption = groupVoters(v, seen)

	local total, best = 0, 0
	for _, c in v.counts do
		total += c
		best = math.max(best, c)
	end
	local leaders = 0
	for _, c in v.counts do
		if c == best then
			leaders += 1
		end
	end

	local at = v.at
	local dim = props.clock:map(function(t: number)
		return 1 - 0.55 * ease((t - at) / 0.3)
	end)

	return e(HudCanvas, {
		touch = props.touch,
		render = function(m: any)
			local n = math.max(#v.options, 1)
			local cw = math.clamp(math.floor((m.w - 2 * EDGE - GAP * (n - 1)) / n), 220, 500)
			local ch = math.floor(cw * 0.607) -- RA: 283×172
			local rowW = n * cw + (n - 1) * GAP
			local blockH = HEADER_H + 28 + ch + BAR_H + 12
			local cards: { [string]: any } = {}
			for i, opt in v.options do
				local c = v.counts[i] or 0
				cards["C" .. i] = e(Card, {
					i = i,
					opt = opt,
					count = c,
					total = total,
					leader = c > 0 and c == best and leaders == 1,
					mine = v.yourVote == i,
					winner = v.winner,
					wonAt = v.wonAt,
					voters = byOption[i] or {},
					seen = seen,
					w = cw,
					h = ch,
					touch = m.touch,
					clock = props.clock,
					startAt = at + 0.12 + (i - 1) * 0.06,
					onVote = props.onVote,
				})
			end
			return {
				Dim = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = C.dim,
					BackgroundTransparency = dim,
					BorderSizePixel = 0,
				}),
				Block = e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.46),
					Size = UDim2.fromOffset(rowW, blockH),
					BackgroundTransparency = 1,
				}, {
					Header = e(Header, { vote = v, clock = props.clock }),
					Row = e("Frame", {
						Position = UDim2.fromOffset(0, HEADER_H + 28),
						Size = UDim2.new(1, 0, 0, ch + BAR_H + 12),
						BackgroundTransparency = 1,
					}, {
						L = e("UIListLayout", {
							FillDirection = Enum.FillDirection.Horizontal,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							Padding = UDim.new(0, GAP),
							SortOrder = Enum.SortOrder.LayoutOrder,
						}),
						Cards = e(React.Fragment, nil, cards),
					}),
				}),
			}
		end,
	})
end

-- Board — экран голосования после матча; Card/groupVoters — общие части (лобби: ra/lobby/parts/MapVote)
return {
	Board = VoteBoard,
	Card = Card,
	groupVoters = groupVoters,
}
