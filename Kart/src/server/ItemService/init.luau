--!nonstrict
-- ItemService (server): "?" boxes → 0.5 s roulette → one card from the kart's deck (attribute Card) → UseItem →
-- Cards/<id>.Fire. Client input is only a request: everything is validated here (alive, holds a card, match live,
-- cooldown). Deck: kart attribute Deck = "A,B,C,D" (players: copied from Player attribute Deck or the SetDeck
-- remote; bots: random 4 of CardConfig.Order). Card numbers: shared/CardConfig.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CardConfig = require(Shared.CardConfig)
local CardTarget = require(Shared.CardTarget)
local Fx = require(Shared.Fx)
local fx = require(Shared.CombatFx)
local Motion = require(Shared.CombatMotion)
local KartService = require(script.Parent:WaitForChild("KartService"))
local P = require(script.Projectiles)
local Boxes = require(script.Boxes)

local ItemService = {}
ItemService.Projectiles = P
ItemService.Boxes = Boxes
ItemService.OnUse = Instance.new("BindableEvent") -- (kart, cardId)
ItemService.Cards = {} :: { [string]: any } -- card modules by id (bots read Cards.SkyHammer.Pick)
ItemService.Dangers = {} :: { { Pos: Vector3, Radius: number, Until: number } } -- shadows for bots to avoid

local Cards = ItemService.Cards
for _, id in CardConfig.Order do
	local m = script.Cards:FindFirstChild(id)
	if m then
		Cards[id] = require(m)
	else
		warn("[Card] module missing", id)
	end
end

-- network: Zap (net.zap). UseItem / SetDeck C→S; ItemRoll / Knock / Feed S→C.
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))
Motion.SendKnock = function(owner: Player, kind: string, data: any) -- CombatMotion is shared: the server sends for it
	local t = typeof(data and data.Target)
	Net.Knock.Fire(owner, {
		kind = kind,
		height = tonumber(data.Height),
		side = typeof(data.Side) == "Vector3" and data.Side or nil,
		target = t == "Instance" and data.Target or nil,
		targetPos = t == "Vector3" and data.Target or nil,
		time = tonumber(data.Time),
		speed = tonumber(data.Speed),
		mul = tonumber(data.Mul),
	})
end

local round = nil
local lastUse: { [Model]: number } = {}

local function ownerOf(kart: Model): Player?
	if kart:GetAttribute("IsBot") then
		return nil
	end
	return Players:GetPlayerByUserId(tonumber(kart.Name) or 0)
end

