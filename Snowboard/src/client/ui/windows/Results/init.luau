--!nonstrict
-- Results (Snowboard ui 09.11, GDD §3.1.5): the end of a run — a Kart window (dim with dots, blue accent, no X: the
-- exits are AGAIN / LOBBY). Layout (1180 × 760 design):
--   header      — WIPEOUT! / FINISHED! + NEW RECORD ribbon (gold, pulsing) when RunResult.newRecord
--   left        — 3 stat tiles: DISTANCE, TIME, TOP SPEED (numbers tick up)
--   right       — BROKEN BONES ×N list (bone name + $), stagger in
--   bottom-left — Cash breakdown (distance / bones / snowflakes / finish, ×multiplier) → TOTAL (big green, ticks up)
--   bottom-right— AGAIN (main action: green, shine) and LOBBY
-- v2 (10.11, GDD §3-bis): first line «Combos» = r.cashCombos, detail «best 1,240 x6» from r.bestCombo ({points,
-- multiplier, cash} or a number = its cash); lines with $0 are hidden except Distance (the sum still equals the
-- subtotal → total); row step 23 px so up to 6 lines fit above TOTAL.
-- v4 (10.11, GDD «Объём недели»): right column = STYLE panel (styleScore big, «combos 3,100 · crash 1,130» small, NEW BEST
-- STYLE when recordKind = Style) → BROKEN BONES (shorter) → level strip (LEVEL n bar + «+260 XP») → REPLAY (Replay.Open(),
-- hidden if Replay is missing / not Available); the Cash panel bottom-left is the Cash line (TOTAL). AGAIN / LOBBY stay.
-- Data: RunClient.Result(RunResult) (coder-systems). Props: result, visible, onClosed, onAgain, onLobby.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Window = require(ui.components.Window)
local Panel = require(ui.components.Panel)
local FadeIn = require(ui.components.FadeIn)
local StrokeText = require(ui.components.StrokeText)
local ActionButton = require(ui.components.ActionButton)
local Badge = require(ui.components.Badge)
local CountUp = require(ui.components.CountUp)
local useFx = require(ui.hooks.useFx)
local useStore = require(ui.hooks.useStore)
local useDataReady = require(ui.hooks.useDataReady)

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB

local function StatTile(props)
	return e(FadeIn, { size = UDim2.fromOffset(520, 104), position = props.position, index = props.index, dx = -24, dy = 0 }, {
		P = e(Panel, { size = UDim2.fromScale(1, 1), corner = 18, dotsTile = 110 }, {
			Cap = e(StrokeText, {
				text = props.caption,
				textSize = 26,
				thickness = 2.5,
				stroke = Theme.Windows.Results.Edge,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(220, 104),
				position = UDim2.fromOffset(24, 0),
			}),
			Value = e(CountUp, {
				value = props.value,
				format = props.format,
				delay = 0.15 + props.index * 0.08,
				textSize = 52,
				thickness = 3.5,
				stroke = Theme.Windows.Results.Edge,
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.fromOffset(280, 80),
				position = UDim2.fromOffset(220, 12),
			}),
			Best = props.best and e(StrokeText, {
				text = props.best,
				textSize = 16,
				color = Theme.Text.Muted,
				thickness = 1.5,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(220, 20),
				position = UDim2.fromOffset(24, 72),
			}) or nil,
		}),
	})
end

local function BoneRow(props)
	return e(FadeIn, { size = UDim2.fromOffset(530, 46), position = UDim2.fromOffset(0, (props.index - 1) * 52), index = props.index + 3, dx = 24, dy = 0, stagger = 0.05 }, {
		Row = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.45,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Name = e(StrokeText, {
				text = props.name,
				textSize = 28,
				thickness = 2.5,
				gradient = Theme.Seq(H.Bone.fill),
				stroke = H.Bone.edge,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(330, 46),
				position = UDim2.fromOffset(16, 0),
			}),
			Cash = e(StrokeText, {
				text = "+$" .. Style.Commas(props.cash),
				textSize = 30,
				thickness = 2.5,
				gradient = Theme.Seq(H.Money.grad),
				stroke = H.Money.stroke,
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.fromOffset(160, 46),
				position = UDim2.new(1, -176, 0, 0),
			}),
		}),
	})
end

local function Record(props)
	local pulse = useFx.pulse(1, 1.08, 0.9)
	return e(Badge, {
		text = props.text,
		size = UDim2.fromOffset(300, 54),
		position = UDim2.fromOffset(1010, 58), -- ui-phone v2: centre; right of the centred title plate (was 640 — under it)
		rotation = -4,
		textSize = 34,
		fill = H.Gold.fill,
		edge = H.Gold.edge,
		scale = pulse,
		zIndex = 20,
	})
