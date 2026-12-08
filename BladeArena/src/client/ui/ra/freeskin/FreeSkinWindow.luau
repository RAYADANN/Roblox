--!strict
-- ui-freeskin 01.12: окно FREE EPIC SKIN — повтор RA 1:1 (скрин Daniil 01.12): оранжевая шапка (3D-лайк, заголовок,
-- подзаголовок, красный X), слева карточка скина (фон Epic с лучами, бейдж FREE, 3D-модель, «EPIC · DRAGON», имя),
-- справа 3 строки шагов (плитка-иконка, заголовок, подсказка, зелёная кнопка), внизу FINISH THE STEPS n/3 → CLAIM.
-- Чистая отрисовка: состояние и действия — client/lobby/FreeSkinClient. Окно — design px по кадру RA, ужимается UIScale,
-- если холст меньше (телефон). Кнопка в HUD лобби — FreeSkinWindow.SideButton.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local EcoData = require(script.Parent.Parent.eco.EcoData)
local Fx = require(script.Parent.Parent.eco.Fx)
local Canvas = require(script.Parent.Parent.lobby.Canvas)
local PageFrame = require(script.Parent.Parent.lobby.parts.PageFrame)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local e = React.createElement

local CFG = EconomyConfig.FreeSkin
local hex = T.hex

local Window = {}

-- Тексты (EN, как RA)
Window.Text = {
	title = "FREE EPIC SKIN",
	sub = "3 quick steps and %s is yours, free.",
	free = "FREE",
	like = { "LIKE THE GAME", "Thumbs up on the game page", "CHECK" },
	fav = { "FAVORITE IT", "Add it to your favorites", "FAVORITE" },
	group = { "JOIN THE GROUP", "Join %s on Roblox", "JOIN" },
	done = "DONE",
	wait = "…",
	finish = "FINISH THE STEPS  %d/3",
	claim = "CLAIM",
	sideLabel = "Free Skin",
	-- тосты
	likeHint = "Give the game a thumbs up on its Roblox page",
	pending = "Join request sent",
	group_ = "Join the group first",
	claimed = "%s is yours! Find it in Loadout",
	already = "You already claimed this skin",
	failed = "Something went wrong, try again",
	busy = "Please wait…",
}
local TX = Window.Text

-- Иконки шагов: наши Blender-рендеры (tools/blender/ui_icons/i_freeskin.py, i_misc.py friends; Open Cloud)
Window.Icon = {
	thumbs = T.Icon.thumbs_up,
	star = T.Icon.star,
	group = T.Icon.friends,
}

-- Цвета (замер скрина RA): шапка, плитки шагов, бейдж FREE
local C = {
	headTop = hex("#FFC23A"),
	headBot = hex("#F7921E"),
	headEdge = hex("#C8620E"),
	body = hex("#1B1D23"),
	row = hex("#22252C"),
	rowStroke = hex("#30333C"),
	rowDone = hex("#52D41C"),
	sub = hex("#C8CCD6"),
	tiles = {
		like = { hex("#5AB4FF"), hex("#1E5FC8") },
		fav = { hex("#F2B04E"), hex("#A8651A") },
		group = { hex("#B488F2"), hex("#5B3AA6") },
	},
}

-- Раскладка окна, design px (кадр RA): окно 1046×645, шапка 136, карточка 313×431, строки 624×102 через 8, кнопки 182×62.
local W, H = 1046, 645
local HEAD = 136
local CARD_X, CARD_Y, CARD_W, CARD_H, ART_H = 38, 172, 313, 433, 331
local ROW_X, ROW_W, ROW_H, ROW_GAP = 382, 624, 102, 8
local BTN_W, BTN_H = 182, 62

local function skinView()
	return EcoData.item("Skin", CFG.skin)
end

