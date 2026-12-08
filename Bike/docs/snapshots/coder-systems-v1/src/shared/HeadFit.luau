--!strict
-- HeadFit (coder helmet-fix 11.11): посадка нашей головной экипировки (слот Head: шлемы, шапки, короны) ПОВЕРХ
-- аватарных шляп/волос. Аксессуары аватара не трогаем: наш предмет поднимается над их верхом (bounding box в
-- пространстве головы) и, если шляпа шире, чуть увеличивается. Считается аналитически по аттачментам (не по
-- текущей позиции Handle — на сервере она догоняет сварку на следующем шаге), поэтому работает и на живом
-- персонаже (server/Util/Gear), и на анкерном клоне превью (client/ui/util/Cosmetics).
-- Prepare() вызывать на СВЕЖЕМ клоне ассета до AddAccessory/позирования: меняет HatAttachment и размеры деталей.
local HeadFit = {}

HeadFit.SINK = 0.12 -- насколько предмет может «примять» шляпу/волосы, studs
HeadFit.MAX_LIFT = 3 -- предел подъёма, studs (огромные шляпы не уносят шлем в небо)
HeadFit.MAX_SCALE = 1.25 -- предел увеличения по ширине
HeadFit.REFIT_DELAY = 0.5 -- сервер: повторная посадка после спавна/смены, с
HeadFit.SHELL = 0.06 -- толщина стенки нашего предмета (внутренняя полуширина = внешняя − SHELL)

local function headOf(char: Model): BasePart?
	local h = char:FindFirstChild("Head")
	return if h and h:IsA("BasePart") then h else nil
end

-- CFrame аттачмента тела `name` в пространстве головы (ищем только у частей тела — не внутри аксессуаров)
local function bodyAtt(char: Model, head: BasePart, name: string): (CFrame?, BasePart?)
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			local a = p:FindFirstChild(name)
			if a and a:IsA("Attachment") then
				return head.CFrame:ToObjectSpace(p.CFrame) * a.CFrame, p
			end
		end
	end
	return nil, nil
end

local function handleAtt(acc: Accessory): (BasePart?, Attachment?)
	local h = acc:FindFirstChild("Handle")
	if not (h and h:IsA("BasePart")) then
		return nil, nil
	end
	for _, c in h:GetChildren() do
		if c:IsA("Attachment") then
			return h, c
		end
	end
	return h, nil
end

-- верх и полуширина (max |x|,|z|) всех деталей аксессуара в пространстве головы; onHeadOnly — только если
-- аксессуар крепится к Head (шляпа/волосы, а не рюкзак)
local function bounds(char: Model, head: BasePart, acc: Accessory, onHeadOnly: boolean): (number?, number)
	local h, att = handleAtt(acc)
	if not (h and att) then
		return nil, 0
	end
	local body, part = bodyAtt(char, head, att.Name)
	if not body or (onHeadOnly and part ~= head) then
		return nil, 0
	end
	local hcf = body * att.CFrame:Inverse()
	local top, half = -math.huge, 0
	for _, p in acc:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf = hcf * h.CFrame:ToObjectSpace(p.CFrame)
			local s = p.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local c = cf * Vector3.new(s.X * sx, s.Y * sy, s.Z * sz)
						top = math.max(top, c.Y)
						half = math.max(half, math.abs(c.X), math.abs(c.Z))
					end
				end
			end
		end
	end
	if top == -math.huge then
		return nil, 0
	end
	return top, half
end

-- верх «сиденья» (макушка головы) в пространстве головы
local function seatY(char: Model, head: BasePart): number
	local hat = bodyAtt(char, head, "HatAttachment")
	return if hat then hat.Position.Y else head.Size.Y / 2
end

-- верх и полуширина аватарных аксессуаров на голове (наши SnowGear не считаются)
function HeadFit.AvatarTop(char: Model): (number?, number)
	local head = headOf(char)
	if not head then
		return nil, 0
	end
	local top: number?, half = nil, 0
	for _, d in char:GetChildren() do
		if d:IsA("Accessory") and d:GetAttribute("SnowGear") == nil then
			local t, w = bounds(char, head, d, true)
			if t then
				top = math.max(top or -math.huge, t)
				half = math.max(half, w)
			end
		end
	end
	return top, half
end

-- масштаб всего аксессуара вокруг его аттачмента (свежий клон, вне персонажа)
local function scaleAcc(acc: Accessory, h: BasePart, att: Attachment, k: number)
	local welds = {}
	for _, w in acc:GetDescendants() do
		if w:IsA("WeldConstraint") and w.Enabled then
			w.Enabled = false
			table.insert(welds, w)
		end
	end
	local pivot = h.CFrame * att.CFrame
	for _, p in acc:GetDescendants() do
		if p:IsA("BasePart") and p ~= h then
			local rel = pivot:ToObjectSpace(p.CFrame)
			p.Size *= k
			p.CFrame = pivot * (CFrame.new(rel.Position * k) * rel.Rotation)
		end
	end
	h.Size *= k
	att.Position *= k
	h.CFrame = pivot * att.CFrame:Inverse()
	for _, p in acc:GetDescendants() do
		if p:IsA("SpecialMesh") then
			p.Scale *= k
		end
	end
	for _, w in welds do
		w.Enabled = true
	end
