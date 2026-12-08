--!strict
-- Этап 7 UI (Battle Pass): данные окна Pass. Только отображение: состояние и действия — PassClient (client/pass),
-- правила тиров — shared/pass/PassLogic (как на сервере), награды — PassConfig. Вид наград (редкость, подпись, иконка,
-- 3D-нож), тексты, звуки, хук состояния.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Parent.kit.Tokens)
local EcoData = require(script.Parent.Parent.eco.EcoData)
local shared = ReplicatedStorage:WaitForChild("shared")
local PassConfig = require(shared.config.PassConfig)
local PassLogic = require(shared.pass.PassLogic)
local CasesConfig = require(shared.config.CasesConfig)

local PassData = {}

PassData.Config = PassConfig
PassData.Logic = PassLogic
PassData.CFG = PassConfig :: any

-- Иконки этапа 7 (tools/blender/ui_icons/i_diamond.py + post.py, PNG assets/ui/icons/ic_diamond.png): белый
-- гранёный ромб-веха мини-карты, красится ImageColor3 по редкости. 0 — ещё не загружен (запасной: гем кита).
local DIAMOND_ID = 105559469986834 -- ic_diamond (Decal 90837702862520, Approved)
PassData.Icon = {
	diamond = if DIAMOND_ID > 0 then "rbxassetid://" .. DIAMOND_ID else Tokens.Icon.gem,
	diamondTint = DIAMOND_ID > 0,
}

PassData.Text = {
	passXp = "Pass XP  ·  +%d a win  ·  +%d a task",
	xpOf = "%s / %s XP",
	tier = "TIER",
	maxTier = "MAX",
	plus10 = "+10 TIERS",
	plus1 = "+1 TIER",
	save = "SAVE %d%%",
	arena = "ARENA",
	pass = "PASS",
	free = "FREE",
	claim = "CLAIM",
	season = "SEASON",
	seasonEnds = "Season ends in",
	seasonOver = "Season over",
	finale = "TIER %d · FINALE",
	getPass = "GET PASS",
	passActive = "PASS ACTIVE",
	coins = "COINS",
	gems = "GEMS",
	case = "CASE",
	claimedToast = "+%s %s",
}

PassData.Color = {
	passTop = Color3.fromHex("#FFE27A"),
	passBot = Color3.fromHex("#F7B731"),
	passText = Color3.fromHex("#2A1A00"),
	tierTop = Color3.fromHex("#FFE986"),
	tierBot = Color3.fromHex("#FFC62A"),
	tierLip = Color3.fromHex("#C88A00"),
	xpBg = Color3.fromHex("#1A1C24"),
	xpFillA = Color3.fromHex("#3AA8FF"),
	xpFillB = Color3.fromHex("#2A6BFF"),
	numDone = Color3.fromHex("#6ADC2E"),
	numDoneTop = Color3.fromHex("#BFFB80"),
	numIdle = Color3.fromHex("#22252E"),
	numIdleStroke = Color3.fromHex("#30333D"),
	claimGlow = Color3.fromHex("#7EE13A"),
	promoTag = Color3.fromHex("#FF8A9A"),
	pillDark = Color3.fromHex("#000000"),
	mapLine = Color3.fromHex("#2A2D36"),
	mapFill = Color3.fromHex("#52D41C"),
	finale = Color3.fromHex("#FF1E3E"),
}

-- ===== Вид награды =====
export type RewardView = {
	rarity: string,
	typeLabel: string, -- капс над именем (KUNAI / COINS / CASE / GEMS)
	name: string, -- имя или сумма
	icon: string?, -- 3D-иконка (монета, кейс, гемы)
	knife: string?, -- ключ KnifeModel для 3D-ножа (скин)
	amount: number?,
	fx: boolean?, -- ui-fix4: у скина свой эффект → бейдж «+VFX»
}

function PassData.view(r: any): RewardView
	if not r then
		return { rarity = "Common", typeLabel = "", name = "" }
	end
	if r.kind == "coins" then
		return { rarity = PassConfig.KindRarity.coins, typeLabel = PassData.Text.coins, name = Tokens.comma(r.amount or 0), icon = Tokens.Icon.coin, amount = r.amount }
	elseif r.kind == "gems" then
		return { rarity = PassConfig.KindRarity.gems, typeLabel = PassData.Text.gems, name = Tokens.comma(r.amount or 0), icon = EcoData.Icon.gem_pile, amount = r.amount }
	elseif r.kind == "case" then
		local c = CasesConfig.get(r.id)
		return {
			rarity = PassConfig.CaseRarity[r.id] or "Rare",
			typeLabel = PassData.Text.case,
			name = if c then c.name else tostring(r.id),
			icon = EcoData.look(r.id).icon,
		}
	elseif r.kind == "skin" then
		local it = EcoData.item("Skin", r.id)
		return { rarity = it.rarity, typeLabel = it.typeLabel, name = it.name, knife = it.knife, fx = it.fx }
	end
	return { rarity = "Common", typeLabel = "", name = tostring(r.id or "") }
end

function PassData.rarityStyle(r: string): Tokens.RarityStyle
	return Tokens.Rarity[r] or Tokens.Rarity.Common
end

-- ===== Клиент =====
local client: any = nil
function PassData.client(): any
	if client == nil then
		local lp = Players.LocalPlayer
		local node = lp and lp:FindFirstChild("PlayerScripts")
		node = node and node:FindFirstChild("client")
		node = node and node:FindFirstChild("pass")
		node = node and node:FindFirstChild("PassClient")
		local ok, m = false, nil
		if node and node:IsA("ModuleScript") then
			ok, m = pcall(require, node)
		end
		client = if ok then m else false
	end
	return client or nil
end

-- Состояние пасса как React-хук (nil — клиента нет).
function PassData.usePass(): any
	local pc = PassData.client()
	local st, setSt = React.useState(if pc then pc.getState() else nil)
	React.useEffect(function()
		if not pc then
			return nil
		end
		setSt(table.clone(pc.getState()))
		local c = pc.Changed:Connect(function(s)
			setSt(table.clone(s))
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	return st
end

function PassData.claimable(st: any): number
	if not st or not st.loaded then
		return 0
	end
	return PassLogic.countClaimable(st, PassData.CFG)
end

-- «10d 12h» / «5h 03m» / «12m 30s»
function PassData.left(sec: number): string
	sec = math.max(0, math.floor(sec))
	local d, h, m = sec // 86400, (sec // 3600) % 24, (sec // 60) % 60
	if d > 0 then
		return string.format("%dd %02dh", d, h)
	elseif h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	return string.format("%dm %02ds", m, sec % 60)
end

function PassData.robux(key: string): number
	return EcoData.robux(key)
end

PassData.sfx = EcoData.sfx

return PassData
