--!nonstrict
-- Corner + Stroke shorthands (ui v1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Theme = require(script.Parent.Parent.Theme)

local e = React.createElement
local M = {}

function M.corner(r: number?)
	return e("UICorner", { CornerRadius = UDim.new(0, r or Theme.Radius.M) })
end

function M.stroke(color: Color3?, thickness: number?, transparency: any?)
	return e("UIStroke", {
		Color = color or Theme.Color.Ink,
		Thickness = thickness or Theme.Stroke.Panel,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
end

function M.gradient(a: Color3, b: Color3, rotation: number?)
	return e("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rotation or 90 })
end

function M.pad(l: number, t: number?, r: number?, b: number?)
	return e("UIPadding", {
		PaddingLeft = UDim.new(0, l),
		PaddingTop = UDim.new(0, t or l),
		PaddingRight = UDim.new(0, r or l),
		PaddingBottom = UDim.new(0, b or t or l),
	})
end

function M.list(dir: Enum.FillDirection?, gap: number?, hAlign: Enum.HorizontalAlignment?, vAlign: Enum.VerticalAlignment?)
	return e("UIListLayout", {
		FillDirection = dir or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Center,
		VerticalAlignment = vAlign or Enum.VerticalAlignment.Center,
	})
end

return M
