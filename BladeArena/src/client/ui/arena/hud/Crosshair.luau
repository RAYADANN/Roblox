--!strict
-- Прицел по центру (RA §2): тонкий «+» с зазором, голубовато-белый. При попадании — красный X-хитмаркер
-- (мгновенно по предсказанию клиента, GDD §15.4), справа-снизу — лог «+10 Elimination».
-- Если Daniil даст картинки Crosshair/Hitmarker — рисуются они; пока — функциональные тонкие линии.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.ArenaTypes)
local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local Strings = require(script.Parent.Parent.Strings)
local UiConfig = require(script.Parent.Parent.UiConfig)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

local function line(layout: any, w: number, h: number, x: number, y: number, rot: number, color: Color3, transparency: any): React.Node
	return e("Frame", {
		BackgroundColor3 = color,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(math.max(1, layout.px(w)), math.max(1, layout.px(h))),
		Position = UDim2.new(0.5, layout.px(x), 0.5, layout.px(y)),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = rot,
	}, {
		Stroke = e("UIStroke", {
			Color = tokens.Colors.stroke,
			Thickness = 1,
			Transparency = if type(transparency) == "number"
				then 0.5 + 0.5 * transparency
				else transparency:map(function(a: number)
					return 0.5 + 0.5 * a
				end),
		}),
	})
end

local function RewardLog(props: { rewards: { ArenaTypes.RewardLine }, clock: any }): React.Node
	local layout = useLayout()
	local children: { [string]: any } = {
		List = Atoms.column(layout, 2, Enum.HorizontalAlignment.Left),
	}
	for _, r in props.rewards do
		local alpha = props.clock:map(function(t: number)
			return Motion.lifeAlpha(t - r.at, UiConfig.RewardLogTime, 0.1, 0.4)
		end)
		children["r" .. r.id] = e(Atoms.Text, {
			text = `+{r.value} {Strings.t("arena.elimination")}`,
			size = tokens.Text.body,
			color = tokens.Colors.goldHi,
			stroke = 1.5,
			transparency = alpha,
			order = -r.id,
		})
	end
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Position = UDim2.new(0.5, layout.px(36), 0.5, layout.px(18)),
	}, children)
end

export type Props = {
	clock: any,
	hitAt: number, -- os.clock последнего хитмаркера
	rewards: { ArenaTypes.RewardLine },
}

local function Crosshair(props: Props): React.Node
	local layout = useLayout()
	local hitAt = props.hitAt
	local hitAlpha = props.clock:map(function(t: number)
		local age = t - hitAt
		if age < 0 or age >= UiConfig.HitmarkerTime then
			return 1
		end
		return Motion.outCubic(age / UiConfig.HitmarkerTime) ^ 2
	end)
	local hitScale = props.clock:map(function(t: number)
		return Motion.popScale(t - hitAt, 1.5, 0.12)
	end)
	local cross = tokens.Colors.crosshair
	local hit = tokens.Colors.red

	local crossChildren: { [string]: any }
	if Atoms.hasIcon("Crosshair") then
		crossChildren = {
			Img = e(Atoms.Icon, {
				icon = "Crosshair",
				size = 24,
				position = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5),
				color = cross,
			}),
		}
	else
		-- «+» с зазором 5: 4 линии 2×7
		crossChildren = {
			Up = line(layout, 2, 7, 0, -8.5, 0, cross, 0),
			Down = line(layout, 2, 7, 0, 8.5, 0, cross, 0),
			Left = line(layout, 7, 2, -8.5, 0, 0, cross, 0),
			Right = line(layout, 7, 2, 8.5, 0, 0, cross, 0),
		}
	end

	local hitChildren: { [string]: any } = { Scale = e("UIScale", { Scale = hitScale }) }
	if Atoms.hasIcon("Hitmarker") then
		hitChildren.Img = e(Atoms.Icon, {
			icon = "Hitmarker",
			size = 36,
			position = UDim2.fromScale(0.5, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			color = hit,
			transparency = hitAlpha,
		})
	else
		-- X из 4 «лезвий» по диагоналям
		hitChildren.TL = line(layout, 3, 10, -8, -8, -45, hit, hitAlpha)
		hitChildren.TR = line(layout, 3, 10, 8, -8, 45, hit, hitAlpha)
		hitChildren.BL = line(layout, 3, 10, -8, 8, 45, hit, hitAlpha)
		hitChildren.BR = line(layout, 3, 10, 8, 8, -45, hit, hitAlpha)
	end

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, {
		Cross = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(layout.px(40), layout.px(40)),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
		}, crossChildren),
		Hit = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(layout.px(40), layout.px(40)),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 2,
		}, hitChildren),
		Rewards = e(RewardLog, { rewards = props.rewards, clock = props.clock }),
	})
end

return Crosshair
