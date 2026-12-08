--!nonstrict
-- BonePopups (Snowboard ui 09.11): «CRACK!  Left Femur  +$12» toasts while the body tumbles (Broken Bones IV / SKI
-- results reference). Each new break pops in on top of a stack in the upper-left-centre (scale 0 → 1.25 → 1 with a tilt
-- wobble), older ones slide down and shrink; each lives 2.6 s, max 5 visible. A big bones counter «BONES ×N» +
-- total sits above the stack while crashing. Driven by RunClient.BoneBroken(info). Props: none.
-- Stunts (coder-crash v2): RunClient.Stunt({kind = "Flip"|"Air"|"Tumble", value, cash}) joins the same stack with its own
-- tag: «FLIP x2 +$20», «AIRTIME 1.4s +$28», «TUMBLE 47m +$47» (no CRACK). While crashing a live line above the counter reads
-- the character attributes CrashTumble / CrashAirtime / CrashFlips.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)
local useTween = require(ui.hooks.useTween)
local useSignal = require(ui.hooks.useSignal)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)
local FxClock = require(ui.util.FxClock)

local e = React.createElement
local H = Theme.Hud
local rgb = Color3.fromRGB

local MAX, LIFE, ROW = 5, 2.6, 66
-- ui-phone v3 (Daniil 12.11 19:08: «Bones — уведомления слишком большие»): the whole stack is scaled down by screen
-- tier (phone ×0.5 ≈ 24 pt plates on 749 × 381, PC ×0.75) and holds fewer rows (phone 3, PC 4); it sits at the left
-- edge, away from the screen centre (the rider). Props: phase, tier, position.
local K = { phone = 0.5, tablet = 0.65, desktop = 0.75 }
local MAX_BY = { phone = 3, tablet = 4, desktop = 4 }

-- look per stunt kind: tag text, tag colours, plate edge, detail text
local STUNT = {
	Flip = { tag = "FLIP", fill = H.Gold.fill, edge = H.Gold.edge, detail = function(v) return "x" .. tostring(v) end },
	Air = { tag = "AIRTIME", fill = H.Ice.fill, edge = H.Ice.edge, detail = function(v) return tostring(v) .. "s" end },
	Tumble = {
		tag = "TUMBLE",
		fill = { rgb(255, 226, 150), rgb(255, 150, 60), rgb(225, 80, 30) },
		edge = rgb(100, 38, 10),
		detail = function(v) return tostring(v) .. "m" end,
	},
}

local function Toast(props)
	local it = props.item
	local pop, animPop = useTween(0)
	local wob, animWob = useTween(0)
	local fade, animFade = useTween(0)
	local y, animY = useTween(props.slot * ROW)
	React.useEffect(function()
		animPop(1, 0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0)
		animWob(0, 0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, it.tilt)
		animFade(1, LIFE - 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, 0.3)
	end, {})
	React.useEffect(function()
		animY(props.slot * ROW, 0.22, Enum.EasingStyle.Back)
	end, { props.slot })
	local big = props.slot == 0
	local st = it.stunt and STUNT[it.stunt]
	local tag = st and st.tag or "CRACK!"
	local nameX = if st then 12 + Style.TextWidth(tag, 34) + 14 else 138
	local nameW = Style.TextWidth(it.name, 30)
	local cashTxt = "+$" .. Style.Commas(it.cash)
	local cashW = Style.TextWidth(cashTxt, 34)
	local w = nameX + nameW + 18 + cashW + 26
	return e("CanvasGroup", {
		Size = UDim2.fromOffset(w + 20, ROW),
		Position = y:map(function(v)
			return UDim2.fromOffset(0, v)
		end),
		BackgroundTransparency = 1,
		GroupTransparency = fade:map(function(f)
			return math.clamp((f - 0.75) / 0.25, 0, 1) -- stays solid, fades in the last quarter
		end),
	}, {
		Body = e(Plate, {
			size = UDim2.fromOffset(w, 56),
			position = UDim2.fromOffset(10 + w / 2, 33),
			anchor = Vector2.new(0.5, 0.5),
			fill = H.Dark.fill,
			edge = st and st.edge or H.Bone.edge,
			thickness = 3,
			corner = 16,
			dots = 90,
			bgT = 0.08,
			rotationDeg = wob,
			scale = React.joinBindings({ p = pop }):map(function(v)
				return math.max(0.01, v.p) * (big and 1 or 0.88)
			end),
		}, {
			Crack = e(StrokeText, {
				text = tag,
				textSize = 34,
				thickness = 3,
				gradient = Theme.Seq(st and st.fill or { rgb(255, 240, 120), rgb(255, 120, 60), rgb(230, 40, 40) }),
				stroke = st and st.edge or rgb(70, 0, 0),
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(if st then Style.TextWidth(tag, 34) + 6 else 130, 56),
				position = UDim2.fromOffset(12, 0),
				zIndex = 3,
			}),
			Name = e(StrokeText, {
				text = it.name,
				textSize = 30,
				thickness = 2.5,
				gradient = Theme.Seq(H.Bone.fill),
				stroke = H.Bone.edge,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(nameW + 6, 56),
				position = UDim2.fromOffset(nameX, 0),
				zIndex = 3,
			}),
			Cash = e(StrokeText, {
				text = cashTxt,
				textSize = 34,
				thickness = 3,
				gradient = Theme.Seq(H.Money.grad),
				stroke = H.Money.stroke,
				xAlign = Enum.TextXAlignment.Left,
				size = UDim2.fromOffset(cashW + 8, 56),
				position = UDim2.fromOffset(nameX + nameW + 18, 0),
				zIndex = 3,
			}),
		}),
	})
