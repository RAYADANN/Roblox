--!strict
-- «What's inside» → шапка (ui-vote 30.11, обязательное раскрытие шансов Roblox): шансы ВСЕХ редкостей кейса
-- (EcoData.odds = CaseLogic.displayOdds — та же функция и те же пулы, что бросок на сервере) и строка гарантии
-- «LEGENDARY+ GUARANTEED IN N OPENS» с личным счётчиком (профиль cases.pity, EconomySync.pity) и полосой прогресса.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.kit)
local EcoData = require(script.Parent.EcoData)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local e = React.createElement
local T = Kit.Tokens

local W = 314
local CHIP_H, CHIP_GAP = 32, 6
local PITY_H = 78
local TXT_IN = "%s+ GUARANTEED IN %d OPENS"
local TXT_NEXT = "NEXT OPEN: %s+ GUARANTEED"
local TXT_SUB = "%d / %d opens without it"

local CaseOdds = {}

-- Высота блока (для CanvasSize прокрутки)
function CaseOdds.height(caseId: string): number
	local n = #EcoData.odds(caseId)
	local rows = math.ceil(n / 2)
	local h = 30 + rows * CHIP_H + math.max(rows - 1, 0) * CHIP_GAP
	if EcoData.pityInfo(caseId, nil) then
		h += 10 + PITY_H
	end
	return h
end

local function Chip(p: { rarity: string, pct: number, order: number })
	local rs = T.Rarity[p.rarity]
	return e("Frame", {
		BackgroundColor3 = rs.dark:Lerp(rs.label, 0.25),
		BorderSizePixel = 0,
		LayoutOrder = p.order,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
		S = e("UIStroke", { Color = rs.label, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		L = e(Txt.T, { text = string.upper(p.rarity), size = 15, color = rs.labelHi, position = UDim2.new(0, 10, 0.5, 0), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
		P = e(Txt.T, { text = EcoData.pct(p.pct), size = 18, color = T.C.white, position = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), align = Enum.TextXAlignment.Right }),
	})
end

function CaseOdds.Header(p: { caseId: string, eco: any, order: number })
	local odds = EcoData.odds(p.caseId)
	local chips: { [string]: any } = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset((W - CHIP_GAP) / 2, CHIP_H),
			CellPadding = UDim2.fromOffset(CHIP_GAP, CHIP_GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, o in odds do
		chips[o.rarity] = e(Chip, { rarity = o.rarity, pct = o.pct, order = i })
	end
	local rows = math.ceil(#odds / 2)
	local chipsH = rows * CHIP_H + math.max(rows - 1, 0) * CHIP_GAP
	local info = EcoData.pityInfo(p.caseId, p.eco)
	local pity: any = nil
	if info then
		local rs = T.Rarity[info.rarity]
		local label = if info.left <= 1
			then string.format(TXT_NEXT, string.upper(info.rarity))
			else string.format(TXT_IN, string.upper(info.rarity), info.left)
		pity = e("Frame", {
			Position = UDim2.fromOffset(0, 30 + chipsH + 10),
			Size = UDim2.fromOffset(W, PITY_H),
			BackgroundColor3 = rs.dark,
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			S = e("UIStroke", { Color = rs.label, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Title = e(Txt.T, {
				text = label,
				size = 17,
				color = rs.labelHi,
				box = UDim2.fromOffset(W - 24, 22),
				position = UDim2.fromOffset(12, 10),
				align = Enum.TextXAlignment.Left,
				truncate = true,
			}),
			Track = e("Frame", {
				Position = UDim2.fromOffset(12, 40),
				Size = UDim2.fromOffset(W - 24, 10),
				BackgroundColor3 = T.hex("#2A2D36"),
				BorderSizePixel = 0,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				F = e("Frame", {
					Size = UDim2.fromScale(math.clamp(info.done / info.after, 0, 1), 1),
					BackgroundColor3 = rs.label,
					BorderSizePixel = 0,
				}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
			}),
			Sub = e(Txt.T, {
				text = string.format(TXT_SUB, info.done, info.after),
				size = 14,
				font = T.Font.Bold,
				color = T.C.textSecondary,
				box = UDim2.fromOffset(W - 24, 18),
				position = UDim2.fromOffset(12, 54),
				align = Enum.TextXAlignment.Left,
			}),
		})
	end
	return e("Frame", {
		Name = "Odds",
		Size = UDim2.fromOffset(W, CaseOdds.height(p.caseId)),
		BackgroundTransparency = 1,
		LayoutOrder = p.order,
	}, {
		Title = e(Txt.T, { text = "DROP CHANCES", size = 15, color = T.C.textCaps, position = UDim2.fromOffset(2, 12), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
		Chips = e("Frame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.fromOffset(W, chipsH), BackgroundTransparency = 1 }, chips),
		Pity = pity,
	})
end

return CaseOdds
