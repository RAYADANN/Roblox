--!strict
-- Общие мелочи HUD v4: текст с обводкой, кривые по времени, видимость → прозрачность, аватар-плитка.
-- Все размеры — design px холста 1080p (масштаб делает HudCanvas).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Parent.kit.Tokens)
local e = React.createElement

local HudKit = {}

HudKit.C = {
	outline = Tokens.C.outline,
	white = Color3.new(1, 1, 1),
	gold = Color3.fromHex("#FFD84A"),
	goldFrame = Color3.fromHex("#FFC23A"),
	bronze = Color3.fromHex("#F09A5A"),
	red = Color3.fromHex("#FF3A4A"),
	redTimer = Color3.fromHex("#FF5A6A"),
	coral = Color3.fromHex("#FF5A4A"),
	hit = Color3.fromHex("#FF3A5A"),
	chip = Color3.fromHex("#1A1C22"),
	chipDark = Color3.fromHex("#16181E"),
	tileRed = Color3.fromHex("#DF4549"),
	tileYou = Color3.fromHex("#477FB0"),
	avatarBg = Color3.fromHex("#4A5060"), -- coder-ra 27.11: единый фон аватарки (игрок/бот), без красной заливки
	navy = Color3.fromHex("#1A1D2E"),
	victimRed = Color3.fromHex("#E0283A"),
	green = Color3.fromHex("#7EE13A"),
	xpEmpty = Color3.fromHex("#1A1D24"),
	ammo = Color3.fromHex("#FFB82E"),
}

