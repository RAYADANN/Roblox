--!nonstrict
-- Shop/Contents (Snowboard ui v7, 11.11): «CONTENTS» window of a case over the shop — every item of CaseConfig with its
-- 3D, NAME, RARITY plate and real chance % (= the server roll), rarity totals on top, the pity line («Mythic+ in N»).
-- Secret Case: black-rainbow rim + title. Closes with X, tap on the dim or the shop's X.
-- Props: caseId, size (Vector2 of the shop canvas), onClose
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local Panel = require(ui.components.Panel)
local StrokeText = require(ui.components.StrokeText)
local CloseButton = require(ui.components.CloseButton)
local RarityPlate = require(ui.components.RarityPlate)
local useAppear = require(ui.hooks.useAppear)
local P = require(script.Parent.Parts)
local Sections = require(script.Parent.Sections)

local e = React.createElement
local rgb = Color3.fromRGB

local function Contents(props)
	local c = Bridge.Cfg.Cases.ById[props.caseId]
	local a = useAppear(1, { stagger = 0, key = props.caseId })
	if not c then
		return nil
	end
	local secret = c.Kind == "Board"
	local look = if secret then Sections.LOOK.Secret else Sections.LOOK.Night
	local cw = props.size
	local pw, ph = math.min(1080, cw.X - 60), math.min(640, cw.Y - 120) -- below the window header / X
	-- rarity totals (rare → common)
	local tot, order = {}, {}
	for _, it in c.Items do
		if not tot[it.Rarity] then
			table.insert(order, it.Rarity)
		end
		tot[it.Rarity] = (tot[it.Rarity] or 0) + it.Chance
	end
	local chips = { List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }) }
	for i, r in order do
		chips["R" .. i] = e("Frame", { Size = UDim2.fromOffset(180, 40), BackgroundTransparency = 1, LayoutOrder = i }, {
			Plate = e(RarityPlate, { rarity = r, size = UDim2.fromOffset(112, 34), position = UDim2.fromOffset(0, 3), textSize = 20, corner = 8 }),
			Pct = e(StrokeText, { text = P.pct(tot[r]), textSize = 26, thickness = 2, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(66, 40), position = UDim2.fromOffset(116, 0) }),
		})
	end
	-- item grid
	local cols = math.max(3, math.floor((pw - 50) / 176))
	local grid = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(164, 210),
			CellPadding = UDim2.fromOffset(12, 14),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
		Pad = e("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
	}
	for i, it in c.Items do
		grid["I" .. i] = e(P.Thumb, {
			info = { kind = it.Kind, id = it.Id, name = it.Name, rarity = it.Rarity, slot = (Bridge.Cfg.Cosmetics.ById[it.Id] or {}).Slot },
			size = Vector2.new(164, 210),
			chance = it.Chance,
			chanceSize = 24,
			showName = true,
			nameSize = 20,
			plate = true,
			layoutOrder = i,
		})
	end
	local rows = math.ceil(#c.Items / cols)
	local gridH = ph - 196
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 40 }, {
		Dim = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(1, 400, 1, 400),
			Position = UDim2.fromOffset(-200, -200),
			BackgroundColor3 = Theme.Color.InkDeep,
			BackgroundTransparency = a:map(function(v)
				return 1 - 0.45 * math.clamp(v, 0, 1)
			end),
			ZIndex = 40,
			[React.Event.Activated] = props.onClose,
		}),
		Box = e("CanvasGroup", {
			Size = UDim2.fromOffset(pw + 30, ph + 30),
			Position = UDim2.new(0.5, 0, 0.5, 48),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			GroupTransparency = a:map(function(v)
				return 1 - math.clamp(v, 0, 1)
			end),
			ZIndex = 41,
		}, {
			Scale = e("UIScale", { Scale = a:map(function(v)
				return 0.9 + 0.1 * v
			end) }),
			Body = e(Panel, { size = UDim2.fromOffset(pw, ph), position = UDim2.fromOffset(15, 15), fill = look.fill, edge = look.edge, corner = 22, dotsTile = 140 }, {
				Rim = secret and e(P.ShimmerRim, { rarity = "Secret", corner = 22, thickness = 3 }) or nil,
				Title = if secret
					then e(P.SecretText, { text = string.upper(c.Name) .. "  CONTENTS", textSize = 46, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(pw - 140, 54), position = UDim2.fromOffset(28, 14), zIndex = 4 })
					else e(StrokeText, { text = string.upper(c.Name) .. "  CONTENTS", textSize = 46, thickness = 3, xAlign = Enum.TextXAlignment.Left, size = UDim2.fromOffset(pw - 140, 54), position = UDim2.fromOffset(28, 14), zIndex = 4 }),
				Pity = e(StrokeText, {
					text = Sections.pityText(c) .. (if c.Guarantee
						then ("   -   every %d opens = Prism Seraph (owned: rarest missing board)"):format(c.PityEvery or 10)
						else ("   -   guaranteed every %d opens"):format(c.PityEvery or 10)),
					textSize = 24,
					scaled = c.Guarantee ~= nil, -- v10: longer line → fits the panel on phones (max 24)
					color = rgb(255, 230, 140),
					thickness = 2,
					xAlign = Enum.TextXAlignment.Left,
					size = UDim2.fromOffset(pw - 60, 30),
					position = UDim2.fromOffset(30, 70),
					zIndex = 4,
				}),
				Chips = e("Frame", { Size = UDim2.fromOffset(pw - 60, 44), Position = UDim2.fromOffset(30, 108), BackgroundTransparency = 1, ZIndex = 4 }, chips),
				Scroll = e("ScrollingFrame", {
					Size = UDim2.fromOffset(pw - 30, gridH),
					Position = UDim2.fromOffset(15, 170),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ScrollBarThickness = 6,
					ScrollBarImageColor3 = Color3.new(1, 1, 1),
					ScrollBarImageTransparency = 0.4,
					ScrollingDirection = Enum.ScrollingDirection.Y,
					CanvasSize = UDim2.fromOffset(0, rows * 224 + 16),
					ZIndex = 4,
				}, grid),
				Close = e(CloseButton, { position = UDim2.new(1, -46, 0, 46), zIndex = 8, onActivated = props.onClose }),
			}),
		}),
	})
end

return Contents
