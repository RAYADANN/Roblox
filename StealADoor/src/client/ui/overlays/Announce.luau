--!nonstrict
-- Announce (ui v1): server-wide banner (Systems.Announcement {kind "Unpack"|"Luck"|"Rebirth", player, pet, rarity,
-- mutation}): a gold-edged dark ribbon at the top with the player name, the pet in its rarity colour (rainbow for
-- Godly / Secret). 4 s each, queued, slides down from the top.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Text = require(ui.components.Text)
local RarityTag = require(ui.components.RarityTag)
local C = require(ui.components.Corner)
local useSignal = require(ui.hooks.useSignal)
local useTween = require(ui.hooks.useTween)
local useLayout = require(ui.hooks.useLayout)

local e = React.createElement

local function line(a)
	if a.kind == "Luck" then
		return ("%s bought x2 LUCK for everyone!"):format(a.player), nil
	elseif a.kind == "Rebirth" then
		return ("%s rebirthed!"):format(a.player), nil
	end
	local p = Bridge.Cfg.Pet.ById[a.pet]
	local name = p and p.Name or a.pet
	if a.mutation and a.mutation ~= "None" then
		name = a.mutation .. " " .. name
	end
	return ("%s unpacked %s!"):format(a.player, name), a.rarity
end

local function Banner(props)
	local layout = useLayout()
	local a, animate = useTween(0)
	React.useEffect(function()
		animate(1, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		local th = task.delay(4, function()
			animate(0, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, nil, 0, props.onDone)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, {})
	local text, rarity = line(props.info)
	local luck = props.info.kind == "Luck"
	return e("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = a:map(function(x)
			return UDim2.new(0.5, 0, 0, (x - 1) * 160 * layout.scale + 60 * layout.scale)
		end),
		Size = UDim2.fromOffset(0, 70),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = if luck then Theme.Button.Green.Bot else Color3.fromRGB(46, 22, 70),
		BackgroundTransparency = 0.05,
	}, {
		Scale = e("UIScale", { Scale = layout.scale }),
		Corner = C.corner(Theme.Radius.L),
		Stroke = C.stroke(Theme.Color.Gold, 4),
		Pad = C.pad(24, 0, 24, 0),
		List = C.list(Enum.FillDirection.Horizontal, 14),
		Label = e(Text, { text = text, textSize = Theme.Size.Big, autoX = true, size = UDim2.fromScale(0, 1), layoutOrder = 1 }),
		Tag = rarity and e(RarityTag, { rarity = rarity, textSize = 26, layoutOrder = 2 }) or nil,
	})
end

local function Announce()
	local queue, setQueue = React.useState({})
	local n = React.useRef(0)
	useSignal(Bridge.Systems.Announcement, function(info)
		n.current += 1
		local item = table.clone(info)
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
	return e(Banner, {
		key = "A" .. cur.id,
		info = cur,
		onDone = function()
			setQueue(function(old)
				local q = table.clone(old)
				table.remove(q, 1)
				return q
			end)
		end,
	})
end

return Announce