-- Кривая 0..1 по доле времени
function HudKit.ease(a: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): number
	return TweenService:GetValue(math.clamp(a, 0, 1), style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
end

-- Доля [t0, t0+d] → 0..1 с кривой
function HudKit.seg(age: number, t0: number, d: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): number
	return HudKit.ease((age - t0) / math.max(d, 1e-3), style, dir)
end

-- Базовая прозрачность base при видимости vis (0 — скрыт, 1 — виден)
function HudKit.tr(base: number, vis: number): number
	return 1 - (1 - base) * math.clamp(vis, 0, 1)
end

-- Свойство-binding или число → функция от числа
function HudKit.map(v: any, fn: (number) -> any): any
	if type(v) == "number" then
		return fn(v)
	end
	return v:map(fn)
end

export type TextProps = {
	text: any,
	size: number,
	color: any?,
	font: Font?,
	stroke: number?, -- толщина обводки (нет — без обводки)
	strokeColor: Color3?,
	vis: any?, -- видимость 0..1 (число или binding)
	position: any?,
	anchor: Vector2?,
	box: any?, -- UDim2 размера; нет — AutomaticSize XY
	xAlign: Enum.TextXAlignment?,
	z: number?,
	order: number?,
	rotation: any?,
	name: string?,
}

function HudKit.Text(p: TextProps)
	local vis = p.vis or 1
	return e("TextLabel", {
		Name = p.name,
		BackgroundTransparency = 1,
		FontFace = p.font or Tokens.Font.ExtraBold,
		Text = p.text,
		TextSize = p.size,
		TextColor3 = p.color or HudKit.C.white,
		TextTransparency = HudKit.map(vis, function(v)
			return 1 - v
		end),
		Position = p.position,
		AnchorPoint = p.anchor,
		Size = p.box or UDim2.fromOffset(0, 0),
		-- box с нулевой шириной = фиксированная высота, ширина по тексту
		AutomaticSize = if not p.box then Enum.AutomaticSize.XY
			elseif p.box.X.Scale == 0 and p.box.X.Offset == 0 then Enum.AutomaticSize.X
			else Enum.AutomaticSize.None,
		TextXAlignment = p.xAlign or Enum.TextXAlignment.Center,
		ZIndex = p.z,
		LayoutOrder = p.order,
		Rotation = p.rotation,
	}, {
		Stroke = if p.stroke
			then e("UIStroke", {
				Thickness = p.stroke,
				Color = p.strokeColor or HudKit.C.outline,
				LineJoinMode = Enum.LineJoinMode.Round,
				Transparency = HudKit.map(vis, function(v)
					return 1 - v
				end),
			})
			else nil,
	})
end

-- Картинка аватара: игрок — headshot его НАСТОЯЩЕГО аватара Roblox; бот (и тестовый игрок Studio, UserId ≤ 0) —
-- снимок головы его наряда RA (ReplicatedStorage.BA_Outfits, OutfitService; запасной — живая модель), пока нет — буква.
function HudKit.avatarImage(userId: number): string?
	if userId and userId > 0 then
		return `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
	end
	return nil
end

-- Снимки голов: "o<наряд>" / ключ участника → Model (голова + аксессуары у головы), кэш на сессию.
local headCache: { [string]: Model } = {}

local OUTFITS_FOLDER = "BA_Outfits" -- = shared/config/BotOutfits.FolderName

-- Модель наряда участника (сервер: OutfitService) или nil.
local function outfitModel(key: string): (Model?, string?)
	local f = ReplicatedStorage:FindFirstChild(OUTFITS_FOLDER)
	if not f then
		return nil, nil
	end
	local idx = f:GetAttribute((string.gsub(key, "%-", "m")))
	if typeof(idx) ~= "number" then
		return nil, nil
	end
	local m = f:FindFirstChild("Outfit" .. idx)
	if m and m:IsA("Model") then
		return m, "o" .. idx
	end
	return nil, nil
end

local function findParticipant(key: string): Model?
	local folder = Workspace:FindFirstChild("Participants")
	if not folder then
		return nil
	end
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("ParticipantKey") == key then
			return m
		end
	end
	return nil
end

local VISUAL = { Decal = true, SpecialMesh = true, SurfaceAppearance = true, Texture = true, WrapLayer = true }

local function strip(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	for _, d in part:GetDescendants() do
		if not VISUAL[d.ClassName] then
			d:Destroy()
		end
	end
end

local function headSnapshot(key: string?): Model?
	if not key or key == "" then
		return nil
	end
	local outfit, cacheKey = outfitModel(key)
	local ck = cacheKey or key
	local cached = headCache[ck]
	if cached then
		return cached
	end
	local model = outfit or findParticipant(key)
	local head = if model then model:FindFirstChild("Head") else nil
	if not model or not head or not head:IsA("BasePart") then
		return nil
	end
	local snap: Model? = nil
	pcall(function()
		local m = Instance.new("Model")
		m.Name = "HeadSnap"
		local h = head:Clone()
		if not h then
			return
		end
		strip(h)
		h.Parent = m
		m.PrimaryPart = h
		for _, acc in model:GetChildren() do
			if acc:IsA("Accessory") then
				local handle = acc:FindFirstChild("Handle")
				if handle and handle:IsA("BasePart") and (handle.Position - head.Position).Magnitude < 3 then
					local c = handle:Clone()
					if c then
						strip(c)
						c.Parent = m
					end
				end
			end
		end
		-- нормализуем: голова в начале координат, лицом к −Z
		m:PivotTo(CFrame.new()) -- PrimaryPart = голова
		snap = m
	end)
	if snap then
		headCache[ck] = snap
	end
	return snap
end

-- Голова бота во ViewportFrame: кадр по bounding box, свет спереди-сверху. Нет модели — буква.
local function BotHead(p: { botKey: string, size: number, vis: any, z: number?, corner: number?, fallback: any })
	local vpRef = React.useRef(nil :: ViewportFrame?)
	local ok, setOk = React.useState(headSnapshot(p.botKey) ~= nil)
	React.useEffect(function()
		local snap = headSnapshot(p.botKey)
		if not snap then
			-- модель могла ещё не появиться: пробуем раз в секунду
			local alive = true
			task.spawn(function()
				while alive and not headSnapshot(p.botKey) do
					task.wait(1)
				end
				if alive then
					setOk(true)
				end
			end)
			return function()
				alive = false
			end
		end
		local vp = vpRef.current
		if not vp then
			return nil
		end
		local clone = snap:Clone()
		clone.Parent = vp
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local bcf, bsize = clone:GetBoundingBox()
		local center = bcf.Position + Vector3.new(0, -0.05 * bsize.Y, 0)
		local half = math.max(bsize.X, bsize.Y) * 0.5
		local dist = half / math.tan(math.rad(15)) * 1.06 + bsize.Z * 0.5
		-- голова смотрит на −Z: камера спереди, чуть сверху
		cam.CFrame = CFrame.lookAt(center + Vector3.new(0, 0.12 * half, -dist), center)
		cam.Parent = vp
		vp.CurrentCamera = cam
		return function()
			clone:Destroy()
			cam:Destroy()
		end
	end, { p.botKey, ok } :: { any })
	if not ok then
		return p.fallback
	end
	return e("ViewportFrame", {
		ref = vpRef,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(140, 140, 150), -- coder-ra: было 190 — светлая кожа выгорала в белый
		LightColor = Color3.fromRGB(255, 250, 244),
		LightDirection = Vector3.new(0.35, -0.6, 1),
		ImageTransparency = HudKit.map(p.vis, function(v)
			return 1 - v
		end),
		ZIndex = p.z,
	}, { C = e("UICorner", { CornerRadius = UDim.new(0, p.corner or 6) }) })
end

function HudKit.Avatar(p: { userId: number, name: string, size: number, vis: any?, z: number?, corner: number?, botKey: string? }) -- botKey: ParticipantKey (prop «key» в React зарезервирован)
	local img = HudKit.avatarImage(p.userId)
	local vis = p.vis or 1
	local initial = string.upper(string.sub(p.name or "?", 1, 1))
	local letter = e(HudKit.Text, {
		text = initial,
		size = math.floor(p.size * 0.5),
		color = Color3.new(1, 1, 1),
		stroke = 2,
		vis = vis,
		box = UDim2.fromScale(1, 1),
		z = p.z,
	})
	local body: any
	if img then
		body = e("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = img,
			ImageTransparency = HudKit.map(vis, function(v)
				return 1 - v
			end),
			ZIndex = p.z,
		}, { C = e("UICorner", { CornerRadius = UDim.new(0, p.corner or 6) }) })
	elseif p.botKey and p.botKey ~= "" then
		body = e(BotHead, { botKey = p.botKey, size = p.size, vis = vis, z = p.z, corner = p.corner, fallback = letter })
	else
		body = letter
	end
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = p.z,
	}, { Body = body })
end

-- Стабильная функция «сейчас» → видимость элемента с жизнью life, входом fin и выходом fout
function HudKit.life(age: number, life: number, fin: number, fout: number): number
	if age < 0 or age >= life then
		return 0
	end
	if age < fin then
		return HudKit.ease(age / fin)
	end
	local left = life - age
	if left < fout then
		return HudKit.ease(left / fout, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	return 1
end

-- Держать элемент на экране ещё outTime после visible=false (для анимации выхода).
-- Возвращает (render, closingAt) — closingAt = os.clock() начала выхода или nil.
function HudKit.usePresence(visible: boolean, outTime: number): (boolean, number?)
	local closing, setClosing = React.useState(nil :: number?)
	local wasVisible = React.useRef(visible)
	React.useEffect(function()
		if wasVisible.current and not visible then
			local at = os.clock()
			setClosing(at)
			local thread = task.delay(outTime, function()
				setClosing(function(cur: number?)
					return if cur == at then nil else cur
				end)
			end)
			wasVisible.current = visible
			return function()
				task.cancel(thread)
			end
		end
		if visible then
			setClosing(nil)
		end
		wasVisible.current = visible
		return nil
	end, { visible })
	return visible or closing ~= nil, if visible then nil else closing
end

-- Последнее непустое значение (для анимации выхода карточек после того, как данные пропали)
function HudKit.useLast<T>(value: T?): T?
	local ref = React.useRef(value)
	if value ~= nil then
		ref.current = value
	end
	return ref.current
end

return HudKit
