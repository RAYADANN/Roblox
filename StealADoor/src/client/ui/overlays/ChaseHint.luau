--!nonstrict
-- ChaseHint (ui v1): the chase in a world (Run signals; refs StealAnEgg_run_volcano, BreakStealEgg_run_guardian):
--   LootboxGrabbed → big pulsing red «RUN!» at the top + red screen-edge vignette (pulses) until Safe / Caught / out;
--   Safe   → green «SAFE!» pop (1.6 s), vignette gone — «walk into the portal»;
--   Caught → red «CAUGHT!» + «Try again!» (1.6 s);
--   RunDone → gold «Lootbox secured!» (2 s).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Text = require(ui.components.Text)
local useSignal = require(ui.hooks.useSignal)
local useSpring = require(ui.hooks.useSpring)
local useWave = require(ui.hooks.useWave)
local useLayout = require(ui.hooks.useLayout)

local e = React.createElement

local HINTS = {
	Run = { text = "RUN!", sub = "Get back to the SAFE ZONE!", color = Color3.fromRGB(255, 60, 60) },
	Safe = { text = "SAFE!", sub = "Walk into the portal", color = Color3.fromRGB(110, 255, 130) },
	Caught = { text = "CAUGHT!", sub = "Try again!", color = Color3.fromRGB(255, 90, 70) },
	Done = { text = "Lootbox secured!", sub = "It's unpacking on your base", color = Color3.fromRGB(255, 214, 60) },
}

local function Vignette(props)
	local t = useWave(true)
	local function edge(rot: number, pos: UDim2, size: UDim2)
		return e("Frame", {
			Position = pos,
			Size = size,
			BackgroundColor3 = Color3.fromRGB(255, 20, 20),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, {
			G = e("UIGradient", {
				Rotation = rot,
				Transparency = t:map(function(x)
					local k = 0.35 + 0.15 * math.sin(x * 7)
					return NumberSequence.new({ NumberSequenceKeypoint.new(0, k), NumberSequenceKeypoint.new(1, 1) })
				end),
			}),
		})
	end
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = props.on }, {
		Top = edge(90, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.18)),
		Bottom = edge(-90, UDim2.fromScale(0, 0.82), UDim2.fromScale(1, 0.18)),
		Left = edge(0, UDim2.fromScale(0, 0), UDim2.fromScale(0.12, 1)),
		Right = edge(180, UDim2.fromScale(0.88, 0), UDim2.fromScale(0.12, 1)),
	})
end

local function ChaseHint(props)
	local layout = useLayout()
	local hint, setHint = React.useState(props.initial)
	local pop, go, jump = useSpring(if props.initial then 1 else 0)
	local t = useWave(hint == "Run")
	local stamp = React.useRef(0)

	local function show(id: string?, hold: number?)
		stamp.current += 1
		local my = stamp.current
		setHint(id)
		if id then
			jump(0.3)
			go(1, { frequency = 3.2, dampingRatio = 0.4 })
		end
		if hold then
			task.delay(hold, function()
				if stamp.current == my then
					setHint(nil)
				end
			end)
		end
	end

	useSignal(Bridge.Run.LootboxGrabbed, function()
		show("Run")
	end)
	useSignal(Bridge.Run.Safe, function()
		show("Safe", 1.6)
	end)
	useSignal(Bridge.Run.Caught, function()
		show("Caught", 1.6)
	end)
	useSignal(Bridge.Run.RunDone, function()
		show("Done", 2)
	end)
	useSignal(Bridge.Run.WorldLeft, function(_, done)
		if not done then
			show(nil)
		end
	end)

	local h = hint and HINTS[hint]
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		Vignette = e(Vignette, { on = hint == "Run" }),
		Hint = h and e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.1, 0),
			Size = UDim2.fromOffset(900, 170),
			ZIndex = 2,
		}, {
			Scale = e("UIScale", {
				Scale = React.joinBindings({ pop, t }):map(function(v)
					local beat = if hint == "Run" then 1 + 0.06 * math.max(0, math.sin(v[2] * 8)) else 1
					return math.max(0, v[1]) * layout.scale * beat
				end),
			}),
			Main = e(Text, {
				text = h.text,
				textSize = 104,
				color = h.color,
				thickness = 7,
				size = UDim2.new(1, 0, 0, 116),
				zIndex = 3,
			}),
			Sub = e(Text, {
				text = h.sub,
				textSize = Theme.Size.Big + 4,
				size = UDim2.new(1, 0, 0, 44),
				position = UDim2.fromOffset(0, 118),
				zIndex = 3,
			}),
		}) or nil,
	})
end

return ChaseHint
