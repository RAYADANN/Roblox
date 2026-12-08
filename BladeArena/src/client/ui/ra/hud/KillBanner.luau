--!strict
-- RA C6: баннер убийства (центр-низ). Чип мультикилла (DOUBLE / TRIPLE / QUAD KILL / RAMPAGE ×N, коралл) над
-- словом ELIMINATED (Heavy 46, обводка), по бокам красные «///», за словом мягкое красное свечение;
-- ниже — череп + имя жертвы; ещё ниже — строки наград «Eliminated <имя> +10» (новые снизу, до 3).
-- Хедшот (coder-hs 27.11, RA C6): золотой чип HEADSHOT (справа от мультикилла), «///» и свечение золотые #FFC23A,
-- мишень вместо черепа у имени, строка «Headshotted <имя> +N».
-- Вход: scale 1,3 → 1 + прозрачность 0,5 → 0 за 0,14 с Back Out. Держится 2,0 с. Выход: fade 0,15 + scale 0,95,
-- «///» съезжают к слову (Quad In). Новое убийство поверх — баннер влетает заново.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

local HOLD = 2.0
local IN_T = 0.14
local OUT_T = 0.15

local function multiName(n: number): string?
	if n == 2 then
		return "DOUBLE KILL"
	elseif n == 3 then
		return "TRIPLE KILL"
	elseif n == 4 then
		return "QUAD KILL"
	elseif n >= 5 then
		return `RAMPAGE ×{n}`
	end
	return nil
end

-- 0..1 видимость + масштаб + сдвиг «///» по возрасту баннера
local function phase(age: number): (number, number, number)
	if age < IN_T then
		local a = age / IN_T
		local vis = 0.5 + 0.5 * HudKit.ease(a)
		local sc = 1.3 - 0.3 * HudKit.ease(a, Enum.EasingStyle.Back)
		return vis, sc, 0
	elseif age < HOLD then
		return 1, 1, 0
	end
	local a = HudKit.ease((age - HOLD) / OUT_T, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return 1 - a, 1 - 0.05 * a, a
end

local HEAD_EDGE = Color3.fromHex("#9A6A00")

-- Чип над словом ELIMINATED (мультикилл — коралл, HEADSHOT — золото)
local function Chip(p: { text: string, bg: Color3, fg: Color3, edge: Color3, vis: any, order: number })
	return e("Frame", {
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = p.bg,
		BackgroundTransparency = p.vis:map(function(v: number)
			return 1 - v
		end),
		BorderSizePixel = 0,
		LayoutOrder = p.order,
		ZIndex = 3,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
		Stroke = e("UIStroke", {
			Color = p.edge,
			Thickness = 2,
			Transparency = p.vis:map(function(v: number)
				return 1 - v
			end),
		}),
		Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }),
		T = e(HudKit.Text, {
			text = p.text,
			size = 27,
			color = p.fg,
			stroke = if p.fg == C.white then 1.5 else nil,
			strokeColor = p.edge,
			vis = p.vis,
			box = UDim2.new(0, 0, 1, 0),
			z = 4,
		}),
	})
end