-- ===== Карточка скина =====
local function Card(p: { visible: boolean })
	local v = skinView()
	local st = T.Rarity[v.rarity] or T.Rarity.Epic
	return e("Frame", {
		Name = "Card",
		Position = UDim2.fromOffset(CARD_X, CARD_Y),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		BackgroundColor3 = st.dark,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
		S = e("UIStroke", { Color = st.frame:Lerp(Color3.new(1, 1, 1), 0.1), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Art = e("Frame", { Size = UDim2.new(1, 0, 0, ART_H + 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(st.artTop:Lerp(Color3.new(1, 1, 1), 0.08), st.artBot) }),
			Rays = e(Fx.Rays, { color = st.artTop:Lerp(Color3.new(1, 1, 1), 0.5), size = 1000, position = UDim2.fromScale(0.5, 0.5), spin = 4, transparency = 0.7 }),
			Glow = e(Fx.Glow, { color = st.artTop:Lerp(Color3.new(1, 1, 1), 0.55), size = 420, position = UDim2.fromScale(0.5, 0.5), transparency = 0.5 }),
			Knife = if v.knife and p.visible
				then e(Kit.KnifeViewport, { knife = v.knife, size = UDim2.new(1, -24, 1, -30), position = UDim2.fromOffset(12, 18), fit = true, zoom = 1.35, sway = 24, zIndex = 2 })
				else nil,
			Vfx = if v.fx then e(Kit.VfxBadge.Badge, { position = UDim2.new(0, 14, 1, -12), height = 28, zIndex = 4 }) else nil,
		}),
		-- низ карточки: тёмная плашка поверх скруглённого низа арта (граница арта прямая, как RA)
		Bottom = e("Frame", { Position = UDim2.fromOffset(0, ART_H), Size = UDim2.new(1, 0, 1, -ART_H), BackgroundColor3 = st.dark, BorderSizePixel = 0, ZIndex = 3 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			Strip = e("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = st.dark, BorderSizePixel = 0, ZIndex = 3 }),
		}),
		Tag = e(Txt.T, { text = string.upper(v.rarity) .. "  ·  " .. v.typeLabel, size = 15, font = T.Font.ExtraBold, color = st.label, box = UDim2.new(1, -20, 0, 20), position = UDim2.new(0.5, 0, 0, ART_H + 30), anchor = Vector2.new(0.5, 0.5), z = 4 }),
		Name = e(Txt.T, { text = v.name, size = 30, font = T.Font.ExtraBold, box = UDim2.new(1, -20, 0, 36), position = UDim2.new(0.5, 0, 0, ART_H + 66), anchor = Vector2.new(0.5, 0.5), z = 4 }),
		-- бейдж FREE: красная плашка с наклоном, выступает за верхний левый угол карточки
		Free = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(44, 6),
			Size = UDim2.fromOffset(72, 32),
			Rotation = -8,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 6,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 7) }),
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(T.Button.red.top, T.Button.red.bot) }),
			S = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			T = e(Txt.T, { text = TX.free, size = 17, font = T.Font.Heavy, box = UDim2.fromScale(1, 1), stroke = 1.5, strokeColor = T.Button.red.lip, z = 7 }),
		}),
	})
end

-- ===== Строка шага =====
type StepProps = {
	order: number,
	kind: string, -- like | fav | group
	icon: string,
	title: string,
	sub: string,
	action: string,
	state: string, -- todo | wait | done
	onClick: () -> (),
}

