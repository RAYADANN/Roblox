--!nonstrict
-- PodiumPlates (Snowboard ui v4 10.11 → podium-billboard 12.11, Daniil: «билборд на пьедестале ужасно выглядит, ещё и
-- кривой — сделай в стиле билбордов наших досок на витринах»). Client BillboardGuis (in PlayerGui) over every model tagged
-- `PodiumStatue` (PodiumService: attributes Rank, PlayerName = DisplayName, Style, UserId).
-- Look = Lobby.PremiumBoards PriceSign: no plate, volumetric text — LuckiestGuy, white fill + UIGradient, thick dark
-- UIStroke (thickness = row height × K, so it stays thick at any distance) and a dark drop-shadow copy under each row.
--   «#1» rank gold / silver / bronze · DisplayName white (ice gradient on your own statue) · «1.2M STYLE» in the HUD
--   Style accent (Theme.Ride.Accent ice blue, gradient like DROP IN).
-- Straight placement (the old plate was «crooked»): Adornee = the statue's Head (not the posed Model — its bounding-box
-- centre drifts sideways with the board in the hands and the lean of the pose), StudsOffsetWorldSpace is purely vertical
-- (= from the head centre to the highest point of the statue + gap), so the text sits exactly above the head. Size =
-- studs + a small pixel floor (UDim2 scale = studs, offset = px): the three signs must not overlap when seen from the
-- spawn (~85 studs, podiums 11.5 studs apart), so the studs part dominates. The gui is twice the content height with the content in the top half → its bottom edge rests on
-- the anchor point at any distance. MaxDistance 200, LightInfluence 0, AlwaysOnTop false.
-- lb 19.11: те же таблички над чемпионами табло TOP SPENDERS / MOST PLAYED (тег ChampionStatue, StatChampionService):
-- 3-я строка = атрибут ValueText («1,234 ROBUX» / «12H 05M PLAYED») вместо STYLE, без подъёма RANK1_LIFT (соседей нет).
-- PodiumPlates.Start(playerGui) → stop()
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)

local PodiumPlates = {}
local rgb = Color3.fromRGB
local FONT_TITLE = Font.new("rbxasset://fonts/families/LuckiestGuy.json", Enum.FontWeight.Regular)
local INK = rgb(20, 12, 36) -- = showcase PriceSign stroke / shadow
local GAP = 0.8 -- studs between the statue top and the bottom of the text
local RANK1_LIFT = 3 -- lead 12.11: #1 выше #2/#3 «лесенкой» — соседние таблички не налезают и могут быть шире
-- content block: studs + px floor (width, height); gui height = 2 × content (content in the top half)
-- podiums stand 11.5 studs apart (seen almost side by side from the spawn) → width stays under that, small px floor
local W_STUDS, W_PX = 6.5, 12 -- lead 12.11: шире (лесенка по высоте снимает наложение)
local H_STUDS, H_PX = 3, 7
local RANK = {
	[1] = { fill = { rgb(255, 246, 170), rgb(255, 205, 60), rgb(232, 132, 24) }, edge = rgb(96, 46, 6) },
	[2] = { fill = { rgb(255, 255, 255), rgb(206, 218, 236), rgb(132, 148, 180) }, edge = rgb(40, 48, 76) },
	[3] = { fill = { rgb(255, 214, 176), rgb(226, 142, 80), rgb(150, 78, 34) }, edge = rgb(76, 32, 8) },
}
local NAME_FILL = { rgb(255, 255, 255), rgb(255, 255, 255), rgb(222, 228, 240) }
local ME_FILL = { rgb(255, 255, 255), Theme.Ride.Accent, Theme.Ride.AccentDeep }
local STYLE_FILL = { rgb(255, 255, 255), rgb(127, 243, 255), rgb(31, 168, 255) } -- = DROP IN / HUD Style accent
local STYLE_EDGE = rgb(10, 36, 70)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function seq(cols): ColorSequence
	local n = #cols
	local kp = {}
	for i, c in cols do
		kp[i] = ColorSequenceKeypoint.new((i - 1) / math.max(n - 1, 1), c)
	end
	return ColorSequence.new(kp)
end

-- stroke thickness follows the row height (K), like ShowcaseSpin does for the showcase signs
local function stroke(label, color, k, conns)
	local s = new("UIStroke", { Color = color, Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round }, label)
	local function fit()
		s.Thickness = math.clamp(label.AbsoluteSize.Y * k, 1.5, 12)
	end
	fit()
	table.insert(conns, label:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	return s
end

-- one volumetric row: dark shadow copy (shifted down) + white label with gradient and thick stroke
local function row(parent, y, h, font, edge, k, conns)
	local shadow = new("TextLabel", {
		Name = "Shadow",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, y + h * 0.08),
		Size = UDim2.fromScale(1, h),
		FontFace = font,
		TextScaled = true,
		TextColor3 = INK,
		Text = "",
		ZIndex = 1,
	}, parent)
	stroke(shadow, INK, k, conns)
	local main = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, y),
		Size = UDim2.fromScale(1, h),
		FontFace = font,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		ZIndex = 2,
	}, parent)
	local st = stroke(main, edge, k, conns)
	local g = new("UIGradient", { Color = seq(NAME_FILL), Rotation = 90 }, main)
	local function set(text, fill, edgeColor)
		main.Text = text
		shadow.Text = text
		g.Color = seq(fill)
		if edgeColor then
			st.Color = edgeColor
		end
	end
	return set
