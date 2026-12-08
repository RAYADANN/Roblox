--!strict
-- Ввод боя ПК/геймпад (§4.4): бросок ЛКМ/R2, прицел ПКМ/L2, перезарядка R/X.
-- Клавиатура/мышь — из настроек игрока (client/settings/Keybinds: Throw / Aim / Reload), геймпад — как был.
-- Телефон: кнопки рисует ui и вызывает CombatClient.setTriggerHeld / setAiming / reload.
-- Модуль только переводит нажатия в намерения — логики боя здесь нет.

local UserInputService = game:GetService("UserInputService")

local Keybinds = require(script.Parent.Parent.settings.Keybinds)

export type Intents = {
	setTrigger: (held: boolean) -> (),
	setAiming: (aiming: boolean) -> (),
	reload: () -> (),
}

local CombatInput = {}

local function isTrigger(input: InputObject, raw: boolean?): boolean
	return Keybinds.matches("Throw", input, raw) or input.KeyCode == Enum.KeyCode.ButtonR2
end

local function isAim(input: InputObject, raw: boolean?): boolean
	return Keybinds.matches("Aim", input, raw) or input.KeyCode == Enum.KeyCode.ButtonL2
end

local function isReload(input: InputObject): boolean
	return Keybinds.matches("Reload", input) or input.KeyCode == Enum.KeyCode.ButtonX
end

function CombatInput.start(intents: Intents)
	UserInputService.InputBegan:Connect(function(input, processed)
		-- processed = клик по GUI или набор в TextBox: не бросаем.
		if processed then
			return
		end
		if isTrigger(input) then
			intents.setTrigger(true)
		elseif isAim(input) then
			intents.setAiming(true)
		elseif isReload(input) then
			intents.reload()
		end
	end)
	-- Отпускание обрабатываем всегда, иначе кнопка «залипнет», если её отпустили над GUI.
	UserInputService.InputEnded:Connect(function(input)
		if isTrigger(input, true) then
			intents.setTrigger(false)
		elseif isAim(input, true) then
			intents.setAiming(false)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		intents.setTrigger(false)
		intents.setAiming(false)
	end)
end

return CombatInput
