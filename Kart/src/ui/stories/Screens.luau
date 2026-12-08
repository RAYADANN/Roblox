--!nonstrict
-- Screens (ui 05.11, ui-hud 07.11): story factories — each *.story file is one line `return Screens.X(...)`. They only
-- SHOW the existing screens: React windows / HUD through mount.window / mount.screen (the game's own components),
-- the old KartShop / RespawnFx templates through their view modules.
-- Mock values: ReplicatedStorage.UI.MockData. No game, no players, no network, no purchases.
local RunService = game:GetService("RunService")

local mount = require(script.Parent.mount)
local MockData = require(script.Parent.Parent.MockData)

local Screens = {}

local function view(name: string)
	return require(mount.client():WaitForChild(name))
end

-- KartShop: the whole window opened on `section` (VIP = «Game Passes» / Bundles / Cases / Bucks; nil = first tab = Game Passes), live FX
function Screens.Shop(section: string?)
	return mount.instance("KartShop", function(holder, target)
		holder.Visible = false
		local shop = view("KartShopView").Mount(holder, {
			viewport = function()
				return target.AbsoluteSize
			end,
			viewportChanged = target:GetPropertyChangedSignal("AbsoluteSize"),
		})
		shop.open(section)
		return shop.destroy
	end)
end

-- Inventory (React, ui-react 07.11): the window opened on `tab` (Karts / Skills / KillFx; nil = Karts) with
-- MockData.player — EQUIP changes the mock copy only. The KartInventory*.story files call mount.window
-- themselves: this factory used to clone StarterGui.KartInventory, and a story session keeps that old
-- closure until the story module is a new instance. Do not send inventory back through mount.instance.
function Screens.Inventory(tab: string?)
	return mount.window("Inventory", if tab then { tab = tab } else nil, MockData.player)
end

function Screens.BucksShop(tab: string?)
	return mount.window("BucksShop", { tab = tab }, MockData.player)
end

function Screens.Settings()
	return mount.window("Settings", nil, MockData.player)
end

function Screens.Rewards(playtime)
	return mount.window("Rewards", { playtime = playtime }, MockData.player)
end

function Screens.DailyRewards(daily)
	return mount.window("DailyRewards", { daily = daily }, MockData.player)
end

-- React HUD story. Same wiring as the game (KartUI.client): HudContext.openShop opens the cloned
-- KartShop, and App listens to WindowStore so Inventory / Settings / Rewards render above the HUD.
-- The window frame stays Active = false so it does not eat tile clicks while nothing is open; the
-- window's own dim button takes clicks once it mounts. CombatHud lobby, death, and Screens.Lobby
-- all go through here. tick(world, me) still runs every frame when the caller passes one.
local function hudStory(world, tick)
	local ui = mount.client():WaitForChild("ui")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local React = require(ReplicatedStorage:WaitForChild("Packages").React)
	local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)
	local App = require(ui:WaitForChild("App"))
	local WindowStore = require(ui:WaitForChild("WindowStore"))
	local World = require(mount.client():WaitForChild("Hud"):WaitForChild("World"))
	local HudRoot = require(ui:WaitForChild("hud"):WaitForChild("HudRoot"))
	local HudContext = require(ui.hud:WaitForChild("HudContext"))
	local HudBus = require(ui.hud:WaitForChild("HudBus"))
	local PlayerDataProvider = require(ui.context:WaitForChild("PlayerDataProvider"))

	return function(target: Instance)
		local lc = target:FindFirstAncestorWhichIsA("LayerCollector")
		local was = lc and lc.ZIndexBehavior
		if lc then
			lc.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		end

		local host = Instance.new("Frame")
		host.Name = "StoryHost"
		host.Size = UDim2.fromScale(1, 1)
		host.BackgroundTransparency = 1
		host.Active = false
		host.Parent = target

		local reactHost = Instance.new("Frame")
		reactHost.Name = "React"
		reactHost.Size = UDim2.fromScale(1, 1)
		reactHost.BackgroundTransparency = 1
		reactHost.Active = false
		reactHost.ZIndex = 1
		reactHost.Parent = host

		local shopHolder = mount.clone("KartShop", host)
		shopHolder.Visible = false
		shopHolder.ZIndex = 40
		local shop = view("KartShopView").Mount(shopHolder, {
			viewport = function()
				return host.AbsoluteSize
			end,
			viewportChanged = host:GetPropertyChangedSignal("AbsoluteSize"),
		})

		local function openShop(section: string?)
			WindowStore.close()
			shop.open(section)
		end

		World.Use(world)
		WindowStore.close()
		HudBus.podiumTop, HudBus.spectate = nil, nil

		local element = React.createElement(PlayerDataProvider, { initial = world.playerData }, {
			Hud = React.createElement(HudContext.Provider, {
				value = { openShop = openShop, closeShop = shop.close },
			}, {
				Root = React.createElement(HudRoot, { lobby = world.lobby }),
			}),
			-- above the HUD layers (their ZIndex is the display order, 4–6)
			Windows = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Active = false,
				ZIndex = 30,
			}, {
				App = React.createElement(App, {
					openLegacy = function(name: string, section: string?)
						if name == "KartShop" then
							openShop(section)
						end
					end,
				}),
			}),
		})
		local root = ReactRoblox.createRoot(reactHost)
		root:render(element)

		local hideShop = WindowStore.changed:Connect(function(id)
			if id then
				shop.close()
			end
		end)

		local me
		for _, k in world.karts do
			if k.Name == world.me then
				me = k
			end
		end
		local alive = true
		task.spawn(function()
			task.wait(0.3)
			while alive do
				for i = #(world.feed or {}), 1, -1 do
					HudBus.fire("feed", world.feed[i])
				end
				task.wait(6.5)
			end
		end)
		local conn = tick and RunService.Heartbeat:Connect(function()
			tick(world, me)
		end)
		return function()
			alive = false
			if conn then
				conn:Disconnect()
			end
			hideShop:Disconnect()
			shop.destroy()
			root:unmount()
			host:Destroy()
			World.Use(nil)
			WindowStore.close()
			for _, k in world.karts do
				k:Destroy()
			end
			if lc and was then
				lc.ZIndexBehavior = was
			end
		end
	end