-- placeholder world markers while vfx has not shipped an effect (shadow discs, beam bar)
local function placeholderPart(cf: CFrame, size: Vector3, color: Color3, time: number, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.45
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Name = "FxPlaceholder"
	p.Parent = P.Folder
	Debris:AddItem(p, time)
end

local ctx = {
	P = P,
	fx = fx,
	Motion = Motion,
	KartService = KartService,
	Round = nil,
	Coins = nil,
}
function ctx.Alive(kart: Model): boolean
	return kart.Parent ~= nil and kart:GetAttribute("Alive") == true and kart:GetAttribute("Dead") ~= true
end
function ctx.NameOf(kart: Model?): string
	return kart and (kart:GetAttribute("DisplayName") or kart.Name) or "?"
end
function ctx.Feed(text: string)
	Net.Feed.FireAll({ text = text })
end
function ctx.Danger(pos: Vector3, radius: number, time: number)
	table.insert(ItemService.Dangers, { Pos = pos, Radius = radius, Until = os.clock() + time })
end
function ctx.Placeholder(fxName: string, pos: Vector3, radius: number, time: number, color: Color3)
	if type(Fx[fxName]) == "function" then
		return
	end
	placeholderPart(CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Vector3.new(0.3, radius * 2, radius * 2), color, time, Enum.PartType.Cylinder)
end
function ctx.PlaceholderBeam(fxName: string, from: Vector3, to: Vector3, width: number, time: number)
	if type(Fx[fxName]) == "function" then
		return
	end
	local len = (to - from).Magnitude
	placeholderPart(CFrame.lookAt((from + to) * 0.5, to), Vector3.new(width, 2, len), Color3.fromRGB(110, 220, 255), time)
end

-- Deck ---------------------------------------------------------------------------

function ItemService.DeckOf(kart: Model): { string }
	return CardConfig.ParseDeck(kart:GetAttribute("Deck"))
end

local function onKartSpawned(kart: Model, player: Player?)
	local deck
	if player then
		deck = CardConfig.ParseDeck(player:GetAttribute("Deck"))
	else
		deck = CardConfig.RandomDeck()
	end
	kart:SetAttribute("Deck", table.concat(deck, ","))
end

-- DevMenu (Studio only): deck of 4 card ids
if RunService:IsStudio() then
	Net.SetDeck.On(function(player, list)
		local deck = CardConfig.ParseDeck(table.concat(list, ","))
		local str = table.concat(deck, ",")
		player:SetAttribute("Deck", str)
		local kart = KartService.GetKart(player)
		if kart then
			kart:SetAttribute("Deck", str)
		end
		print("[Card] deck", player.Name, str)
	end)
end

-- Box → card -----------------------------------------------------------------------

function ItemService.CanTake(kart: Model): boolean
	return round.IsLive() and ctx.Alive(kart) and (kart:GetAttribute("Card") or "") == "" and kart:GetAttribute("CardRolling") ~= true
end

function ItemService.Give(kart: Model, forced: string?)
	local deck = ItemService.DeckOf(kart)
	local card = (forced and CardConfig.Cards[forced]) and forced or deck[math.random(1, #deck)]
	kart:SetAttribute("CardRolling", true)
	local owner = ownerOf(kart)
	if owner then
		Net.ItemRoll.Fire(owner, card)
	end
	task.delay(CardConfig.Box.RollTime, function()
		if kart.Parent then
			kart:SetAttribute("CardRolling", false)
			if ctx.Alive(kart) then
				kart:SetAttribute("Card", card)
			end
		end
	end)
end

-- Fire the held card. Used by UseItem (players) and BotService. `claimed` (players): the car the client's lock frame
-- shows (ItemClient/TargetLock). Self-targeting cards (CardTarget.Supports) fire at it when it passes the same rule
-- on the server (CardTarget.Validate), else at CardTarget.Pick — so bots and players use one target rule.
function ItemService.Use(kart: Model, claimed: any?): boolean
	local card = kart:GetAttribute("Card") or ""
	if not (round.IsLive() and ctx.Alive(kart) and Cards[card]) then
		return false
	end
	if kart:GetAttribute("Frozen") == true or kart:GetAttribute("Charging") == true then
		return false
	end
	local t = os.clock()
	if t - (lastUse[kart] or 0) < CardConfig.UseCooldown then
		return false
	end
	lastUse[kart] = t
	local aim: Model? = nil
	local c = kart:FindFirstChild("Chassis") :: BasePart?
	if c and CardTarget.Supports(card) then
		aim = CardTarget.Validate(card, kart, c, claimed) or CardTarget.Pick(card, kart, c)
	end
	kart:SetAttribute("Card", "")
	fx("CardCast", kart, card)
	local ok, err = pcall(Cards[card].Fire, kart, ctx, aim)
	if not ok then
		warn("[Card] fire failed", card, err)
		return false
	end
	print(("[Card] %s used %s%s"):format(kart.Name, card, aim and (" -> " .. aim.Name) or ""))
	ItemService.OnUse:Fire(kart, card)
	return true
end

-- Fire a card without holding it (tests / dev)
function ItemService.ForceFire(kart: Model, card: string): boolean
	kart:SetAttribute("Card", card)
	lastUse[kart] = 0
	return ItemService.Use(kart)
end

function ItemService.Start(roundService)
	round = roundService
	P.Round = roundService
	ctx.Round = roundService
	ctx.Coins = roundService.Coins
	roundService.OnKartSpawned = onKartSpawned
	Boxes.Start(function(kart)
		return round.IsLive() and ctx.Alive(kart)
	end, function(kart)
		KartService.PerkTrigger(kart, "Box")
		if ItemService.CanTake(kart) then
			ItemService.Give(kart)
		end
	end)
	if roundService.OnMapLoaded then -- flow 07.11: map vote loaded a new arena → boxes over its spawn points
		roundService.OnMapLoaded.Event:Connect(Boxes.Reload)
	end
	roundService.BeforeMatch = function()
		P.Clear()
		Boxes.ResetAll()
		table.clear(lastUse)
		table.clear(ItemService.Dangers)
	end
	Net.UseItem.On(function(player, v)
		local kart = KartService.GetKart(player)
		if not kart then
			return
		end
		if v.action == "StartBoost" then
			roundService.TryStartBoost(kart)
		elseif v.action == "Forward" then
			ItemService.Use(kart, v.target) -- target: client lock (validated inside, never trusted)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for i = #ItemService.Dangers, 1, -1 do
			if ItemService.Dangers[i].Until < now then
				table.remove(ItemService.Dangers, i)
			end
		end
	end)
end

-- incoming projectiles aimed at a kart (for bots): balls rolling toward it
function ItemService.Threats(kart: Model): { any }
	local out = {}
	for _, p in P.Active do
		if not p.Dead and p.Part and p.Owner ~= kart and p.Kind == "BowlingBall" then
			table.insert(out, p)
		end
	end
	return out
end

return ItemService
