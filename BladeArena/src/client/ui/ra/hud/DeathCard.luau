--!strict
-- RA C12: смерть и возрождение. Кинематографичный вход — две части, каждая по-своему (разбор RA по 60 fps,
-- 15,783 с = t 0, docs/reports/ui_v4_stage2_fix2.md):
--   0,000 малиновая вспышка экрана (#FF2A5A, 0,75 → 1 за 0,3 с);
--   ЧАСТЬ 1 — лента «💀 ELIMINATED» 0,067: «падает» на карточку сверху — 1,7 → 1, 14° → 3°, −40 px, 0,4 → 1 за 0,085 с
--     (Quad Out). Наше «вау»: шлейф из 2 копий (motion blur), перелёт 0,96 → 1 (Back), белая вспышка ленты,
--     искры от концов и тряска 7 px в момент удара (0,152);
--   ЧАСТЬ 2 — карточка 0,10: поднимается снизу +80 px, 0,87 → 1, fade 0,1 с, движение 0,2 с Quart Out;
--     внутри: аватар 0,18 pop 0,25 → 1 (Back) → имя 0,20 → нож-подпись 0,25 → цвет редкости заливает справа
--     налево 0,23–0,31 (диагональ 88 % → 58 %) → 3D-нож 0,30 справа +70 px, 0,75 → 1 (0,12 с) + тряска 3 px →
--     вспышка цвета 0,38 → блик по цвету 0,44–0,68 → ярлык редкости 0,45 pop 1,6 → 1;
--   кнопки: LOBBY 0,33 (подъём 40 px), RESPAWN 0,38 (подъём 52 px), fade.
-- RESPAWN: отсчёт до готовности сервера (MatchConfig.RespawnDelay = 2,0, как RA), заливка #B8F58A слева направо
-- с белой кромкой (Linear), keycap «Space»; на нуле — авто-возрождение (ArenaBridge).
-- Выход: fade + сдвиг 8 px вниз за 0,25 с Quad In.
-- Кнопки — в CanvasGroup с полями PAD со всех сторон: обводка, губа и hover 1,04 не обрезаются.
-- Хедшот (coder-hs2): красный тег HEADSHOT на карточке под оружием убийцы (death.headshot из KnifeKill).
-- Studio: атрибут LocalPlayer.BA_HudFreezeT (число, с) замораживает кадр анимации — для раскадровки.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Motion = require(script.Parent.Parent.Parent.arena.Motion)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

local CW, CH = 640, 164 -- карточка (RA k10: 646×163)
local GAP = 20 -- карточка → кнопки
local BH = 76 -- высота кнопок
local LOBBY_W, RESP_W = 200, 426
local PAD = 14 -- поля CanvasGroup кнопок

local LoadoutConfig: any = nil
pcall(function()
	LoadoutConfig = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("config"):WaitForChild("LoadoutConfig"))
end)

local function describe(key: string?): (string, string)
	if not key then
		return "KUNAI", "Common"
	end
	local knife, skin = string.match(key, "^([^@]+)@(.+)$")
	knife = knife or key
	local name, rarity = knife, "Common"
	if LoadoutConfig then
		local k = LoadoutConfig.get("Knife", knife)
		if k then
			name, rarity = k.name, k.rarity
		end
		if skin then
			local s = LoadoutConfig.get("Skin", key)
			if s then
				name, rarity = `{s.name} {name}`, s.rarity
			end
		end
	end
	return string.upper(name), rarity
end

export type Props = {
	death: ArenaTypes.Death,
	closingAt: number?,
	clock: any,
	touch: boolean,
	onRespawn: () -> (),
	onLobby: (() -> ())?,
	bottom: number, -- design px от низа холста до низа кнопок
}