end

local function Counter(props)
	local pulse, animPulse = useTween(1)
	React.useEffect(function()
		if props.count > 0 then
			animPulse(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1.3)
		end
	end, { props.count })
	return e("Frame", {
		Size = UDim2.fromOffset(360, 60),
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, -70),
	}, {
		Scale = e("UIScale", { Scale = pulse }),
		Skull = e("ImageLabel", {
			Image = Theme.Img.Skull,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(56, 56),
			Position = UDim2.fromOffset(0, 2),
		}),
		Text = e(StrokeText, {
			text = ("%d BONES  $%s"):format(props.count, Style.Commas(props.total)),
			textSize = 40,
			thickness = 3.5,
			gradient = Theme.Seq(H.Bone.fill),
			stroke = H.Bone.edge,
			xAlign = Enum.TextXAlignment.Left,
			size = UDim2.fromOffset(300, 60),
			position = UDim2.fromOffset(64, 0),
		}),
	})
end

-- live crash counters from the character attributes (coder-crash v2): TUMBLE m · AIR s · FLIPS
local function LiveStunts()
	local v, setV = React.useState({ 0, 0, 0 })
	React.useEffect(function()
		return FxClock.add(function()
			local c = Bridge.Player and Bridge.Player.Character
			if not c then
				return
			end
			local t, a, f = c:GetAttribute("CrashTumble") or 0, c:GetAttribute("CrashAirtime") or 0, c:GetAttribute("CrashFlips") or 0
			setV(function(old)
				if old[1] == t and old[2] == a and old[3] == f then
					return old
				end
				return { t, a, f }
			end)
		end)
	end, {})
	local cols = {
		{ "TUMBLE", ("%d m"):format(math.floor(v[1] + 0.5)), STUNT.Tumble },
		{ "AIR", ("%.1f s"):format(v[2]), STUNT.Air },
		{ "FLIPS", tostring(v[3]), STUNT.Flip },
	}
	local kids = {}
	for i, c in cols do
		kids["C" .. i] = e("Frame", { Size = UDim2.fromOffset(118, 56), Position = UDim2.fromOffset((i - 1) * 122, 0), BackgroundTransparency = 1 }, {
			Cap = e(StrokeText, { text = c[1], textSize = 18, thickness = 2, color = Theme.Text.Muted, size = UDim2.fromOffset(118, 20) }),
			Val = e(StrokeText, {
				text = c[2],
				textSize = 32,
				thickness = 3,
				gradient = Theme.Seq(c[3].fill),
				stroke = c[3].edge,
				size = UDim2.fromOffset(118, 36),
				position = UDim2.fromOffset(0, 20),
			}),
		})
	end
	return e("Frame", { Size = UDim2.fromOffset(366, 56), Position = UDim2.fromOffset(10, -134), BackgroundTransparency = 1 }, kids)
end

local function BonePopups(props)
	local tier = props.tier or "desktop"
	local maxRows = MAX_BY[tier] or MAX
	local k = K[tier] or 0.75
	local items, setItems = React.useState({})
	local total, setTotal = React.useState({ n = 0, cash = 0 })
	local seq = React.useRef(0)
	useSignal(Bridge.Run.BoneBroken, function(info)
		seq.current += 1
		local id = seq.current
		local rng = Random.new()
		setItems(function(old)
			local list = { { id = id, name = info.name or info.bone or "Bone", cash = info.cash or 0, tilt = rng:NextNumber(-9, 9) } }
			for i = 1, math.min(#old, maxRows - 1) do
				table.insert(list, old[i])
			end
			return list
		end)
		setTotal(function(t)
			return { n = t.n + 1, cash = t.cash + (info.cash or 0) }
		end)
		task.delay(LIFE, function()
			setItems(function(old)
				local list = {}
				for _, it in old do
					if it.id ~= id then
						table.insert(list, it)
					end
				end
				return list
			end)
		end)
	end)
	useSignal(Bridge.Run.Stunt, function(ev)
		local def = STUNT[ev.kind]
		if not def then
			return
		end
		seq.current += 1
		local id = seq.current
		local rng = Random.new()
		setItems(function(old)
			local list = { { id = id, stunt = ev.kind, name = def.detail(ev.value), cash = ev.cash or 0, tilt = rng:NextNumber(-7, 7) } }
			for i = 1, math.min(#old, maxRows - 1) do
				table.insert(list, old[i])
			end
			return list
		end)
		task.delay(LIFE, function()
			setItems(function(old)
				local list = {}
				for _, it in old do
					if it.id ~= id then
						table.insert(list, it)
					end
				end
				return list
			end)
		end)
	end)
	useSignal(Bridge.Run.RunStarted, function()
		setItems({})
		setTotal({ n = 0, cash = 0 })
	end)
	local kids = {}
	for slot, it in items do
		kids["T" .. it.id] = e(Toast, { item = it, slot = slot - 1 })
	end
	if total.n > 0 and props.phase == "Crashed" then
		kids.Counter = e(Counter, { count = total.n, total = total.cash })
	end
	if props.phase == "Crashed" then
		kids.Live = e(LiveStunts)
	end
	kids.Scale = e("UIScale", { Scale = k })
	return e("Frame", {
		Name = "BonePopups",
		Size = UDim2.fromOffset(640, maxRows * ROW),
		Position = props.position,
		BackgroundTransparency = 1,
	}, kids)
end

return BonePopups
