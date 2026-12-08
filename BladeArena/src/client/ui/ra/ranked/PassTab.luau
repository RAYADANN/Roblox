--!strict
-- Ranked → Ranked Pass (RA 13, красная тема Battle Pass). Под вкладками окна (RA показывает пасс отдельной страницей —
-- у нас это 3-я вкладка, поэтому всё сжато по высоте под ряд вкладок, раскладка та же):
--   слева витрина финала (лучи, нож-заглушка, «PRO · FINALE», «MYTHIC KATANA · PASS ONLY», «Ethereal», GET PASS R$ 399
--   + синий подарок); сверху плитка ранга + «BRONZE I · best Elo 0» + полоса «0 / 100 Elo»;
--   ряд PASS (красные карточки, замок), ряд порогов Elo (эмблема + число; взятые — зелёные), ряд FREE (синие);
--   доступная награда — зелёная рамка + CLAIM; внизу скраббер сезона: [Q] рамка видимой страницы, эмблемы рангов [E].
-- Пороги — лучший Elo сезона (упал — награды остаются). Страница — 7 карточек (RankedConfig.PassPage).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local RankedConfig = require(ReplicatedStorage.shared.config.RankedConfig)
local RankedLogic = require(ReplicatedStorage.shared.ranked.RankedLogic)
local Kit = require(script.Parent.Parent.kit)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local EcoData = require(script.Parent.Parent.eco.EcoData)
local RankedData = require(script.Parent.RankedData)
local RankUi = require(script.Parent.RankUi)
local e = React.createElement
local T = Kit.Tokens
local TX = RankedData.Text

export type Props = {
	visible: boolean,
	st: any,
	onClaim: (track: string, i: number) -> (),
	onBuy: () -> (),
	onGift: () -> (),
}

local N = #RankedLogic.Ranks
local PAGE = RankedConfig.PassPage
local X0 = 597 -- первая карточка
local PITCH = 161
local CW = 150
local LABEL_X = 462
local PASS_Y, PASS_H = 68, 225
local THR_Y, THR_H = 305, 52
local FREE_Y, FREE_H = 371, 190
local SCRUB_Y = 600

local THEME = {
	pass = { top = T.hex("#F0384E"), bottom = T.hex("#A80E26"), cap = T.hex("#1E0C10"), label = T.hex("#FF8A9A"), rays = T.hex("#FFFFFF") },
	free = { top = T.hex("#4A9AFF"), bottom = T.hex("#1A50C8"), cap = T.hex("#0E1928"), label = T.hex("#79BAFF"), rays = T.hex("#FFFFFF") },
}

local function isMilestone(i: number): boolean
	local r, prev = RankedLogic.Ranks[i], RankedLogic.Ranks[i - 1]
	return prev ~= nil and r.tier ~= prev.tier
end

