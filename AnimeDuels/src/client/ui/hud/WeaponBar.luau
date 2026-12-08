--!strict
-- Снизу по центру: слоты 1 BLADE / 2 PISTOL + техника (круг с кольцом перезарядки и буквой клавиши).
-- Перезарядка пистолета — затемнение снизу вверх + секунды; клинок брошен — «RETURNING» + полоса;
-- заряд броска — полоса над слотом клинка. На телефоне бейджей клавиш нет, техника — на кнопке TECH.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local Icon = require(script.Parent.Parent.kit.Icon)
local Ring = require(script.Parent.Parent.kit.RingProgress)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

local SLOT = 72
local TECH = 76

local function keyBadge(key: string, z: number?): React.Node
	return e("Frame", {
		BackgroundColor3 = theme.Colors.white,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(20, 20),
		Position = UDim2.fromOffset(-4, -4),
		ZIndex = z or 5,
	}, {
		Corner = Ui.corner(UDim.new(0, 5)),
		T = Ui.text({ text = key, size = theme.TextSize.tiny, color = theme.Colors.ink, z = (z or 5) + 1 }),
	})
end

local function slot(p: {
	order: number,
	key: string,
	label: string,
	icon: string,
	active: boolean,
	cover: number, -- 0..1 затемнение снизу
	coverText: string?,
	bar: number?, -- полоса над слотом 0..1
	barColor: Color3?,
	showKeys: boolean,
}): React.Node
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(SLOT, SLOT),
		LayoutOrder = p.order,
	}, {
		Box = Ui.hudPanel({
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = if p.active then theme.Colors.hudBgStrongT else theme.Colors.hudBgT,
		}, {
			Edge = if p.active then Ui.stroke(theme.Colors.white, 2, 0) else Ui.stroke(theme.Colors.white, 1, 0.8),
			Icon = e(Icon, {
				name = p.icon,
				size = 40,
				anchor = Vector2.new(0.5, 0),
				position = UDim2.new(0.5, 0, 0, 6),
				transparency = if p.active then 0 else 0.4,
			}),
			Label = Ui.text({
				text = p.label,
				size = theme.TextSize.tiny,
				face = theme.Face.bold,
				color = if p.active then theme.Colors.white else theme.Colors.textSub,
				boxSize = UDim2.new(1, 0, 0, 16),
				position = UDim2.new(0, 0, 1, -20),
			}),
			Cover = if p.cover > 0
				then e("Frame", {
					BackgroundColor3 = theme.Colors.dim,
					BackgroundTransparency = 0.35,
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale(0, 1),
					Size = UDim2.fromScale(1, p.cover),
					ZIndex = 3,
				}, { Corner = Ui.corner(theme.Radius.hud) })
				else nil,
			CoverText = if p.coverText
				then Ui.text({ text = p.coverText, size = theme.TextSize.body, stroke = theme.Stroke.text, z = 4 })
				else nil,
		}),
		Key = if p.showKeys then keyBadge(p.key) else nil,
		Bar = if p.bar
			then e("Frame", {
				BackgroundColor3 = theme.Colors.hudBg,
				BackgroundTransparency = 0.3,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(4, -10),
				Size = UDim2.new(1, -8, 0, 6),
			}, {
				Corner = Ui.corner(theme.Radius.pill),
				Fill = e("Frame", {
					BackgroundColor3 = p.barColor or theme.Colors.white,
					BorderSizePixel = 0,
					Size = UDim2.fromScale(math.clamp(p.bar, 0, 1), 1),
				}, { Corner = Ui.corner(theme.Radius.pill) }),
			})
			else nil,
	})
end

local function techSlot(c: Types.CombatView, showKeys: boolean): React.Node
	local def = TechniqueConfig[c.techId]
	local ready = c.techCd <= 0
	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(TECH, TECH),
		LayoutOrder = 4,
	}, {
		Name = Ui.text({
			text = if def then string.upper(def.name) else c.techId,
			size = theme.TextSize.tiny,
			face = theme.Face.bold,
			stroke = 1.5,
			boxSize = UDim2.fromOffset(140, 16),
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 0, -6),
		}),
		Circle = Ui.hudPanel({
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = if ready then theme.Colors.hudBgStrongT else theme.Colors.hudBgT,
		}, {
			Corner = Ui.corner(theme.Radius.pill),
			Icon = e(Icon, {
				name = "tech_" .. c.techId,
				size = 44,
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.fromScale(0.5, 0.5),
				transparency = if ready then 0 else 0.6,
			}),
			Track = e(Ring.Component, {
				size = TECH - 4,
				thickness = 4,
				progress = 1,
				color = Color3.new(1, 1, 1),
				z = 2,
			}),
			Ring = e(Ring.Component, {
				size = TECH - 4,
				thickness = 4,
				progress = 1 - c.techCd,
				color = if ready then theme.Colors.green else theme.Colors.white,
				z = 3,
			}),
			Secs = if not ready
				then Ui.text({ text = string.format("%d", math.ceil(c.techLeft)), size = theme.TextSize.title, stroke = theme.Stroke.textBig, z = 4 })
				else nil,
		}),
		Key = if showKeys then keyBadge("E", 6) else nil,
	})
end

export type Props = { combat: Types.CombatView, showKeys: boolean, showTech: boolean }

local function WeaponBar(p: Props): React.Node
	local c = p.combat
	local gunLeft = c.gunCd * CombatConfig.Gun.cooldown
	local kids: { [string]: React.Node } = {
		List = Ui.list("x", 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom),
		Blade = slot({
			order = 1,
			key = "1",
			label = "BLADE",
			icon = "weapon_blade",
			active = c.weapon == "Blade",
			cover = c.bladeAway,
			coverText = if c.bladeAway > 0 then string.format("%.1f", c.bladeAway * CombatConfig.Blade.returnTime) else nil,
			bar = c.charge,
			barColor = if c.charge and c.charge >= 1 then theme.Colors.green else theme.Colors.white,
			showKeys = p.showKeys,
		}),
		Gun = slot({
			order = 2,
			key = "2",
			label = "PISTOL",
			icon = "weapon_gun",
			active = c.weapon == "Gun",
			cover = c.gunCd,
			coverText = if c.gunCd > 0 then string.format("%.1f", gunLeft) else nil,
			showKeys = p.showKeys,
		}),
	}
	if p.showTech then
		kids.Gap = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(8, 1), LayoutOrder = 3 })
		kids.Tech = techSlot(c, p.showKeys)
	end
	return e("Frame", {
		Name = "WeaponBar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(SLOT * 2 + TECH + 40, TECH + 24),
	}, kids)
end

return WeaponBar