end

-- 950 · 12.4K · 125K · 1.2M · 12M
local function compact(n: number): string
	n = math.max(0, math.floor(n))
	local function f(v, suf)
		if v < 100 then
			local s = ("%.1f"):format(math.floor(v * 10) / 10):gsub("%.0$", "")
			return s .. suf
		end
		return tostring(math.floor(v)) .. suf
	end
	if n >= 1e9 then
		return f(n / 1e9, "B")
	elseif n >= 1e6 then
		return f(n / 1e6, "M")
	elseif n >= 1e3 then
		return f(n / 1e3, "K")
	end
	return tostring(n)
end
PodiumPlates.Compact = compact

-- the highest world Y of the statue (raised arms / board in hands can be above the head)
local function topY(model: Instance): number
	local top = -math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf, s = p.CFrame, p.Size / 2
			local ext = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
			top = math.max(top, cf.Position.Y + ext)
		end
	end
	return top
end

local function build(model: Instance, pg: Instance)
	local head = model:FindFirstChild("Head") or model:WaitForChild("Head", 5)
	if not (head and head:IsA("BasePart")) then
		return function() end
	end
	local conns = {}
	local rank = tonumber(model:GetAttribute("Rank")) or 1
	local gui = new("BillboardGui", {
		Name = "PodiumPlate_" .. rank,
		Adornee = head,
		Size = UDim2.new(W_STUDS, W_PX, H_STUDS * 2, H_PX * 2),
		StudsOffset = Vector3.zero,
		StudsOffsetWorldSpace = Vector3.zero,
		ExtentsOffset = Vector3.zero,
		ExtentsOffsetWorldSpace = Vector3.zero,
		SizeOffset = Vector2.zero,
		MaxDistance = 200,
		LightInfluence = 0,
		AlwaysOnTop = false,
		ClipsDescendants = false,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, pg)
	local box = new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.5) }, gui)
	-- rows (share of the content block): rank 0..0.34, name 0.33..0.68, style 0.69..0.97
	local setRank = row(box, 0, 0.34, FONT_TITLE, RANK[1].edge, 0.1, conns)
	local setName = row(box, 0.33, 0.35, FONT_TITLE, INK, 0.1, conns)
	local setStyle = row(box, 0.69, 0.28, FONT_TITLE, STYLE_EDGE, 0.1, conns)

	local function place()
		if head.Parent then
			local lift = (tonumber(model:GetAttribute("Rank")) or rank) == 1 and model:GetAttribute("ValueText") == nil
		gui.StudsOffsetWorldSpace = Vector3.new(0, math.max(topY(model), head.Position.Y + head.Size.Y / 2) - head.Position.Y + GAP
				+ (if lift then RANK1_LIFT else 0), 0)
		end
	end
	local function refresh()
		local r = tonumber(model:GetAttribute("Rank")) or rank
		local look = RANK[r] or RANK[3]
		local me = Players.LocalPlayer ~= nil and model:GetAttribute("UserId") == Players.LocalPlayer.UserId
		gui.Name = "PodiumPlate_" .. r
		setRank("#" .. r, look.fill, look.edge)
		setName(tostring(model:GetAttribute("PlayerName") or "Rider"), if me then ME_FILL else NAME_FILL, INK)
		local vt = model:GetAttribute("ValueText")
		setStyle(if type(vt) == "string" then vt else compact(tonumber(model:GetAttribute("Style")) or 0) .. " STYLE", STYLE_FILL, STYLE_EDGE)
	end
	refresh()
	place()
	task.delay(1, place) -- board / gear parts may stream in after the tag
	for _, a in { "PlayerName", "Style", "Rank", "UserId", "ValueText" } do
		table.insert(conns, model:GetAttributeChangedSignal(a):Connect(refresh))
	end
	table.insert(conns, model.DescendantAdded:Connect(function()
		task.defer(place)
	end))
	return function()
		for _, c in conns do
			c:Disconnect()
		end
		gui:Destroy()
	end
end

function PodiumPlates.Start(playerGui: Instance): () -> ()
	local live = {}
	local function add(m)
		if live[m] or not m:IsA("Model") then
			return
		end
		live[m] = function() end -- reserve (Head may still be streaming in)
		local stop = build(m, playerGui)
		if live[m] then
			live[m] = stop
		else
			stop()
		end
	end
	local function remove(m)
		local stop = live[m]
		if stop then
			live[m] = nil
			stop()
		end
	end
	local conns = {}
	for _, tag in { "PodiumStatue", "ChampionStatue" } do
		for _, m in CollectionService:GetTagged(tag) do
			task.spawn(add, m)
		end
		table.insert(conns, CollectionService:GetInstanceAddedSignal(tag):Connect(function(m)
			task.defer(add, m) -- attributes are set before the tag, size after the parts stream in
		end))
		table.insert(conns, CollectionService:GetInstanceRemovedSignal(tag):Connect(remove))
	end
	return function()
		for _, c in conns do
			c:Disconnect()
		end
		for m in live do
			remove(m)
		end
	end
end

return PodiumPlates
