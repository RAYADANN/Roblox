--!strict
-- Этап 5 UI (ui-shop 22.11): общие данные окон Cases / Shop / открытия кейса.
-- Только отображение: состояние и действия — EconomyClient (client/economy), экипировка — LoadoutController.
-- Здесь: новые 3D-иконки (Blender, Open Cloud), 3D-модели кейсов, вид кейсов по редкости, сведения о предметах,
-- пулы «What's inside» (та же CaseLogic, что на сервере), навигация Shop → раздел, звуки.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Signal = require(ReplicatedStorage.Packages.Signal)

local Tokens = require(script.Parent.Parent.kit.Tokens)
local VfxBadge = require(script.Parent.Parent.kit.VfxBadge)
local shared = ReplicatedStorage:WaitForChild("shared")
local CasesConfig = require(shared.config.CasesConfig)
local ShopConfig = require(shared.config.ShopConfig)
local EconomyConfig = require(shared.config.EconomyConfig)
local LoadoutConfig = require(shared.config.LoadoutConfig)
local CaseLogic = require(shared.economy.CaseLogic)
local LoadoutTokens = require(script.Parent.Parent.Parent.loadout.LoadoutTokens)

local EcoData = {}

local function img(id: number): string
	return "rbxassetid://" .. tostring(id)
end

-- Новые иконки этапа 5 (tools/blender/ui_icons/i_shop.py + post.py, PNG assets/ui/icons/ic_*.png; Decal → Image id).
EcoData.Icon = {
	gift = img(116442714687691),
	gem_pile = img(96316636283986),
	gem_chest = img(97350545535990),
	check = img(101028906109968),
	petal = img(127356830377173), -- частица (Ronin)
	crystal = img(113182668657053), -- частица (Nebula)
	robux = img(113703698858059), -- белый глиф цены R$ (красится)
}

-- ===== 3D-модели кейсов (tools/blender/ui_icons/case_model.py; Model-ассеты 91157268320995 / 123133682579427) =====
-- Части: Base (корпус до шва), Lid (крышка), *_Outline (inverted hull, тёмные). Единицы меша — см (×0,01 = studs).
-- Позиции — центры частей как в импортированной модели (Roblox: Y вверх, перед кейса смотрит в −Z).
export type PartDef = { mesh: string, pos: Vector3, outline: boolean? }
export type ShapeDef = { parts: { [string]: PartDef }, hinge: Vector3, center: Vector3, extent: number }
EcoData.Shapes = {
	box = {
		parts = {
			Base = { mesh = img(106695944658826), pos = Vector3.new(0, -21.8, -8.5) },
			Base_Outline = { mesh = img(117583265001149), pos = Vector3.new(0, -22.33144, -8.51129), outline = true },
			Lid = { mesh = img(123001936132255), pos = Vector3.new(0, 70.8, -2) },
			Lid_Outline = { mesh = img(72045836500980), pos = Vector3.new(0, 71.34273, -2), outline = true },
		},
		hinge = Vector3.new(0, 31.9, 47.5), -- задняя кромка шва: ось открытия крышки (X)
		center = Vector3.new(0, 17, 0),
		extent = 240,
	},
	long = {
		parts = {
			Base = { mesh = img(106288958855005), pos = Vector3.new(0, -12.98, -8.5) },
			Base_Outline = { mesh = img(105089727401896), pos = Vector3.new(0, -13.0431, -8.5113), outline = true },
			Lid = { mesh = img(103962083626646), pos = Vector3.new(0, 51.22, -5.41932) },
			Lid_Outline = { mesh = img(101560185494566), pos = Vector3.new(0, 51.36986, -5.2847), outline = true },
		},
		hinge = Vector3.new(0, 18.04, 47.5),
		center = Vector3.new(0, 18, 0),
		extent = 345,
	},
} :: { [string]: ShapeDef }

