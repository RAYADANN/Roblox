--!strict
-- Settings → Crosshair (RA 21). Слева панель: Style (Cross / Cross + dot / Dot / T-shape — карточки с живым прицелом),
-- Color (7 кружков), Size / Thickness / Gap / Opacity (14 делений), Outline / Centre dot / Kick when firing, RESET.
-- Справа — живое превью: копия текущей карты (workspace.Map, иначе лобби) во ViewportFrame с точки спавна, белая рамка,
-- чип с именем карты; клик по превью — «тестовый бросок»: отдача прицела + хитмаркер, как в HUD.
-- Прицел рисует тот же CrosshairShape, что и HUD (ra/hud/Crosshair) — что видно здесь, то и в матче.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.Parent.hud.HudKit)
local CrosshairShape = require(script.Parent.Parent.hud.CrosshairShape)
local CrosshairMorph = require(script.Parent.Parent.hud.CrosshairMorph)
local ArenaMotion = require(script.Parent.Parent.Parent.arena.Motion)
local Cfg = require(script.Parent.SettingsConfig)
local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)
local e = React.createElement
local Tokens = Kit.Tokens

export type Props = {
	settings: any,
	actions: any,
	position: UDim2, -- левый верх группы (панель + превью), design px
	visible: boolean,
}

-- Раскладка = px RA 21_settings_crosshair (кадр 1009; холст окна = высота/1009). ui-polish 22.11:
-- панель 748×738, превью 677×384 на 848 правее панели и на 25 ниже её верха, шаг строк 56, карточка стиля 160×110,
-- кружок цвета 42 (шаг 58), деление 15 (шаг 18,7). Кегли: подписи строк прописная 12 px → 21.
local PANEL_W, PANEL_H = 748, 738
local PREV_X, PREV_W, PREV_H, PREV_Y = 848, 677, 384, 25
local LABEL_X, CTRL_X = 0, 174
local ROW_STEP = 56
local MAX_PARTS = 1800
local VIEW_RADIUS = 420

