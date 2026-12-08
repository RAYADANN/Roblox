--!strict
-- Звуки UI-кита: hover / click / tab / toggle / open / close. Идут через client/core/SoundManager (SoundDatabase, группы Settings).
-- Модуль берётся из PlayerScripts.client лениво; нет модуля (превью, тесты) — тишина.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Sfx = {}

local sm: any = nil
local tried = false

local function manager(): any
	if tried then
		return sm
	end
	local lp = Players.LocalPlayer
	local ps = lp and lp:FindFirstChild("PlayerScripts")
	local client = ps and ps:FindFirstChild("client")
	local core = client and client:FindFirstChild("core")
	local mod = core and core:FindFirstChild("SoundManager")
	if mod and mod:IsA("ModuleScript") then
		local ok, m = pcall(require, mod)
		if ok and type(m) == "table" then
			sm = m
			tried = true
			pcall(m.preloadUi)
		end
	end
	return sm
end

function Sfx.play(id: string, pitch: number?)
	local m = manager()
	if m then
		pcall(m.playWithPitch, id, pitch or 1)
	end
end

function Sfx.hover()
	-- hover — только ПК: на тач-устройстве MouseEnter приходит от тапа и дублировал бы клик
	if UserInputService:GetLastInputType() == Enum.UserInputType.Touch or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled) then
		return
	end
	Sfx.play("ui_hover")
end
function Sfx.click()
	Sfx.play("ui_click")
end
function Sfx.tab()
	Sfx.play("ui_tab")
end
function Sfx.toggle(on: boolean)
	Sfx.play(if on then "ui_toggle_on" else "ui_toggle_off")
end
function Sfx.open()
	Sfx.play("ui_open")
end
function Sfx.close()
	Sfx.play("ui_close")
end

return Sfx
