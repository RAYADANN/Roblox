--!nonstrict
-- Screens (ui 05.11): story factories — each *.story file is one line `return Screens.X(...)`. They only SHOW the
-- existing screens: StarterGui templates through the game's own view modules, the combat HUD through Hud.Mount.
-- Mock values: ReplicatedStorage.UI.MockData. No game, no players, no network, no purchases.
local RunService = game:GetService("RunService")

local mount = require(script.Parent.mount)
local MockData = require(script.Parent.Parent.MockData)
local UiTheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UiTheme"))

local Screens = {}

local function view(name: string)
	return require(mount.client():WaitForChild(name))
end

-- KartShop: the whole window opened on `section` (VIP = «Game Passes» / Bundles / Cases / Coins; nil = first tab = Game Passes), live FX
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

-- KartInventory: the whole window opened on `section` (Karts / Skills / KillFx; nil = first tab), mock state, live FX
function Screens.Inventory(section: string?)
	return mount.instance("KartInventory", function(holder, target)
		holder.Visible = false
		local V = view("KartInventoryView")
		local inv = V.Mount(holder, {
			getState = V.MockState,
			viewport = function()
				return target.AbsoluteSize
			end,
			viewportChanged = target:GetPropertyChangedSignal("AbsoluteSize"),
		})
		inv.open(section)
		return inv.destroy
	end)
end

-- KartLobby + the combat HUD in lobby mode on top (timer / portraits / feed come from it, as in the game)
function Screens.Lobby()
	return mount.instance("KartLobby", function(holder)
		local V = view("KartLobbyView")
		local v = V.Bind(holder)
		V.HideMatchCopies(v)
		local inv = v.menu:FindFirstChild("Inventory") -- as in KartLobby.client (ui-fix 06.11): dots like the shop
		local undots = UiTheme.FitDots(holder, function(o)
			return inv ~= nil and o:IsDescendantOf(inv)
		end)
		local d = MockData.lobby
		V.SetCoins(v, d.coins)
		V.SetLevel(v, d.level, d.xp, d.xpNeed)
		for item, text in d.badges do
			V.SetBadge(v, item, text)
		end
		local conn = RunService.Heartbeat:Connect(function()
			V.Bob(v, os.clock())
		end)
		local hudDone = require(mount.client():WaitForChild("Hud")).Mount(holder, MockData.hudWorld("lobby", workspace:GetServerTimeNow()))
		return function()
			conn:Disconnect()
			undots()
			hudDone()
		end
	end)
end

-- KartDeath: state = MockData.death.<countdown | ready | noRevenge>
function Screens.Death(state)
	return mount.instance("KartDeath", function(holder)
		local V = view("KartDeathView")
		local v = V.Bind(holder)
		local undots = UiTheme.FitDots(holder) -- as in KartDeath.client (ui-fix 06.11)
		V.Hover(v.respawn)
		V.Hover(v.revenge)
		v.row.Visible = true
		v.revenge.Visible = state.revenge
		local from = state.countdownFrom
		local t0 = os.clock()
		V.SetCountdown(v, from)
		local conn = RunService.Heartbeat:Connect(function()
			if from > 0 then
				-- countdown loops: from → 0, 1 s bright RESPAWN, again
				local t = (os.clock() - t0) % (from + 1)
				V.SetCountdown(v, from - t)
			end
		end)
		return function()
			conn:Disconnect()
			undots()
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

-- combat HUD (built by code): variant "match" | "lobby" | "podium"; cycleCards = card slot steps through rarities
function Screens.Hud(variant: string, cycleCards: boolean?)
	return function(target: Instance)
		local world = MockData.hudWorld(variant, workspace:GetServerTimeNow())
		local done = require(mount.client():WaitForChild("Hud")).Mount(target, world)
		local conn
		if cycleCards then
			local me
			for _, k in world.karts do
				if k.Name == world.me then
					me = k
				end
			end
			local i, t0 = 0, -math.huge
			conn = RunService.Heartbeat:Connect(function()
				if os.clock() - t0 >= 2 then
					t0 = os.clock()
					i = i % #MockData.cardsByRarity + 1
					me:SetAttribute("Card", MockData.cardsByRarity[i].card)
				end
			end)
		end
		return function()
			if conn then
				conn:Disconnect()
			end
			done()
			for _, k in world.karts do
				k:Destroy()
			end
		end
	end
end

return Screens