local function label(text: string, y: number, h: number?)
	return e("TextLabel", {
		Position = UDim2.fromOffset(LABEL_X, y),
		Size = UDim2.fromOffset(160, h or 48),
		BackgroundTransparency = 1,
		FontFace = Tokens.Font.ExtraBold,
		Text = text,
		TextSize = 21,
		TextColor3 = Tokens.C.white,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

-- hover / press — пружины кита; рамка выбора и подсветка перетекают (Motion), без мгновенных смен.
local function usePressable()
	local sc, scM = Kit.Motion.useMotor(1)
	local hov, hovM = Kit.Motion.useMotor(0)
	local M = Kit.Motion
	return sc, hov, {
		[React.Event.MouseEnter] = function()
			M.hover(scM, 1.04)
			M.to(hovM, 1, M.D.hover)
		end,
		[React.Event.MouseLeave] = function()
			M.release(scM, 1)
			M.to(hovM, 0, M.D.hover)
		end,
		[React.Event.MouseButton1Down] = function()
			M.press(scM, 0.94)
		end,
		[React.Event.MouseButton1Up] = function()
			M.release(scM, 1.04)
		end,
	}
end

local function StyleCard(p: { id: string, text: string, cfg: any, selected: boolean, x: number, onClick: () -> () })
	local c = table.clone(p.cfg)
	c.style = p.id
	local sel = Kit.Motion.useAnimated(if p.selected then 1 else 0, Kit.Motion.D.tab)
	local sc, hov, handlers = usePressable()
	local props: { [any]: any } = {
		Name = "Style_" .. p.id,
		Position = UDim2.fromOffset(p.x, 19),
		Size = UDim2.fromOffset(160, 112),
		BackgroundColor3 = hov:map(function(h: number)
			return Color3.fromHex("#2A2D35"):Lerp(Color3.fromHex("#353944"), h)
		end),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		[React.Event.Activated] = p.onClick,
	}
	for k, v in handlers do
		props[k] = v
	end
	return e("TextButton", props, {
		Scale = e("UIScale", { Scale = sc }),
		C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		S = e("UIStroke", {
			Color = Tokens.C.white,
			Thickness = 3,
			Transparency = sel:map(function(v: number)
				return 1 - v
			end),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Shape = e("Frame", { Size = UDim2.new(1, 0, 1, -26), BackgroundTransparency = 1 }, {
			X = e(CrosshairMorph, { cfg = c }),
		}),
		T = e("TextLabel", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -7),
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.Bold,
			Text = p.text,
			TextSize = 14, -- RA: прописная 8 px → 14
			TextColor3 = Tokens.C.textSecondary,
		}),
	})
end

local function Swatch(p: { color: Color3, selected: boolean, x: number, onClick: () -> () })
	-- RA: кружок 42, выбранный — 48 с белым кольцом; рост и кольцо перетекают
	local sel = Kit.Motion.useAnimated(if p.selected then 1 else 0, nil, "pop")
	local sc, _, handlers = usePressable()
	local props: { [any]: any } = {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(p.x + 21, 172),
		Size = sel:map(function(v: number)
			local d = 42 + 6 * v
			return UDim2.fromOffset(d, d)
		end),
		BackgroundColor3 = p.color,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		[React.Event.Activated] = p.onClick,
	}
	for k, v in handlers do
		props[k] = v
	end
	return e("TextButton", props, {
		Scale = e("UIScale", { Scale = sc }),
		C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		S = e("UIStroke", {
			Color = sel:map(function(v: number)
				return Color3.fromHex("#0F1014"):Lerp(Tokens.C.white, math.clamp(v, 0, 1))
			end),
			Thickness = sel:map(function(v: number)
				return 2 + 2 * math.clamp(v, 0, 1)
			end),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
	})
end

-- Копия карты для превью (один раз при монтировании): части в радиусе VIEW_RADIUS от точки спавна.
local function hasParts(inst: Instance): boolean
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			return true
		end
	end
	return false
end

-- Карта стримится (StreamingEnabled): из лобби её части у клиента не загружены — просим загрузить область вокруг
-- центра карты (RequestStreamAroundAsync); не вышло — превью лобби.
local function pickSource(): Instance?
	local map = Workspace:FindFirstChild("Map")
	if map and not hasParts(map) and map:IsA("Model") then
		local p = Players.LocalPlayer
		pcall(function()
			p:RequestStreamAroundAsync(map:GetPivot().Position, 6)
		end)
		local spawns = map:FindFirstChild("Spawns", true)
		local sp = spawns and spawns:GetChildren()[1]
		if sp and sp:IsA("BasePart") then
			pcall(function()
				p:RequestStreamAroundAsync(sp.Position, 6)
			end)
		end
	end
	if map and hasParts(map) then
		return map
	end
	return Workspace:FindFirstChild("Lobby")
end

local function buildPreview(vpf: ViewportFrame): (string, CFrame?)
	local src = pickSource()
	if not src then
		return "", nil
	end
	local camCf: CFrame? = nil
	local spawns = src:FindFirstChild("Spawns", true)
	local sp: Instance? = spawns and spawns:GetChildren()[1]
	if sp and sp:IsA("BasePart") then
		local look = Vector3.new(sp.CFrame.LookVector.X, 0, sp.CFrame.LookVector.Z)
		look = if look.Magnitude > 1e-3 then look.Unit else Vector3.zAxis
		local pos = sp.Position + Vector3.new(0, sp.Size.Y / 2 + 5.5, 0)
		camCf = CFrame.lookAt(pos, pos + look * 10 + Vector3.new(0, -0.6, 0))
	elseif sp and sp:IsA("Attachment") then
		camCf = sp.WorldCFrame + Vector3.new(0, 5.5, 0)
	else
		local cf, size
		if src:IsA("Model") then
			cf, size = src:GetBoundingBox()
		else
			cf, size = CFrame.new(), Vector3.new(80, 20, 80)
			local first = src:FindFirstChildWhichIsA("BasePart", true)
			if first then
				cf = first.CFrame
			end
		end
		camCf = CFrame.lookAt(cf.Position + Vector3.new(0, size.Y * 0.3, size.Z * 0.45), cf.Position)
	end
	local wm = Instance.new("WorldModel")
	local n = 0
	local at = (camCf :: CFrame).Position
	for _, d in src:GetDescendants() do
		if n >= MAX_PARTS then
			break
		end
		if d:IsA("BasePart") and d.Transparency < 0.95 and (d.Position - at).Magnitude < VIEW_RADIUS then
			local ok, c = pcall(function()
				return d:Clone()
			end)
			if ok and c then
				for _, ch in c:GetChildren() do
					if not (ch:IsA("Decal") or ch:IsA("Texture") or ch:IsA("SpecialMesh") or ch:IsA("SurfaceAppearance")) then
						ch:Destroy()
					end
				end
				c.Anchored = true
				c.Parent = wm
				n += 1
			end
		end
	end
	wm.Parent = vpf
	local name = src:GetAttribute("DisplayName") or Workspace:GetAttribute("MapName") or src.Name
	if src.Name == "Map" then
		local id = src:GetAttribute("MapId")
		name = src:GetAttribute("DisplayName") or (if type(id) == "string" then id else "Arena")
	end
	return tostring(name), camCf
end

local function hitState(age: number): (number, number, number)
	if age < 0 or age > 0.35 then
		return 0, 0, 0
	end
	local a = HudKit.ease(age / 0.1)
	local vis = if age < 0.25 then 1 else 1 - HudKit.ease((age - 0.25) / 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return 70 - 30 * a, 60 - 30 * a, vis
end

local function Preview(p: { cfg: any, hitMarkers: boolean, x: number })
	local clock = ArenaMotion.useClock()
	local vpRef = React.useRef(nil :: ViewportFrame?)
	local camRef = React.useRef(nil :: Camera?)
	local mapName, setMapName = React.useState("")
	local fireAt, setFireAt = React.useState(-math.huge)
	React.useEffect(function()
		local vpf = vpRef.current
		if not vpf then
			return nil
		end
		local cam = Instance.new("Camera")
		cam.FieldOfView = 70
		cam.Parent = vpf
		vpf.CurrentCamera = cam
		camRef.current = cam
		local th = task.defer(function()
			local ok, name, cf = pcall(buildPreview, vpf)
			if ok and cf then
				cam.CFrame = cf
				setMapName(string.upper(name))
			elseif not ok then
				warn("[Settings] превью карты: " .. tostring(name))
			end
		end)
		return function()
			pcall(task.cancel, th)
			for _, c in vpf:GetChildren() do
				if c:IsA("WorldModel") or c:IsA("Camera") then
					c:Destroy()
				end
			end
		end
	end, {})
	local kick = if p.cfg.kick
		then clock:map(function(now: number)
			local age = now - fireAt
			if age < 0 or age > 0.15 then
				return 0
			end
			return 6 * (1 - HudKit.ease(age / 0.15))
		end)
		else nil
	local blades: { [string]: any } = {}
	if p.hitMarkers then
		for i, ang in { 45, 135, 225, 315 } do
			local r = math.rad(ang)
			blades["B" .. i] = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = clock:map(function(now: number)
					local _, rad = hitState(now - fireAt)
					return UDim2.new(0.5, rad * math.sin(r), 0.5, -rad * math.cos(r))
				end),
				Size = clock:map(function(now: number)
					local len = hitState(now - fireAt)
					return UDim2.fromOffset(len * 0.33, len)
				end),
				Rotation = ang + 180,
				BackgroundTransparency = 1,
				Image = Tokens.Icon.hit_blade,
				ImageColor3 = HudKit.C.hit,
				ImageTransparency = clock:map(function(now: number)
					local _, _, v = hitState(now - fireAt)
					return 1 - v
				end),
				ZIndex = 5,
			})
		end
	end
	return e("Frame", {
		Name = "Preview",
		Position = UDim2.fromOffset(p.x, 0),
		Size = UDim2.fromOffset(PREV_W, PREV_H + 40),
		BackgroundTransparency = 1,
	}, {
		Box = e("TextButton", {
			Size = UDim2.fromOffset(PREV_W, PREV_H),
			BackgroundColor3 = Color3.fromHex("#8FC3EE"),
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ClipsDescendants = true,
			[React.Event.Activated] = function()
				setFireAt(os.clock())
			end,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			S = e("UIStroke", { Color = Tokens.C.white, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Sky = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("#5FA8E8"), Color3.fromHex("#CFE6F7")) }),
			View = e("ViewportFrame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Ambient = Color3.fromRGB(170, 170, 180),
				LightColor = Color3.fromRGB(255, 250, 240),
				LightDirection = Vector3.new(-0.4, -1, -0.3),
				ref = vpRef,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0, 12) }) }),
			Chip = if mapName ~= ""
				then e("TextLabel", {
					Position = UDim2.fromOffset(14, 14),
					Size = UDim2.fromOffset(0, 34),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = Color3.fromHex("#14161B"),
					BackgroundTransparency = 0.15,
					FontFace = Tokens.Font.ExtraBold,
					Text = mapName,
					TextSize = 16, -- RA: прописная 9 px → 16
					TextColor3 = Tokens.C.white,
					ZIndex = 4,
				}, {
					C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					P = e("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }),
				})
				else nil,
			Cross = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, {
				X = e(CrosshairMorph, { cfg = p.cfg, kick = kick, zIndex = 4 }), -- плавный морф при любой смене
				Blades = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, blades),
			}),
		}),
		Hint = e("TextLabel", {
			Position = UDim2.fromOffset(0, PREV_H + 12),
			Size = UDim2.fromOffset(PREV_W, 20),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.Bold,
			Text = Cfg.Text.previewHint,
			TextSize = 16, -- RA: прописная 9 px → 16
			TextColor3 = Tokens.C.textSecondary,
		}, { S = e("UIStroke", { Color = Tokens.C.outline, Thickness = 1, Transparency = 0.5 }) }),
	})
