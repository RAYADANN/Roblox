--!strict
-- Мост бой → UI (только клиент): снимок оружия/перезарядок/техники ~20 раз в секунду
-- (перерисовка только при изменении), надписи событий (DEFLECT!/ELIMINATED/CLASH!) из CombatFeedback.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local client = script.Parent.Parent.Parent
local WeaponActions = require(client.combat.WeaponActions)
local CombatFeedback = require(client.combat.CombatFeedback)
local Types = require(script.Parent.Parent.types)

local player = Players.LocalPlayer

local function snapshot(): Types.CombatView
	local st = WeaponActions.state()
	local id = player:GetAttribute("Technique")
	local techId = if typeof(id) == "string" and TechniqueConfig[id] then id else CombatConfig.DefaultTechnique
	local def = TechniqueConfig[techId]
	local techCd = WeaponActions.techniqueCooldown()
	local away = math.max(0, st.bladeAwayUntil - os.clock())
	return {
		alive = st.alive,
		weapon = st.weapon,
		gunCd = WeaponActions.gunCooldown(),
		bladeAway = math.clamp(away / CombatConfig.Blade.returnTime, 0, 1),
		charge = WeaponActions.chargeFraction(),
		techId = techId,
		techCd = techCd,
		techLeft = if def then techCd * def.cooldown else 0,
	}
end

local function key(c: Types.CombatView): string
	return string.format(
		"%s%s%.2f%.2f%s%s%.2f",
		tostring(c.alive),
		c.weapon,
		c.gunCd,
		c.bladeAway,
		if c.charge then string.format("%.2f", c.charge) else "-",
		c.techId,
		c.techCd
	)
end

export type CalloutItem = { id: number, text: string, color: Color3? }

local function useCombat(): (Types.CombatView, CalloutItem?)
	local view, setView = React.useState(snapshot())
	local callout, setCallout = React.useState(nil :: CalloutItem?)

	React.useEffect(function()
		local alive = true
		local last = ""
		task.spawn(function()
			while alive do
				local s = snapshot()
				local k = key(s)
				if k ~= last then
					last = k
					setView(s)
				end
				task.wait(0.05)
			end
		end)
		local n = 0
		CombatFeedback.setCalloutHandler(function(text, color)
			n += 1
			setCallout({ id = n, text = text, color = color })
		end)
		return function()
			alive = false
			CombatFeedback.setCalloutHandler(nil)
		end
	end, {})

	return view, callout
end

return useCombat