local function Banner(props: { banner: ArenaTypes.Banner, clock: any })
	local b = props.banner
	local at = b.at
	local vis = props.clock:map(function(now: number)
		local v = phase(now - at)
		return v
	end)
	local scale = props.clock:map(function(now: number)
		local _, s = phase(now - at)
		return s
	end)
	local slide = props.clock:map(function(now: number)
		local _, _, s = phase(now - at)
		return s
	end)
	local multi = multiName(b.multi)
	local head = b.headshot == true
	local accent = if head then C.goldFrame else C.red
	return e("Frame", {
		Name = "Banner" .. b.id,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(780, 220),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { Scale = scale }),
		Glow = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(640, 220),
			BackgroundTransparency = 1,
			Image = Tokens.Tex.glow,
			ImageColor3 = accent,
			ImageTransparency = vis:map(function(v: number)
				return HudKit.tr(0.55, v)
			end),
		}),
		Word = e(HudKit.Text, {
			text = "ELIMINATED",
			size = 72, -- RA k07: 3,4 % высоты (54); Daniil 22.11: на телефоне мелко — 72
			font = Tokens.Font.Heavy,
			stroke = 4.5,
			vis = vis,
			anchor = Vector2.new(0.5, 0.5),
			position = UDim2.fromScale(0.5, 0.5),
			z = 3,
		}),
		SlashL = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = slide:map(function(s: number)
				return UDim2.new(0.5, -300 + 92 * s, 0.5, 0)
			end),
			Size = UDim2.fromOffset(80, 64),
			BackgroundTransparency = 1,
			Image = Tokens.Icon.slashes,
			ImageColor3 = accent,
			ImageTransparency = vis:map(function(v: number)
				return 1 - v
			end),
			ScaleType = Enum.ScaleType.Fit,
		}),
		SlashR = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = slide:map(function(s: number)
				return UDim2.new(0.5, 300 - 92 * s, 0.5, 0)
			end),
			Size = UDim2.fromOffset(80, 64),
			BackgroundTransparency = 1,
			Image = Tokens.Icon.slashes,
			ImageColor3 = accent,
			ImageTransparency = vis:map(function(v: number)
				return 1 - v
			end),
			ScaleType = Enum.ScaleType.Fit,
		}),
		Chips = if multi or head
			then e("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 0.5, -46),
				Size = UDim2.fromOffset(0, 44),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				ZIndex = 3,
			}, {
				L = e("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					Padding = UDim.new(0, 10),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				-- RA: два чипа — мультикилл слева, HEADSHOT справа
				Multi = if multi then e(Chip, { text = multi, bg = C.coral, fg = C.white, edge = Color3.fromHex("#9A1A1A"), vis = vis, order = 1 }) else nil,
				Head = if head then e(Chip, { text = "HEADSHOT", bg = C.goldFrame, fg = Tokens.C.textDark, edge = HEAD_EDGE, vis = vis, order = 2 }) else nil,
			})
			else nil,
		Victim = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.5, 44),
			Size = UDim2.fromOffset(0, 44),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Skull = e("ImageLabel", {
				Size = UDim2.fromOffset(42, 42),
				BackgroundTransparency = 1,
				Image = if head then Tokens.Icon.target else Tokens.Icon.skull,
				ImageTransparency = vis:map(function(v: number)
					return 1 - v
				end),
				LayoutOrder = 1,
			}),
			Name = e(HudKit.Text, {
				text = b.victimName,
				size = 36,
				stroke = 2,
				vis = vis,
				order = 2,
			}),
		}),
	})
end

local function RewardLine(props: { line: ArenaTypes.KillLine, life: number, clock: any, order: number })
	local l = props.line
	local vis = props.clock:map(function(now: number)
		return HudKit.life(now - l.at, props.life, 0.1, 0.25)
	end)
	local function icon(img: string, order: number)
		return e("ImageLabel", {
			Size = UDim2.fromOffset(36, 36),
			BackgroundTransparency = 1,
			Image = img,
			ImageTransparency = vis:map(function(v: number)
				return 1 - v
			end),
			LayoutOrder = order,
		})
	end
	return e("Frame", {
		Size = UDim2.fromOffset(0, 38),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		LayoutOrder = props.order,
	}, {
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Skull = icon(if l.headshot then Tokens.Icon.target else Tokens.Icon.skull, 1),
		Verb = e(HudKit.Text, { text = if l.headshot then "Headshotted" else "Eliminated", size = 28, color = C.red, stroke = 2, vis = vis, order = 2 }),
		Who = e(HudKit.Text, { text = l.victimName, size = 28, stroke = 2, vis = vis, order = 3 }),
		Coin = icon(Tokens.Icon.coin, 4),
		Val = e(HudKit.Text, { text = `+{l.value}`, size = 28, color = C.green, stroke = 2, vis = vis, order = 5 }),
	})
end

export type Props = {
	banner: ArenaTypes.Banner?,
	killLines: { ArenaTypes.KillLine },
	lineLife: number,
	clock: any,
	bottom: number, -- design px от низа холста до центра слова ELIMINATED
	scale: number?, -- телефон: баннер над прицелом, 0,8 (иначе не помещается между прицелом и кнопками)
	lines: boolean?, -- false — без строк наград (телефон: «🪙 +N» под прицелом их заменяет)
}

local function KillBanner(props: Props)
	local lines: { [string]: any } = {
		L = e("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	-- новые снизу: killLines[1] — самое новое
	for i, l in (if props.lines == false then {} else props.killLines) do
		lines["l" .. l.id] = e(RewardLine, { line = l, life = props.lineLife, clock = props.clock, order = -i })
	end
	local b = props.banner
	local children: { [string]: any } = {}
	if b then
		children["Banner" .. b.id] = e(Banner, { banner = b, clock = props.clock }) -- новый id → влетает заново
	end
	children.Scale = e("UIScale", { Scale = props.scale or 1 })
	children.Lines = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, -10),
			Size = UDim2.fromOffset(820, 130),
			BackgroundTransparency = 1,
		}, lines)
	return e("Frame", {
		Name = "KillBanner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -props.bottom),
		Size = UDim2.fromOffset(780, 220),
		BackgroundTransparency = 1,
	}, children)
end

return KillBanner
