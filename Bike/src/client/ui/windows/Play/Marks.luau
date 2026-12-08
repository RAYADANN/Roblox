--!nonstrict
-- Marks (ui play-race 14.11): small shared bits of the PLAY window v2 — trail-difficulty mark (MTB trail ratings use
-- the same green circle / blue square / red diamond as ski runs), difficulty pill, tag chip, record text.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)

local e = React.createElement

local Marks = {}

Marks.DiffName = { green = "EASY", blue = "MEDIUM", red = "HARD" }

-- green circle / blue square / red diamond with a white rim (readable on any fill), optional number inside
function Marks.Diff(props)
	local d = Theme.Diff[props.diff] or Theme.Diff.green
	local s = props.size or 34
	local diamond = props.diff == "red"
	local z = props.zIndex or 4
	return e("Frame", {
		Size = UDim2.fromOffset(s, s),
		Position = props.position,
		AnchorPoint = props.anchor or Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		LayoutOrder = props.layoutOrder,
		ZIndex = z,
	}, {
		Shape = e("Frame", {
			Size = if diamond then UDim2.fromScale(0.74, 0.74) else UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = if diamond then 45 else 0,
			BackgroundColor3 = d.color,
			BackgroundTransparency = props.transparency or 0,
			ZIndex = z,
		}, {
			Corner = e("UICorner", { CornerRadius = if props.diff == "green" then UDim.new(1, 0) else UDim.new(0, math.max(3, s // 7)) }),
			Rim = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = props.rim or 3, Transparency = props.transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		}),
		N = props.n and e(StrokeText, { text = tostring(props.n), textSize = math.floor(s * 0.55), thickness = 2, stroke = d.edge, zIndex = z + 1 }) or nil,
	})
end

-- EASY / MEDIUM / HARD pill in the difficulty colour
function Marks.DiffPill(props)
	local d = Theme.Diff[props.diff] or Theme.Diff.green
	local w, h = props.w or 130, props.h or 36
	return e(Plate, {
		size = UDim2.fromOffset(w, h),
		position = props.position,
		anchor = props.anchor,
		fill = { d.color:Lerp(Color3.new(1, 1, 1), 0.3), d.color, d.color:Lerp(Color3.new(0, 0, 0), 0.25) },
		edge = d.edge,
		thickness = 2.5,
		corner = h // 2,
		dots = false,
		layoutOrder = props.layoutOrder,
		zIndex = props.zIndex,
	}, {
		T = e(StrokeText, { text = Marks.DiffName[props.diff] or "", textSize = props.textSize or 20, thickness = 2, stroke = d.edge, zIndex = (props.zIndex or 4) + 1 }),
	})
end

-- small dark chip with a word (BERMS / JUMPS …); width follows the text
function Marks.Tag(props)
	local ts = props.textSize or 18
	local w = Style.TextWidth(props.text, ts) + 26
	return e("Frame", {
		Size = UDim2.fromOffset(w, props.h or 32),
		BackgroundColor3 = Theme.Color.InkDeep,
		BackgroundTransparency = 0.45,
		LayoutOrder = props.layoutOrder,
		ZIndex = props.zIndex or 4,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Rim = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		T = e(StrokeText, { text = props.text, textSize = ts, thickness = 1.5, color = Theme.Text.Muted, zIndex = (props.zIndex or 4) + 1 }),
	})
end

-- best result of a line: Store.LineRecord(zone, id) if coder-systems adds per-line records, else the zone record
function Marks.Record(zone: number, id: string?)
	local s = Bridge.Store
	local rec = nil
	if s.LineRecord and id then
		rec = s.LineRecord(zone, id)
	end
	rec = rec or (s.Record and s.Record(zone))
	if rec and rec.finished and (rec.bestTime or 0) > 0 then
		return Style.Time(rec.bestTime), true
	elseif rec and (rec.bestDistance or 0) > 0 then
		return ("%s m"):format(Style.Commas(rec.bestDistance)), true
	end
	return "No record yet", false
end

-- «≈ 1:16» rough ride time of a line (V2 scheme at 100 st/s)
function Marks.Secs(secs: number?): string
	if not secs then
		return ""
	end
	return ("~%d:%02d"):format(secs // 60, secs % 60)
end

return Marks
