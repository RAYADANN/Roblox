--!strict
-- B1. Голосование за следующую карту (настоящее, MatchClient: фаза Voting): тёмная таблетка «VOTE NEXT MAP» + жёлтый
-- таймер; 3 превью карт (белая рамка 4, номер в белом чипе, имя 40 с обводкой, жёлтая полоса голосов). Клик / 1–3 — голос.
-- Вне голосования (матч идёт) — та же таблетка «MATCH IN PROGRESS · <карта>» с таймером матча.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.Parent.kit)
local LobbyConfig = require(script.Parent.Parent.LobbyConfig)
local UiConfig = require(script.Parent.Parent.Parent.Parent.arena.UiConfig)
local Txt = require(script.Parent.Txt)
local e = React.createElement
local T = Kit.Tokens
local M = Kit.Motion

export type Props = {
	vote: any?, -- LobbyClient.Vote
	phase: string?,
	endsAt: number,
	mapName: string?,
	now: number,
	width: number, -- доступная ширина под карты (design px)
	position: UDim2,
	onVote: (i: number) -> (),
}

local function Header(p: { text: string, timer: string, width: number })
	return e("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(p.width, 48), -- RA: 392×45 → 420×48
		BackgroundColor3 = T.hex("#121318"),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		L = e(Txt.T, {
			text = p.text,
			size = 25, -- RA: прописная 13 px из 1009
			box = UDim2.new(1, -120, 1, 0),
			position = UDim2.fromOffset(18, 0),
			align = Enum.TextXAlignment.Left,
			truncate = true,
		}),
		Timer = e("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(80, 32),
			BackgroundColor3 = T.hex("#FFD647"),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			T = e(Txt.T, { text = p.timer, size = 20, color = T.hex("#2A1A00"), box = UDim2.fromScale(1, 1) }),
		}),
	})
end

local function Card(p: { i: number, opt: any, count: number, total: number, mine: boolean, size: Vector2, onVote: (number) -> () })
	local hov, hovM = M.useMotor(0)
	local thumb = (UiConfig.MapThumbs :: any)[p.opt.mapId]
	local W, H = p.size.X, p.size.Y
	return e("TextButton", {
		Name = "Map" .. p.i,
		Size = UDim2.fromOffset(W, H + 16),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = p.i,
		[React.Event.MouseEnter] = function()
			M.to(hovM, 1, M.D.cardHover)
		end,
		[React.Event.MouseLeave] = function()
			M.to(hovM, 0, M.D.cardHover)
		end,
		[React.Event.Activated] = function()
			p.onVote(p.i)
		end,
	}, {
		Card = e("Frame", {
			Position = hov:map(function(h: number)
				return UDim2.fromOffset(0, -4 * h)
			end),
			Size = UDim2.fromOffset(W, H),
			BackgroundColor3 = T.hex("#2A3350"),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
			S = e("UIStroke", {
				Color = if p.mine then T.C.equipped else T.C.white,
				Thickness = 4,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			G = if thumb then nil else e("UIGradient", { Rotation = 90, Color = ColorSequence.new(T.hex("#3A4A78"), T.hex("#1A2036")) }),
			Img = if thumb
				then e("ImageLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Image = thumb,
					ScaleType = Enum.ScaleType.Crop,
				}, { C = e("UICorner", { CornerRadius = UDim.new(0, 10) }) })
				else nil,
			Num = e("Frame", {
				Position = UDim2.fromOffset(12, 12),
				Size = UDim2.fromOffset(34, 26),
				BackgroundColor3 = T.C.white,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
				T = e(Txt.T, { text = tostring(p.i), size = 15, color = T.C.textDark, box = UDim2.fromScale(1, 1), z = 2 }),
			}),
			Votes = if p.count > 0
				then e(Txt.T, {
					text = `×{p.count}`,
					size = 22,
					stroke = 2.5,
					anchor = Vector2.new(1, 0),
					position = UDim2.new(1, -12, 0, 10),
					z = 2,
				})
				else nil,
			Name = e(Txt.T, {
				text = string.upper(p.opt.name),
				size = math.clamp(math.floor(W * 0.107), 20, 33), -- RA: прописная 17 px при карте 283 → 32 при 303
				stroke = 3,
				box = UDim2.new(1, -24, 0, 48),
				anchor = Vector2.new(0, 1),
				position = UDim2.new(0, 14, 1, -8),
				align = Enum.TextXAlignment.Left,
				truncate = true,
				z = 2,
			}),
		}),
		Bar = e("Frame", {
			Position = UDim2.fromOffset(0, H + 8),
			Size = UDim2.fromOffset(W, 8),
			BackgroundColor3 = T.hex("#2A2D36"),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			F = e("Frame", {
				Size = UDim2.fromScale(if p.total > 0 then p.count / p.total else 0, 1),
				BackgroundColor3 = T.hex("#FED445"),
				BorderSizePixel = 0,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
		}),
	})
end

local function MapVote(props: Props)
	local left = math.max(0, props.endsAt - props.now)
	local v = props.vote
	if not v or props.phase ~= "Voting" then
		local label = if props.phase == "Results" then LobbyConfig.Text.matchEnding else LobbyConfig.Text.matchLive
		if props.mapName and props.mapName ~= "" and props.phase ~= "Results" then
			label ..= "  ·  " .. string.upper(props.mapName)
		end
		return e("Frame", { Name = "MatchInfo", AnchorPoint = Vector2.new(0.5, 0), Position = props.position, Size = UDim2.fromOffset(470, 48), BackgroundTransparency = 1 }, {
			H = e(Header, { text = label, timer = Txt.mmss(left), width = 470 }),
		})
	end
	local n = #v.options
	local gap = 19 -- RA: карты 283×172, зазор 18 (кадр 1009) → 303×184, 19
	local cw = math.clamp(math.floor((props.width - gap * (n - 1)) / math.max(n, 1)), 150, 303) -- 150: узкий телефон
	local ch = math.floor(cw * 0.607)
	local total = 0
	for _, c in v.counts do
		total += c
	end
	local cards: { [string]: any } = {}
	for i, opt in v.options do
		cards["C" .. i] = e(Card, {
			i = i,
			opt = opt,
			count = v.counts[i] or 0,
			total = total,
			mine = v.yourVote == i,
			size = Vector2.new(cw, ch),
			onVote = props.onVote,
		})
	end
	local rowW = n * cw + (n - 1) * gap
	return e("Frame", { Name = "MapVote", AnchorPoint = Vector2.new(0.5, 0), Position = props.position, Size = UDim2.fromOffset(rowW, 61 + ch + 16), BackgroundTransparency = 1 }, {
		H = e(Header, { text = LobbyConfig.Text.voteNextMap, timer = Txt.mmss(left), width = 420 }),
		Row = e("Frame", { Position = UDim2.fromOffset(0, 61), Size = UDim2.new(1, 0, 0, ch + 16), BackgroundTransparency = 1 }, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, gap),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Cards = e(React.Fragment, nil, cards),
		}),
	})
end

return MapVote
