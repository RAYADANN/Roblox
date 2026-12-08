--!strict
-- Манекены полигона (тег Dummy, contracts §4): цели вне матча, возрождаются через 3 с. Без наград.

local CollectionService = game:GetService("CollectionService")
local Combatants = require(script.Parent.Combatants)

local Dummies = {}

local RESPAWN = 3
local templates: { [Model]: { clone: Model, parent: Instance } } = {}

local function register(inst: Instance)
	if not inst:IsA("Model") or Combatants.fromModel(inst) then
		return
	end
	local hum = inst:FindFirstChildOfClass("Humanoid")
	if hum == nil or inst:FindFirstChild("HumanoidRootPart") == nil then
		return
	end
	local parent = inst.Parent
	if parent == nil then
		return
	end
	inst.Archivable = true
	templates[inst] = { clone = inst:Clone(), parent = parent }
	local rec = Combatants.add(inst, "Dummy")
	rec.team = "Dummy"
	rec.canFight = true
	Combatants.setModel(rec, inst)
end

-- Вызывается CombatServer после убийства манекена.
function Dummies.onKilled(model: Model)
	local t = templates[model]
	if t == nil then
		return
	end
	templates[model] = nil
	Combatants.remove(model)
	task.delay(RESPAWN, function()
		model:Destroy()
		local fresh = t.clone:Clone()
		fresh.Parent = t.parent -- тег Dummy копируется → register через сигнал
	end)
end

function Dummies.start()
	CollectionService:GetInstanceAddedSignal("Dummy"):Connect(register)
	for _, inst in CollectionService:GetTagged("Dummy") do
		register(inst)
	end
end

return Dummies
