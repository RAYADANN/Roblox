--!strict
-- Ranked → Leaderboard (RA 12): слева своя карта (аватар 150 в белом кольце, имя, эмблема, ранг, «✦ 0 Elo»,
-- «Not in the top 100 yet» / «#5 this season», зелёная Play); справа таблица топ-100: # / PLAYER / RANK / ELO,
-- строки 63, аватар 48 в белом кольце, эмблема + ранг; топ-1 #FFD84A, топ-2/3 #F0A35E. Прокрутка — ScrollingFrame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local RankedLogic = require(ReplicatedStorage.shared.ranked.RankedLogic)
local Kit = require(script.Parent.Parent.kit)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local RankedData = require(script.Parent.RankedData)
local RankUi = require(script.Parent.RankUi)
local e = React.createElement
local T = Kit.Tokens
local TX = RankedData.Text

export type Props = {
	visible: boolean,
	st: any,
	board: any?,
	onPlay: () -> (),
}

local ROW_H = 63
local GOLD = T.hex("#FFD84A")
local BRONZE = T.hex("#F0A35E")

local function Avatar(p: { userId: number, size: number, position: UDim2, ring: number })
	return e("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = p.position,
		Size = UDim2.fromOffset(p.size, p.size),
		BackgroundColor3 = T.hex("#2A2D36"),
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		S = e("UIStroke", { Color = T.C.white, Thickness = p.ring }),
		I = e("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = RankedData.avatar(p.userId),
		}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
	})
end

local function MeCard(p: Props)
	local s = RankedData.logic(p.st)
	local rank = RankedLogic.rankOf(s.elo)
	local top, bottom = RankUi.tierColors(rank.tier)
	local me = Players.LocalPlayer
	return e(RankUi.Card, { size = UDim2.fromOffset(391, 653), top = top, bottom = bottom }, {
		Av = e(Avatar, { userId = me.UserId, size = 150, ring = 4, position = UDim2.fromOffset(196, 130) }),
		Name = e(Txt.T, { text = me.DisplayName, size = 26, stroke = 2, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(196, 232), box = UDim2.fromOffset(360, 32), truncate = true }),
		Emblem = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(196, 325),
			Size = UDim2.fromOffset(120, 120),
			BackgroundTransparency = 1,
			Image = RankedData.emblem(rank),
		}),
		Rank = e(Txt.T, { text = rank.name, size = 27, stroke = 2, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(196, 395) }),
		Elo = e(RankUi.EloLine, { elo = s.elo, size = 26, position = UDim2.fromOffset(196, 438) }),
		Pos = e(Txt.T, {
			text = if p.st.pos then string.format(TX.topPos, p.st.pos) else TX.notTop,
			size = 21,
			font = T.Font.Bold,
			color = if p.st.pos then GOLD else T.C.textSecondary,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromOffset(196, 484),
		}),
		Play = e(Kit.Button, {
			variant = "green",
			size = Vector2.new(350, 68),
			position = UDim2.fromOffset(21, 561),
			text = TX.play,
			textSize = 38,
			shine = true,
			idleSweep = Kit.Motion.D.idleSweep,
			onClick = p.onPlay,
		}),
	})
end

local function Row(p: { i: number, entry: any, me: boolean, visible: boolean })
	local en = p.entry
	local rank = RankedLogic.rankOf(en.elo)
	local col = if p.i == 1 then GOLD elseif p.i <= 3 then BRONZE else T.C.white
	return e("Frame", {
		Size = UDim2.new(1, -16, 0, ROW_H - 4),
		BackgroundColor3 = if p.me then T.hex("#2A3A22") elseif p.i % 2 == 0 then T.hex("#1B1D24") else T.hex("#16181E"),
		BackgroundTransparency = if p.me then 0.1 else 0.35,
		BorderSizePixel = 0,
		LayoutOrder = p.i,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
		N = e(Txt.T, { text = tostring(p.i), size = 25, color = col, stroke = 1.5, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(28, 30) }),
		Av = e(Avatar, { userId = en.userId, size = 48, ring = 2, position = UDim2.fromOffset(80, 30) }),
		Name = e(Txt.T, {
			text = en.name,
			size = 22,
			stroke = 1.5,
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromOffset(116, 30),
			align = Enum.TextXAlignment.Left,
			box = UDim2.fromOffset(400, 30),
			truncate = true,
		}),
		Emb = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(562, 30),
			Size = UDim2.fromOffset(54, 54),
			BackgroundTransparency = 1,
			Image = RankedData.emblem(rank),
		}),
		Rank = e(Txt.T, { text = rank.short, size = 17, font = T.Font.Bold, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(594, 30), align = Enum.TextXAlignment.Left }),
		Elo = e(Txt.T, { text = RankedData.fmtElo(en.elo), size = 25, color = col, stroke = 1.5, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -18, 0, 30), align = Enum.TextXAlignment.Right }),
	})
end

local function Table(p: Props)
	local b = p.board
	local entries = if b and b.entries then b.entries else {}
	local myId = Players.LocalPlayer.UserId
	local rows: { [string]: any } = {
		L = e("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, en in entries do
		rows["R" .. i] = e(Row, { i = i, entry = en, me = en.userId == myId, visible = p.visible })
	end
	local caps = function(text: string, x: number, align: Enum.TextXAlignment?)
		return e(Txt.T, {
			text = text,
			size = 14,
			font = T.Font.Bold,
			color = T.C.textCaps,
			anchor = Vector2.new(if align == Enum.TextXAlignment.Right then 1 else 0, 0.5),
			position = UDim2.fromOffset(x, 28),
			align = align,
		})
	end
	return e("Frame", {
		Position = UDim2.fromOffset(411, 0),
		Size = UDim2.fromOffset(897, 653),
		BackgroundColor3 = T.C.panel,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		Hash = caps("#", 38),
		Player = caps(TX.colPlayer, 73),
		Rank = caps(TX.colRank, 549),
		Elo = caps(TX.colElo, 852, Enum.TextXAlignment.Right),
		Empty = if #entries == 0
			then e(Txt.T, { text = TX.boardEmpty, size = 22, font = T.Font.Bold, color = T.C.textSecondary, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(448, 300) })
			else nil,
		Local = if b and b.source == "local" and #entries > 0
			then e(Txt.T, { text = TX.boardLocal, size = 14, font = T.Font.Bold, color = T.C.textCaps, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(448, 640) })
			else nil,
		List = e(Kit.Scroll.Frame, { -- ui-fix4: плавная прокрутка кита (колесо, перетаскивание, свайп с инерцией, резиновый край)
			Position = UDim2.fromOffset(12, 52),
			Size = UDim2.new(1, -16, 1, -72),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = T.hex("#5A5D66"),
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, rows),
	})
end

local function BoardTab(p: Props)
	return e("Frame", { Size = UDim2.fromOffset(1308, 653), BackgroundTransparency = 1 }, {
		L = e(Kit.Appear, { visible = p.visible, index = 1, size = UDim2.fromOffset(391, 653) }, { C = e(MeCard, p) }),
		R = e(Kit.Appear, { visible = p.visible, index = 2, size = UDim2.fromOffset(1308, 653) }, { C = e(Table, p) }),
	})
end

return BoardTab