-- Вид кейса: модель, текстура, 3D-иконка (строки, карточки), аура/частицы (RA: Daily — без эффектов, Holo — кристаллы
-- и искры, Shogun — лепестки), цвет «выбранной» строки (A2: градиент цвета редкости кейса).
export type CaseLook = {
	shape: string,
	tex: string,
	icon: string,
	fx: string, -- "none" | "sparks" | "crystals" | "petals"
	aura: Color3?,
	rowTop: Color3,
	rowBot: Color3,
}
EcoData.Look = {
	Rookie = { shape = "box", tex = img(122178299936648), icon = Tokens.Icon.case_daily, fx = "none", rowTop = Color3.fromHex("#265992"), rowBot = Color3.fromHex("#12202C") },
	Crown = { shape = "box", tex = img(121718692892214), icon = Tokens.Icon.case_royal, fx = "sparks", aura = Color3.fromHex("#FFC83A"), rowTop = Color3.fromHex("#8A6210"), rowBot = Color3.fromHex("#2A1E08") },
	Nebula = { shape = "box", tex = img(100750256568245), icon = Tokens.Icon.case_holo, fx = "crystals", aura = Color3.fromHex("#7FD8FF"), rowTop = Color3.fromHex("#931023"), rowBot = Color3.fromHex("#261617") },
	Ronin = { shape = "long", tex = img(82301433870371), icon = Tokens.Icon.case_shogun, fx = "petals", aura = Color3.fromHex("#FF6AC0"), rowTop = Color3.fromHex("#931023"), rowBot = Color3.fromHex("#261617") },
} :: { [string]: CaseLook }

function EcoData.look(caseId: string): CaseLook
	return EcoData.Look[caseId] or EcoData.Look.Rookie
end

-- ===== Тексты (ключи — одно место; RA-формулировки) =====
EcoData.Text = {
	yourCases = "Your cases",
	whatsInside = "What's inside",
	readyToOpen = "Ready to open",
	dragHint = "Drag to turn it  ·  F to spin",
	dragHintTouch = "Drag to turn it",
	youOwn = "YOU OWN %d",
	noneYet = "NONE YET",
	open = "OPEN",
	casesReady = "%d cases ready to open",
	caseReady = "1 case ready to open",
	noCases = "Get cases in the shop, for quests and levels",
	equip = "EQUIP",
	ok = "OK",
	equipped = "EQUIPPED",
	duplicate = "DUPLICATE",
	newItem = "NEW!",
	tapToSkip = "Click to skip",
	featured = "Featured",
	limited = "Limited",
	sets = "Sets",
	cases = "Cases",
	gems = "Gems",
	passes = "Passes",
	subFeatured = "Picked from what you don't own yet",
	subLimited = "New skins in %s",
	subSets = "Buy once, keep forever",
	subCases = "Open them with coins or gems",
	subGems = "Bigger packs come with more bonus gems",
	subPasses = "Bought once, work forever",
	questsTip = "Complete quests for coins!",
	withYour = "WITH YOUR %s COINS",
	moreCoins = "(%s more coins)",
	openCases = "OPEN CASES",
	owned = "OWNED",
	forever = "FOREVER",
	bonus = "+%d%% BONUS",
	save = "SAVE %d%%",
	giftTitle = "Send as a gift",
	giftSub = "Pick a friend. They get it right away, or the next time they join.",
	giftNone = "No friends to gift yet",
	giftOnline = "IN THIS SERVER",
	giftSend = "GIFT",
	thanks = "Purchase complete!",
	giftSent = "Gift sent to %s!",
	giftFrom = "%s sent you a gift!",
	failed = "Purchase failed",
	notEnough = "Not enough %s",
}