local function Step(p: StepProps)
	local tile = C.tiles[p.kind]
	local done = p.state == "done"
	return e("Frame", {
		Name = "Step_" .. p.kind,
		Position = UDim2.fromOffset(ROW_X, CARD_Y - 3 + (p.order - 1) * (ROW_H + ROW_GAP)),
		Size = UDim2.fromOffset(ROW_W, ROW_H),
		BackgroundColor3 = C.row,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.row) }),
		S = e("UIStroke", { Color = if done then C.rowDone else C.rowStroke, Thickness = if done then 2 else 1.5, Transparency = if done then 0.35 else 0 }),
		Tile = e("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(77, 77),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(tile[1], tile[2]) }),
			I = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(62, 62), BackgroundTransparency = 1, Image = p.icon }),
		}),
		Title = e(Txt.T, { text = p.title, size = 22, font = T.Font.ExtraBold, stroke = 2, position = UDim2.fromOffset(109, 40), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
		Sub = e(Txt.T, { text = p.sub, size = 15, font = T.Font.Bold, color = C.sub, position = UDim2.fromOffset(109, 65), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
		Btn = e(Kit.Button, {
			variant = if done then "grey" else "green",
			disabled = p.state == "wait",
			size = Vector2.new(BTN_W, BTN_H),
			text = if done then TX.done elseif p.state == "wait" then TX.wait else p.action,
			textSize = 22,
			icon = if done then EcoData.Icon.check else nil,
			iconSize = 30,
			anchorPoint = Vector2.new(1, 0.5),
			position = UDim2.new(1, -12, 0.5, 0),
			onClick = if done then nil else p.onClick,
		}),
	})
end

-- ===== Окно =====
export type Props = { st: any, fs: any, inLobby: boolean }

local function Body(p: Props & { m: any, visible: boolean })
	local st, fs = p.st, p.fs
	local n = fs.done()
	local ready = n >= 3
	local v = skinView()
	local k = math.min(1, (p.m.w - 32) / W, (p.m.h - 32) / H)
	return {
		Dim = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Modal = true,
			Size = UDim2.fromOffset(p.m.w, p.m.h),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = if p.visible then 0.45 else 1,
			ZIndex = 1,
			[React.Event.Activated] = fs.close,
		}),
		Win = e(Kit.Appear, { visible = p.visible, size = UDim2.fromOffset(W, H), anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(p.m.w / 2, p.m.h / 2), zIndex = 2 }, {
			Scale = e("UIScale", { Scale = k }),
			Panel = e("Frame", { Name = "FreeSkin", Size = UDim2.fromOffset(W, H), BackgroundColor3 = C.body, BorderSizePixel = 0 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
				Head = e("Frame", { Size = UDim2.fromOffset(W, HEAD), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, {
					C = e("UICorner", { CornerRadius = UDim.new(0, 16) }),
					G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.headTop, C.headBot) }),
					-- низ шапки прямой + тёмная кромка 5 px (как RA)
					Square = e("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, {
						G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.headTop:Lerp(C.headBot, 0.87), C.headBot) }),
					}),
					Edge = e("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = C.headEdge, BorderSizePixel = 0, ZIndex = 2 }),
					Icon = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(98, 66), Size = UDim2.fromOffset(104, 104), BackgroundTransparency = 1, Image = Window.Icon.thumbs, ZIndex = 3 }),
					Title = e(Txt.T, { text = TX.title, size = 46, font = T.Font.Heavy, stroke = 3.5, position = UDim2.fromOffset(164, 54), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left, z = 3 }),
					Sub = e(Txt.T, { text = string.format(TX.sub, v.name), size = 17, font = T.Font.Bold, stroke = 1.5, strokeColor = C.headEdge, position = UDim2.fromOffset(166, 101), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left, z = 3 }),
					X = e(Kit.Button, { variant = "red", size = Vector2.new(62, 58), icon = T.Icon.close_x, iconSize = 36, anchorPoint = Vector2.new(1, 0.5), position = UDim2.new(1, -22, 0, 62), onClick = fs.close, zIndex = 3 }),
				}),
				Card = e(Card, { visible = p.visible }),
				Like = e(Step, { order = 1, kind = "like", icon = Window.Icon.thumbs, title = TX.like[1], sub = TX.like[2], action = TX.like[3], state = st.like, onClick = fs.like }),
				Fav = e(Step, { order = 2, kind = "fav", icon = Window.Icon.star, title = TX.fav[1], sub = TX.fav[2], action = TX.fav[3], state = st.fav, onClick = fs.favorite }),
				Group = e(Step, { order = 3, kind = "group", icon = Window.Icon.group, title = TX.group[1], sub = string.format(TX.group[2], CFG.groupName), action = TX.group[3], state = st.group, onClick = fs.join }),
				Finish = e(Kit.Button, {
					variant = if ready then "yellow" else "disabled",
					disabled = not ready or st.claiming,
					size = Vector2.new(ROW_W, 98),
					text = if ready then TX.claim else string.format(TX.finish, n),
					textSize = if ready then 40 else 32,
					idleSweep = if ready then 3 else nil,
					sfx = if ready then "ui_confirm" else nil, -- ui-sfx 01.12: звук награды — на success от сервера
					position = UDim2.fromOffset(ROW_X, CARD_Y + CARD_H - 98),
					onClick = fs.claim,
				}, {
					Lock = if not ready
						then e("ImageLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Image = T.Icon.lock, ImageTransparency = 0.25, ZIndex = 8 })
						else nil,
				}),
			}),
		}),
	}
end