local function RewardCard(p: { track: string, i: number, x: number, y: number, h: number, state: string, onClaim: () -> () })
	local list = RankedLogic.trackOf(p.track) :: { any }
	local r = list[p.i]
	local th = THEME[p.track]
	local capH = if p.track == "pass" then 62 else 56
	local ready = p.state == "ready"
	local claimed = p.state == "claimed"
	local finale = p.track == "pass" and p.i == N
	local hov, hovM = Kit.Motion.useMotor(0)
	local kinds: any = TX.kinds
	return e("Frame", {
		Position = hov:map(function(v: number)
			return UDim2.fromOffset(p.x, p.y - 4 * v)
		end),
		Size = UDim2.fromOffset(CW, p.h),
		BackgroundColor3 = th.cap,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
		S = e("UIStroke", {
			Color = if ready then T.C.equipped elseif finale then T.C.white else th.top,
			Thickness = if ready then 4 else 2,
		}, {
			G = if finale and not ready then e("UIGradient", { Color = T.Rainbow }) else nil,
		}),
		Hit = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 5,
			[React.Event.MouseEnter] = function()
				Kit.Motion.hover(hovM, 1)
			end,
			[React.Event.MouseLeave] = function()
				Kit.Motion.hover(hovM, 0)
			end,
			[React.Event.Activated] = function()
				if ready and not Kit.Scroll.clickBlocked() then
					p.onClaim()
				end
			end,
		}),
		Art = e("Frame", {
			Size = UDim2.new(1, 0, 1, -capH),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ClipsDescendants = true,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(th.top, th.bottom) }),
			Rays = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(300, 300),
				BackgroundTransparency = 1,
				Image = T.Tex.sunburst,
				ImageColor3 = th.rays,
				ImageTransparency = 0.86,
			}),
			Icon = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52),
				Size = UDim2.fromOffset(104, 104),
				Rotation = if r.kind == "skin" then -35 else 0,
				BackgroundTransparency = 1,
				Image = RankedData.rewardIcon(r),
				ZIndex = 2,
			}),
			Lock = if p.state == "locked" or p.state == "pass"
				then e("Frame", {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -8, 0, 8),
					Size = UDim2.fromOffset(36, 36),
					BackgroundColor3 = T.hex("#14080C"),
					BackgroundTransparency = 0.3,
					ZIndex = 3,
				}, {
					C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					I = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Image = T.Icon.lock }),
				})
				else nil,
		}),
		Kind = if ready
			then nil
			else e(Txt.T, {
				text = if finale then "PASS ONLY" else (kinds[r.kind] or ""),
				size = 14,
				color = th.label,
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.new(0.5, 0, 1, -capH + 18),
			}),
		Value = if ready
			then nil
			else e(Txt.T, { text = RankedData.rewardText(r), size = 25, stroke = 1.5, anchor = Vector2.new(0.5, 0.5), position = UDim2.new(0.5, 0, 1, -capH + 42) }),
		Claim = if ready
			then e(Kit.Button, {
				variant = "green",
				size = Vector2.new(CW - 14, capH - 10),
				anchorPoint = Vector2.new(0.5, 1),
				position = UDim2.new(0.5, 0, 1, -6),
				text = TX.claim,
				textSize = 26,
				shine = true,
				idleSweep = 2.6,
				zIndex = 6,
				onClick = p.onClaim,
			})
			else nil,
		Done = if claimed
			then e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.hex("#000000"), BackgroundTransparency = 0.5, ZIndex = 4 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
				I = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Image = EcoData.Icon.check }),
			})
			else nil,
		Star = if isMilestone(p.i) and p.track == "pass"
			then e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, 0),
				Size = UDim2.fromOffset(30, 30),
				BackgroundTransparency = 1,
				Image = T.Tex.spark,
				ImageColor3 = T.hex("#FF5A6A"),
				ZIndex = 7,
			})
			else nil,
	})
end

