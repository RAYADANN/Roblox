--!nonstrict
-- Rebirth (ui v1): «before → after» popup of +1 Spider Arm (docs/references/ui/SpiderArm_rebirth_popup.png).
-- Rows: Cash multiplier, protection seconds, rebirth number. Requirements: Cash + N pets of a rarity (from regular
-- drops — exclusives / lootboxes never count). Big green «Rebirth!» when ready (server picks the cheapest pets:
-- Systems.Rebirth()), gray with what is missing otherwise; MAX at the last level.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Window = require(ui.components.Window)
local Button = require(ui.components.Button)
local Text = require(ui.components.Text)
local Panel = require(ui.components.Panel)
local BeforeAfter = require(ui.components.BeforeAfter)
local RarityTag = require(ui.components.RarityTag)
local C = require(ui.components.Corner)
local useData = require(ui.hooks.useData)

local e = React.createElement

local function countPets(rarity: string): number
	local n = 0
	for _, it in Bridge.MyItems() do
		if it.kind == "Pet" and not it.robux and not it.carried then
			local p = Bridge.Cfg.Pet.ById[it.pet]
			if p and not p.Exclusive and p.Rarity == rarity then
				n += 1
			end
		end
	end
	return n
end

local function Req(props)
	local ok = props.have >= props.need
	return e(Panel, { kind = "Inset", size = UDim2.new(0.5, -8, 0, 64), layoutOrder = props.order, radius = 12 }, {
		List = C.list(Enum.FillDirection.Horizontal, 10),
		Tag = props.tag,
		Label = e(Text, {
			text = props.text,
			textSize = Theme.Size.Body + 2,
			color = if ok then Theme.Color.Safe else Theme.Color.Red,
			autoX = true,
			size = UDim2.new(0, 0, 1, 0),
			layoutOrder = 2,
		}),
	})
end

local function Rebirth(props)
	local d = useData.player()
	useData.bases()
	local R = Bridge.Cfg.Rebirth
	local n = d and d.rebirths or 0
	local need = R.Next(n)
	local cash = d and d.cash or 0
	local prot = d and d.protectSeconds or Bridge.Cfg.Base.Protection.ButtonSeconds

	local rows = { List = C.list(Enum.FillDirection.Vertical, 14, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top) }
	local ready = false
	if need then
		rows.Heads = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(760, 34), LayoutOrder = 0 }, {
			Before = e(Text, { text = "Before", textSize = Theme.Size.Big, size = UDim2.new(0.5, -40, 1, 0) }),
			After = e(Text, { text = "After", textSize = Theme.Size.Big, size = UDim2.new(0.5, -40, 1, 0), position = UDim2.new(0.5, 40, 0, 0) }),
		})
		rows.Mult = e(BeforeAfter, {
			label = "Cash",
			before = Format.Mult(R.Mult(n)),
			after = Format.Mult(R.Mult(n + 1)),
			style = "Blue",
			icon = "Cash",
			width = 760,
			layoutOrder = 1,
		})
		rows.Prot = e(BeforeAfter, {
			label = "Protect",
			before = prot .. "s",
			after = (prot + Bridge.Cfg.Base.Protection.PerRebirth) .. "s",
			style = "Orange",
			icon = "Shield",
			width = 760,
			layoutOrder = 2,
		})
		local reqs = { List = C.list(Enum.FillDirection.Horizontal, 16) }
		ready = cash >= need.Cash
		reqs.Cash = e(Req, { text = ("%s / %s"):format(Format.Money(cash), Format.Money(need.Cash)), have = cash, need = need.Cash, order = 1 })
		for i, p in need.Pets do
			local have = countPets(p.Rarity)
			ready = ready and have >= p.Count
			reqs["Pet" .. i] = e(Req, {
				tag = e(RarityTag, { rarity = p.Rarity, layoutOrder = 1 }),
				text = ("pets %d / %d"):format(have, p.Count),
				have = have,
				need = p.Count,
				order = 1 + i,
			})
		end
		rows.Reqs = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(760, 64), LayoutOrder = 3 }, reqs)
		rows.Note = e(Text, {
			text = "You pay the Cash and the pets above. Everything else stays!",
			textSize = Theme.Size.Body,
			color = Color3.fromRGB(220, 170, 255),
			size = UDim2.fromOffset(760, 28),
			layoutOrder = 4,
		})
		rows.Go = e(Button, {
			text = if ready then "Rebirth!" else "Not ready yet",
			style = "Green",
			disabled = not ready,
			shine = ready,
			size = UDim2.fromOffset(460, 82),
			textSize = Theme.Size.Title,
			layoutOrder = 5,
			onClick = function()
				Bridge.Systems.Rebirth()
			end,
		})
	else
		rows.Max = e(Text, { text = "Max rebirth reached!", textSize = Theme.Size.Title, size = UDim2.fromOffset(760, 120), layoutOrder = 1 })
		rows.Mult = e(Text, {
			text = ("Cash multiplier %s"):format(Format.Mult(R.Mult(n))),
			textSize = Theme.Size.Big,
			color = Theme.Color.Cash,
			size = UDim2.fromOffset(760, 40),
			layoutOrder = 2,
		})
	end

	return e(Window, {
		title = ("Rebirth %d"):format(n + 1),
		size = Vector2.new(840, 560),
		visible = props.visible,
		onClose = props.onClose,
		onClosed = props.onClosed,
	}, {
		Rows = e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, rows),
	})
end

return Rebirth
