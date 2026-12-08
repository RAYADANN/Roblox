--!strict
-- BoardAura (vfx, 11.11): ауры досок Legendary / Mythic / Secret — у каждой доски своя, по теме модели.
-- Иерархия (Daniil): Legendary — 1 тематический слой частиц + мягкое свечение + редкая звезда-блик;
--   Mythic — 2 слоя + пульс/смена цвета + яркое свечение; Secret — 3 слоя + радужно-чёрный перелив + Beam-молнии.
-- Режимы Apply(model, mode):
--   "Ride"     — доска на райдере: приглушённо, ≤ ~50 частиц/с на доску; только если в CONFIG Approved = true.
--   "Showcase" — витрина лобби / выставка / статуи пьедестала: в полную силу (×SHOW_MUL частиц, Highlight-край).
--   "Preview"  — ViewportFrame (частицы, свет и Highlight там не рисуются): только перелив неон-деталей (Mythic/Secret).
-- Подключение: модели с тегом TAG и атрибутом AuraMode обслуживает клиентский src/client/Vfx/BoardAura.client.luau.
--   Сервер (BoardService.Attach) ставит тег на доску райдера; builder — BoardAura.MarkShowcase(model, id) на витрине.
--   Id доски: атрибут BoardId, иначе имя модели. Edit (выставка): Dev/ShowcaseDriver зовёт Apply + Start({ editEmit = true }).
-- Все созданные объекты — с префиксом "Aura_" и Archivable = false (не попадают в place).
-- Текстуры — только уже используемые в проекте (FxPro / FxCosmetic), ничего нового не загружалось.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local BoardAura = {}
BoardAura.VERSION = 1
BoardAura.TAG = "BoardAura"
BoardAura.MAX_DIST = 220 -- studs от камеры: дальше эмиттеры выключены
BoardAura.SHOW_MUL = 2.2 -- частицы на витрине относительно заезда
BoardAura.RIDE_LIGHT = 1 -- Daniil 11.11: в заезде в полную силу -- яркость света в заезде относительно витрины

type Mode = "Ride" | "Showcase" | "Preview"

local V = Vector3.new
local rgb = Color3.fromRGB
local function id(n: number): string
	return "rbxassetid://" .. tostring(n)
end
local TX = {
	Glow = id(1075864321), -- Roblox Particle Pack: мягкий круг (альфа)
	Sparkle = id(1053546634), -- ShazTheAmazingest: чёткая 4-лучевая звезда (альфа) — блик
	Dot = id(242109931), -- JDLENL: мягкая точка
	Fire8 = id(11205700865), -- iiRainbowTaco: огонь 8×8
	Embers = id(11187840108), -- VFX PACK: угли (чёрный фон → LightEmission 1)
	Ink = id(16669188960), -- VFX PACK: аниме-дым 4×4 (альфа, не светится)
	SmokeSoft = id(14006773822), -- VFX PACK: мягкий дым 4×4
	Streak = id(10439119562), -- VFX PACK: длинный штрих (чёрный фон → LightEmission 1)
	Spark = id(8037777212), -- VFX PACK: тонкая искра
	Rays = id(1084975295), -- Roblox Particle Pack: лучи (чёрный фон → LightEmission 1)
	RingThin = id(6862984716), -- тонкое кольцо (пузырь)
	Petal = id(243344623), -- pikatwo64 «Sakura Petal» (альфа) — перо Серафима (белое)
	Bolt = id(6192240017), -- BertoVFX «Random Lightning» — текстура Beam-молнии
	Twirl = id(14426232568), -- VFX PACK: вихрь
}
BoardAura.TX = TX

-- ── конфиг ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- Слой: tex, at ("Deck" = объём деки, "Tail" = хвост TrailPoint, "Nose", "Under" = под декой, "Top" = над декой),
-- rate (частиц/с в ЗАЕЗДЕ; витрина ×SHOW_MUL), life, speed, size {{t, v, env}}, tr, col, le (LightEmission),
-- spread, acc, drag, rs (RotSpeed), rot, fb ("4x4"/"8x8"), orient ("par"), inherit (VelocityInheritance в заезде),
-- dir (EmissionDirection), tint ("pulse" — красится пульсом Mythic, "hue" — радугой Secret), z (ZOffset).
type Layer = { [string]: any }
export type Aura = {
	Rarity: string,
	Approved: boolean, -- false: в заезде выключена, пока Daniil не одобрил (витрина/выставка — всегда)
	Theme: string, -- для отчёта/UI
	Col: Color3, -- доминирующий цвет
	Col2: Color3?, -- второй цвет пульса (Mythic)
	Light: { Range: number, Brightness: number }?,
	Layers: { Layer },
	Glint: number?, -- звёзд-бликов в секунду (заезд)
	Pulse: number?, -- период пульса, с (Mythic)
	Hue: number?, -- период радуги, с (Secret)
	Bolts: number?, -- Beam-молнии вдоль бортов (Secret)
	Scan: number?, -- период неон-сканлайна, с (Mecha)
	Claws: number?, -- интервал залпа «когтей», с (Tiger)
	Flicker: number?, -- дрожание света (жар), 0..1
}

