--!nonstrict
-- RewardCard: one slot of the timed playtime track. Portrait, a bit wider than a shop item card.
-- Fill follows the reward: green money,
-- then the shop rarity of the case (skill = epic, kill effect = legendary, kart = rare).
-- Countdown until unlock, CLAIMED once taken. No claim button on the card.
-- Props: slot, played (seconds), claimed, size (Vector2), position.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local BucksShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BucksShopConfig"))
local PlaytimeRewardsLogic = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlaytimeRewardsLogic"))
local ui = script.Parent.Parent.Parent
local Style = require(ui.util.Style)
local StrokeText = require(ui.components.StrokeText)
local Panel = require(ui.components.Panel)
local CaseIcon = require(ui.windows.BucksShop.CaseIcon)

local e = React.createElement
local rgb = Color3.fromRGB

-- Money is not a shop rarity, so it gets its own green. Cases use the shop palette.
local MONEY = {
	fill = { rgb(168, 230, 110), rgb(72, 176, 64), rgb(28, 112, 48) },
	edge = rgb(18, 64, 28),
}
local function palette(slot, case)
	if slot.kind ~= "Case" or not case then
		return MONEY
	end
	return { fill = Style.RarityFill(case.rarity), edge = Style.RarityEdge(case.rarity) }
end

local function RewardCard(props)
	local slot = props.slot
	local size = props.size
	local claimed = props.claimed == true
	local left = PlaytimeRewardsLogic.remaining(slot.offsetMin, props.played or 0)
	local case = slot.caseId and BucksShopConfig.ById[slot.caseId] or nil
	local colors = palette(slot, case)
	-- Three separate spots. The icon is centered on the card, the amount sits in the middle,
	-- and the timer is only the bottom edge.
	local artH = math.floor(math.min(size.X - 8, size.Y * 0.62))
	local artW = artH
	local nameH = 30
	local label = if claimed then "CLAIMED" elseif left > 0 then PlaytimeRewardsLogic.format(left) else "READY"

	return e(Panel, {
		size = UDim2.fromOffset(size.X, size.Y),
		position = props.position,
		corner = 16,
		fill = colors.fill,
		edge = colors.edge,
		edgeThickness = 3,
		transparency = claimed and 0.35 or 0,
		dotsTile = 230,
	}, {
		Art = slot.kind == "Case" and case and e(CaseIcon, {
			case = case,
			size = Vector2.new(artW, artH),
			position = UDim2.fromScale(0.5, 0.42),
			anchor = Vector2.new(0.5, 0.5),
			glyphSize = math.floor(artH * 0.42),
			zIndex = 3,
		}) or e("ImageLabel", {
			Image = UiTheme.Assets.BucksStack,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(artW, artH),
			Position = UDim2.fromScale(0.5, 0.42),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ImageTransparency = claimed and 0.35 or 0,
			ZIndex = 3,
		}),
		Name = e(StrokeText, {
			text = slot.kind == "Bucks" and tostring(slot.amount) or string.upper(case and case.name or "CASE"),
			textSize = slot.kind == "Bucks" and 32 or 20,
			scaled = true,
			color = Color3.new(1, 1, 1),
			thickness = 2,
			size = UDim2.fromOffset(size.X - 14, nameH),
			position = UDim2.fromScale(0.5, 0.60),
			anchor = Vector2.new(0.5, 0.5),
			zIndex = 5,
		}),
		State = e(StrokeText, {
			text = label,
			textSize = if left > 0 and not claimed then 28 else 18,
			color = if claimed then UiTheme.Text.Muted else Color3.new(1, 1, 1),
			thickness = 2.5,
			size = UDim2.new(1, -12, 0, 34),
			position = UDim2.new(0.5, 0, 1, -6),
			anchor = Vector2.new(0.5, 1),
			zIndex = 5,
		}),
	})
end

return RewardCard