end

-- «47 m · 1.4 s · 2 flips»: what the Stunts line is made of (RunResult.tumble / airtime / flips)
local function stuntsDetail(r): string?
	if (r.tumble or 0) <= 0 and (r.airtime or 0) <= 0 and (r.flips or 0) <= 0 then
		return nil
	end
	return ("%d m  -  %.1f s  -  %d flips"):format(math.floor((r.tumble or 0) + 0.5), r.airtime or 0, r.flips or 0)
end

-- «best 1,240 x6»: the best banked combo of the run (RunResult.bestCombo, coder-systems v2)
local function comboDetail(r): string?
	local b = r.bestCombo
	if type(b) == "table" then
		local pts = tonumber(b.points) or 0
		if pts <= 0 then
			return nil
		end
		return ("best %s x%d"):format(Style.Commas(math.floor(pts + 0.5)), tonumber(b.multiplier) or 1)
	elseif type(b) == "number" and b > 0 then
		return ("best +$%s"):format(Style.Commas(math.floor(b + 0.5)))
	end
	return nil
end

-- v4: STYLE score of the run (not a currency): big number + what it is made of
local function StylePanel(props)
	local r = props.result
	local accent = Theme.Windows.Results
	local detail = {}
	if (r.styleCombos or 0) > 0 then
		table.insert(detail, "combos " .. Style.Commas(r.styleCombos))
	end
	if (r.styleCrash or 0) > 0 then
		table.insert(detail, "crash " .. Style.Commas(r.styleCrash))
	end
	return e(FadeIn, { size = UDim2.fromOffset(570, 104), position = UDim2.fromOffset(580, 124), index = 1, dx = 24, dy = 0 }, {
		P = e(Panel, { size = UDim2.fromScale(1, 1), corner = 18, dotsTile = 110, fill = H.Gold.fill, edge = H.Gold.edge }, {
			Cap = e(StrokeText, {
				text = "STYLE",
				textSize = 34,
				thickness = 3,
				stroke = H.Gold.edge,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(220, 40),
				position = UDim2.fromOffset(24, 14),
			}),
			Detail = #detail > 0 and e(StrokeText, {
				text = table.concat(detail, "  -  "),
				textSize = 18,
				thickness = 1.5,
				stroke = H.Gold.edge,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(260, 22),
				position = UDim2.fromOffset(24, 62),
			}) or nil,
			Value = e(CountUp, {
				value = r.styleScore or 0,
				format = function(n)
					return Style.Commas(n)
				end,
				time = 1.1,
				delay = 0.2,
				textSize = 64,
				thickness = 4,
				stroke = H.Gold.edge,
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.fromOffset(300, 84),
				position = UDim2.fromOffset(250, 10),
			}),
		}),
	})
end

