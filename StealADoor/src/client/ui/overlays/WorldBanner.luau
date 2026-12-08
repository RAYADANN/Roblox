--!nonstrict
-- WorldBanner (ui v1): the world name billboard on entering a door (GDD §4.1) — huge name in the world colour with a
-- light sweep, a short line under it («Grab the lootbox and run back!» / «Spectating»). First visit: after the
-- cutscene (CutsceneEnded; 12 s safety timeout); later visits: at once. 2.6 s, pop in / fade out.
-- Replaces the core fallback banner (Bridge.TakeOverRunUi → Run.BuiltinBanner = false).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Text = require(ui.components.Text)
local useSignal = require(ui.hooks.useSignal)
local useSpring = require(ui.hooks.useSpring)
local useLayout = require(ui.hooks.useLayout)

local e = React.createElement

local function WorldBanner(props)
	local layout = useLayout()
	local cur, setCur = React.useState(props.initial)
	local pop, go, jump = useSpring(if props.initial then 1 else 0)
	local pending = React.useRef(nil)
	local stamp = React.useRef(0)

	local function show(info)
		stamp.current += 1
		local my = stamp.current
		setCur(info)
		jump(0)
		go(1, { frequency = 2.8, dampingRatio = 0.5 })
		task.delay(2.6, function()
			if stamp.current == my then
				go(0, { frequency = 5, dampingRatio = 1 })
				task.wait(0.3)
				if stamp.current == my then
					setCur(nil)
				end
			end
		end)
	end

	useSignal(Bridge.Run.WorldEntered, function(world, firstTime, spectating)
		local info = { world = world, spectating = spectating }
		if firstTime then
			pending.current = info
			task.delay(12, function()
				if pending.current == info then
					pending.current = nil
					show(info)
				end
			end)
		else
			show(info)
		end
	end)
	useSignal(Bridge.Run.CutsceneEnded, function()
		local info = pending.current
		if info then
			pending.current = nil
			show(info)
		end
	end)

	if not cur then
		return nil
	end
	local w = Bridge.Cfg.World.ById[cur.world]
	local color = w and w.Color or Theme.Color.Gold
	return e("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(1100, 190),
	}, {
		Scale = e("UIScale", {
			Scale = pop:map(function(x)
				return math.max(0, x) * layout.scale
			end),
		}),
		Name = e(Text, {
			text = Bridge.Run.WorldName(cur.world),
			textSize = 110,
			color = Color3.new(1, 1, 1),
			gradient = ColorSequence.new(Theme.Lighten(color, 0.55), color),
			gradientRotation = 90,
			thickness = 8,
			size = UDim2.new(1, 0, 0, 124),
		}),
		Sub = e(Text, {
			text = if cur.spectating then "Spectating - enjoy the show!" else "Grab the lootbox and run back!",
			textSize = Theme.Size.Big + 4,
			size = UDim2.new(1, 0, 0, 46),
			position = UDim2.fromOffset(0, 128),
		}),
	})
end

return WorldBanner
