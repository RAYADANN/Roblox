--!strict
-- BikeCustom (coder-systems v3 + sync gear): кастом доски на модели (сервер → видно всем). Используют BikeService.Attach
-- (заезд, возрождение) и PodiumService (статуи). Ассеты 3d-gear: ReplicatedStorage.Assets.BikeParts.<Id> (Model):
--   Deck_<Bike>_<Graphic> — дека БЕЗ креплений (PrimaryPart Deck, Attachments FootFront/FootBack/TrailPoint), pivot = как у Assets.Bikes;
--   Binding_<Id>           — пара креплений (перед/зад), pivot = pivot доски.
-- У Assets.Bikes.<Id> крепления вшиты в меш, поэтому «конструктор» строится на Deck_*:
--   выбрана графика       → дека доски заменяется на Deck_<Bike>_<Graphic> (содержимое модели меняется на месте, PrimaryPart → Deck);
--   выбраны только крепления → дека Deck_<Bike>_<CosmeticConfig.DefaultGraphic>;
--   креплений нет (Bindings = "") при замене деки → Binding_<Classic> (штатные), чтобы доска не осталась без креплений.
--   Нет Deck_* для этой доски → тихий фолбэк: штатная доска (+ крепления сверху, если выбраны), один warn на Id.
-- EdgeColor: красит детали BikeSlot="Edge" (на Deck_* их нет — пропускается). Stickers пока нет.
-- Apply вызывать ДО сварки (BikeService.Attach делает это сам и берёт PrimaryPart ПОСЛЕ Apply).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CosmeticConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CosmeticConfig"))

local BikeCustom = {}
export type Custom = { Graphic: string, EdgeColor: string, Bindings: string, Sticker: string }

local DEFAULT_BINDINGS = "Binding_Classic"
local warned: { [string]: boolean } = {}

local function asset(id: string): Model?
	local it = CosmeticConfig.ById[id]
	local name = (it and it.Asset) or id
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local parts = assets and assets:FindFirstChild("BikeParts")
	local src = parts and parts:FindFirstChild(name)
	if not (src and src:IsA("Model")) then
		if not warned[id] then
			warned[id] = true
			warn("[BikeCustom] no asset ReplicatedStorage.Assets.BikeParts." .. name .. " — деталь пропущена")
		end
		return nil
	end
	return src
end

local function slotParts(model: Model, slot: string): { BasePart }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("BikeSlot") == slot then
			table.insert(out, d)
		end
	end
	return out
end

-- Графика допустима, если предмет этого слота и (если задана) для этой доски.
local function validItem(id: string, slot: string, bikeId: string?): boolean
	local it = CosmeticConfig.ById[id]
	return it ~= nil and it.Slot == slot and (it.Bike == nil or it.Bike == bikeId)
end

-- Заменить содержимое модели на Deck_* (на месте: ссылка на model остаётся, PrimaryPart → Deck).
local function swapDeck(model: Model, deck: Model): boolean
	local d = deck:Clone()
	local primary = d.PrimaryPart
	if not primary then
		d:Destroy()
		return false
	end
	local pn = primary.Name
	d:PivotTo(model:GetPivot())
	for _, ch in model:GetChildren() do
		ch:Destroy()
	end
	for _, ch in d:GetChildren() do
		ch.Parent = model
	end
	model.PrimaryPart = model:FindFirstChild(pn) :: BasePart?
	d:Destroy()
	return model.PrimaryPart ~= nil
end

local function addBindings(model: Model, src: Model)
	local m = src:Clone()
	m:PivotTo(model:GetPivot()) -- пара креплений в системе доски; сварку и физ. свойства делает BikeService.Attach
	m.Name = "CustomBinding"
	m.Parent = model
end

function BikeCustom.Apply(model: Model, c: Custom?)
	if not c then
		return
	end
	local bikeId = model:GetAttribute("BikeId") :: string?
	local graphic = if c.Graphic ~= "" and validItem(c.Graphic, "Graphic", bikeId) then c.Graphic else ""
	local bindings = if c.Bindings ~= "" and validItem(c.Bindings, "Bindings", nil) then c.Bindings else ""
	local bindSrc = if bindings ~= "" then asset(bindings) else nil
	if graphic ~= "" or bindings ~= "" then
		local deckId = if graphic ~= "" then graphic else ("Deck_%s_%s"):format(tostring(bikeId), CosmeticConfig.DefaultGraphic)
		local deck = asset(deckId)
		if deck and swapDeck(model, deck) then
			local src = bindSrc or asset(DEFAULT_BINDINGS)
			if src then
				addBindings(model, src)
			end
		elseif bindSrc then
			addBindings(model, bindSrc) -- фолбэк: штатная доска + крепления сверху
		end
	end
	if c.EdgeColor ~= "" and validItem(c.EdgeColor, "EdgeColor", nil) then
		local it = CosmeticConfig.ById[c.EdgeColor]
		if it and it.Color then
			for _, p in slotParts(model, "Edge") do
				p.Color = it.Color
			end
		end
	end
	model:SetAttribute("Custom", ("%s|%s|%s|%s"):format(graphic, c.EdgeColor, bindings, c.Sticker))
end

return BikeCustom
