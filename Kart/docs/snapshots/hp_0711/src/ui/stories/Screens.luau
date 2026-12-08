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
-- MockData.player — EQUIP changes the mock copy only. Pattern for every React window story: mount.window(id, args).
function Screens.Inventory(tab: string?)
	return mount.window("Inventory", { tab = tab }, MockData.player)
end

-- React HUD story (ui-hud 07.11): the game's HudRoot (lobby / combat HUD / death layers) on MockData through
-- mount.screen — no game, no network. World.Use(mock) feeds Hud/World; the mock feed rows are pushed again when
-- they have faded; tick(world, me) runs every frame (card cycling, death countdown loop).
local function hudStory(world, tick)
	local ui = mount.client():WaitForChild("ui")
	local React = require(game:GetService("ReplicatedStorage"):WaitForChild("Packages").React)
	local World = require(mount.client():WaitForChild("Hud"):WaitForChild("World"))
	local HudRoot = require(ui:WaitForChild("hud"):WaitForChild("HudRoot"))
	local HudContext = require(ui.hud:WaitForChild("HudContext"))
	local HudBus = require(ui.hud:WaitForChild("HudBus"))
	local PlayerDataProvider = require(ui.context:WaitForChild("PlayerDataProvider"))
	local element = React.createElement(PlayerDataProvider, { initial = world.playerData }, {
		Ctx = React.createElement(HudContext.Provider, { value = {} }, {
			Hud = React.createElement(HudRoot, { lobby = world.lobby }),
		}),
	})
	local inner = mount.screen(element)
	return function(target: Instance)
		local lc = target:FindFirstAncestorWhichIsA("LayerCollector")
		local was = lc and lc.ZIndexBehavior
		if lc then
			lc.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		end
		World.Use(world)
		HudBus.podiumTop, HudBus.spectate = nil, nil
		local stop = inner(target)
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
			stop()
			World.Use(nil)
			for _, k in world.karts do
				k:Destroy()
			end
			if lc and was then
				lc.ZIndexBehavior = was
			end
		end
	end
end

-- Lobby (React): lobby tiles / offers / bucks / level / PLAY + timer, portraits, feed of the combat HUD layer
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

-- HP bar looks (ui-hud2 07.11, Daniil picks; default = HudStyle.HpVariant): variant "A" | "B" | "C" = one bar big in
-- the centre, nil = all three stacked with labels. HP loops: hits of 15–30 (white tail), heal, shield, invulnerable.
function Screens.Hp(variant: string?)
	local ui = mount.client():WaitForChild("ui")
	local React = require(game:GetService("ReplicatedStorage"):WaitForChild("Packages").React)
	local HpBar = require(ui:WaitForChild("hud"):WaitForChild("HpBar"))
	local StrokeText = require(ui:WaitForChild("components"):WaitForChild("StrokeText"))
	local e = React.createElement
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
		local kids = {
			Bg = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(96, 128, 150), ZIndex = 0 }, {
				G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(150, 200, 230), Color3.fromRGB(70, 90, 70)) }),
			}),
		}
		local list = variant and { variant } or { "A", "B", "C" }
		for n, v in list do
			local y = variant and 0.6 or (0.2 + (n - 1) * 0.3)
			kids["L" .. v] = e(StrokeText, {
				text = "HP_" .. v .. ({ A = "  Segments", B = "  Badge", C = "  Chunks" })[v],
				textSize = 26,
				size = UDim2.fromOffset(400, 34),
				position = UDim2.new(0.5, 0, y, -70),
				anchor = Vector2.new(0.5, 1),
			})
			kids["H" .. v] = e(HpBar, {
				variant = v,
				hp = st[1],
				maxHp = 100,
				shield = st[2],
				invul = st[3],
				level = st[4],
				position = UDim2.fromScale(0.5, y),
			})
		end
		return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
			Scale = e("UIScale", { Scale = variant and 1.4 or 1 }),
			Holder = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, kids),
		})
	end
	return mount.screen(e(Demo))
end

return Screens