local function Threshold(p: { i: number, x: number, y: number, best: number, current: boolean })
	local r = RankedLogic.Ranks[p.i]
	local reached = p.best >= r.min
	local rB = Kit.Motion.useAnimated(if reached then 1 else 0, Kit.Motion.D.color) -- ui-fix4: порог «достигнут» перетекает
	return e("Frame", {
		Position = UDim2.fromOffset(p.x, p.y),
		Size = UDim2.fromOffset(CW, THR_H),
		BackgroundColor3 = rB:map(function(v: number)
			return T.hex("#1A1C22"):Lerp(T.hex("#6ADC2E"), v)
		end),
		BackgroundTransparency = rB:map(function(v: number)
			return 0.1 * (1 - v)
		end),
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		S = e("UIStroke", { Color = if p.current then T.C.white else (if reached then T.hex("#2B830D") else T.C.rowStroke), Thickness = if p.current then 3 else 2 }),
		E = e("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Image = RankedData.emblem(r) }),
		N = e(Txt.T, { text = T.comma(r.min), size = 27, stroke = 2, strokeColor = if reached then T.hex("#2B830D") else nil, anchor = Vector2.new(0, 0.5), position = UDim2.new(0, 62, 0.5, 0), align = Enum.TextXAlignment.Left }),
	})
end

local function Showcase(p: Props)
	local s = RankedData.logic(p.st)
	local owned = RankedLogic.hasPass(s)
	local fin: any = RankedConfig.Pass.Finale
	local tilt, tiltM = Kit.Motion.useMotor(0)
	React.useEffect(function()
		local alive = true
		task.spawn(function()
			local up = true
			while alive do
				Kit.Motion.to(tiltM, if up then 1 else -1, 2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				up = not up
				task.wait(2.2)
			end
		end)
		return function()
			alive = false
		end
	end, {})
	return e("Frame", { Size = UDim2.fromOffset(440, 663), BackgroundColor3 = T.hex("#121318"), BorderSizePixel = 0 }, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		Top = e(RankUi.Card, {
			size = UDim2.fromOffset(440, 410),
			top = T.hex("#E8405A"),
			bottom = T.hex("#B01836"),
			rays = { color = T.hex("#FFFFFF"), transparency = 0.82, size = 760, center = Vector2.new(0.5, 0.55) },
		}, {
			Knife = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.56),
				Size = UDim2.fromOffset(330, 330),
				Rotation = tilt:map(function(v: number)
					return -35 + 4 * v
				end),
				BackgroundTransparency = 1,
				Image = T.Icon.knife,
			}),
			Spark1 = e("ImageLabel", { Position = UDim2.fromOffset(340, 90), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Image = T.Tex.spark }),
			Spark2 = e("ImageLabel", { Position = UDim2.fromOffset(70, 330), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Image = T.Tex.spark }),
			Chip = e("Frame", {
				Position = UDim2.fromOffset(18, 16),
				Size = UDim2.fromOffset(226, 42),
				BackgroundColor3 = T.hex("#E23A4E"),
				BorderSizePixel = 0,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
				S = e("UIStroke", { Color = T.hex("#7A0E1E"), Thickness = 2 }),
				I = e("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Image = T.Icon.crown }),
				T = e(Txt.T, { text = TX.finale, size = 17, stroke = 1.5, strokeColor = T.hex("#7A0E1E"), anchor = Vector2.new(0, 0.5), position = UDim2.new(0, 50, 0.5, 0), align = Enum.TextXAlignment.Left }),
			}),
		}),
		Rainbow = e("Frame", { Position = UDim2.fromOffset(0, 408), Size = UDim2.fromOffset(440, 5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, {
			G = e("UIGradient", { Color = T.Rainbow }),
		}),
		Kind = e(Txt.T, { text = string.format(TX.passOnly, string.upper(fin.rarity), fin.knife), size = 16, color = T.hex("#FF8A9A"), anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(220, 440) }),
		Name = e(Txt.T, { text = fin.name, size = 54, stroke = 2.5, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(220, 485) }),
		Desc = e(Txt.T, {
			text = TX.finaleDesc,
			size = 15,
			font = T.Font.Medium,
			color = T.C.textSecondary,
			box = UDim2.fromOffset(400, 44),
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromOffset(220, 540),
		}),
		Get = e(Kit.Button, {
			key = if owned then "own" else "buy",
			variant = if owned then "grey" else "green",
			disabled = owned,
			size = Vector2.new(312, 70),
			position = UDim2.fromOffset(20, 575),
			text = if owned then TX.owned else TX.getPass,
			textSize = 32,
			textXAlign = if owned then nil else Enum.TextXAlignment.Left,
			shine = not owned,
			idleSweep = if owned then nil else Kit.Motion.D.idleSweep,
			onClick = p.onBuy,
		}, {
			Price = if owned
				then nil
				else e("Frame", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0),
					Size = UDim2.fromOffset(128, 50),
					BackgroundColor3 = T.hex("#2B830D"),
					BackgroundTransparency = 0.25,
					BorderSizePixel = 0,
					ZIndex = 4,
				}, {
					C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
					I = e("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Image = EcoData.Icon.robux, ZIndex = 5 }),
					T = e(Txt.T, { text = T.comma(RankedConfig.Pass.Robux), size = 30, stroke = 2, strokeColor = T.hex("#2B830D"), anchor = Vector2.new(0, 0.5), position = UDim2.new(0, 46, 0.5, 0), align = Enum.TextXAlignment.Left, z = 5 }),
				}),
		}),
		Gift = e(Kit.Button, {
			variant = "blue",
			size = Vector2.new(78, 70),
			position = UDim2.fromOffset(342, 575),
			icon = EcoData.Icon.gift,
			iconSize = 50,
			onClick = p.onGift,
		}),
	})
