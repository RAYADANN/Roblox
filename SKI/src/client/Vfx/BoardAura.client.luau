--!strict
-- BoardAura.client (vfx, 11.11): навешивает ауры досок (Shared.BoardAura) на модели с тегом "BoardAura".
--   AuraMode = "Ride" (доска райдера, ставит BoardService) | "Showcase" (витрина лобби/статуи, BoardAura.MarkShowcase)
--   | "Preview" (ViewportFrame). Ауры только на клиенте: частицы не грузят сервер и сеть.
-- Модели-источники в ReplicatedStorage (Assets) не трогаем — только workspace и PlayerGui.
-- fix 11.11 (Daniil 16:44 «на досках в лобби не висят эффекты»): витрина лобби несла только атрибут AuraMode без тега
--   и без BoardId, а модели названы «Board_<Id>» → аура не находилась. Теперь: модель workspace с атрибутом AuraMode
--   получает тег локально (в т.ч. пришедшая стримингом), Id — BoardAura.IdOf (BoardId → имя → имя без «Board_»).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoardAura = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoardAura"))

local player = Players.LocalPlayer
local conns: { [Instance]: { RBXScriptConnection } } = {}

local function inScope(inst: Instance): boolean
	if inst:IsDescendantOf(workspace) then
		return true
	end
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	return pg ~= nil and inst:IsDescendantOf(pg)
end

local function apply(inst: Instance)
	if not inst:IsA("Model") or not inScope(inst) then
		return
	end
	if not BoardAura.Get(BoardAura.IdOf(inst)) then
		return
	end
	if inst.PrimaryPart == nil then
		return -- StreamingEnabled: деталей ещё нет — применим, когда придёт PrimaryPart (см. added)
	end
	local ok, err = pcall(BoardAura.Apply, inst, inst:GetAttribute("AuraMode") :: string?)
	if not ok then
		warn("[BoardAura]", inst:GetFullName(), err)
	end
end

local function added(inst: Instance)
	if not inst:IsA("Model") then
		return
	end
	-- модель может появиться раньше своих деталей (стриминг/клон) — даём кадр
	task.defer(apply, inst)
	if not conns[inst] then
		local reapply = function()
			task.defer(apply, inst)
		end
		conns[inst] = {
			inst:GetAttributeChangedSignal("AuraMode"):Connect(reapply),
			-- стриминг: деталь пришла/ушла и вернулась → навесить заново
			inst:GetPropertyChangedSignal("PrimaryPart"):Connect(reapply),
			inst.DescendantAdded:Connect(function(d)
				if d == (inst :: Model).PrimaryPart then
					reapply()
				end
			end),
		}
	end
end

local function removed(inst: Instance)
	local c = conns[inst]
	if c then
		for _, x in c do
			x:Disconnect()
		end
		conns[inst] = nil
	end
	if inst:IsA("Model") then
		BoardAura.Remove(inst)
	end
end

-- модель с AuraMode, но без тега (builder поставил только атрибут) → тег локально; дальше обычный путь через сигнал тега
local function adopt(inst: Instance)
	if inst:IsA("Model") and type(inst:GetAttribute("AuraMode")) == "string" and not CollectionService:HasTag(inst, BoardAura.TAG) then
		CollectionService:AddTag(inst, BoardAura.TAG)
	end
end

BoardAura.Start()
CollectionService:GetInstanceAddedSignal(BoardAura.TAG):Connect(added)
CollectionService:GetInstanceRemovedSignal(BoardAura.TAG):Connect(removed)
for _, inst in CollectionService:GetTagged(BoardAura.TAG) do
	added(inst)
end
workspace.DescendantAdded:Connect(adopt) -- стриминг/респавн витрины
for _, inst in workspace:GetDescendants() do
	adopt(inst)
end
