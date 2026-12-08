--!strict
-- KnifeFxBind — привязка эффектов KnifeFxV5 к моделям ножей в игре (vfx-enable, 21.11, docs/reports/vfx_enable.md).
-- Эффект берётся ТОЛЬКО по надетому скину (KnifeFxV5.forSkin: атрибут KnifeFxV5 на модели скина, иначе SKIN_FX).
-- CombatConfig.DefaultKnifeFx и старый Assets.KnifeFx здесь не участвуют.
-- Ручка (Handle) владеет таймлайном KnifeFxV5.run: detach обязателен перед уничтожением модели — иначе висит Heartbeat.
--   attach(model, knifeId, skinId?, lite) -> Handle?   lite = true: LOD (чужие, летящие ножи) — слои Full удалены сразу
--   setVisible(h, on)                                  прячет/показывает эмиттеры, таймлайн стоит, пока скрыто
--   setFull(h, on)                                     только для ножей, созданных полными: переключение full ↔ lite
--                                                      без пересоздания (слои Full гаснут, Rate ×0.5) — передний нож G3
--   detach(h)                                          отключить таймлайн и убрать эффект (если модель ещё жива)
--   M.live — число живых ручек (проверка утечек)
--   setMode(mode)                                      настройка игрока Effects → Skin effects (ui-settings 22.11):
--                                                      "All" — все; "Mine" — только свои (нож во вьюмодели под камерой
--                                                      или полёт своего броска: атрибут модели FxMine); "Off" — ни одного.
--                                                      Ручки не пересоздаются: эффект прячется, как setVisible(false).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KnifeFxV5 = require(script.Parent.KnifeFxV5)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)

export type Handle = {
	model: Model,
	variant: string,
	conn: RBXScriptConnection?,
	items: { Instance },
	rate0: { [ParticleEmitter]: number },
	full: boolean, -- текущая детализация
	built: boolean, -- создан полным (можно переключать setFull)
	visible: boolean,
	alive: boolean,
}

local M = {}
M.live = 0
M.mode = "All"
local handles: { [any]: boolean } = {} -- живые ручки (для setMode)
M.LITE_RATE = 0.5 -- как в KnifeFxV5.apply(opts.lite)

local function variantFor(model: Model, knifeId: string, skinId: string?): string?
	if not KnifeFxV5.ENABLED then
		return nil
	end
	local id, keySkin = KnifeModel.split(knifeId)
	local skin = if skinId and skinId ~= "" then skinId else keySkin
	if not skin then
		return nil
	end
	local tpl = KnifeModel.skinTemplate(id, skin)
	if not tpl then
		return nil -- модели скина нет — показан базовый нож, эффекта нет
	end
	local v = KnifeFxV5.forSkin(id, skin, tpl)
	return if type(v) == "string" and v ~= "" then v else nil
end
M.variantFor = variantFor

-- Разрешён ли эффект настройкой Skin effects.
local function allowed(h: Handle): boolean
	if M.mode == "Off" then
		return false
	end
	if M.mode == "Mine" then
		local cam = workspace.CurrentCamera
		return (cam ~= nil and h.model:IsDescendantOf(cam)) or h.model:GetAttribute("FxMine") == true
	end
	return true
end

local function shown(h: Handle): boolean
	return h.visible and allowed(h)
end

-- Включённость одного элемента с учётом видимости и детализации.
local function refresh(h: Handle)
	local vis = shown(h)
	local f = h.model:FindFirstChild("Body")
	local folder = f and f:FindFirstChild("FxV5")
	if folder then
		folder:SetAttribute("Hidden", not vis) -- таймлайн run() стоит, пока скрыто
		folder:SetAttribute("Full", h.full) -- Mythic (KnifeFxMythic): false → пересборка в lite
	end
	for _, d in h.items do
		if d.Parent == nil then
			continue
		end
		local on = vis and (h.full or not d:GetAttribute("Full"))
		if d:IsA("ParticleEmitter") then
			d.Enabled = on
			local r0 = h.rate0[d]
			if r0 then
				d.Rate = if h.full then r0 else r0 * M.LITE_RATE
			end
		elseif d:IsA("Beam") or d:IsA("Trail") then
			d.Enabled = on
		end
	end
end

function M.attach(model: Model, knifeId: string, skinId: string?, lite: boolean): Handle?
	local variant = variantFor(model, knifeId, skinId)
	if not variant then
		return nil
	end
	local ok, folder = pcall(KnifeFxV5.apply, model, variant, { lite = lite })
	if not ok or not folder then
		warn("[KnifeFx] apply " .. variant .. ": " .. tostring(folder))
		pcall(KnifeFxV5.clear, model)
		return nil
	end
	local items = KnifeFxV5.allItems(folder)
	local rate0: { [ParticleEmitter]: number } = {}
	if not lite then
		for _, d in items do
			if d:IsA("ParticleEmitter") then
				rate0[d] = d.Rate
			end
		end
	end
	local h: Handle = {
		model = model,
		variant = variant,
		conn = KnifeFxV5.run(model),
		items = items,
		rate0 = rate0,
		full = not lite,
		built = not lite,
		visible = true,
		alive = true,
	}
	M.live += 1
	handles[h] = true
	if not allowed(h) then
		refresh(h)
	end
	return h
end

function M.setVisible(h: Handle?, on: boolean)
	if not h or not h.alive or h.visible == on then
		return
	end
	h.visible = on
	refresh(h)
end

function M.setFull(h: Handle?, on: boolean)
	if not h or not h.alive or not h.built or h.full == on then
		return
	end
	h.full = on
	refresh(h)
end

-- Бросок (vfx-integrate2): Mythic-эффекты с реакцией на бросок (Vampire — стая разлетается, Spider Queen — паучки прячутся).
-- Остальным эффектам ничего не делает. Вызывает KnifePool при запуске полёта.
function M.burst(h: Handle?)
	if not h or not h.alive then
		return
	end
	local f = h.model:FindFirstChild("Body")
	local folder = f and f:FindFirstChild("FxV5")
	if folder and folder:GetAttribute("Mythic") then
		folder:SetAttribute("Fire", "burst")
	end
end

function M.detach(h: Handle?)
	if not h or not h.alive then
		return
	end
	h.alive = false
	M.live -= 1
	handles[h] = nil
	if h.conn then
		h.conn:Disconnect()
		h.conn = nil
	end
	if h.model.Parent then
		pcall(KnifeFxV5.clear, h.model)
	end
	table.clear(h.items)
	table.clear(h.rate0)
end

function M.setMode(mode: string)
	if mode ~= "All" and mode ~= "Mine" and mode ~= "Off" then
		mode = "All"
	end
	if M.mode == mode then
		return
	end
	M.mode = mode
	for h in handles do
		if h.alive then
			refresh(h)
		end
	end
end

return M
