--!strict
-- RA B4: строка квеста (Daily h131 / Weekly-Monthly h97) и нижний баннер-награда. Строка: 3D-иконка в тёмном круге,
-- название КАПС, описание, длинная полоса прогресса + «0 / 35», награда 🪙 «+100» (или кейс), кнопка GO PLAY (синяя)
-- → CLAIM (зелёная) → CLAIMED. Полоса заливается от 0 при открытии (лесенкой) и доезжает при прогрессе.
-- Баннер: градиент цвета редкости кейса, 3D-кейс, заголовок, подпись, 5 сегментов + «0 / 5», LOCKED → CLAIM.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local CasesConfig = require(ReplicatedStorage.shared.config.CasesConfig)
local Kit = require(script.Parent.Parent.kit)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local TasksConfig = require(script.Parent.TasksConfig)
local e = React.createElement
local T = Kit.Tokens
local FS = TasksConfig.FS
local L = TasksConfig.L

local QuestRows = {}

-- «16m / 8h» для времени, «1,200» для остального.
function QuestRows.fmtTime(sec: number): string
	sec = math.max(0, math.floor(sec))
	local h, m = sec // 3600, (sec // 60) % 60
	if h > 0 then
		return if m > 0 then `{h}h {m}m` else `{h}h`
	end
	return `{m}m`
end

function QuestRows.count(stat: string, p: number, goal: number): string
	if stat == "playtime" then
		return `{QuestRows.fmtTime(p)} / {QuestRows.fmtTime(goal)}`
	end
	return `{T.comma(math.floor(p))} / {T.comma(goal)}`
end

-- Полоса прогресса: при монтировании 0 → frac (задержка delay), потом доезжает к новому значению.
function QuestRows.Bar(p: { frac: number, delay: number?, size: Vector2, position: UDim2 })
	local fill, fillM = Kit.Motion.useMotor(0)
	local first = React.useRef(true)
	React.useEffect(function()
		local d = if first.current then p.delay or 0 else 0
		first.current = false
		local th = task.delay(d, function()
			Kit.Motion.to(fillM, p.frac, 0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, { p.frac })
	return e("Frame", {
		Position = p.position,
		Size = UDim2.fromOffset(p.size.X, p.size.Y),
		BackgroundColor3 = T.hex("#101217"),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Fill = e("Frame", {
			Size = fill:map(function(v: number)
				local f = math.clamp(v, 0, 1)
				return UDim2.new(if f > 0 then math.max(f, p.size.Y / p.size.X) else 0, 0, 1, 0)
			end),
			Visible = fill:map(function(v: number)
				return v > 0.001
			end),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(T.hex("#6CD0FF"), T.hex("#2F8CFF")) }),
		}),
	})
end