local CONFIG: { [string]: Aura } = {
	-- ── Legendary: 1 слой + свечение + блик ──
	Comet = {
		Rarity = "Legendary", Approved = true, Theme = "хвост кометы: голубые искры тянутся с хвоста", Col = rgb(110, 200, 255),
		Light = { Range = 7, Brightness = 1.2 }, Glint = 0.5,
		Layers = {
			{ tex = TX.Sparkle, at = "Tail", rate = 26, life = { 0.5, 0.9 }, speed = { 3, 6 }, spread = 14, drag = 2.5, inherit = 0.35,
				size = { { 0, 0.55, 0.15 }, { 0.3, 0.45 }, { 1, 0 } }, tr = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
				col = { rgb(255, 255, 255), rgb(120, 210, 255), rgb(150, 110, 255) }, le = 1, rs = { -120, 120 } },
		},
	},
	Hover = {
		Rarity = "Legendary", Approved = true, Theme = "антиграв: розовые кольца-импульсы под доской", Col = rgb(255, 90, 200),
		Light = { Range = 7, Brightness = 1.3 }, Glint = 0.5,
		Layers = {
			{ tex = TX.RingThin, at = "Under", rate = 5, life = { 0.55, 0.7 }, speed = { 2.5, 3 }, spread = 0, dir = "Bottom", orient = "flat", inherit = 0.95,
				size = { { 0, 1.2 }, { 1, 3.2 } }, tr = { { 0, 0.15 }, { 0.6, 0.45 }, { 1, 1 } },
				col = { rgb(255, 170, 235), rgb(255, 70, 190) }, le = 1 },
		},
	},
	LavaWing = {
		Rarity = "Legendary", Approved = true, Theme = "лава: угли поднимаются с крыла, свет дрожит как жар", Col = rgb(255, 120, 30),
		Light = { Range = 8, Brightness = 1.4 }, Glint = 0.4, Flicker = 0.35,
		Layers = {
			{ tex = TX.Embers, at = "Deck", rate = 24, life = { 0.6, 1.1 }, speed = { 1.5, 3.5 }, spread = 35, dir = "Top", drag = 1.2, acc = V(0, 4, 0), inherit = 0.8,
				size = { { 0, 0.32, 0.1 }, { 1, 0 } }, tr = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
				col = { rgb(255, 235, 150), rgb(255, 130, 30), rgb(200, 40, 10) }, le = 1, rs = { -60, 60 } },
		},
	},
	Kraken = {
		Rarity = "Legendary", Approved = true, Theme = "глубина: бирюзовые пузыри всплывают и качаются", Col = rgb(70, 230, 210),
		Light = { Range = 7, Brightness = 1.1 }, Glint = 0.4,
		Layers = {
			{ tex = TX.RingThin, at = "Deck", rate = 12, life = { 0.9, 1.4 }, speed = { 1, 2.2 }, spread = 25, dir = "Top", drag = 0.8, acc = V(0, 3.5, 0), inherit = 0.85,
				size = { { 0, 0.15 }, { 0.2, 0.45, 0.2 }, { 1, 0.6 } }, tr = { { 0, 0.2 }, { 0.85, 0.3 }, { 1, 1 } },
				col = { rgb(200, 255, 250), rgb(70, 220, 210) }, le = 1, rs = { -40, 40 } },
		},
	},
	Mecha = {
		Rarity = "Legendary", Approved = true, Theme = "электрика: циан-искры с бортов + неон-сканлайн бежит по деке", Col = rgb(70, 220, 255),
		Light = { Range = 7, Brightness = 1.2 }, Glint = 0.4, Scan = 1.4, Flicker = 0.2,
		Layers = {
			{ tex = TX.Spark, at = "Deck", rate = 16, life = { 0.2, 0.4 }, speed = { 5, 10 }, spread = 70, dir = "Top", drag = 5, acc = V(0, -18, 0), inherit = 0.9,
				size = { { 0, 0.55 }, { 1, 0 } }, tr = 0, col = { rgb(255, 255, 255), rgb(80, 220, 255) }, le = 1, rs = { -400, 400 } },
		},
	},
	WeeklyTiger = {
		Rarity = "Legendary", Approved = true, Theme = "когти: тройные оранжевые полосы-царапины срываются с хвоста", Col = rgb(255, 140, 40),
		Light = { Range = 7, Brightness = 1.2 }, Glint = 0.4, Claws = 0.55,
		Layers = {
			{ tex = TX.Streak, at = "Claw", rate = 0, life = { 0.35, 0.45 }, speed = { 6, 7 }, spread = 0, drag = 4, orient = "par", inherit = 0.5,
				size = { { 0, 0.55 }, { 1, 0.15 } }, tr = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } },
				col = { rgb(255, 245, 200), rgb(255, 150, 40), rgb(230, 60, 20) }, le = 1 },
		},
	},
	Aurora = { -- offers_onboarding (11.11): VIP-доска стала Legendary — аура по образцу Legendary (1 слой + свечение + блик)
		Rarity = "Legendary", Approved = true, Theme = "северное сияние: зелёно-фиолетовые ленты-всполохи медленно поднимаются над декой",
		Col = rgb(90, 255, 170), Light = { Range = 7, Brightness = 1.2 }, Glint = 0.5,
		Layers = {
			{ tex = TX.Streak, at = "Deck", rate = 10, life = { 0.8, 1.2 }, speed = { 1.2, 2.4 }, spread = 25, dir = "Top", drag = 1, acc = V(0, 2, 0), orient = "par", inherit = 0.85,
				size = { { 0, 0.2 }, { 0.3, 0.75, 0.15 }, { 1, 0.35 } }, tr = { { 0, 1 }, { 0.2, 0.25 }, { 0.7, 0.4 }, { 1, 1 } },
				col = { rgb(150, 255, 200), rgb(60, 235, 150), rgb(110, 200, 255), rgb(180, 110, 255) }, le = 1, rs = { -20, 20 } },
		},
	},
	DailyLegend = { -- 3d dailylegend (12.11): награда 7-го дня «Golden Week»
		Rarity = "Legendary", Approved = true, Theme = "золотая неделя: фонтан золотых искр-звёздочек над декой + звёздные блики",
		Col = rgb(255, 200, 70), Light = { Range = 7, Brightness = 1.3 }, Glint = 0.8,
		Layers = {
			{ tex = TX.Sparkle, at = "Deck", rate = 18, life = { 0.6, 1 }, speed = { 2, 4 }, spread = 40, dir = "Top", drag = 1.5, acc = V(0, -5, 0), inherit = 0.85,
				size = { { 0, 0 }, { 0.15, 0.42, 0.12 }, { 1, 0 } }, tr = { { 0, 0 }, { 0.75, 0.15 }, { 1, 1 } },
				col = { rgb(255, 250, 220), rgb(255, 215, 90), rgb(255, 160, 40) }, le = 1, rs = { -140, 140 }, rot = { 0, 360 } },
		},
	},
	-- ── Mythic: 2 слоя + пульс + яркое свечение ──
	Dragon = {
		Rarity = "Mythic", Approved = true, Theme = "драконье пламя: изумрудные языки огня с хвоста + золотые угли, пульс изумруд↔золото",
		Col = rgb(60, 230, 120), Col2 = rgb(255, 210, 70), Light = { Range = 10, Brightness = 2 }, Glint = 0.6, Pulse = 1.6, Flicker = 0.25,
		Layers = {
			{ tex = TX.Fire8, fb = "8x8", at = "Tail", rate = 14, life = { 0.4, 0.6 }, speed = { 2, 4 }, spread = 20, drag = 2, acc = V(0, 5, 0), inherit = 0.6,
				size = { { 0, 1.1, 0.3 }, { 1, 0.5 } }, tr = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				col = { rgb(230, 255, 200), rgb(70, 235, 110), rgb(20, 140, 70) }, le = 1, rs = { -40, 40 }, tint = "pulse" },
			{ tex = TX.Embers, at = "Deck", rate = 16, life = { 0.6, 1 }, speed = { 1.5, 3.5 }, spread = 35, dir = "Top", drag = 1.2, acc = V(0, 4, 0), inherit = 0.8,
				size = { { 0, 0.3, 0.1 }, { 1, 0 } }, tr = 0, col = { rgb(255, 245, 170), rgb(255, 200, 60) }, le = 1 },
		},
	},
	Phantom = {
		Rarity = "Mythic", Approved = true, Theme = "призрак: бирюзовый дым стелется за доской + блуждающие огоньки, пульс бирюза↔фиолет",
		Col = rgb(90, 240, 220), Col2 = rgb(170, 110, 255), Light = { Range = 10, Brightness = 1.8 }, Glint = 0.5, Pulse = 2.2,
		Layers = {
			{ tex = TX.SmokeSoft, fb = "4x4", at = "Deck", rate = 8, life = { 0.9, 1.3 }, speed = { 0.5, 1.5 }, spread = 60, dir = "Top", drag = 1, acc = V(0, 1.2, 0), inherit = 0.7,
				size = { { 0, 0.8, 0.2 }, { 1, 2.4 } }, tr = { { 0, 1 }, { 0.2, 0.55 }, { 0.7, 0.7 }, { 1, 1 } },
				col = { rgb(200, 255, 250), rgb(90, 230, 220) }, le = 0.35, rs = { -30, 30 }, tint = "pulse" },
			{ tex = TX.Glow, at = "Deck", rate = 10, life = { 0.8, 1.2 }, speed = { 0.6, 1.6 }, spread = 80, dir = "Top", drag = 1, acc = V(0, 1.5, 0), inherit = 0.85,
				size = { { 0, 0 }, { 0.2, 0.45, 0.15 }, { 1, 0 } }, tr = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } },
				col = { rgb(230, 255, 255), rgb(120, 240, 230) }, le = 1 },
		},
	},
	Celestial = {
		Rarity = "Mythic", Approved = true, Theme = "небесный свет: золотые мерцающие звёзды + медленные лучи над деком, пульс золото↔белый",
		Col = rgb(255, 210, 90), Col2 = rgb(140, 230, 255), Light = { Range = 10, Brightness = 2 }, Glint = 0.6, Pulse = 2.4,
		Layers = {
			{ tex = TX.Sparkle, at = "Deck", rate = 16, life = { 0.6, 1 }, speed = { 0.5, 1.5 }, spread = 90, dir = "Top", drag = 1, acc = V(0, 1, 0), inherit = 0.9,
				size = { { 0, 0 }, { 0.25, 0.5, 0.15 }, { 1, 0 } }, tr = 0, col = { rgb(255, 250, 220), rgb(255, 205, 80) }, le = 1, rs = { -90, 90 } },
			{ tex = TX.Rays, at = "Top", rate = 1.2, life = { 1.6, 2 }, speed = 0, spread = 0, inherit = 1, lock = true,
				size = { { 0, 2 }, { 0.5, 4.2 }, { 1, 3 } }, tr = { { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.6 }, { 1, 1 } },
				col = { rgb(255, 240, 190), rgb(255, 200, 80) }, le = 1, rs = { -15, 15 }, rot = { 0, 360 }, tint = "pulse", z = -1 },
		},
	},
	GalaxyWhale = {
		Rarity = "Mythic", Approved = true, Theme = "галактика: сине-розовая туманность вокруг кита + звёздная пыль, перелив синий↔розовый",
		Col = rgb(110, 120, 255), Col2 = rgb(255, 100, 210), Light = { Range = 10, Brightness = 1.9 }, Glint = 0.6, Pulse = 3,
		Layers = {
			{ tex = TX.Glow, at = "Deck", rate = 6, life = { 1, 1.4 }, speed = { 0.3, 0.8 }, spread = 80, dir = "Top", drag = 1, inherit = 0.9,
				size = { { 0, 1 }, { 0.5, 2.4 }, { 1, 2.8 } }, tr = { { 0, 1 }, { 0.3, 0.72 }, { 0.7, 0.78 }, { 1, 1 } },
				col = { rgb(120, 110, 255), rgb(200, 90, 255) }, le = 1, tint = "pulse", z = -1 },
			{ tex = TX.Sparkle, at = "Deck", rate = 16, life = { 0.5, 0.9 }, speed = { 0.4, 1.2 }, spread = 90, dir = "Top", drag = 1, inherit = 0.9,
				size = { { 0, 0 }, { 0.2, 0.3, 0.1 }, { 1, 0 } }, tr = 0, col = { rgb(255, 255, 255), rgb(190, 210, 255) }, le = 1, rs = { -60, 60 } },
		},
	},
	VoidReaper = {
		Rarity = "Mythic", Approved = true, Theme = "пустота: чёрно-фиолетовый дым (не светится) + фиолетовые искры разлома, пульс",
		Col = rgb(170, 80, 255), Col2 = rgb(255, 60, 200), Light = { Range = 10, Brightness = 1.8 }, Glint = 0.5, Pulse = 1.8,
		Layers = {
			{ tex = TX.Ink, fb = "4x4", at = "Deck", rate = 9, life = { 0.8, 1.2 }, speed = { 0.6, 1.6 }, spread = 60, dir = "Top", drag = 1, acc = V(0, 1.5, 0), inherit = 0.75,
				size = { { 0, 0.7, 0.2 }, { 1, 1.9 } }, tr = { { 0, 1 }, { 0.15, 0.25 }, { 0.7, 0.45 }, { 1, 1 } },
				col = { rgb(40, 20, 60), rgb(14, 8, 24) }, le = 0, rs = { -30, 30 } },
			{ tex = TX.Sparkle, at = "Deck", rate = 14, life = { 0.35, 0.6 }, speed = { 1, 3 }, spread = 90, dir = "Top", drag = 3, inherit = 0.9,
				size = { { 0, 0 }, { 0.2, 0.42, 0.12 }, { 1, 0 } }, tr = 0, col = { rgb(240, 200, 255), rgb(170, 80, 255) }, le = 1, rs = { -120, 120 }, tint = "pulse" },
		},
	},
	-- ── Secret: 3 слоя + радужно-чёрный перелив + Beam-молнии ──
	Seraph = {
		Rarity = "Secret", Approved = true, Theme = "Серафим: белые перья кружат, радужные блики, чёрная дымка, радужные молнии по бортам",
		Col = rgb(255, 255, 255), Light = { Range = 12, Brightness = 2.4 }, Glint = 0.9, Hue = 4, Bolts = 2,
		Layers = {
			{ tex = TX.Petal, at = "Deck", rate = 8, life = { 1.1, 1.6 }, speed = { 0.8, 2 }, spread = 70, dir = "Top", drag = 1.4, acc = V(0, -0.8, 0), inherit = 0.8,
				size = { { 0, 0 }, { 0.12, 0.45, 0.12 }, { 1, 0.35 } }, tr = { { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } },
				col = { rgb(255, 255, 255), rgb(255, 240, 200) }, le = 0.4, rs = { -160, 160 }, rot = { 0, 360 } },
			{ tex = TX.Sparkle, at = "Deck", rate = 16, life = { 0.4, 0.7 }, speed = { 1, 2.5 }, spread = 90, dir = "Top", drag = 2.5, inherit = 0.9,
				size = { { 0, 0 }, { 0.2, 0.45, 0.12 }, { 1, 0 } }, tr = 0, col = { rgb(255, 255, 255) }, le = 1, rs = { -150, 150 }, tint = "hue" },
			{ tex = TX.Glow, at = "Deck", rate = 10, life = { 0.7, 1.1 }, speed = { 0.4, 1.2 }, spread = 80, dir = "Top", drag = 1, acc = V(0, 1, 0), inherit = 0.85,
				size = { { 0, 0.5 }, { 0.5, 1.4 }, { 1, 1.8 } }, tr = { { 0, 1 }, { 0.25, 0.45 }, { 0.7, 0.6 }, { 1, 1 } },
				col = { rgb(10, 6, 18) }, le = 0, z = -1 },
		},
	},
}
BoardAura.CONFIG = CONFIG