end

local function PassTab(p: Props)
	local s = RankedData.logic(p.st)
	local cur = RankedLogic.rankIndex(s.best)
	local maxStart = math.max(1, N - PAGE + 1)
	-- ui-fix4: лента рангов — Kit.Scroll.useCarousel (колесо, перетаскивание, свайп с инерцией и доводкой к карточке,
	-- резиновый край); Q/E-кнопки скраббера листают страницу пружиной того же движка. Позиция — design px.
	local pos, eng, winRef = Kit.Scroll.useCarousel({
		min = 0,
		max = (maxStart - 1) * PITCH,
		snap = PITCH,
		dim = PAGE * PITCH,
		initial = (math.clamp(cur - 1, 1, maxStart) - 1) * PITCH,
		enabled = p.visible,
	})
	local slide = pos:map(function(px: number)
		return px / PITCH + 1
	end)
	local function page(dir: number)
		local at = math.floor(eng:goal() / PITCH + 0.5) + 1
		local to = math.clamp(at + dir * PAGE, 1, maxStart)
		if to ~= at then
			eng:scrollTo((to - 1) * PITCH, "scrollTo")
		end
		RankedData.sfx("ui_click")
	end
	-- карточки всей дорожки в ленте; видимое окно — ClipsDescendants, лента едет к странице
	local cards: { [string]: any } = {}
	for i = 1, N do
		local x = (i - 1) * PITCH
		cards["P" .. i] = e(RewardCard, { track = "pass", i = i, x = x, y = 4, h = PASS_H, state = RankedLogic.rewardState(s, "pass", i), onClaim = function()
			p.onClaim("pass", i)
		end })
		cards["T" .. i] = e(Threshold, { i = i, x = x, y = THR_Y - PASS_Y + 4, best = s.best, current = i == RankedLogic.rankIndex(s.elo) })
		cards["F" .. i] = e(RewardCard, { track = "free", i = i, x = x, y = FREE_Y - PASS_Y + 4, h = FREE_H, state = RankedLogic.rewardState(s, "free", i), onClaim = function()
			p.onClaim("free", i)
		end })
	end
	local rank = RankedLogic.Ranks[cur]
	local nxt = RankedLogic.Ranks[cur + 1]
	local barFrac = if nxt then math.clamp((s.best - rank.min) / (nxt.min - rank.min), 0, 1) else 1
	-- скраббер
	local trackX0, trackX1 = 720, 1690
	local function tx(i: number): number
		return trackX0 + (i - 1) / (N - 1) * (trackX1 - trackX0)
	end
	local marks: { [string]: any } = {}
	for i = 1, N do
		marks["M" .. i] = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(tx(i), SCRUB_Y),
			Size = UDim2.fromOffset(if i == N then 34 else 24, if i == N then 34 else 24),
			BackgroundTransparency = 1,
			Image = RankedData.emblem(RankedLogic.Ranks[i]),
			ImageTransparency = if s.best >= RankedLogic.Ranks[i].min then 0 else 0.35,
			ZIndex = 3,
		})
	end
	local function keyBtn(label: string, x: number, dir: number)
		return e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, SCRUB_Y),
			Size = UDim2.fromOffset(40, 34),
			[React.Event.Activated] = function()
				page(dir)
			end,
		}, { K = e(Kit.KeyHint, { label = label, anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5) }) })
	end
	return e("Frame", { Size = UDim2.fromOffset(1720, 663), BackgroundTransparency = 1 }, {
		Show = e(Kit.Appear, { visible = p.visible, index = 1, size = UDim2.fromOffset(440, 663) }, { C = e(Showcase, p) }),
		Top = e(Kit.Appear, { visible = p.visible, index = 2, size = UDim2.fromOffset(1720, 60) }, {
			Tile = e("Frame", {
				Position = UDim2.fromOffset(LABEL_X, 0),
				Size = UDim2.fromOffset(122, 56),
				BackgroundColor3 = T.hex("#E23A4E"),
				BorderSizePixel = 0,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
				S = e("UIStroke", { Color = T.hex("#7A0E1E"), Thickness = 2 }),
				E = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(70, 70), BackgroundTransparency = 1, Image = RankedData.emblem(RankedLogic.rankOf(s.elo)) }),
			}),
			Line = e(Txt.T, {
				text = string.format(TX.bestElo, RankedLogic.rankOf(s.elo).name, RankedData.fmtElo(s.best)),
				size = 18,
				font = T.Font.Bold,
				color = T.C.textSecondary,
				anchor = Vector2.new(0, 0.5),
				position = UDim2.fromOffset(X0, 10),
				align = Enum.TextXAlignment.Left,
			}),
			Bar = e(RankUi.Bar, {
				frac = barFrac,
				size = Vector2.new(483, 28),
				position = UDim2.fromOffset(X0, 26),
				color = T.hex("#2F7CFF"),
				text = if nxt then string.format(TX.eloBar, RankedData.fmtElo(s.best), T.comma(nxt.min)) else TX.topRank,
				textSize = 16,
			}),
		}),
		Rows = e(Kit.Appear, { visible = p.visible, index = 3, size = UDim2.fromOffset(1720, 663) }, {
			PassLabel = e("Frame", {
				Position = UDim2.fromOffset(LABEL_X, PASS_Y + 4),
				Size = UDim2.fromOffset(122, PASS_H),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
				G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(T.hex("#F0384E"), T.hex("#A80E26")) }),
				S = e("UIStroke", { Color = T.hex("#7A0E1E"), Thickness = 2 }),
				Crown = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Image = T.Icon.crown }),
				T = e(Txt.T, { text = TX.passLabel, size = 25, stroke = 2, box = UDim2.fromOffset(122, 64), anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.55) }),
				L = if RankedLogic.hasPass(s)
					then nil
					else e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.84), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Image = T.Icon.lock }),
			}),
			FreeLabel = e("Frame", {
				Position = UDim2.fromOffset(LABEL_X, FREE_Y + 4),
				Size = UDim2.fromOffset(122, FREE_H),
				BackgroundColor3 = T.hex("#121318"),
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
				I = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Image = T.Icon.coin }),
				T = e(Txt.T, { text = TX.freeLabel, size = 27, stroke = 2, anchor = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.7) }),
			}),
			Window = e("Frame", {
				ref = winRef,
				Position = UDim2.fromOffset(X0 - 6, PASS_Y - 4),
				Size = UDim2.fromOffset(PAGE * PITCH - (PITCH - CW) + 12, FREE_Y + FREE_H - PASS_Y + 16),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
			}, {
				Strip = e("Frame", {
					Position = slide:map(function(v: number)
						return UDim2.fromOffset(6 - (v - 1) * PITCH, 4)
					end),
					Size = UDim2.fromOffset(N * PITCH, FREE_Y + FREE_H),
					BackgroundTransparency = 1,
				}, {
					Cards = e(React.Fragment, nil, cards),
				}),
			}),
			Season = e(Txt.T, { text = TX.season, size = 16, font = T.Font.Bold, color = T.C.textSecondary, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(LABEL_X, SCRUB_Y), align = Enum.TextXAlignment.Left }),
			Q = keyBtn("Q", 690, -1),
			E = keyBtn("E", 1716, 1),
			Line = e("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(trackX0, SCRUB_Y),
				Size = UDim2.fromOffset(trackX1 - trackX0, 6),
				BackgroundColor3 = T.hex("#1A1C22"),
				BorderSizePixel = 0,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
			Frame = e("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = slide:map(function(v: number)
					return UDim2.fromOffset(tx(v) - 16, SCRUB_Y)
				end),
				Size = UDim2.fromOffset(tx(PAGE) - tx(1) + 32, 40),
				BackgroundTransparency = 1,
				ZIndex = 4,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
				S = e("UIStroke", { Color = T.C.white, Thickness = 2 }),
			}),
			Marks = e(React.Fragment, nil, marks),
		}),
	})
end

return PassTab