-- v4: level strip (LEVEL n + bar + «+260 XP») under the bones
local function LevelStrip(props)
	local d = props.data
	local lv, xp, need = d and d.level or 1, d and d.xp or 0, d and d.xpNext or 0
	local frac = need > 0 and math.clamp(xp / need, 0, 1) or 1
	return e(FadeIn, { size = UDim2.fromOffset(570, 40), position = UDim2.fromOffset(580, 474), index = 5, dx = 24, dy = 0 }, {
		Lv = e(StrokeText, {
			text = "LEVEL " .. lv,
			textSize = 26,
			thickness = 2.5,
			stroke = Theme.LevelBar.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(130, 40),
		}),
		Track = e("Frame", {
			Size = UDim2.fromOffset(270, 22),
			Position = UDim2.fromOffset(138, 9),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = 0.25,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Edge = e("UIStroke", { Color = Theme.LevelBar.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Fill = e("Frame", { Size = UDim2.new(frac, -4, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = Color3.new(1, 1, 1), Visible = frac > 0 }, {
				Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Grad = e("UIGradient", { Color = Theme.Seq(Theme.LevelBar.fill), Rotation = 90 }),
			}),
		}),
		Xp = (props.xp or 0) > 0 and e(StrokeText, {
			text = "+" .. Style.Commas(props.xp) .. " XP",
			textSize = 28,
			thickness = 2.5,
			gradient = Theme.Seq(Theme.LevelBar.fill),
			stroke = Theme.LevelBar.edge,
			xAlign = Enum.TextXAlignment.Right,
			size = UDim2.fromOffset(150, 40),
			position = UDim2.fromOffset(420, 0),
		}) or nil,
	})
end

local function Body(props)
	local r = props.result
	local going, setGoing = React.useState(false) -- run_start_speed: AGAIN нажата — кнопка серая до закрытия окна
	local ready = useDataReady() -- loading-dataready: профиль не загружен → AGAIN серая
	local accent = Theme.Windows.Results
	local boneRows = {}
	for i, b in r.bones or {} do
		if i > 9 then
			break
		end
		local cfg = Bridge.Cfg.Bones.ById[b.bone]
		boneRows["B" .. i] = e(BoneRow, { index = i, name = cfg and cfg.Name or Style.Spaced(b.bone), cash = b.cash })
	end
	local nb = #(r.bones or {})
	local rec = Bridge.Store.Record(r.zone)
	local all = {
		{ "Combos", r.cashCombos, detail = comboDetail(r), gold = true },
		{ "Distance", r.cashDistance, always = true },
		{ "Broken bones", r.cashBones },
		{ "Stunts", r.cashStunts, detail = stuntsDetail(r) },
		{ "Snowflakes", r.cashPickups },
		{ "Finish bonus", r.cashFinish },
	}
	local lines = {}
	for _, l in all do
		if l.always or (tonumber(l[2]) or 0) > 0 then
			table.insert(lines, l)
		end
	end
	local breakdown = {}
	for i, l in lines do
		breakdown["L" .. i] = e("Frame", { Size = UDim2.fromOffset(500, 26), Position = UDim2.fromOffset(20, 10 + (i - 1) * 23), BackgroundTransparency = 1 }, {
			D = l.detail and e(StrokeText, {
				text = l.detail,
				textSize = 16,
				thickness = 1.5,
				color = if l.gold then H.Gold.fill[1] else Theme.Text.Muted,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(210, 26),
				position = UDim2.fromOffset(290, 0),
			}) or nil,
			K = e(StrokeText, {
				text = l[1],
				textSize = 20,
				thickness = 2,
				stroke = if l.gold then H.Gold.edge else accent.Edge,
				gradient = if l.gold then Theme.Seq(H.Gold.fill) else nil,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(260, 26),
			}),
			V = e(StrokeText, {
				text = "$" .. Style.Commas(l[2] or 0),
				textSize = 20,
				thickness = 2,
				stroke = accent.Edge,
				xAlign = Enum.TextXAlignment.Right,
				size = UDim2.fromOffset(160, 26),
				position = UDim2.fromOffset(110, 0),
			}),
		})
	end
	local mult = r.multiplier or 1
	return e(React.Fragment, nil, {
		Record = r.newRecord and e(Record, {
			text = if r.recordKind == "Style" then "NEW BEST STYLE!" elseif r.recordKind == "Time" then "NEW BEST TIME!" else "NEW RECORD!",
		}) or nil,
		Dist = e(StatTile, {
			caption = "DISTANCE",
			value = r.distance,
			format = function(n)
				return Style.Commas(n) .. " m"
			end,
			best = rec and not rec.finished and ("Best: %s m"):format(Style.Commas(rec.bestDistance)) or nil,
			index = 1,
			position = UDim2.fromOffset(30, 124),
		}),
		Time = e(StatTile, {
			caption = "TIME",
			value = r.time,
			format = Style.Time,
			best = rec and rec.finished and ("Best: %s"):format(Style.Time(rec.bestTime)) or nil,
			index = 2,
			position = UDim2.fromOffset(30, 240),
		}),
		Speed = e(StatTile, {
			caption = "TOP SPEED",
			value = Bridge.Mph(r.maxSpeed or 0),
			format = function(n)
				return math.floor(n + 0.5) .. " mph"
			end,
			index = 3,
			position = UDim2.fromOffset(30, 356),
		}),
		Style = e(StylePanel, { result = r }),
		Bones = e(FadeIn, { size = UDim2.fromOffset(570, 222), position = UDim2.fromOffset(580, 240), index = 2, dx = 24, dy = 0 }, {
			P = e(Panel, { size = UDim2.fromScale(1, 1), corner = 20, dotsTile = 120 }, {
				Head = e(StrokeText, {
					text = nb > 0 and ("BROKEN BONES  x%d"):format(nb) or "NO BROKEN BONES",
					textSize = 30,
					thickness = 3,
					stroke = accent.Edge,
					gradient = nb > 0 and Theme.Seq(H.Bone.fill) or nil,
					xAlign = Enum.TextXAlignment.Left,
					size = UDim2.fromOffset(500, 44),
					position = UDim2.fromOffset(20, 8),
				}),
				Skull = e("ImageLabel", {
					Image = Theme.Img.Skull,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(52, 52),
					Position = UDim2.new(1, -66, 0, 4),
				}),
				List = e("ScrollingFrame", {
					Size = UDim2.fromOffset(550, 156),
					Position = UDim2.fromOffset(10, 58),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ScrollBarThickness = 6,
					CanvasSize = UDim2.fromOffset(0, math.min(nb, 9) * 52),
					ScrollingDirection = Enum.ScrollingDirection.Y,
				}, boneRows),
				Clean = nb == 0 and e(StrokeText, {
					text = if r.finished then "Clean run - every bone in one piece!" else "Lucky landing!",
					textSize = 26,
					color = Theme.Text.Muted,
					thickness = 2,
					size = UDim2.fromOffset(520, 140),
					position = UDim2.fromOffset(25, 64),
					wrapped = true,
				}) or nil,
			}),
		}),
		Cash = e(FadeIn, { size = UDim2.fromOffset(520, 236), position = UDim2.fromOffset(30, 478), index = 4, dy = 18 }, {
			P = e(Panel, { size = UDim2.fromScale(1, 1), corner = 20, fill = Theme.Section.Green.Card, edge = Theme.Section.Green.Outline, dotsTile = 120 }, {
				Lines = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, breakdown),
				Mult = mult > 1.001 and e(Badge, {
					kind = "tag",
					text = "x" .. (string.gsub(("%.1f"):format(mult), "%.0$", "")) .. " CASH",
					size = UDim2.fromOffset(120, 30),
					position = UDim2.fromOffset(452, 212), -- v2: under the lines, right of TOTAL
					fill = H.Gold.fill,
					edge = H.Gold.edge,
					textSize = 18,
					rotation = 6,
				}) or nil,
				Icon = e("ImageLabel", {
					Image = Theme.Img.CashStack,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(84, 84),
					Position = UDim2.fromOffset(16, 150),
					ZIndex = 3,
				}),
				Total = e(CountUp, {
					value = r.total or 0,
					prefix = "+$",
					time = 1.3,
					delay = 0.5,
					textSize = 64,
					thickness = 4,
					gradient = Theme.Seq({ rgb(240, 255, 200), rgb(130, 255, 110), rgb(50, 200, 60) }),
					stroke = H.Money.stroke,
					xAlign = Enum.TextXAlignment.Left,
					size = UDim2.fromOffset(400, 80),
					position = UDim2.fromOffset(108, 152),
					zIndex = 3,
				}),
			}),
		}),
		Level = e(LevelStrip, { data = props.data, xp = r.xp }),
		Replay = props.canReplay and e(ActionButton, {
			look = Style.Button.blue,
			text = "REPLAY",
			size = UDim2.fromOffset(570, 62),
			position = UDim2.fromOffset(580 + 570 / 2, 560),
			textSize = 34,
			corner = 18,
			onActivated = props.onReplay,
		}) or nil,
		Again = e(ActionButton, {
			look = if going or not ready then "locked" else "buy",
			text = "AGAIN",
			disabled = going or not ready,
			size = UDim2.fromOffset(330, 104),
			position = UDim2.fromOffset(580 + 330 / 2, 660),
			textSize = 54,
			corner = 24,
			shine = not going and ready,
			onActivated = function()
				if going or not ready then
					return
				end
				setGoing(true)
				props.onAgain()
			end,
		}),
		Lobby = e(ActionButton, {
			look = "equipped",
			text = "LOBBY",
			size = UDim2.fromOffset(220, 104),
			position = UDim2.fromOffset(1150 - 110, 660),
			textSize = 40,
			corner = 24,
			onActivated = props.onLobby,
		}),
		Hint = e(StrokeText, {
			text = "R = again",
			textSize = 18,
			color = Theme.Text.Muted,
			thickness = 1.5,
			size = UDim2.fromOffset(330, 22),
			position = UDim2.fromOffset(580, 718),
			visible = not props.touch,
		}),
	})
end

local function Results(props)
	local r = props.result
	local data = useStore()
	local replay = Bridge.Replay
	local canReplay = false
	if replay and replay.Available then
		local ok, v = pcall(replay.Available)
		canReplay = ok and v == true
	end
	return e(Window, {
		id = "Results",
		title = r.finished and "FINISHED!" or "WIPEOUT!",
		headerSize = 58,
		phoneFit = Vector2.new(1180, 760), -- ui-phone v2: own size as the phone fit reference (×0.40 instead of ×0.36)
		titlePlate = true, -- ui-phone v2 (Daniil 12.11): title on a centred plate, not star + bare text top-left
		visible = props.visible,
		onClosed = props.onClosed,
	}, {
		Body = e(Body, {
			result = r,
			data = data,
			canReplay = canReplay or props.forceReplay == true,
			onReplay = function()
				if replay and replay.Open then
					pcall(replay.Open)
				end
			end,
			onAgain = props.onAgain,
			onLobby = props.onLobby,
			touch = props.touch,
		}),
	})
end

return Results