function BoardAura.Get(boardId: string?): Aura?
	return if boardId then CONFIG[boardId] else nil
end

-- Id доски модели: атрибут BoardId → имя модели → имя без префикса «Board_» (витрина лобби: модели «Board_Comet»).
function BoardAura.IdOf(model: Instance): string
	local a = model:GetAttribute("BoardId")
	if type(a) == "string" and a ~= "" then
		return a
	end
	if CONFIG[model.Name] then
		return model.Name
	end
	local stripped = string.match(model.Name, "^Board_(.+)$")
	return stripped or model.Name
end

-- ── утилиты ────────────────────────────────────────────────────────────────────────────────────────────────────────
local function ns(t: any, k: number): NumberSequence
	if type(t) == "number" then
		return NumberSequence.new(t * k)
	end
	local pts = {}
	for _, p in t do
		table.insert(pts, NumberSequenceKeypoint.new(p[1], p[2] * k, (p[3] or 0) * k))
	end
	return NumberSequence.new(pts)
end
local function trs(t: any): NumberSequence
	if type(t) == "number" then
		return NumberSequence.new(t)
	end
	local pts = {}
	for _, p in t do
		table.insert(pts, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(pts)
end
local function cs(t: any): ColorSequence
	if typeof(t) == "Color3" then
		return ColorSequence.new(t)
	end
	if #t == 1 then
		return ColorSequence.new(t[1])
	end
	local pts = {}
	for i, c in t do
		table.insert(pts, ColorSequenceKeypoint.new((i - 1) / (#t - 1), c))
	end
	return ColorSequence.new(pts)
end
local function nr(r: any, k: number): NumberRange
	if type(r) == "table" then
		return NumberRange.new(r[1] * k, r[2] * k)
	end
	return NumberRange.new((r or 0) * k)
end

local function mark<T>(inst: T): T
	(inst :: any).Archivable = false
	return inst
end

-- ── состояние ──────────────────────────────────────────────────────────────────────────────────────────────────────
type Entry = {
	model: Model,
	id: string,
	cfg: Aura,
	mode: Mode,
	created: { Instance },
	emitters: { { e: ParticleEmitter, rate: number, acc: number, tint: string?, base: ColorSequence } },
	light: PointLight?,
	hl: Highlight?,
	neon: { { p: BasePart, c: Color3 } },
	beams: { Beam },
	scan: any,
	claws: { ParticleEmitter },
	clawAtts: { { a: Attachment, base: CFrame } },
	nextClaw: number,
	k: number,
	phase: number,
	on: boolean,
}
local entries: { [Model]: Entry } = {}
local editEmit = false

-- Геометрия доски в системе PrimaryPart: центр, длина, ширина, верх/низ деки, направление хвоста.
local function frame(model: Model, primary: BasePart)
	local cf, size = model:GetBoundingBox()
	local rel = primary.CFrame:ToObjectSpace(cf)
	local tp = model:FindFirstChild("TrailPoint", true)
	local center = rel.Position
	local long = math.max(size.X, size.Z)
	local tail: Vector3
	if tp and tp:IsA("Attachment") then
		local p = primary.CFrame:PointToObjectSpace(tp.WorldPosition)
		local d = V(p.X - center.X, 0, p.Z - center.Z)
		tail = if d.Magnitude > 0.1 then d.Unit else V(0, 0, -1)
	else
		tail = if size.X > size.Z then V(1, 0, 0) else V(0, 0, -1)
	end
	local side = tail:Cross(V(0, 1, 0)).Unit
	local width = if math.abs(tail.Z) > 0.5 then size.X else size.Z
	return center, long, width, size.Y, tail, side
end

local function attach(primary: BasePart, name: string, pos: Vector3, look: Vector3?): Attachment
	local a = mark(Instance.new("Attachment"))
	a.Name = "Aura_" .. name
	if look then
		a.CFrame = CFrame.lookAt(pos, pos + look, if math.abs(look.Y) > 0.9 then V(0, 0, 1) else V(0, 1, 0))
	else
		a.Position = pos
	end
	a.Parent = primary
	return a
end

local DIR = {
	Top = Enum.NormalId.Top,
	Bottom = Enum.NormalId.Bottom,
	Front = Enum.NormalId.Front,
}

local function makeEmitter(L: Layer, k: number, mode: Mode): ParticleEmitter
	local e = mark(Instance.new("ParticleEmitter"))
	e.Name = "Aura_Layer"
	e.Texture = L.tex
	e.Size = ns(L.size, k)
	e.Transparency = trs(L.tr or 0)
	e.Color = cs(L.col)
	e.LightEmission = L.le or 1
	e.LightInfluence = 0
	e.Lifetime = nr(L.life, 1)
	e.Speed = nr(L.speed or 0, k)
	local sp = L.spread or 0
	e.SpreadAngle = if type(sp) == "table" then Vector2.new(sp[1], sp[2]) else Vector2.new(sp, sp)
	e.Acceleration = (L.acc or Vector3.zero) * k
	e.Drag = L.drag or 0
	e.RotSpeed = nr(L.rs or 0, 1)
	e.Rotation = nr(L.rot or { -20, 20 }, 1)
	e.ZOffset = L.z or 0
	e.LockedToPart = L.lock == true
	e.VelocityInheritance = if mode == "Ride" then (L.inherit or 0.8) else 0
	e.EmissionDirection = DIR[L.dir or "Front"] or Enum.NormalId.Front
	if L.orient == "par" then
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
	elseif L.orient == "flat" then
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	end
	if L.fb == "4x4" then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	elseif L.fb == "8x8" then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	return e
end

local function neonParts(model: Model): { { p: BasePart, c: Color3 } }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon and not d.Name:match("^Aura_") then
			table.insert(out, { p = d, c = d.Color })
		end
	end
	return out
end

-- ── API ────────────────────────────────────────────────────────────────────────────────────────────────────────────
function BoardAura.Remove(model: Model)
	local en = entries[model]
	entries[model] = nil
	if en then
		for _, i in en.created do
			i:Destroy()
		end
		for _, n in en.neon do
			if n.p.Parent then
				n.p.Color = n.c
			end
		end
	end
	-- остатки (повторный Apply / копия из другого require)
	for _, d in model:GetDescendants() do
		if d.Name:sub(1, 5) == "Aura_" and (d:IsA("ParticleEmitter") or d:IsA("Attachment") or d:IsA("PointLight") or d:IsA("Highlight") or d:IsA("Beam")) then
			d:Destroy()
		end
	end
end

-- Навесить ауру. Возвращает true, если аура включена. mode = "Ride" | "Showcase" | "Preview".
function BoardAura.Apply(model: Model, mode: string?, boardId: string?): boolean
	BoardAura.Remove(model)
	local bid = boardId or BoardAura.IdOf(model)
	local cfg = CONFIG[bid]
	local m: Mode = if mode == "Showcase" then "Showcase" elseif mode == "Preview" then "Preview" else "Ride"
	if not cfg then
		return false
	end
	if m == "Ride" and not cfg.Approved then
		return false -- ждём «да» Daniil
	end
	local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not primary then
		return false
	end
	local center, long, width, height, tail, side = frame(model, primary :: BasePart)
	local k = math.max(long / 6, 0.4)
	local en: Entry = {
		model = model, id = bid, cfg = cfg, mode = m, created = {}, emitters = {}, light = nil, hl = nil, neon = {}, beams = {},
		scan = nil, claws = {}, clawAtts = {}, nextClaw = 0, k = k, phase = math.random() * 10, on = true,
	}
	local function own<T>(i: T): T
		table.insert(en.created, i :: any)
		return i
	end

	if m == "Preview" then
		-- ViewportFrame: частицы/свет не рисуются — только перелив неона (Mythic/Secret)
		if cfg.Pulse or cfg.Hue then
			en.neon = neonParts(model)
		end
		entries[model] = en
		return true
	end

	local P = primary :: BasePart
	local mul = if m ~= "Preview" then BoardAura.SHOW_MUL else 1 -- Daniil 11.11: в заезде как на витрине
	local top = center + V(0, height * 0.5, 0)
	local tailPos = center + tail * long * 0.46
	local nosePos = center - tail * long * 0.46

	-- слои частиц
	for _, L in cfg.Layers do
		local parent: Instance
		if L.at == "Deck" then
			parent = P -- объём деки (Shape Box по размеру PrimaryPart)
		elseif L.at == "Tail" then
			parent = own(attach(P, "Tail", tailPos, tail))
		elseif L.at == "Nose" then
			parent = own(attach(P, "Nose", nosePos, -tail))
		elseif L.at == "Under" then
			parent = own(attach(P, "Under", center - V(0, height * 0.5 + 0.1, 0), nil))
		elseif L.at == "Top" then
			parent = own(attach(P, "Top", top + V(0, 0.6 * k, 0), nil))
		elseif L.at == "Claw" then
			-- 3 параллельные «когтевые» точки у хвоста, штрихи летят назад
			for i = -1, 1 do
				local pos = center + tail * long * 0.3 + side * (i * 0.32 * k) + V(0, height * 0.35, 0)
				local a = own(attach(P, "Claw", pos, tail))
				table.insert(en.clawAtts, { a = a, base = a.CFrame })
				local e = own(makeEmitter(L, k, m))
				e.Rate = 0
				e.Parent = a
				table.insert(en.claws, e)
			end
			continue
		else
			parent = P
		end
		local e = own(makeEmitter(L, k, m))
		if parent == P then
			e.Shape = Enum.ParticleEmitterShape.Box
			e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		end
		local rate = (L.rate or 0) * mul
		e.Rate = rate
		e.Parent = parent
		table.insert(en.emitters, { e = e, rate = rate, acc = 0, tint = L.tint, base = e.Color })
	end

	-- редкая звезда-блик (все редкости)
	if cfg.Glint then
		local g = own(makeEmitter({
			tex = TX.Sparkle, life = { 0.35, 0.5 }, speed = 0, size = { { 0, 0 }, { 0.3, 1.5, 0.3 }, { 1, 0 } }, tr = 0,
			col = { rgb(255, 255, 255), cfg.Col:Lerp(Color3.new(1, 1, 1), 0.5) }, le = 1, rs = { -90, 90 }, rot = { 0, 90 }, z = 1,
		}, k, m))
		g.Name = "Aura_Glint"
		g.Shape = Enum.ParticleEmitterShape.Box
		g.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		g.LockedToPart = true
		local rate = cfg.Glint * (if m ~= "Preview" then 1.6 else 1)
		g.Rate = rate
		g.Parent = P
		table.insert(en.emitters, { e = g, rate = rate, acc = 0, tint = if cfg.Hue then "hue" else nil, base = g.Color })
	end

	-- свечение
	if cfg.Light then
		local l = own(mark(Instance.new("PointLight")))
		l.Name = "Aura_Light"
		l.Color = cfg.Col
		l.Range = cfg.Light.Range * k
		l.Brightness = cfg.Light.Brightness * (if m == "Ride" then BoardAura.RIDE_LIGHT else 1)
		l.Shadows = false
		l.Parent = P
		en.light = l
	end
	-- Highlight-край: на витрине у всех; в заезде только у Secret (лимит Highlight на клиенте ~31)
	if m ~= "Preview" or cfg.Rarity == "Secret" then
		local h = own(mark(Instance.new("Highlight")))
		h.Name = "Aura_Edge"
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.OutlineColor = cfg.Col
		h.OutlineTransparency = if cfg.Rarity == "Legendary" then 0.45 else 0.2
		h.FillColor = if cfg.Hue then Color3.new(0, 0, 0) else cfg.Col
		h.FillTransparency = 1 -- builder-lobby-v21: только контур; заливка серила/тонировала доски витрины
		h.Adornee = model
		h.Parent = model
		en.hl = h
	end
	if cfg.Pulse or cfg.Hue then
		en.neon = neonParts(model)
	end

	-- Secret: Beam-молнии вдоль бортов (мерцают, гнутся)
	if cfg.Bolts then
		for i = 1, cfg.Bolts do
			local s = if i % 2 == 1 then 1 else -1
			local a0 = own(attach(P, "Bolt0", nosePos + side * s * width * 0.45 + V(0, height * 0.2, 0), nil))
			local a1 = own(attach(P, "Bolt1", tailPos + side * s * width * 0.45 + V(0, height * 0.2, 0), nil))
			local b = own(mark(Instance.new("Beam")))
			b.Name = "Aura_Bolt"
			b.Attachment0, b.Attachment1 = a0, a1
			b.Texture = TX.Bolt
			b.TextureMode = Enum.TextureMode.Stretch
			b.TextureSpeed = 0
			b.LightEmission, b.LightInfluence = 1, 0
			b.FaceCamera = true
			b.Segments = 12
			local w = (if m ~= "Preview" then 0.9 else 0.6) * k
			b.Width0, b.Width1 = w, w
			b.Transparency = NumberSequence.new(0)
			b.Color = ColorSequence.new(Color3.new(1, 1, 1))
			b.Parent = P
			table.insert(en.beams, b)
		end
	end
	-- Mecha: неон-сканлайн поперёк деки бежит хвост → нос
	if cfg.Scan then
		local y = height * 0.5 + 0.06
		local a0 = own(attach(P, "Scan0", center + side * width * 0.42 + V(0, y, 0), nil))
		local a1 = own(attach(P, "Scan1", center - side * width * 0.42 + V(0, y, 0), nil))
		local b = own(mark(Instance.new("Beam")))
		b.Name = "Aura_Scan"
		b.Attachment0, b.Attachment1 = a0, a1
		b.LightEmission, b.LightInfluence = 1, 0
		b.FaceCamera = true
		b.Width0, b.Width1 = 0.22 * k, 0.22 * k
		b.Color = ColorSequence.new(cfg.Col)
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.6) })
		b.Parent = P
		en.scan = { a0 = a0, a1 = a1, z0 = 0.44 * long, z1 = -0.44 * long, tail = tail, center = center + V(0, y, 0), side = side * width * 0.42 }
	end

	entries[model] = en
	return true
end

-- Атрибуты + тег для витрины (builder: на модели доски витрины лобби; работает в Edit и на сервере).
function BoardAura.MarkShowcase(model: Model, boardId: string?)
	if boardId then
		model:SetAttribute("BoardId", boardId)
	end
	model:SetAttribute("AuraMode", "Showcase")
	CollectionService:AddTag(model, BoardAura.TAG)
end

-- Тег для доски райдера (BoardService.Attach) / превью.
function BoardAura.Mark(model: Model, mode: string, boardId: string?)
	if boardId then
		model:SetAttribute("BoardId", boardId)
	end
	model:SetAttribute("AuraMode", mode)
	CollectionService:AddTag(model, BoardAura.TAG)
end

-- ── анимация (один цикл на все ауры) ───────────────────────────────────────────────────────────────────────────────
local function hueSeq(h: number): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(h % 1, 0.75, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.fromHSV((h + 0.33) % 1, 0.85, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV((h + 0.66) % 1, 0.9, 1)),
	})