-- ===== Предметы =====
export type ItemView = { name: string, rarity: string, kind: string, typeLabel: string, knife: string?, image: string?, fx: boolean }
function EcoData.item(kind: string, id: string): ItemView
	local it = LoadoutConfig.get(kind, id)
	local name = if it then it.name else id
	local rarity = if it then it.rarity else "Common"
	if kind == "Skin" then
		local knifeId = if it and it.knife then it.knife else string.split(id, "@")[1]
		local knife = LoadoutConfig.get("Knife", knifeId)
		local kname = if knife then knife.name else knifeId
		return { name = name, rarity = rarity, kind = kind, typeLabel = string.upper(kname), knife = id, fx = VfxBadge.has(id) } -- ui-fix4: «+VFX», если у скина свой эффект
	elseif kind == "Knife" then
		return { name = name, rarity = rarity, kind = kind, typeLabel = "KNIFE", knife = id, fx = false }
	end
	local t = (LoadoutTokens.KillFxThumbs :: any)[id]
	return {
		name = name,
		rarity = rarity,
		kind = kind,
		typeLabel = "KILL FX",
		image = if t and t ~= "" then t else Tokens.Icon.skull,
		fx = false, -- lead: у Kill FX бейдж «+VFX» не показываем (они сами эффект)
	}
end

-- Пулы кейсов (как Catalog на сервере) и шансы для «What's inside».
EcoData.pools = CaseLogic.buildPools(LoadoutConfig.Items :: any, CasesConfig.PoolKinds, function(id)
	return LoadoutConfig.get("Knife", id) :: any
end)
function EcoData.odds(caseId: string): { { rarity: string, pct: number } }
	local c = CasesConfig.get(caseId)
	if not c then
		return {}
	end
	local odds = CaseLogic.displayOdds(c :: any, EcoData.pools)
	local out = {}
	for i = #CaseLogic.Rarities, 1, -1 do
		local r = CaseLogic.Rarities[i]
		if odds[r] then
			table.insert(out, { rarity = r, pct = odds[r] })
		end
	end
	return out
end
-- ui-vote 30.11: гарантия кейса для UI. done — открытий подряд без rarity+ (EconomyClient.pity), left — через сколько
-- открытий гарантия (CaseLogic.roll: гарантия, когда done + 1 >= after). nil — у кейса нет гарантии.
function EcoData.pityInfo(caseId: string, eco: any?): { rarity: string, after: number, done: number, left: number }?
	local c = CasesConfig.get(caseId)
	local pity = c and c.pity
	if not pity then
		return nil
	end
	local done = math.clamp(if eco and eco.pity then eco.pity[caseId] or 0 else 0, 0, pity.after - 1)
	return { rarity = pity.rarity, after = pity.after, done = done, left = pity.after - done }
end

function EcoData.pct(p: number): string
	if p >= 10 then
		return string.format("%d%%", math.floor(p + 0.5))
	elseif math.abs(p - math.floor(p + 0.5)) < 0.05 then
		return string.format("%d%%", math.floor(p + 0.5))
	end
	return (string.gsub(string.format("%.1f%%", p), "%.0%%", "%%"))
end

function EcoData.caseList(): { CasesConfig.Case }
	local list = table.clone(CasesConfig.List)
	table.sort(list, function(a, b)
		return a.order < b.order
	end)
	return list
end
EcoData.getCase = CasesConfig.get

-- ===== Цены предложений =====
function EcoData.robux(product: string?): number
	local p = if product then EconomyConfig.DevProducts[product] else nil
	return if p then p.robux else 0
end
function EcoData.passRobux(name: string): number
	local p = EconomyConfig.GamePasses[name]
	return if p then p.robux else 0
end
EcoData.ShopConfig = ShopConfig
EcoData.CasesConfig = CasesConfig
EcoData.EconomyConfig = EconomyConfig

function EcoData.setById(id: string): ShopConfig.Set?
	for _, s in ShopConfig.Sets do
		if s.id == id then
			return s
		end
	end
	return nil