-- Тайминги (с от вспышки), RA 15,783 с = кадр 0, разбор 60 fps (docs/reports/ui_v4_stage2_fix2.md)
local RIB_T0, RIB_D = 0.067, 0.085 -- лента: «удар» сверху
local RIB_IMPACT = RIB_T0 + RIB_D
local CARD_T0, CARD_D = 0.10, 0.20 -- карточка: подъём
local WIPE_T0, WIPE_D = 0.23, 0.08 -- цвет редкости заливает справа налево
local KNIFE_T0, KNIFE_D = 0.30, 0.12

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local IS_STUDIO = RunService:IsStudio()

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Лента ELIMINATED в момент age: масштаб, поворот, сдвиг, непрозрачность.
-- RA: 1,7 → 1 и 14° → 3° за 5 кадров (Quad Out), сверху (−40 px). Наше «вау»: перелёт до 0,96 и отскок к 1.
local function ribbonAt(age: number): (number, number, number, number, number)
	local a = age - RIB_T0
	if a < 0 then
		return 1.7, 14, -10, -40, 0
	end
	if a < RIB_D then
		local u = HudKit.ease(a / RIB_D)
		return lerp(1.7, 0.96, u), lerp(14, 3, u), lerp(-10, 0, u), lerp(-40, 0, u), lerp(0.4, 1, u)
	end
	local v = HudKit.ease((a - RIB_D) / 0.08, Enum.EasingStyle.Back)
	return lerp(0.96, 1, v), 3, 0, 0, 1
end

-- Затухающий толчок (тряска) после события t0
local function bump(age: number, t0: number, amp: number, dur: number): number
	local d = age - t0
	if d < 0 or d > dur then
		return 0
	end
	local k = 1 - d / dur
	return amp * k * k
end

