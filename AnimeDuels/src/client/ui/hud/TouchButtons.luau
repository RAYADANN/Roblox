--!strict
-- Мобильные боевые кнопки (вид — ui-v2, файл ui/hud/TouchButtons; input/MobileButtons — обёртка; логика ввода — coder-combat, API не менялся):
-- справа SHOOT (большая), BLADE (тап = удар, зажать-отпустить = бросок), TECH (кольцо перезарядки
-- + секунды), JUMP, SWAP. Роблоксовский вид: тёмные полупрозрачные круги, белая подпись,
-- активное оружие — белая рамка. Иконки — от Daniil (ui/icons.luau), пока подписи.
-- Размеры — design px (1280×720) через один UIScale (docs/UI_ADAPTIVITY.md).

local Players = game:GetService("Players")

local ui = script.Parent.Parent
local ViewportLayout = require(ui.util.ViewportLayout)
local theme = require(ui.theme)
local Icons = require(ui.icons)
local Ring = require(ui.kit.RingProgress)

export type Callbacks = {
	onShoot: () -> (),
	onBladeBegin: () -> (),
	onBladeEnd: () -> (),
	onTechnique: () -> (),
	onJump: () -> (),
	onSwap: () -> (),
}

local MobileButtons = {}

local gui: ScreenGui? = nil
local refs: {
	shootStroke: UIStroke?,
	bladeStroke: UIStroke?,
	shootCover: Frame?,
	swapLabel: TextLabel?,
	techLabel: TextLabel?,
	techGradR: UIGradient?,
	techGradL: UIGradient?,
	techRing: Frame?,
} = {}

local C = theme.Colors

local function corner(p: Instance, r: UDim?)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(1, 0)
	c.Parent = p
end

local function text(parent: Instance, t: string, size: number, y: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.new(0.5, 0, y or 0.5, 0)
	l.Size = UDim2.new(1, 0, 0, size + 4)
	l.Text = t
	l.TextSize = size
	l.FontFace = theme.Face.heavy
	l.TextColor3 = C.white
	l.ZIndex = 4
	local s = Instance.new("UIStroke")
	s.Color = C.ink
	s.Thickness = 1.5
	s.Parent = l
	l.Parent = parent
	return l
end

local function button(parent: Instance, name: string, size: number, pos: Vector2, label: string, icon: string): (TextButton, UIStroke)
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(size, size)
	b.Position = UDim2.new(1, -pos.X, 1, -pos.Y)
	b.BackgroundColor3 = C.hudBg
	b.BackgroundTransparency = C.hudBgT
	b.AutoButtonColor = false
	b.Text = ""
	b.Parent = parent
	corner(b)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Thickness = 2
	s.Color = C.white
	s.Transparency = 0.6
	s.Parent = b
	local id = Icons[icon]
	if id and id ~= "" then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.42)
		img.Size = UDim2.fromScale(0.5, 0.5)
		img.Image = id
		img.ZIndex = 3
		img.Parent = b
		text(b, label, math.floor(size * 0.15), 0.8)
	else
		text(b, label, math.floor(size * 0.2), 0.5)
	end
	return b, s
end

local function bindPress(b: TextButton, onDown: () -> (), onUp: (() -> ())?)
	local scale = Instance.new("UIScale")
	scale.Parent = b
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			scale.Scale = theme.Motion.pressScale
			b.BackgroundTransparency = C.hudBgStrongT
			onDown()
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			scale.Scale = 1
			b.BackgroundTransparency = C.hudBgT
			if onUp then
				onUp()
			end
		end
	end)
end

-- кольцо перезарядки на TECH (те же половины, что kit/RingProgress)
local function techRing(parent: GuiObject, size: number)
	local holder = Instance.new("Frame")
	holder.Name = "Ring"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(size - 6, size - 6)
	holder.ZIndex = 2
	holder.Parent = parent
	local grads = {}
	for _, side in { "R", "L" } do
		local clip = Instance.new("Frame")
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.Position = UDim2.fromScale(if side == "R" then 0.5 else 0, 0)
		clip.Size = UDim2.fromScale(0.5, 1)
		clip.Parent = holder
		local circle = Instance.new("Frame")
		circle.BackgroundTransparency = 1
		circle.Position = UDim2.fromScale(if side == "R" then -1 else 0, 0)
		circle.Size = UDim2.fromScale(2, 1)
		circle.Parent = clip
		corner(circle)
		local s = Instance.new("UIStroke")
		s.Color = C.white
		s.Thickness = 4
		s.Parent = circle
		local g = Instance.new("UIGradient")
		g.Transparency = Ring.HALF
		g.Parent = s
		grads[side] = g
	end
	refs.techGradR, refs.techGradL, refs.techRing = grads.R, grads.L, holder