end
function EcoData.bundleById(id: string): ShopConfig.Bundle?
	for _, b in ShopConfig.Bundles do
		if b.id == id then
			return b
		end
	end
	return nil
end
function EcoData.split(offer: string): (string, string)
	local i = string.find(offer, ":", 1, true)
	if not i then
		return offer, ""
	end
	return string.sub(offer, 1, i - 1), string.sub(offer, i + 1)
end

-- ===== Контроллеры клиента (модули в PlayerScripts.client) =====
local function clientModule(path: { string }): any
	local lp = Players.LocalPlayer
	local ps = lp and lp:FindFirstChild("PlayerScripts")
	local node: Instance? = ps and ps:FindFirstChild("client")
	for _, n in path do
		node = node and node:FindFirstChild(n)
	end
	if node and node:IsA("ModuleScript") then
		local ok, m = pcall(require, node)
		if ok then
			return m
		end
	end
	return nil
end
local cache: { [string]: any } = {}
local function get(name: string, path: { string }): any
	if cache[name] == nil then
		cache[name] = clientModule(path) or false
	end
	return cache[name] or nil
end
function EcoData.economy(): any
	return get("eco", { "economy", "EconomyClient" })
end
function EcoData.loadout(): any
	return get("loadout", { "loadout", "LoadoutController" })
end
function EcoData.lobby(): any
	return get("lobby", { "lobby", "LobbyClient" })
end

-- Звук (SoundManager; ids — SoundDatabase, своих звуков не добавлял)
function EcoData.sfx(id: string, pitch: number?)
	local sm = get("sound", { "core", "SoundManager" })
	if sm then
		pcall(sm.playWithPitch, id, pitch or 1)
	end
end

-- Состояние экономики как React-хук.
function EcoData.useEconomy(): any
	local eco = EcoData.economy()
	local st, setSt = React.useState(if eco then eco.getState() else nil)
	React.useEffect(function()
		if not eco then
			return nil
		end
		setSt(eco.getState())
		local c = eco.Changed:Connect(function(s)
			setSt(table.clone(s))
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	return st
end

function EcoData.casesOwned(st: any): number
	local n = 0
	if st and st.cases then
		for _, v in st.cases do
			n += v
		end
	end
	return n
end

-- ===== Навигация: открыть Shop сразу на разделе (плюс у гемов → Gems) =====
EcoData.ShopNav = { section = nil :: string?, changed = Signal.new() }
function EcoData.openShop(section: string?)
	EcoData.ShopNav.section = section
	EcoData.ShopNav.changed:Fire(section)
	local lobby = EcoData.lobby()
	if lobby then
		local s = lobby.getState()
		if s.page ~= "Shop" then
			lobby.openPage("Shop")
		end
	end
end

-- Навигация: открыть Cases сразу на выбранном кейсе (витрина лобби "case:<id>")
EcoData.CasesNav = { caseId = nil :: string?, changed = Signal.new() }
function EcoData.openCase(caseId: string?)
	EcoData.CasesNav.caseId = caseId
	EcoData.CasesNav.changed:Fire(caseId)
	local lobby = EcoData.lobby()
	if lobby then
		local s = lobby.getState()
		if s.page ~= "Cases" then
			lobby.openPage("Cases")
		end
	end
end

-- Тост (результаты покупок, подарки): { text, color? }
EcoData.Toast = Signal.new()
-- Studio-проверка: закрыть открытие кейса без клика (LocalPlayer.BA_EcoTest:Invoke("closeOpening"))
EcoData.CloseOpening = Signal.new()
-- perf v2 24.11: открытие кейса полностью затемнило экран — окно под ним (Cases: ~1100 GUI, 59 вьюпортов) не рисуем.
-- CaseOpening пишет, PageFrame (проп hidden) читает. Studio A/B: workspace.BA_PerfLegacy = true — не прячем.
EcoData.coverHidden, EcoData.setCoverHidden = React.createBinding(false)

return EcoData
