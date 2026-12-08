--!nonstrict
-- UnpackPopup (ui v1): the «You got X!» wow-frame of a lootbox unpack (Systems.Unpacked {base, slot, pet, rarity,
-- mutation, world}; references: BGSI hatch, Spider Arm gift box). Big pet name in the rarity colour (rainbow for
-- Godly / Secret), rarity + mutation tags, income. Flipper springs: the card pops 0 → 1 with overshoot and a small
-- wobble; rays spin behind for Rare+ (more rays and a darker dim the rarer it is — strength = value). Stays 3.2 s
-- (Legendary+ 4.5 s), tap anywhere = close; several unpacks queue up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Text = require(ui.components.Text)
local Icon = require(ui.components.Icon)
local RarityTag = require(ui.components.RarityTag)
local Rays = require(ui.components.Rays)
local C = require(ui.components.Corner)
local useSignal = require(ui.hooks.useSignal)
local useSpring = require(ui.hooks.useSpring)
local useWave = require(ui.hooks.useWave)
local useLayout = require(ui.hooks.useLayout)

local e = React.createElement

local function tier(rarity: string): number
	return Bridge.Cfg.Rarity.Order(rarity) -- 1..8
end

local function Popup(props)
	local u = props.info
	local layout = useLayout()
	local pop, go, jump = useSpring(0)
	local wob, goW, jumpW = useSpring(0)
	local t = useWave(true)
	local rank = tier(u.rarity)
	local long = rank >= 5

	React.useEffect(function()
		jump(0)
		go(1, { frequency = 2.6, dampingRatio = 0.42 })
		jumpW(if rank >= 3 then 14 else 6)
		goW(0, { frequency = 2, dampingRatio = 0.25 })
		local th = task.delay(if long then 4.5 else 3.2, function()
			go(0, { frequency = 5, dampingRatio = 1 })
			task.wait(0.25)
			props.onDone()
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, {})

	local p = Bridge.Cfg.Pet.ById[u.pet]
	local name = p and p.Name or u.pet
	local color = Theme.RarityColor(u.rarity)
	local rainbow = Theme.IsRainbow(u.rarity) or u.mutation == "Rainbow"
	local inc = p and Bridge.Cfg.Pet.Income(u.pet, 1, u.mutation) or 0

	return e("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Color.Dim,
		BackgroundTransparency = pop:map(function(x)
			return 1 - math.clamp(x, 0, 1) * (0.25 + 0.06 * rank)
		end),
		ZIndex = 1,
		[React.Event.Activated] = function()
			go(0, { frequency = 6, dampingRatio = 1 })
			task.delay(0.2, props.onDone)
		end,
	}, {
		Center = e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.47),
			Size = UDim2.fromOffset(900, 560),
			Rotation = wob,
			ZIndex = 2,
		}, {
			Scale = e("UIScale", {
				Scale = pop:map(function(x)
					return math.max(0, x) * layout.scale
				end),
			}),
			Rays = rank >= 3 and e(Rays, {
				color = if rainbow then Color3.fromRGB(255, 255, 220) else Theme.Lighten(color, 0.3),
				size = 640 + rank * 30,
				count = 8 + rank * 2,
				speed = 12 + rank * 4,
				transparency = 0.25,
				zIndex = 2,
			}) or nil,
			YouGot = e(Text, {
				text = "You got",
				textSize = Theme.Size.Title,
				size = UDim2.new(1, 0, 0, 50),
				position = UDim2.fromOffset(0, 30),
				thickness = 4,
				zIndex = 5,
			}),
			Icon = e(Icon, {
				id = "Pet",
				size = UDim2.fromOffset(170, 170),
				position = UDim2.fromScale(0.5, 0.42),
				anchor = Vector2.new(0.5, 0.5),
				rotation = nil,
				zIndex = 4,
			}),
			Name = e(Text, {
				text = name .. "!",
				textSize = 86,
				size = UDim2.new(1, 0, 0, 100),
				position = UDim2.new(0, 0, 0.62, 0),
				color = if rainbow then Color3.new(1, 1, 1) else color,
				gradient = if rainbow then Theme.Rainbow else nil,
				gradientOffset = if rainbow
					then t:map(function(x)
						return Vector2.new(math.sin(x * 1.8) * 0.35, 0)
					end)
					else nil,
				thickness = 6,
				zIndex = 5,
			}),
			Tags = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 44),
				Position = UDim2.new(0, 0, 0.62, 108),
				ZIndex = 5,
			}, {
				List = C.list(Enum.FillDirection.Horizontal, 12),
				Mut = if u.mutation ~= "None" then e(RarityTag, { rarity = u.mutation, mutation = true, textSize = 26, layoutOrder = 1, zIndex = 6 }) else nil,
				Rarity = e(RarityTag, { rarity = u.rarity, textSize = 26, layoutOrder = 2, zIndex = 6 }),
				Inc = e(Text, {
					text = Format.PerSec(inc),
					textSize = Theme.Size.Big + 4,
					color = Theme.Color.Cash,
					stroke = Theme.Color.CashStroke,
					autoX = true,
					size = UDim2.fromScale(0, 1),
					layoutOrder = 3,
					zIndex = 6,
				}),
			}),
		}),
	})
end

local function UnpackPopup()
	local queue, setQueue = React.useState({})
	local n = React.useRef(0)
	useSignal(Bridge.Systems.Unpacked, function(u)
		n.current += 1
		local item = table.clone(u)
		item.id = n.current
		setQueue(function(old)
			local q = table.clone(old)
			table.insert(q, item)
			return q
		end)
	end)
	local cur = queue[1]
	if not cur then
		return nil
	end
	return e(Popup, {
		key = "U" .. cur.id,
		info = cur,
		onDone = function()
			setQueue(function(old)
				local q = table.clone(old)
				if q[1] and q[1].id == cur.id then
					table.remove(q, 1)
				end
				return q
			end)
		end,
	})
end

return UnpackPopup
