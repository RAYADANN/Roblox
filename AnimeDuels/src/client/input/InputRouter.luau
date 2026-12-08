--!strict
-- Ввод ПК / геймпад / телефон → боевые действия (GDD §4.4). Никакой логики боя здесь:
-- только «что нажато» → колбэк. Привязки — в BINDS, легко менять.
--   ПК:      ЛКМ — текущее оружие (пистолет: выстрел; клинок: тап = удар, зажать = бросок),
--            1 — клинок, 2 — пистолет, Q — смена, E — техника, Space — прыжок, Ctrl — присед.
--   Геймпад: RT — выстрел, RB — клинок, Y — смена, LB — техника, A — прыжок, B — присед.
--   Телефон: MobileButtons (SHOOT / BLADE / TECH / JUMP / SWAP).

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local MobileButtons = require(script.Parent.MobileButtons)

export type Handlers = {
	primaryBegin: () -> (), -- ЛКМ нажата (по текущему оружию)
	primaryEnd: () -> (),
	shoot: () -> (), -- пистолет напрямую (RT / SHOOT)
	bladeBegin: () -> (),
	bladeEnd: () -> (),
	selectBlade: () -> (),
	selectGun: () -> (),
	toggle: () -> (),
	technique: () -> (),
	crouch: (on: boolean) -> (),
}

local InputRouter = {}

local SINK = Enum.ContextActionResult.Sink
local PASS = Enum.ContextActionResult.Pass

local function bind(name: string, keys: { Enum.KeyCode | Enum.UserInputType }, fn: (Enum.UserInputState) -> ())
	ContextActionService:BindAction(name, function(_, inputState: Enum.UserInputState, input: InputObject)
		-- касание экрана (поворот камеры) не должно стрелять через привязку ЛКМ
		if input and input.UserInputType == Enum.UserInputType.Touch then
			return PASS
		end
		if inputState == Enum.UserInputState.Begin or inputState == Enum.UserInputState.End then
			fn(inputState)
			return SINK
		end
		return PASS
	end, false, table.unpack(keys))
end

local function onBegin(f: () -> ()): (Enum.UserInputState) -> ()
	return function(s)
		if s == Enum.UserInputState.Begin then
			f()
		end
	end
end

local function jump()
	local c = Players.LocalPlayer.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Jump = true
	end
end

-- Прячем стандартную кнопку прыжка Roblox: у нас своя JUMP справа.
local function hideDefaultJump()
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local touch = pg and pg:FindFirstChild("TouchGui")
	local frame = touch and touch:FindFirstChild("TouchControlFrame")
	local jb = frame and frame:FindFirstChild("JumpButton")
	if jb and jb:IsA("GuiObject") then
		jb.Visible = false
	end
end

function InputRouter.start(h: Handlers)
	bind("AD_Primary", { Enum.UserInputType.MouseButton1 }, function(s)
		if s == Enum.UserInputState.Begin then
			h.primaryBegin()
		else
			h.primaryEnd()
		end
	end)
	bind("AD_Shoot", { Enum.KeyCode.ButtonR2 }, onBegin(h.shoot))
	bind("AD_Blade", { Enum.KeyCode.ButtonR1 }, function(s)
		if s == Enum.UserInputState.Begin then
			h.bladeBegin()
		else
			h.bladeEnd()
		end
	end)
	bind("AD_SelectBlade", { Enum.KeyCode.One }, onBegin(h.selectBlade))
	bind("AD_SelectGun", { Enum.KeyCode.Two }, onBegin(h.selectGun))
	bind("AD_Toggle", { Enum.KeyCode.Q, Enum.KeyCode.ButtonY }, onBegin(h.toggle))
	bind("AD_Technique", { Enum.KeyCode.E, Enum.KeyCode.ButtonL1 }, onBegin(h.technique))
	bind("AD_Crouch", { Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB }, function(s)
		h.crouch(s == Enum.UserInputState.Begin)
	end)

	if UserInputService.TouchEnabled then
		MobileButtons.mount({
			onShoot = h.shoot,
			onBladeBegin = h.bladeBegin,
			onBladeEnd = h.bladeEnd,
			onTechnique = h.technique,
			onJump = jump,
			onSwap = h.toggle,
		})
		hideDefaultJump()
		Players.LocalPlayer.CharacterAdded:Connect(function()
			task.delay(1, hideDefaultJump)
		end)
	end
end

return InputRouter