end

local function viewPos(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

local function setOn(en: Entry, on: boolean)
	if en.on == on then
		return
	end
	en.on = on
	for _, it in en.emitters do
		it.e.Enabled = on
	end
	if en.light then
		en.light.Enabled = on
	end
	for _, b in en.beams do
		b.Enabled = on
	end
end

local rng = Random.new()
local lastCull = 0

local function step(dt: number)
	local t = os.clock()
	local cull = t - lastCull > 0.25
	if cull then
		lastCull = t
	end
	local cam = viewPos()
	for model, en in entries do
		if model.Parent == nil then
			entries[model] = nil
			continue
		end
		local cfg = en.cfg
		local tt = t + en.phase
		if en.mode == "Preview" then
			local vf = model:FindFirstAncestorOfClass("ViewportFrame")
			if vf and not vf.Visible then
				continue
			end
			for _, n in en.neon do
				if cfg.Hue then
					n.p.Color = Color3.fromHSV((tt / cfg.Hue) % 1, 0.7, 1)
				elseif cfg.Pulse and cfg.Col2 then
					local p = 0.5 + 0.5 * math.sin(tt * math.pi * 2 / cfg.Pulse)
					n.p.Color = n.c:Lerp(cfg.Col2, p * 0.7)
				end
			end
			continue
		end
		local primary = model.PrimaryPart
		if cull and primary and not editEmit then -- Edit (выставка): камера Studio прыгает при кадрах — не отсекаем
			setOn(en, (primary.Position - cam).Magnitude < BoardAura.MAX_DIST)
		end
		if not en.on then
			continue
		end
		-- Edit: Studio не симулирует включённые эмиттеры → эмитим вручную
		if editEmit then
			for _, it in en.emitters do
				it.acc += it.rate * dt
				if it.acc >= 1 then
					local n = math.floor(it.acc)
					it.acc -= n
					it.e:Emit(n)
				end
			end
		end
		-- пульс (Mythic) / радуга (Secret)
		local col = cfg.Col
		if cfg.Pulse and cfg.Col2 then
			local p = 0.5 + 0.5 * math.sin(tt * math.pi * 2 / cfg.Pulse)
			col = cfg.Col:Lerp(cfg.Col2, p)
			if en.light then
				local base = cfg.Light and cfg.Light.Brightness or 1
				en.light.Brightness = base * (0.65 + 0.55 * p) * (if en.mode == "Ride" then BoardAura.RIDE_LIGHT else 1)
				en.light.Color = col
			end
			if en.hl then
				en.hl.OutlineColor = col
				en.hl.FillColor = col
			end
			local cs1 = ColorSequence.new(col:Lerp(Color3.new(1, 1, 1), 0.35), col)
			for _, it in en.emitters do
				if it.tint == "pulse" then
					it.e.Color = cs1
				end
			end
			for _, n in en.neon do
				n.p.Color = n.c:Lerp(cfg.Col2, p * 0.6)
			end
		elseif cfg.Hue then
			local h = (tt / cfg.Hue) % 1
			col = Color3.fromHSV(h, 0.8, 1)
			if en.light then
				en.light.Color = col
			end
			if en.hl then
				en.hl.OutlineColor = col
			end
			local seq = hueSeq(h)
			for _, it in en.emitters do
				if it.tint == "hue" then
					it.e.Color = seq
				end
			end
			for _, n in en.neon do
				n.p.Color = Color3.fromHSV((h + 0.15) % 1, 0.65, 1)
			end
		end
		if cfg.Flicker and en.light then
			local base = (cfg.Light and cfg.Light.Brightness or 1) * (if en.mode == "Ride" then BoardAura.RIDE_LIGHT else 1)
			en.light.Brightness = base * (1 - cfg.Flicker * 0.5 + cfg.Flicker * rng:NextNumber())
		end
		-- Beam-молнии: гнутся и мигают
		for i, b in en.beams do
			if rng:NextNumber() < 0.35 then
				b.CurveSize0 = rng:NextNumber(-1.6, 1.6) * en.k
				b.CurveSize1 = rng:NextNumber(-1.6, 1.6) * en.k
				local vis = rng:NextNumber() < 0.7
				b.Transparency = NumberSequence.new(if vis then 0 else 1)
				b.Color = hueSeq(((tt / (cfg.Hue or 4)) + i * 0.5) % 1)
			end
		end
		-- сканлайн
		local s = en.scan :: any
		if s then
			local p = (tt / (cfg.Scan or 1.4)) % 1
			local z = s.z0 + (s.z1 - s.z0) * p
			local base = s.center + s.tail * z
			s.a0.Position = base + s.side
			s.a1.Position = base - s.side
		end
		-- когти: залп из 3 параллельных штрихов
		if #en.claws > 0 and t >= en.nextClaw then
			local iv = (cfg.Claws or 0.55) * (if en.mode == "Showcase" then 0.6 else 1)
			en.nextClaw = t + iv * rng:NextNumber(0.8, 1.25)
			local off = V(rng:NextNumber(-0.25, 0.25), 0, 0) * en.k
			for i, e in en.claws do
				local ca = en.clawAtts[i]
				if ca then
					ca.a.CFrame = ca.base + ca.base:VectorToWorldSpace(off)
				end
				e:Emit(1)
			end
		end
	end
end
BoardAura.Step = step

-- Запуск цикла. opts.editEmit = true — в Edit эмитить вручную (выставка). Повторный Start заменяет прежний цикл.
function BoardAura.Start(opts: { editEmit: boolean? }?)
	editEmit = (opts and opts.editEmit) == true or not RunService:IsRunning()
	local token = {}
	BoardAura._token = token
	local G = _G :: any
	G.BoardAuraToken = token
	task.spawn(function()
		local last = os.clock()
		while BoardAura._token == token and G.BoardAuraToken == token do
			local now = os.clock()
			local dt = math.min(now - last, 0.1)
			last = now
			local ok, err = pcall(step, dt)
			if not ok then
				warn("[BoardAura]", err)
				task.wait(1)
			end
			task.wait(1 / 30)
		end
	end)
end

function BoardAura.Stop()
	BoardAura._token = nil
end

function BoardAura.Count(): number
	local n = 0
	for _ in entries do
		n += 1
	end
	return n
end

return BoardAura
