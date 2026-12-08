--!strict
-- B1. Голосование за следующую карту (настоящее, MatchClient: фаза Voting): тёмная таблетка «VOTE NEXT MAP» + жёлтый
-- таймер; 3 превью карт (белая рамка 4, номер в белом чипе, имя 40 с обводкой, жёлтая полоса голосов). Клик / 1–3 — голос.
-- ui-vote2: карточки, аватарки проголосовавших, «N VOTES», полоса, свой выбор и итог — общая VoteBoard.Card (как после матча).
-- Вне голосования (матч идёт) — та же таблетка «MATCH IN PROGRESS · <карта>» с таймером матча.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.Parent.kit)
local LobbyConfig = require(script.Parent.Parent.LobbyConfig)
local ArenaMotion = require(script.Parent.Parent.Parent.Parent.arena.Motion)
local VoteBoard = require(script.Parent.Parent.Parent.hud.VoteBoard) -- та же карточка, что у голосования после матча
local Txt = require(script.Parent.Txt)
local e = React.createElement
local T = Kit.Tokens

export type Props = {
	vote: any?, -- LobbyClient.Vote
	phase: string?,
	endsAt: number,
	mapName: string?,
	now: number,
	width: number, -- доступная ширина под карты (design px)
	position: UDim2,
	onVote: (i: number) -> (),
	touch: boolean?,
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
			Size = UDim2.fromOffset(if #p.timer > 6 then 150 else 80, 32),
			BackgroundColor3 = T.hex("#FFD647"),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			T = e(Txt.T, { text = p.timer, size = 20, color = T.hex("#2A1A00"), box = UDim2.fromScale(1, 1) }),
		}),
	})
end

local function MapVote(props: Props)
	local clock = ArenaMotion.useClock()
	local seenRef = React.useRef({} :: { [string]: number })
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
	local k = math.clamp(cw / 260, 0.62, 1) -- детали карточки (номер, счётчик, имя) сжимаются на узких картах
	local total, best, leaders = 0, 0, 0
	for _, c in v.counts do
		total += c
		best = math.max(best, c)
	end
	for _, c in v.counts do
		if c == best then
			leaders += 1
		end
	end
	local seen = seenRef.current :: { [string]: number }
	local byOption = VoteBoard.groupVoters(v, seen)
	local cards: { [string]: any } = {}
	for i, opt in v.options do
		local c = v.counts[i] or 0
		cards["C" .. i] = e(VoteBoard.Card, {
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
			k = k,
			touch = props.touch == true,
			clock = clock,
			startAt = os.clock() - 10, -- в лобби карточки показываются вместе с HUD (Kit.Appear) — без своей лесенки
			onVote = props.onVote,
		})
	end
	local rowW = n * cw + (n - 1) * gap
	return e("Frame", { Name = "MapVote", AnchorPoint = Vector2.new(0.5, 0), Position = props.position, Size = UDim2.fromOffset(rowW, 61 + ch + 22), BackgroundTransparency = 1 }, {
		H = e(Header, {
			text = if v.winner then "NEXT MAP" else LobbyConfig.Text.voteNextMap,
			timer = if v.winner and v.options[v.winner] then string.upper(v.options[v.winner].name) else Txt.mmss(left),
			width = 420,
		}),
		Row = e("Frame", { Position = UDim2.fromOffset(0, 61), Size = UDim2.new(1, 0, 0, ch + 22), BackgroundTransparency = 1 }, {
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