end

local function CrosshairTab(props: Props)
	local c = props.settings.crosshair
	local set = function(key: string, v: any)
		props.actions.set("crosshair", key, v)
	end
	local kids: { [string]: any } = {
		Style = label("Style", -19, 28),
		Color = label("Color", 172 - 24),
	}
	for i, st in Cfg.Styles do
		kids["S" .. i] = e(StyleCard, {
			id = st.id,
			text = st.label,
			cfg = c,
			selected = c.style == st.id,
			x = (i - 1) * 168,
			onClick = function()
				set("style", st.id)
			end,
		})
	end
	for i, col in SettingsSchema.CrosshairColors do
		kids["Col" .. i] = e(Swatch, {
			color = col,
			selected = c.color == i,
			x = CTRL_X + (i - 1) * 58,
			onClick = function()
				set("color", i)
			end,
		})
	end
	local S = SettingsSchema
	local sliders = {
		{ key = "size", text = "Size", fmt = function(v: number)
			return tostring(S.crossSize(v))
		end },
		{ key = "thickness", text = "Thickness", fmt = function(v: number)
			return tostring(S.crossThickness(v))
		end },
		{ key = "gap", text = "Gap", fmt = function(v: number)
			return tostring(S.crossGap(v))
		end },
		{ key = "opacity", text = "Opacity", fmt = function(v: number)
			return tostring(math.floor(S.crossOpacity(v) * 100 + 0.5)) .. "%"
		end },
	}
	for i, sl in sliders do
		local y = 240 - 24 + (i - 1) * ROW_STEP
		kids["L" .. sl.key] = label(sl.text, y)
		kids["Sl" .. sl.key] = e(Kit.SegmentSlider, {
			steps = S.Steps.crosshair,
			value = c[sl.key],
			segW = 15,
			gap = 3.7,
			format = sl.fmt,
			position = UDim2.fromOffset(CTRL_X, y),
			onChange = function(v: number)
				set(sl.key, math.max(if sl.key == "gap" then 0 else 1, v))
			end,
		})
	end
	for i, t in { { key = "outline", text = "Outline" }, { key = "dot", text = "Centre dot" }, { key = "kick", text = "Kick when firing" } } do
		local y = 469 - 24 + (i - 1) * ROW_STEP
		kids["L" .. t.key] = label(t.text, y)
		kids["T" .. t.key] = e(Kit.OnOff, {
			on = c[t.key] == true,
			position = UDim2.fromOffset(CTRL_X + 12, y + 2),
			onChange = function(on: boolean)
				set(t.key, on)
			end,
		})
	end
	kids.Reset = e(Kit.Button, {
		variant = "grey",
		size = Vector2.new(224, 56),
		text = Cfg.Text.reset,
		textSize = 23, -- RA: прописная 13 px → 23
		position = UDim2.fromOffset(0, 624),
		onClick = function()
			props.actions.reset("crosshair")
		end,
	})
	kids.Saves = e("TextLabel", {
		Position = UDim2.fromOffset(245, 631),
		Size = UDim2.fromOffset(300, 40),
		BackgroundTransparency = 1,
		FontFace = Tokens.Font.Bold,
		Text = Cfg.Text.savesOwn,
		TextSize = 16, -- RA: прописная 9 px → 16
		TextColor3 = Tokens.C.textSecondary,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	return e("Frame", {
		Name = "Crosshair",
		Position = props.position,
		Size = UDim2.fromOffset(PREV_X + PREV_W, PANEL_H),
		BackgroundTransparency = 1,
	}, {
		Left = e(Kit.Appear, {
			visible = props.visible,
			index = 1,
			size = UDim2.fromOffset(PANEL_W, PANEL_H),
			position = UDim2.fromOffset(0, 0),
		}, {
			P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), padding = 33 }, kids), -- контент: +23 слева, +33 сверху (RA)
		}),
		-- превью без CanvasGroup (Appear): ViewportFrame внутри CanvasGroup рисуется ненадёжно
		Right = e("Frame", {
			Visible = props.visible,
			Size = UDim2.fromOffset(PREV_W, PREV_H + 60),
			Position = UDim2.fromOffset(PREV_X, PREV_Y),
			BackgroundTransparency = 1,
		}, {
			Pv = e(Preview, { cfg = c, hitMarkers = props.settings.hud.hitMarkers, x = 0 }),
		}),
	})
end

return { Component = CrosshairTab, WIDTH = PREV_X + PREV_W, HEIGHT = PANEL_H }
