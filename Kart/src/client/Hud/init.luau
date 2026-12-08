--!nonstrict
-- Hud (client, ui-hud 07.11): the imperative API of the combat HUD — kept 1:1 so ItemClient / CombatClient /
-- CameraDirector work unchanged. The HUD itself is React now (src/client/ui/hud/*, mounted by KartUI.client in the
-- one React root); these functions only forward one-shot events through ui/hud/HudBus. Everything that is STATE
-- (timer, ranking, HP, coins, card, KING, death, podium phase) the React HUD reads itself from workspace / kart
-- attributes (Hud/World), as the old HUD did. Old builder modules (Board, Feed, Vitals, CardSlot, Podium):
-- dev/_to_delete/hud_old_0711/. Theme / Ui / Icons / World / Tpl stay (DevMenu, KartShop, item models use them).
-- Public API: Start, Roll(card), Feed(text, data), Flash(text, color?, hold?), HitConfirm(name, out, amount, shield),
-- Hurt(shield), KnockedOut(byName, card), Countdown(n), Spectate(name?), Winner(name, isMe, time), Podium(top, time),
-- Mount(parent, mock) → cleanup (Hoarcekat / preview: the same React HUD on MockData).
local World = require(script.World)
local ui = script.Parent:WaitForChild("ui")
local HudBus = require(ui:WaitForChild("hud"):WaitForChild("HudBus"))

local Hud = {}
Hud.Bus = HudBus

-- the React HUD is mounted by KartUI.client (one root for the whole UI); nothing to build here any more
function Hud.Start() end

-- v1 item roulette (ItemClient): spin through the deck and land on `item` (v2 reads the kart's CardRolling)
function Hud.Roll(item: string)
	HudBus.fire("roll", item, 0.8)
end

-- v2 (coder-combat): Feed(text, data) — data = { Killer?, Victim, Card } for a KO, { Boss } for a new boss (the KING
-- plate reads BossKart itself), nil for system text. A bare table / v1 "A → B (Item)" string also works.
function Hud.Feed(text, data)
	if type(text) == "table" and data == nil then
		text, data = nil, text
	end
	if type(data) == "table" then
		if data.Victim then
			HudBus.fire("feed", data)
		end
		return
	end
	if type(text) == "string" then
		if text:find("→", 1, true) then
			HudBus.fire("feed", text)
		else
			HudBus.fire("text", text)
		end
	end
end

function Hud.Flash(text: string, color: Color3?, hold: number?)
	HudBus.fire("flash", text, color, hold)
end

-- shooter feedback: −N / HIT! / SHIELD!; a KO shows nothing in the centre (Daniil 05.11: feed + coins show it)
function Hud.HitConfirm(_victimName: string, out: boolean, amount: number?, shield: boolean?)
	if out then
		return
	end
	local text = shield and "SHIELD!" or (amount and amount > 0 and ("-" .. amount) or "HIT!")
	local color = shield and Color3.fromRGB(112, 154, 255) or Color3.fromRGB(255, 220, 40)
	HudBus.fire("hit", text, color)
end

function Hud.Hurt(shield: boolean?)
	HudBus.fire("hurt", shield == true)
end

-- v2: I was knocked out by `byName` with `card` (the death screen reads KilledBy itself; kept for the API)
function Hud.KnockedOut(byName: string?, card: string?)
	Hud.LastKiller, Hud.LastCard = byName, card
end

function Hud.Countdown(n: number)
	HudBus.fire("count", n)
end

function Hud.Spectate(name: string?)
	HudBus.spectate = name
	HudBus.fire("spectate", name)
end

-- v1 round winner → centre word (v2 uses the podium)
function Hud.Winner(name: string?, isMe: boolean, _time: number)
	Hud.Flash(isMe and "YOU WIN!" or (name and ("WINNER: " .. name) or "DRAW"), Color3.fromRGB(255, 212, 38), 2.5)
end

-- v2: Podium(top, time) — top = { { Kart, Name, Kills, Coins (paid out), Car }, … } best first (RoundState Podium).
-- Without a call the podium still opens on MatchPhase == "Podium" from kart attributes.
function Hud.Podium(top, _time: number?)
	HudBus.podiumTop = type(top) == "table" and #top > 0 and top or nil
	HudBus.fire("podium")
end

-- Hoarcekat story / preview: the same React HUD (ui/hud/HudRoot) inside `parent`, driven by `mock` (World.Use format,
-- see Hud/World + MockData.hudWorld) instead of the match. mock.feed rows are pushed at once and again when faded.
-- mock.lobby = { badges, level } for the lobby layer. Returns cleanup. One mount at a time (World is module state).
function Hud.Mount(parent: Instance, mock)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local React = require(ReplicatedStorage:WaitForChild("Packages").React)
	local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)
	local HudRoot = require(ui.hud.HudRoot)
	local HudContext = require(ui.hud.HudContext)
	local PlayerDataProvider = require(ui.context.PlayerDataProvider)
	World.Use(mock)
	HudBus.podiumTop, HudBus.spectate = nil, nil
	-- the React UI is laid out for ZIndexBehavior.Sibling (as the game's ScreenGuis); Hoarcekat's widget may be Global
	local lc = parent:FindFirstAncestorWhichIsA("LayerCollector")
	local was = lc and lc.ZIndexBehavior
	if lc then
		lc.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	end
	local holder = Instance.new("Frame")
	holder.Name = "HudMount"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = parent
	local root = ReactRoblox.createRoot(holder)
	root:render(React.createElement(PlayerDataProvider, { initial = mock.playerData }, {
		Ctx = React.createElement(HudContext.Provider, { value = {} }, {
			Hud = React.createElement(HudRoot, { lobby = mock.lobby, revengeOn = mock.revengeOn }),
		}),
	}))
	local alive = true
	task.spawn(function()
		task.wait(0.3)
		while alive do
			for i = #(mock.feed or {}), 1, -1 do
				HudBus.fire("feed", mock.feed[i])
			end
			task.wait(6.5)
		end
	end)
	return function()
		alive = false
		root:unmount()
		holder:Destroy()
		World.Use(nil)
		if lc and was then
			lc.ZIndexBehavior = was
		end
	end
end

return Hud
