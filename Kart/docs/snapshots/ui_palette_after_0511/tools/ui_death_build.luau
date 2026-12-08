-- tools/ui_death_build.luau (ui, 05.11): builds StarterGui.KartDeath 1:1 with the Kart Arena death frames
-- (docs/references/death/*.png) and ReplicatedStorage.UI.RevengeMark_Template. Run in Studio Edit (command bar / MCP).
-- Numbers = pixels measured on the 1920×1009 game viewport of the reference frames (window title + taskbar cut).
-- SAFE: an existing KartDeath / RevengeMark_Template is NOT replaced unless FORCE = true (would erase Daniil's edits).
-- Code (src/client/KartDeath.client.luau) changes only: Visible, Countdown.Text, Respawn.Active/Dim, HoverScale.Scale.
local FORCE = false

local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local rgb = Color3.fromRGB
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local SKULL = "rbxassetid://9583486345" -- Creator Store «iOS Skull Emoji» (decal 9583486354), free

-- reference px (button WITHOUT the outer outline: 288×86, outline 4 px outside, inner light border 3 px)
local BW, BH, GAP = 288, 86, 38
local VIEW_H = 1009
local CENTER_Y = 900.5 / VIEW_H

local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local function stroke(parent, color, px, ref, mode)
	return new("UIStroke", {
		Color = color,
		Thickness = px / ref, -- ScaledSize: fraction of the parent's smaller side → scales with the screen
		StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Miter,
	}, parent)
end

local function corner(parent)
	new("UICorner", { CornerRadius = UDim.new(0.02, 0) }, parent)
end

local function label(parent, name, text, cx, cy, h, color, strokeColor, strokePx, z)
	local l = new("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(cx, cy),
		Size = UDim2.fromScale(0.96, h),
		FontFace = FONT,
		Text = text,
		TextColor3 = color,
		TextScaled = true,
		ZIndex = z,
	}, parent)
	stroke(l, strokeColor, strokePx, BH * h, Enum.ApplyStrokeMode.Contextual)
	return l
end

local function button(parent, name, order, inner, top, bottom)
	local b = new("TextButton", {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.fromScale(BW / (2 * BW + GAP), 1),
		BackgroundColor3 = inner, -- = the 3 px inner light border
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 1,
	}, parent)
	corner(b)
	stroke(b, rgb(0, 38, 0), 4, BH)
	local fill = new("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1 - 6 / BW, 1 - 6 / BH),
		BackgroundColor3 = rgb(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 1,
	}, b)
	corner(fill)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }, fill)
	new("UIScale", { Name = "HoverScale", Scale = 1 }, b)
	return b
end

local function buildDeath()
	local old = StarterGui:FindFirstChild("KartDeath")
	if old and not FORCE then
		warn("[ui_death_build] StarterGui.KartDeath exists — skipped (FORCE = true to rebuild)")
		return
	end
	if old then
		old:Destroy()
	end
	local gui = new("ScreenGui", {
		Name = "KartDeath",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, nil)

	local row = new("Frame", {
		Name = "Buttons",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, CENTER_Y),
		Size = UDim2.fromScale(1, BH / VIEW_H),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	new("UIAspectRatioConstraint", {
		AspectRatio = (2 * BW + GAP) / BH,
		DominantAxis = Enum.DominantAxis.Height,
		AspectType = Enum.AspectType.ScaleWithParentSize,
	}, row)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(GAP / (2 * BW + GAP), 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)

	-- REVENGE: dark-top → light-bottom red, skull emoji on the left
	local rev = button(row, "Revenge", 1, rgb(229, 0, 1), rgb(135, 4, 5), rgb(200, 19, 22))
	local icon = new("Frame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(48.5 / BW, 0.5),
		Size = UDim2.fromScale(94 / BW, 94 / BH),
		ZIndex = 3,
	}, rev)
	new("ImageLabel", { -- thin dark outline around the skull (as on the frames): a black copy, slightly bigger
		Name = "Outline",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.05, 1.04),
		Image = SKULL,
		ImageColor3 = rgb(0, 0, 0),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 3,
	}, icon)
	new("ImageLabel", {
		Name = "Image",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Image = SKULL,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 4,
	}, icon)
	label(rev, "Label", "REVENGE", 186.5 / BW, 0.506, 0.4738, rgb(255, 255, 255), rgb(0, 50, 0), 2.5, 2)

	-- RESPAWN: light-top → darker-bottom green; while the countdown runs: Dim (×0.6) + Countdown digits on top
	local res = button(row, "Respawn", 2, rgb(113, 255, 123), rgb(105, 249, 107), rgb(29, 201, 30))
	res:SetAttribute("HoverScale", 1.027) -- 296→304 px on the frames where the cursor is over the button
	label(res, "Label", "RESPAWN", 0.4965, 0.512, 0.6135, rgb(255, 255, 255), rgb(0, 58, 0), 3, 2)
	local dim = new("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(0, 0, 0),
		BackgroundTransparency = 0.6, -- black at 40 %: fill/label ×0.6 (pipette: 105,249,107 → 62,149,63)
		BorderSizePixel = 0,
		ZIndex = 3,
		Visible = false,
	}, res)
	corner(dim)
	label(res, "Countdown", "0.807", 0.5, 0.5, 0.5656, rgb(255, 255, 255), rgb(0, 0, 0), 3, 4).Visible = false

	-- ===== shop-video palette pass (ui 05.11): REVENGE = the shop's red X button, RESPAWN = the shop's green buy
	-- button (gradient light top → dark bottom, edge, light rim), shine on both, shop hover 1.05. Layout untouched;
	-- Daniil's stud ImageLabels on the buttons are kept. Same code was applied to the place copy (execute_luau).
	do
		local UI = require(game:GetService("ReplicatedStorage").Shared.UiTheme)
		local B = UI.Button
		local row = gui.Buttons
		for name, st in { Revenge = B.Close, Respawn = B.Buy } do
			local b = row:FindFirstChild(name)
			if b then
				b.BackgroundColor3 = st.Light
				b.UIStroke.Color = st.Edge
				UI.ApplyGradient(b.Fill, st.Fill)
				b.Label.UIStroke.Color = st.TextStroke
				UI.Shine(b, 2, UI.ShineCfg.HalfButton)
				b:SetAttribute("HoverScale", UI.Motion.HoverScale)
			end
		end
		local cd = row.Respawn:FindFirstChild("Countdown")
		if cd then
			cd.UIStroke.Color = UI.Color.Ink
		end
	end
	gui.Parent = StarterGui
end

-- skull over the killer after REVENGE (our proposal — not on the frames). Daniil edits the look here.
local function buildMark()
	local ui = ReplicatedStorage:FindFirstChild("UI") or new("Folder", { Name = "UI" }, ReplicatedStorage)
	local old = ui:FindFirstChild("RevengeMark_Template")
	if old and not FORCE then
		return
	end
	if old then
		old:Destroy()
	end
	local bb = new("BillboardGui", {
		Name = "RevengeMark_Template",
		Size = UDim2.fromScale(3, 3),
		StudsOffsetWorldSpace = Vector3.new(0, 7, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 1000,
		ResetOnSpawn = false,
		Enabled = false,
	}, nil)
	new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Image = SKULL,
		ScaleType = Enum.ScaleType.Fit,
	}, bb)
	bb.Parent = ui
end

buildDeath()
buildMark()
print("[ui_death_build] done")