local function DeathCard(props: Props)
	local d = props.death
	-- perf-match2: карточка может оставаться смонтированной между смертями (HUD init) — анимация входа
	-- отсчитывается от новой смерти (ключ death.at), а не от монтажа.
	local deathKey: any = d.at or d
	local bornRef = React.useRef({ key = deathKey, at = os.clock() })
	if bornRef.current.key ~= deathKey then
		bornRef.current = { key = deathKey, at = os.clock() }
	end
	local born = bornRef.current.at
	local closingAt = props.closingAt
	local knifeName, rarity = describe(d.knifeKey)
	local st = Tokens.Rarity[rarity] or Tokens.Rarity.Common
	local killer = d.killerName or "Unknown"
	local lp = Players.LocalPlayer

	-- Возраст анимации. Studio: атрибут игрока BA_HudFreezeT (с) замораживает кадр — для раскадровки.
	local function ageOf(now: number): number
		if IS_STUDIO and lp then
			local f = lp:GetAttribute("BA_HudFreezeT")
			if typeof(f) == "number" then
				return f
			end
		end
		return now - born
	end
	local function outMul(now: number): number
		return if closingAt then 1 - HudKit.ease((now - closingAt) / 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In) else 1
	end
	local function vis(t0: number, dur: number)
		return props.clock:map(function(now: number)
			return HudKit.seg(ageOf(now), t0, dur) * outMul(now)
		end)
	end
	-- 0..1 прогресс входа (без выхода) — для сдвигов и масштабов
	local function prog(t0: number, dur: number, style: Enum.EasingStyle?)
		return props.clock:map(function(now: number)
			return HudKit.seg(ageOf(now), t0, dur, style)
		end)
	end
	local function at(fn: (number) -> any)
		return props.clock:map(function(now: number)
			return fn(ageOf(now))
		end)
	end
	-- тряска всей группы: удар ленты (7 px) и прилёт ножа (3 px), шум, не random
	local shakeOff = props.clock:map(function(now: number)
		local a = ageOf(now)
		local amp = bump(a, RIB_IMPACT, 7, 0.22) + bump(a, KNIFE_T0 + KNIFE_D * 0.6, 3, 0.15)
		local x = if amp > 0 then amp * math.noise(a * 38, 0.3) * 2 else 0
		local y = if amp > 0 then amp * math.noise(0.7, a * 38) * 2 else 0
		local ey = if closingAt then 8 * HudKit.ease((now - closingAt) / 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In) else 0
		return UDim2.new(0.5, x, 1, -props.bottom + y + ey)
	end)
	local vRibbon = props.clock:map(function(now: number)
		local _, _, _, _, al = ribbonAt(ageOf(now))
		return al * outMul(now)
	end)
	local vCard, pCard = vis(CARD_T0, 0.10), prog(CARD_T0, CARD_D, Enum.EasingStyle.Quart)
	local vAvatar, pAvatar = vis(0.18, 0.06), prog(0.18, 0.12, Enum.EasingStyle.Back)
	local vName, pName = vis(0.20, 0.07), prog(0.20, 0.07)
	local vSub = vis(0.25, 0.05)
	local pWipe = prog(WIPE_T0, WIPE_D)
	local vKnife, pKnife = vis(KNIFE_T0, 0.06), prog(KNIFE_T0, KNIFE_D, Enum.EasingStyle.Quart)
	local vLobby, pLobby = vis(0.33, 0.09), prog(0.33, 0.09)
	local vResp, pResp = vis(0.38, 0.10), prog(0.38, 0.10)
	local vRar, pRar = vis(0.45, 0.06), prog(0.45, 0.06)
	local flash = props.clock:map(function(now: number)
		return 0.75 + 0.25 * HudKit.ease(ageOf(now) / 0.3)
	end)
	local function tr(v: any, base: number?)
		return v:map(function(x: number)
			return HudKit.tr(base or 0, x)
		end)
	end

	-- Лента и её «шлейф» (motion blur): копии в прошлых положениях, пока лента летит
	local function ribbonPos(age: number): UDim2
		local _, _, dx, dy = ribbonAt(age)
		return UDim2.fromOffset(CW / 2 + dx, -6 + dy)
	end
	local function ghost(lag: number, alpha: number)
		return e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(function(a: number)
				return ribbonPos(a - lag)
			end),
			Rotation = at(function(a: number)
				local _, r = ribbonAt(a - lag)
				return r
			end),
			Size = UDim2.fromOffset(380, 56),
			BackgroundColor3 = Color3.fromHex("#FF5A6A"),
			BackgroundTransparency = at(function(a: number)
				local live = a - lag >= RIB_T0 and a < RIB_IMPACT + 0.03
				return if live then 1 - alpha else 1
			end),
			BorderSizePixel = 0,
			ZIndex = 5,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			S = e("UIScale", {
				Scale = at(function(a: number)
					local sc = ribbonAt(a - lag)
					return sc
				end),
			}),
		})
	end
	-- искры удара: белые штрихи от концов ленты наружу (0,14 с)
	local sparks: { [string]: any } = {}
	for i, sp in { { -200, -14, -150 }, { -200, 14, 150 }, { 200, -14, -30 }, { 200, 14, 30 }, { -60, -30, -100 }, { 80, -30, -75 } } do
		local ang = math.rad(sp[3])
		local dir = Vector2.new(math.cos(ang), math.sin(ang))
		sparks["s" .. i] = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(function(a: number)
				local k = math.clamp((a - RIB_IMPACT) / 0.14, 0, 1)
				local q = Vector2.new(CW / 2 + sp[1], -6 + sp[2]) + dir * (12 + 46 * HudKit.ease(k))
				return UDim2.fromOffset(q.X, q.Y)
			end),
			Size = at(function(a: number)
				local k = math.clamp((a - RIB_IMPACT) / 0.14, 0, 1)
				return UDim2.fromOffset(34 * (1 - k) + 8, 5)
			end),
			Rotation = sp[3],
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = at(function(a: number)
				local d0 = a - RIB_IMPACT
				return if d0 < 0 or d0 > 0.14 then 1 else d0 / 0.14
			end),
			BorderSizePixel = 0,
			ZIndex = 8,
		}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end

	-- отсчёт до готовности сервера (RESPAWN активна) — на нуле возрождение
	local function left(): number
		local r = d.readyAt
		if not r then
			return 2.0
		end
		return math.max(0, r - Motion.serverNow())
	end
	local total = React.useRef(nil :: number?)
	if d.readyAt and total.current == nil then
		total.current = math.max(0.5, d.readyAt - Motion.serverNow())
	end

	local function buttonGroup(name: string, w: number, x: number, v: any, pr: any, rise: number, child: any)
		return e("CanvasGroup", {
			Name = name,
			Position = pr:map(function(a: number)
				return UDim2.fromOffset(x - PAD, CH + GAP - PAD + rise * (1 - a))
			end),
			Size = UDim2.fromOffset(w + PAD * 2, BH + PAD * 2),
			BackgroundTransparency = 1,
			GroupTransparency = tr(v),
		}, {
			Inner = e("Frame", {
				Position = UDim2.fromOffset(PAD, PAD),
				Size = UDim2.fromOffset(w, BH),
				BackgroundTransparency = 1,
			}, { B = child }),
		})
	end

	local children: { [string]: any } = {
		-- ЧАСТЬ 2: карточка поднимается снизу (+80 px), 0,87 → 1, fade; Quart Out 0,2 с
		Card = e("CanvasGroup", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = pCard:map(function(a: number)
				return UDim2.fromOffset(CW / 2, CH / 2 + 80 * (1 - a))
			end),
			Size = UDim2.fromOffset(CW, CH),
			BackgroundColor3 = C.navy,
			GroupTransparency = vCard:map(function(v: number)
				return 1 - v
			end),
			BorderSizePixel = 0,
		}, {
			Scale = e("UIScale", {
				Scale = pCard:map(function(a: number)
					return 0.87 + 0.13 * a
				end),
			}),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Inner = e("Frame", {
				Position = UDim2.fromOffset(6, 6),
				Size = UDim2.new(1, -12, 1, -12),
				BackgroundColor3 = Color3.fromHex("#F4F4F6"),
				BorderSizePixel = 0,
				ClipsDescendants = true,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
				-- цвет редкости: узкая полоса справа, затем диагональ уезжает влево 88 % → 58 % (RA кадры 16–20)
				Rar = e("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = pWipe:map(function(a: number)
						return UDim2.new(lerp(0.88, 0.58, a), -6, 0.5, 0)
					end),
					Size = UDim2.new(0.6, 0, 1.8, 0),
					Rotation = 16,
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
				}, {
					Grad = e("UIGradient", { Rotation = -16, Color = ColorSequence.new(st.artTop, st.artTop:Lerp(Color3.new(1, 1, 1), 0.35)) }),
					-- вспышка цвета после заливки (RA кадры 25–31: панель белеет и остывает)
					Flash = e("Frame", {
						Size = UDim2.fromScale(1, 1),
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = at(function(a: number)
							local k = (a - 0.38) / 0.16
							return if k < 0 or k > 1 then 1 else 0.4 + 0.6 * HudKit.ease(k)
						end),
						BorderSizePixel = 0,
					}),
				}),
				-- блик: полоса пробегает по цвету редкости (RA кадры 31–39)
				Shine = e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = at(function(a: number)
						local k = math.clamp((a - 0.44) / 0.24, 0, 1)
						return UDim2.fromScale(lerp(0.52, 1.12, HudKit.ease(k, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)), 0.5)
					end),
					Size = UDim2.new(0, 46, 1.8, 0),
					Rotation = 16,
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = at(function(a: number)
						return if a < 0.44 or a > 0.68 then 1 else 0.45
					end),
					BorderSizePixel = 0,
				}, {
					G = e("UIGradient", {
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.5, 0),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				}),
				Rays = if st.rays
					then e("ImageLabel", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.8, 0.5),
						Size = UDim2.fromOffset(400, 400),
						BackgroundTransparency = 1,
						Image = Tokens.Tex.sunburst,
						ImageTransparency = pWipe:map(function(a: number)
							return 1 - 0.2 * a
						end),
					})
					else nil,
				-- аватар: pop 0,25 → 1 (Back), RA кадры 13–20
				Avatar = e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(12 + 60, (CH - 12) / 2),
					Size = UDim2.fromOffset(120, 120),
					BackgroundColor3 = C.avatarBg, -- coder-ra: единый фон аватарки
					BackgroundTransparency = tr(vAvatar),
					BorderSizePixel = 0,
				}, {
					Scale = e("UIScale", {
						Scale = pAvatar:map(function(a: number)
							return 0.25 + 0.75 * a
						end),
					}),
					C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
					S = e("UIStroke", {
						Color = C.navy,
						Thickness = 3,
						Transparency = tr(vAvatar),
					}),
					A = e(HudKit.Avatar, { userId = d.killerUserId, name = killer, size = 120, vis = vAvatar, corner = 12, botKey = d.killerKey }),
				}),
				Name = e(HudKit.Text, {
					text = killer,
					size = 36,
					font = Tokens.Font.Heavy,
					color = C.navy,
					vis = vName,
					anchor = Vector2.new(0, 1),
					position = pName:map(function(a: number)
						return UDim2.fromOffset(152 + 12 * (1 - a), 84)
					end),
				}),
				Weapon = e(HudKit.Text, {
					text = knifeName,
					size = 16,
					font = Tokens.Font.ExtraBold,
					color = Color3.fromHex("#7A7E8A"),
					vis = vSub,
					anchor = Vector2.new(0, 0),
					position = UDim2.fromOffset(154, 92),
				}),
				-- coder-hs2 (RA C12): убит в голову — красный тег HEADSHOT под оружием, pop вместе с ярлыком редкости
				Headshot = if d.headshot
					then e("Frame", {
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.fromOffset(152, 132),
						Size = UDim2.fromOffset(0, 30),
						AutomaticSize = Enum.AutomaticSize.X,
						BackgroundColor3 = C.victimRed,
						BackgroundTransparency = tr(vRar),
						BorderSizePixel = 0,
						ZIndex = 3,
					}, {
						C = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
						S = e("UIStroke", { Color = Color3.fromHex("#8A1020"), Thickness = 2, Transparency = tr(vRar), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
						Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
						Scale = e("UIScale", {
							Scale = pRar:map(function(a: number)
								return 1.6 - 0.6 * a
							end),
						}),
						T = e(HudKit.Text, {
							text = "HEADSHOT",
							size = 20,
							font = Tokens.Font.Heavy,
							stroke = 1.5,
							strokeColor = Color3.fromHex("#8A1020"),
							vis = vRar,
							anchor = Vector2.new(0, 0.5),
							position = UDim2.new(0, 0, 0.5, 0),
							z = 3,
						}),
					})
					else nil,
			}),
		}),
		-- нож убийцы: справа +70 px, 0,75 → 1, Quart Out 0,12 с (RA кадры 20–27)
		Knife = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = pKnife:map(function(a: number)
				return UDim2.fromOffset(CW - 140 + 70 * (1 - a), CH / 2 - 2)
			end),
			Size = UDim2.fromOffset(270, 150),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, {
			Scale = e("UIScale", {
				Scale = pKnife:map(function(a: number)
					return 0.75 + 0.25 * a
				end),
			}),
			K = e(Kit.KnifeViewport, {
				knife = d.knifeKey or "Kunai",
				zIndex = 4,
				fit = true,
				tilt = 16,
				sway = 26,
				speed = 5.5,
				transparency = vKnife:map(function(v: number)
					return 1 - v
				end),
			}),
		}),
		-- ярлык редкости: pop 1,6 → 1 (RA кадры 29–32)
		Rarity = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(CW - 62, CH - 26),
			Size = UDim2.fromOffset(84, 24),
			BackgroundTransparency = 1,
			ZIndex = 5,
		}, {
			Scale = e("UIScale", {
				Scale = pRar:map(function(a: number)
					return 1.6 - 0.6 * a
				end),
			}),
			T = e(HudKit.Text, {
				text = Tokens.spaced(string.upper(rarity)),
				size = 16,
				stroke = 2,
				vis = vRar,
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.fromScale(0.5, 0.5),
				z = 5,
			}),
		}),
		GhostA = ghost(0.017, 0.45),
		GhostB = ghost(0.034, 0.22),
		-- ЧАСТЬ 1: лента ELIMINATED «падает» на карточку сверху: 1,7 → 0,96 → 1, 14° → 3°
		Ribbon = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(ribbonPos),
			Rotation = at(function(a: number)
				local _, r = ribbonAt(a)
				return r
			end),
			Size = UDim2.fromOffset(380, 56),
			BackgroundColor3 = C.victimRed,
			BackgroundTransparency = tr(vRibbon),
			BorderSizePixel = 0,
			ZIndex = 6,
		}, {
			Scale = e("UIScale", {
				Scale = at(function(a: number)
					local sc = ribbonAt(a)
					return sc
				end),
			}),
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			S = e("UIStroke", { Color = Color3.fromHex("#8A1020"), Thickness = 3, Transparency = tr(vRibbon), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			Skull = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 40, 0.5, -2),
				Size = UDim2.fromOffset(62, 62),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.skull,
				ImageTransparency = tr(vRibbon),
				ZIndex = 7,
			}),
			T = e(HudKit.Text, {
				text = "ELIMINATED",
				size = 30,
				font = Tokens.Font.Heavy,
				stroke = 2,
				strokeColor = Color3.fromHex("#8A1020"),
				vis = vRibbon,
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.new(0.5, 30, 0.5, 0),
				z = 7,
			}),
			-- белая вспышка в момент удара (0,12 с)
			Hit = e("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = at(function(a: number)
					local k = (a - RIB_IMPACT) / 0.12
					return if k < 0 or k > 1 then 1 else 0.25 + 0.75 * HudKit.ease(k)
				end),
				BorderSizePixel = 0,
				ZIndex = 9,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0, 8) }) }),
		}),
		Sparks = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8 }, sparks),
	}
	children.Lobby = buttonGroup("Lobby", LOBBY_W, 0, vLobby, pLobby, 40, e(Kit.Button, {
			variant = "grey",
			size = Vector2.new(LOBBY_W, BH),
			text = "LOBBY",
			textSize = 26,
			onClick = props.onLobby,
		}))
	children.Respawn = buttonGroup("Respawn", RESP_W, CW - RESP_W, vResp, pResp, 52, e(Kit.Button, {
			variant = "green",
			size = Vector2.new(RESP_W, BH),
			text = "RESPAWN",
			textSize = 30,
			textXAlign = Enum.TextXAlignment.Left,
			onClick = props.onRespawn,
		}, {
			Fill = e("Frame", {
				Size = props.clock:map(function()
					local tot = total.current or 2.0
					return UDim2.new(math.clamp(1 - left() / tot, 0, 1), 0, 1, 0)
				end),
				BackgroundColor3 = Color3.fromHex("#B8F58A"),
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
				Edge = e("Frame", {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.fromScale(1, 0),
					Size = UDim2.new(0, 3, 1, 0),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					ZIndex = 2,
				}),
			}),
			Count = e(HudKit.Text, {
				text = props.clock:map(function()
					return string.format("%.1f", left())
				end),
				size = 26,
				font = Tokens.Font.Heavy,
				color = Color3.fromHex("#1F6A0A"),
				anchor = Vector2.new(1, 0.5),
				position = UDim2.new(1, if props.touch then -22 else -104, 0.5, 0),
				z = 5,
			}),
			Key = if not props.touch
				then e("Frame", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -16, 0.5, 0),
					Size = UDim2.fromOffset(72, 32),
					BackgroundTransparency = 1,
					ZIndex = 5,
				}, { K = e(Kit.KeyHint, { label = "Space", height = 32, textSize = 15, anchorPoint = Vector2.new(1, 0), position = UDim2.fromScale(1, 0) }) })
				else nil,
		}))

	return e(React.Fragment, nil, {
		Flash = e("Frame", {
			Name = "DeathFlash",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromHex("#FF2A5A"),
			BackgroundTransparency = flash,
			BorderSizePixel = 0,
			ZIndex = 0,
		}),
		Death = e("Frame", {
			Name = "DeathCard",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = shakeOff,
			Size = UDim2.fromOffset(CW, CH + GAP + BH),
			BackgroundTransparency = 1,
		}, children),
	})
end

return DeathCard