-- Награда: 🪙 +N (жёлтый) или 3D-кейс + имя кейса (как RA «Royal Case» в Monthly).
function QuestRows.Reward(p: { reward: any, position: UDim2, compact: boolean? })
	local r = p.reward
	if r.case then
		local c = CasesConfig.get(r.case)
		return e("Frame", { Position = p.position, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(200, 60), BackgroundTransparency = 1 }, {
			I = e("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -12, 0.5, 0), Size = UDim2.fromOffset(66, 66), BackgroundTransparency = 1, Image = TasksConfig.CaseIcon[r.case] or T.Icon.case_daily }),
			N = e(Txt.T, { text = if c then c.name else r.case, size = 20, color = T.hex("#FFC23A"), stroke = 1.5, anchor = Vector2.new(0, 0.5), position = UDim2.new(0, 58, 0.5, 0) }),
		})
	end
	return e("Frame", { Position = p.position, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(200, 50), BackgroundTransparency = 1 }, {
		I = e("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Image = T.Icon.coin }),
		N = e(Txt.T, { text = "+" .. T.comma(r.coins or 0), size = FS.reward, color = T.C.coinText, stroke = 2, anchor = Vector2.new(0, 0.5), position = UDim2.new(0, 50, 0.5, 1) }),
	})
end

export type RowProps = {
	quest: any, -- QuestConfig.Quest
	p: number,
	status: string, -- "play" | "claim" | "claimed"
	compact: boolean,
	order: number, -- 1.. (лесенка заливки)
	width: number,
	onGo: () -> (),
	onClaim: (slot: GuiObject?) -> (),
}

function QuestRows.Row(p: RowProps)
	local q = p.quest
	local H = if p.compact then L.compactRowH else L.dailyRowH
	local btn = if p.compact then L.compactBtn else L.btn
	local slotRef = React.useRef(nil :: GuiObject?)
	-- RA Daily: иконка Ø90 в центре x 80, текст с x 140; Weekly: Ø74 / x 65, текст с x 118
	local iconD, iconX, textX = if p.compact then 74 else 90, if p.compact then 65 else 80, if p.compact then 118 else 140
	local barW = if p.compact then 596 else 597
	local frac = math.clamp(p.p / math.max(1, q.goal), 0, 1)
	local status = p.status
	return e("Frame", {
		Size = UDim2.fromOffset(p.width, H),
		BackgroundColor3 = T.C.panel,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		S = e("UIStroke", { Color = T.C.rowStroke, Thickness = 1, Transparency = 0.4 }),
		Circle = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(iconX, H / 2),
			Size = UDim2.fromOffset(iconD, iconD),
			BackgroundColor3 = T.hex("#0C0D11"),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			I = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.86, 0.86),
				BackgroundTransparency = 1,
				Image = T.Icon[q.icon] or T.Icon.target,
			}),
		}),
		Title = e(Txt.T, {
			text = string.upper(q.title),
			size = if p.compact then FS.compactTitle else FS.title,
			stroke = 1.5,
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromOffset(textX, if p.compact then 28 else 37),
			align = Enum.TextXAlignment.Left,
		}),
		Desc = e(Txt.T, {
			text = q.desc,
			size = if p.compact then FS.compactDesc else FS.desc,
			font = T.Font.Bold,
			color = T.C.textSecondary,
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromOffset(textX + 1, if p.compact then 50 else 67),
			align = Enum.TextXAlignment.Left,
		}),
		Bar = e(QuestRows.Bar, {
			frac = frac,
			delay = 0.08 + p.order * Kit.Motion.D.stagger * 2,
			size = Vector2.new(barW, if p.compact then 11 else 12),
			position = UDim2.fromOffset(textX + 3, if p.compact then 68 else 93),
		}),
		Count = e(Txt.T, {
			text = QuestRows.count(q.stat, p.p, q.goal),
			size = FS.count,
			stroke = 1.5,
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromOffset(textX + barW + 16, if p.compact then 73 else 99),
			align = Enum.TextXAlignment.Left,
		}),
		Reward = e(QuestRows.Reward, { reward = q.reward, position = UDim2.fromOffset(830, H / 2) }),
		BtnSlot = e("Frame", {
			ref = slotRef,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -27, 0.5, 0),
			Size = UDim2.fromOffset(btn.X, btn.Y),
			BackgroundTransparency = 1,
		}, {
			B = e(Kit.Button, {
				key = status, -- смена состояния = новая кнопка (цвет и текст без промежуточных кадров)
				variant = if status == "claim" then "green" elseif status == "play" then "blue" else nil,
				disabled = status == "claimed",
				size = btn,
				text = if status == "claim" then TasksConfig.Text.claim elseif status == "play" then TasksConfig.Text.goPlay else TasksConfig.Text.claimed,
				textSize = FS.button,
				shine = status ~= "claimed",
				idleSweep = if status == "claim" then 2.6 else nil,
				onClick = function()
					if status == "claim" then
						p.onClaim(slotRef.current)
					elseif status == "play" then
						p.onGo()
					end
				end,
			}),
		}),
	})
end