end

-- Строит кнопки в parent (для mount и для сторис). Возвращает корневой Frame.
function MobileButtons.build(parent: Instance, cb: Callbacks): Frame
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(1, 1)
	root.Position = UDim2.fromScale(1, 1)
	root.Size = UDim2.fromOffset(420, 360)
	root.Parent = parent
	local uiScale = Instance.new("UIScale")
	uiScale.Parent = root
	local function rescale()
		uiScale.Scale = ViewportLayout.uiScale()
	end
	rescale()
	ViewportLayout.subscribe(rescale)

	local shoot, sS = button(root, "Shoot", 124, Vector2.new(100, 112), "SHOOT", "btn_shoot")
	refs.shootStroke = sS
	local cover = Instance.new("Frame")
	cover.Name = "Reload"
	cover.BackgroundColor3 = C.dim
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.ZIndex = 2
	corner(cover)
	cover.Parent = shoot
	refs.shootCover = cover
	local blade, bS = button(root, "Blade", 92, Vector2.new(222, 70), "BLADE", "btn_blade")
	refs.bladeStroke = bS
	local tech = button(root, "Tech", 84, Vector2.new(205, 192), "TECH", "tech_ShadowStep")
	techRing(tech, 84)
	refs.techLabel = text(tech, "", 26, 0.5)
	local jump = button(root, "Jump", 72, Vector2.new(62, 242), "JUMP", "btn_jump")
	local swap = button(root, "Swap", 60, Vector2.new(126, 214), "BLADE", "btn_swap")
	refs.swapLabel = swap:FindFirstChildOfClass("TextLabel")

	bindPress(shoot, cb.onShoot)
	bindPress(blade, cb.onBladeBegin, cb.onBladeEnd)
	bindPress(tech, cb.onTechnique)
	bindPress(jump, cb.onJump)
	bindPress(swap, cb.onSwap)
	return root
end

function MobileButtons.mount(cb: Callbacks)
	if gui then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name = "CombatMobileButtons"
	g.ResetOnSpawn = false
	g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	g.DisplayOrder = 4
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g
	MobileButtons.build(g, cb)
end

-- frac: 1 = только что использовано, 0 = готово; secondsLeft — для подписи.
function MobileButtons.setCooldown(frac: number, secondsLeft: number)
	local ready = frac <= 0
	local r, l = Ring.rotations(1 - frac)
	if refs.techGradR and refs.techGradL then
		refs.techGradR.Rotation = r
		refs.techGradL.Rotation = l
		local color = if ready then C.green else C.white
		local sR = refs.techGradR.Parent :: UIStroke
		local sL = refs.techGradL.Parent :: UIStroke
		sR.Color, sL.Color = color, color
	end
	if refs.techLabel then
		refs.techLabel.Text = if secondsLeft > 0.05 then tostring(math.ceil(secondsLeft)) else ""
	end
end

-- Заряд броска 0..1 (nil — не заряжается): рамка BLADE толще, полный заряд — зелёная.
function MobileButtons.setCharge(frac: number?)
	local s = refs.bladeStroke
	if s then
		s.Transparency = if frac then 0 else 0.6
		s.Thickness = if frac then 2 + frac * 4 else 2
		s.Color = if frac and frac >= 1 then C.green else C.white
	end
end

-- Активное оружие (белая рамка) и перезарядка пистолета (затемнение SHOOT).
function MobileButtons.setWeapon(weapon: "Blade" | "Gun", gunCooldown: number)
	local s = refs.shootStroke
	if s then
		s.Transparency = if weapon == "Gun" then 0 else 0.6
		s.Thickness = if weapon == "Gun" then 3 else 2
	end
	if refs.bladeStroke and weapon == "Blade" and refs.bladeStroke.Thickness <= 2 then
		refs.bladeStroke.Transparency = 0
	end
	if refs.shootCover then
		refs.shootCover.BackgroundTransparency = if gunCooldown > 0 then 0.45 else 1
	end
	if refs.swapLabel then
		refs.swapLabel.Text = if weapon == "Gun" then "BLADE" else "GUN"
	end
end

function MobileButtons.setVisible(visible: boolean)
	if gui then
		gui.Enabled = visible
	end
end

return MobileButtons