local function useFreeSkin(fs: any): any
	local st, setSt = React.useState(fs.getState())
	React.useEffect(function()
		setSt(table.clone(fs.getState()))
		return fs.subscribe(function(s)
			setSt(table.clone(s))
		end)
	end, {})
	return st
end

-- Тот же экземпляр модуля, что запускает LobbyHubBoot (PlayerScripts.client), — общее состояние.
local cachedClient: any = nil
local function clientModule(): any
	if cachedClient then
		return cachedClient
	end
	local lp = game:GetService("Players").LocalPlayer
	local ps = lp and lp:FindFirstChild("PlayerScripts")
	local node: Instance? = ps and ps:FindFirstChild("client")
	node = node and node:FindFirstChild("lobby")
	node = node and node:FindFirstChild("FreeSkinClient")
	if node and node:IsA("ModuleScript") then
		local ok, r = pcall(require, node)
		if ok then
			cachedClient = r
			return r
		end
		warn(`[FreeSkin] {r}`)
	end
	return nil
end
Window.client = clientModule

-- Тосты окна: подсказки шагов, ошибки и итог Claim (через EcoToast).
local function useNotices(fs: any)
	React.useEffect(function()
		local c = fs.Notice:Connect(function(key: string)
			local name = skinView().name
			if key == "likeHint" then
				EcoData.Toast:Fire({ text = TX.likeHint, color = T.C.hint })
			elseif key == "pending" then
				EcoData.Toast:Fire({ text = TX.pending, color = T.C.hint })
			elseif key == "group" then
				EcoData.Toast:Fire({ text = TX.group_, color = T.C.negative })
			elseif key == "success" then
				EcoData.sfx("ui_level_up") -- ui-sfx 01.12: скин получен
				EcoData.Toast:Fire({ text = string.format(TX.claimed, name), color = T.C.positiveHi })
			elseif key == "busy" then
				EcoData.Toast:Fire({ text = TX.busy })
			else
				EcoData.Toast:Fire({ text = if key == "already" then TX.already else TX.failed, color = T.C.negative })
			end
		end)
		return function()
			c:Disconnect()
		end
	end, {})
end

function Window.Root(p: { inLobby: boolean })
	local fs = clientModule()
	if not fs then
		return nil
	end
	return e(Window.Mounted, { fs = fs, inLobby = p.inLobby })
end

function Window.Mounted(p: { fs: any, inLobby: boolean })
	local st = useFreeSkin(p.fs)
	useNotices(p.fs)
	local visible = st.open and p.inLobby and not st.claimed
	React.useEffect(function()
		if st.open and not p.inLobby then
			p.fs.close()
		end
	end, { p.inLobby })
	local wasVisible = React.useRef(false)
	React.useEffect(function()
		if visible and not wasVisible.current then
			Kit.Sfx.open()
		end
		wasVisible.current = visible
	end, { visible })
	local mounted = PageFrame.usePresence(visible, 0.2)
	if not mounted then
		return nil
	end
	return e(Canvas, {
		zIndex = 45,
		render = function(m: any)
			return Body({ st = st, fs = p.fs, inLobby = p.inLobby, m = m, visible = visible })
		end,
	})
end

-- Кнопка FREE SKIN в HUD лобби (сбоку, как RA): 3D-подарок + подпись + бейдж «1». Нет после получения награды.
local function Side(p: { fs: any, position: UDim2 })
	local st = useFreeSkin(p.fs)
	if st.claimed then
		return nil
	end
	return e("Frame", { Name = "FreeSkinSide", AnchorPoint = Vector2.new(1, 1), Position = p.position, Size = UDim2.fromOffset(120, 136), BackgroundTransparency = 1 }, {
		-- тёмная полоса подписи, как у дока (иконка выступает над ней)
		Bar = e("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(120, 60), BackgroundColor3 = T.C.dock, BackgroundTransparency = 0.1, BorderSizePixel = 0 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
		}),
		Item = e("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(104, 136), BackgroundTransparency = 1, ZIndex = 2 }, {
			D = e(Kit.DockItem, { icon = EcoData.Icon.gift, label = TX.sideLabel, badge = 1, onClick = p.fs.open }),
		}),
	})
end

function Window.SideButton(p: { position: UDim2 })
	local fs = clientModule()
	if not fs then
		return nil
	end
	return e(Side, { fs = fs, position = p.position })
end

return Window
