--!nonstrict
-- PlayButton (play-menu 11.11): lobby bottom-centre PLAY! (green, the ONE shine of the lobby, = ui-v2 PLAY / Kart PLAY)
-- → opens the PLAY window (map + start zone). While starting it reads «LOADING...». Right-middle of the screen stays
-- free (quests list). Props: phase.
-- bugfix-autorun (11.11): QUICK PLAY убрана по решению Daniil (бесполезная); RunClient.QuickPlay остаётся в API.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local WindowStore = require(ui.WindowStore)
local useAppear = require(ui.hooks.useAppear)
local useDataReady = require(ui.hooks.useDataReady)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)

local e = React.createElement
local H = Theme.Hud
local PLAY = Vector2.new(320, 110)

local function usePop(index: number)
	local a = useAppear(index, { stagger = 0.05, base = 0.05 })
	return a:map(function(v)
		return math.max(0.01, v)
	end)
end

local function PlayButton(props)
	local ready = useDataReady() -- loading-dataready: profile not loaded yet → «LOADING...», no press
	local busy = props.phase == "Starting" or not ready
	local pop = usePop(8)
	return e("Frame", {
		Name = "Play",
		Size = UDim2.fromOffset(PLAY.X, PLAY.Y + 40),
		Position = UDim2.new(0.5, 0, 1, -26),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	}, {
		Button = e(Plate, {
			name = "PlayButton",
			size = UDim2.fromOffset(PLAY.X, PLAY.Y),
			position = UDim2.fromOffset(PLAY.X / 2, PLAY.Y / 2),
			anchor = Vector2.new(0.5, 0.5),
			fill = H.Green.fill,
			edge = H.Green.edge,
			thickness = 4,
			corner = 24,
			dots = 140,
			shine = not busy,
			scale = pop,
			onActivated = function()
				if props.phase == "Lobby" and ready then
					WindowStore.open("Play")
				end
			end,
		}, {
			Label = e(StrokeText, { text = busy and "LOADING..." or "PLAY!", textSize = busy and 42 or 66, thickness = 4, stroke = H.Green.text, zIndex = 4 }),
		}),
		Hint = e(StrokeText, {
			text = "choose map & start zone",
			textSize = 26,
			thickness = 2.5,
			size = UDim2.fromOffset(PLAY.X, 30),
			position = UDim2.fromOffset(0, PLAY.Y + 6),
		}),
	})
end

return PlayButton