end

-- Lobby you can actually use in Hoarcekat: same shell as hudStory (CombatHud lobby included).
-- Inventory / Settings / Rewards / Bucks are the React windows. Shop and the offers open KartShop.
function Screens.Lobby()
	return hudStory(MockData.hudWorld("lobby", workspace:GetServerTimeNow()))
end

-- Death (React): state = MockData.death.<countdown | ready | noRevenge>; the countdown loops (from → 0, 1 s bright)
function Screens.Death(state)
	local world = MockData.hudWorld("death", workspace:GetServerTimeNow(), state)
	local from = state.countdownFrom
	return hudStory(world, function(_, me)
		if from > 0 and me then
			local left = (me:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow()
			if left < -1 then
				me:SetAttribute("RespawnAt", workspace:GetServerTimeNow() + from)
			end
		end
	end)
end

-- KartRespawnFx: the Tiles curtain (Mode = "Tiles") on a loop: close → hold → open → pause
function Screens.RespawnFx()
	return mount.instance("KartRespawnFx", function(holder)
		local Tiles = view("RespawnTiles")
		local DEFAULTS = { CloseTime = 0.22, HoldTime = 0.08, OpenTime = 0.32, Wave = 0.55, Rows = 8, Overshoot = 1.6, SpinDeg = 90, RingTime = 0.38, RingMaxSize = 1.5, FlashAlpha = 0.55, FlashTime = 0.12 }
		local function attr(k)
			local x = holder:GetAttribute(k)
			if x == nil then
				return DEFAULTS[k]
			end
			return x
		end
		local curtain = holder:FindFirstChild("Curtain")
		local tileTpl = curtain and curtain:FindFirstChild("Tile_Template")
		assert(curtain and tileTpl, "[stories] StarterGui.KartRespawnFx needs Curtain.Tile_Template")
		local ring = holder:FindFirstChild("Ring")
		local ringStroke = ring and ring:FindFirstChildWhichIsA("UIStroke")
		local flash = holder:FindFirstChild("Flash")
		tileTpl.Visible = false
		if ring then
			ring.Visible = false
		end
		if flash then
			flash.Visible = false
		end
		curtain.Visible = true
		local tiles = {}
		local built = Vector2.zero
		local HOLD_SHOW, PAUSE = 0.6, 0.9 -- story only: keep it closed a bit longer so the closed curtain is visible
		local state, t0 = "closing", os.clock()
		local conn = RunService.Heartbeat:Connect(function()
			local size = holder.AbsoluteSize
			if size ~= built and size.X > 0 then
				Tiles.Build(curtain, tileTpl, size, math.max(2, math.floor(attr("Rows"))), tiles)
				built = size
			end
			local t = os.clock() - t0
			if state == "closing" then
				if Tiles.DrawClose(tiles, t, attr) then
					state, t0 = "closed", os.clock()
				end
			elseif state == "closed" then
				if t >= attr("HoldTime") + HOLD_SHOW then
					if ring then
						ring.Size = UDim2.fromOffset(0, 0)
					end
					state, t0 = "opening", os.clock()
				end
			elseif state == "opening" then
				if Tiles.DrawOpen(tiles, t, attr, ring, ringStroke, flash, size.Y) then
					state, t0 = "pause", os.clock()
				end
			elseif t >= PAUSE then
				state, t0 = "closing", os.clock()
			end
		end)
		return function()
			conn:Disconnect()
		end
	end)
end

-- combat HUD (React): variant "match" | "lobby" | "podium"; cycleCards = the card slot steps through rarities every 2 s
function Screens.Hud(variant: string, cycleCards: boolean?)
	local world = MockData.hudWorld(variant, workspace:GetServerTimeNow())
	local i, t0 = 0, -math.huge
	return hudStory(world, cycleCards and function(_, me)
		if me and os.clock() - t0 >= 2 then
			t0 = os.clock()
			i = i % #MockData.cardsByRarity + 1
			me:SetAttribute("Card", MockData.cardsByRarity[i].card)
		end
	end or nil)
end

-- HP bar (ui-hp 07.11, RIVALS-style, docs/reports/ui_hpbar.md). mode nil = the live bar at the bottom centre over a
-- scene-like backdrop, HP loops: hits of 15–30 (light tail), shield, low HP (pulse + red edges), invulnerable, heal.
-- mode "states" = three still bars for the report: full / just hit (tail frozen) / low.
function Screens.Hp(mode: string?)
	local ui = mount.client():WaitForChild("ui")
	local React = require(game:GetService("ReplicatedStorage"):WaitForChild("Packages").React)
	local HpBar = require(ui:WaitForChild("hud"):WaitForChild("HpBar"))
	local StrokeText = require(ui:WaitForChild("components"):WaitForChild("StrokeText"))
	local e = React.createElement
	local function backdrop()
		return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(96, 128, 150), ZIndex = -1 }, {
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(150, 200, 230), Color3.fromRGB(70, 90, 70)) }),
		})
	end
	if mode == "states" then
		local ROWS = { { "FULL", 100, nil, 1 }, { "HIT  100 → 62", 62, 0.86, 2 }, { "LOW", 18, nil, 3 } }
		local kids = { Bg = backdrop() }
		for n, r in ROWS do
			local y = 0.3 + (n - 1) * 0.25
			kids["L" .. n] = e(StrokeText, {
				text = r[1],
				textSize = 24,
				size = UDim2.fromOffset(400, 30),
				position = UDim2.new(0.5, 0, y, -44),
				anchor = Vector2.new(0.5, 1),
			})
			kids["H" .. n] = e(HpBar, { hp = r[2], maxHp = 100, previewLag = r[3], level = r[4], position = UDim2.fromScale(0.5, y) })
		end
		return mount.screen(e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, kids))
	end
	local SEQ = { -- hp, shield, invul, level
		{ 100, false, false, 1 }, { 78, false, false, 1 }, { 52, false, false, 2 }, { 52, true, false, 2 },
		{ 30, false, false, 2 }, { 12, false, true, 3 }, { 100, false, false, 3 },
	}
	local function Demo()
		local i, setI = React.useState(1)
		React.useEffect(function()
			local alive = true
			task.spawn(function()
				while alive do
					task.wait(1.3)
					if alive then
						setI(function(n)
							return n % #SEQ + 1
						end)
					end
				end
			end)
			return function()
				alive = false
			end
		end, {})
		local st = SEQ[i]
		return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
			Bg = backdrop(),
			Hp = e(HpBar, { hp = st[1], maxHp = 100, shield = st[2], invul = st[3], level = st[4] }),
		})
	end
	return mount.screen(e(Demo))
end

return Screens