end

-- Высоты поверхности аватарных аксессуаров головы (пространство головы) лучами сверху вниз по кругам радиусов
-- `rings` (×8 направлений) + центр. probe — модель в Workspace/WorldModel с теми же аксессуарами (живой персонаж;
-- для анкерного клона превью — живой персонаж игрока). Возвращает { {rho, y} } или nil, если лучи не работают.
local function profile(probe: Model, top: number, bottom: number, rings: { number }): { { number } }?
	local head = headOf(probe)
	local world = probe:FindFirstAncestorWhichIsA("WorldRoot")
	if not (head and world) then
		return nil
	end
	local parts: { BasePart } = {}
	local saved: { [BasePart]: boolean } = {}
	for _, d in probe:GetChildren() do
		if d:IsA("Accessory") and d:GetAttribute("SnowGear") == nil then
			local h, att = handleAtt(d)
			local part: BasePart? = nil
			if h and att then
				local _cf, bp = bodyAtt(probe, head, att.Name)
				part = bp
			end
			if part == head then
				for _, p in d:GetDescendants() do
					if p:IsA("BasePart") and p.Transparency < 1 then
						table.insert(parts, p)
						saved[p] = p.CanQuery
						p.CanQuery = true
					end
				end
			end
		end
	end
	if #parts == 0 then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = parts
	local out = {}
	local dir = head.CFrame:VectorToWorldSpace(Vector3.new(0, bottom - top, 0))
	for _, rho in rings do
		local n = if rho <= 0 then 1 else 8
		for i = 1, n do
			local a = (i - 1) / n * math.pi * 2
			local o = head.CFrame:PointToWorldSpace(Vector3.new(math.cos(a) * rho, top, math.sin(a) * rho))
			local r = world:Raycast(o, dir, params)
			if r then
				table.insert(out, { rho, head.CFrame:PointToObjectSpace(r.Position).Y })
			end
		end
	end
	for p, v in saved do
		p.CanQuery = v
	end
	return out
end

-- Подготовить свежий клон головного предмета `acc` для `char`: подъём над шляпой/волосами и расширение.
-- Купол предмета считаем эллипсоидом: внутренняя макушка на макушке головы, полуоси = внутренняя полуширина
-- (Rx) и Ry = Rx. Каждая точка поверхности шляпы внутри Rx должна оказаться под куполом — отсюда подъём; то, что
-- шире купола (рожки, поля), остаётся торчать снаружи. Лучи не сработали → подъём по верху bounding box.
-- probe — где пускать лучи (по умолчанию сам char). Возвращает (lift, scale).
function HeadFit.Prepare(char: Model, acc: Accessory, probe: Model?): (number, number)
	local head = headOf(char)
	local h, att = handleAtt(acc)
	if not (head and h and att) then
		return 0, 1
	end
	local avTop, avHalf = HeadFit.AvatarTop(char)
	if not avTop then
		return 0, 1
	end
	local seat = seatY(char, head)
	if avTop - HeadFit.SINK <= seat then
		return 0, 1
	end
	local _, ownHalf = bounds(char, head, acc, false)
	local inner = math.max(ownHalf - HeadFit.SHELL, 0.3)
	local k = if avHalf > inner then math.clamp(avHalf / inner, 1, HeadFit.MAX_SCALE) else 1
	local rx = inner * k
	local ry = rx
	local cy = seat - ry -- центр купола при нулевом подъёме
	local prof = profile(probe or char, avTop + 0.5, seat - 0.5, { 0, rx * 0.35, rx * 0.65, rx * 0.9 })
	local lift = 0
	if prof and #prof > 0 then
		for _, s in prof do
			local rho, y = s[1], s[2]
			local dome = cy + ry * math.sqrt(math.max(0, 1 - (rho / rx) ^ 2))
			lift = math.max(lift, y - dome)
		end
		lift -= HeadFit.SINK
	else
		lift = avTop - HeadFit.SINK - seat
	end
	lift = math.clamp(lift, 0, HeadFit.MAX_LIFT)
	if lift <= 0 then
		return 0, 1
	end
	if k > 1 then
		scaleAcc(acc, h, att, k)
	end
	-- AccessoryWeld: Handle = bodyAtt * accAtt⁻¹ → accAtt * (0,−lift,0) поднимает предмет на lift вдоль «вверх» головы
	att.CFrame = att.CFrame * CFrame.new(0, -lift, 0)
	acc:SetAttribute("HeadFitLift", lift)
	acc:SetAttribute("HeadFitScale", k)
	return lift, k
end

return HeadFit