export type BannerProps = {
	caseId: string,
	title: string,
	sub: string,
	count: number,
	total: number,
	status: string, -- "locked" | "claim" | "claimed"
	height: number,
	width: number,
	onClaim: (slot: GuiObject?) -> (),
}

function QuestRows.Banner(p: BannerProps)
	local c = CasesConfig.get(p.caseId)
	local colors = TasksConfig.BannerColors[if c then c.rarity else "Rare"] or TasksConfig.BannerColors.Rare
	local slotRef = React.useRef(nil :: GuiObject?)
	local H = p.height
	local segs: { [string]: any } = {}
	for i = 1, p.total do
		segs["s" .. i] = e(QuestRows.Seg, { on = i <= p.count, i = i, x = 245 + (i - 1) * 56 })
	end
	return e("Frame", {
		Size = UDim2.fromOffset(p.width, H),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		G = e("UIGradient", { Color = ColorSequence.new(colors[1], colors[2]) }),
		S = e("UIStroke", { Color = colors[1]:Lerp(Color3.new(1, 1, 1), 0.15), Thickness = 1, Transparency = 0.5 }),
		Case = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(120, H / 2),
			Size = UDim2.fromOffset(H * 1.08, H * 1.08),
			BackgroundTransparency = 1,
			Image = TasksConfig.CaseIcon[p.caseId] or T.Icon.case_daily,
		}),
		Title = e(Txt.T, { text = p.title, size = FS.bannerTitle, stroke = 2, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(243, H / 2 - 20), align = Enum.TextXAlignment.Left }),
		Sub = e(Txt.T, { text = p.sub, size = FS.bannerSub, font = T.Font.Bold, color = T.hex("#E6EAF2"), anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(245, H / 2 + 14), align = Enum.TextXAlignment.Left }),
		Segs = e("Frame", { Position = UDim2.fromOffset(0, H / 2 + 36), Size = UDim2.fromOffset(600, 16), BackgroundTransparency = 1 }, segs),
		Count = e(Txt.T, { text = `{math.min(p.count, p.total)} / {p.total}`, size = FS.count, stroke = 1.5, anchor = Vector2.new(0, 0.5), position = UDim2.fromOffset(245 + p.total * 56 + 6, H / 2 + 44), align = Enum.TextXAlignment.Left }),
		BtnSlot = e("Frame", {
			ref = slotRef,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -29, 0.5, 0),
			Size = UDim2.fromOffset(223, 63),
			BackgroundTransparency = 1,
		}, {
			B = e(Kit.Button, {
				key = p.status,
				variant = if p.status == "claim" then "green" else "grey",
				disabled = p.status == "claimed",
				locked = p.status == "locked",
				size = Vector2.new(223, 63),
				text = if p.status == "claim" then TasksConfig.Text.claim elseif p.status == "locked" then TasksConfig.Text.locked else TasksConfig.Text.claimed,
				textSize = 28,
				shine = p.status == "claim",
				idleSweep = if p.status == "claim" then 2.6 else nil,
				onClick = function()
					if p.status == "claim" then
						p.onClaim(slotRef.current)
					end
				end,
			}),
		}),
	})
end

-- Сегмент 47×16 баннера: заполненный — белый, заливка волной при изменении.
function QuestRows.Seg(p: { on: boolean, i: number, x: number })
	local v = Kit.Motion.useAnimated(if p.on then 1 else 0, 0.25)
	return e("Frame", {
		Position = UDim2.fromOffset(p.x, 0),
		Size = UDim2.fromOffset(47, 16),
		BackgroundColor3 = v:map(function(a: number)
			return Color3.new(0, 0, 0):Lerp(Color3.new(1, 1, 1), math.clamp(a, 0, 1))
		end),
		BackgroundTransparency = v:map(function(a: number)
			return 0.75 - 0.75 * math.clamp(a, 0, 1)
		end),
		BorderSizePixel = 0,
	}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
end

return QuestRows
