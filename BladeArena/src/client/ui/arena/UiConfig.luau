--!strict
-- Числа и иконки экранов матча (владелец: ui). Тюнятся по ощущениям Daniil, код экранов магических чисел не содержит.

local UiConfig = {}

-- Какой HUD матча рисовать: "v4" — RA-повтор (src/client/ui/ra/hud, этап 2 UI v4), "v1" — прежний ArenaHud (выключен).
UiConfig.HudVersion = "v4"
-- Уровни (заглушка до системы уровней, этап 6): XP за своё убийство. Формула нужного XP — arena/LevelLogic.
UiConfig.XpPerKill = 40
UiConfig.LevelUpTime = 6.4 -- с жизни рулетки уровня (0,1 вход + 3,2 прокрутка + 2,8 показ + 0,1 выход + запас)

-- Убийство (RA §2, §5)
UiConfig.MultiKillWindow = 3.0 -- с между своими убийствами, чтобы засчитать DOUBLE/TRIPLE… (UI v4: ~3 с)
UiConfig.MultiKillNames = {
	[2] = "DOUBLE KILL",
	[3] = "TRIPLE KILL",
	[4] = "QUAD KILL", -- дальше в видео RA не видно — после 4 показываем последнюю строку
}
UiConfig.EliminationReward = 10 -- «+10 Elimination» (только показ; экономики в v1 нет, GDD §14.9)
UiConfig.BannerTime = 2.15 -- с баннера ELIMINATED (2,0 показ + 0,15 выход, UI v4)
UiConfig.KillLineTime = 3.0 -- с строк «Eliminated <ник> +10»
UiConfig.KillLinesMax = 3
UiConfig.RewardLogTime = 2.0 -- с строк «+10 Elimination» у прицела
UiConfig.RewardLogMax = 3
UiConfig.HitmarkerTime = 0.3 -- с жизни X-хитмаркера
UiConfig.HitmarkerDedup = 0.15 -- с: подтверждение сервера не повторяет мгновенный хитмаркер

-- Вспышка краёв экрана при своём убийстве (ui-sfx 01.12, как в Revolver Arena; ui/ra/hud/KillFlash).
-- Тёплое золото только по краям (4 полосы с UIGradient к центру), центр чистый. Одинаково для всех убийств.
UiConfig.KillFlash = {
	Enabled = true,
	Color = Color3.fromRGB(255, 196, 64), -- тёплое золото
	Strength = 0.6, -- 0..1: непрозрачность самого края на пике (углы — чуть плотнее, полосы перекрываются)
	Thickness = 0.26, -- доля меньшей стороны экрана: глубина свечения от края к центру
	FadeIn = 0.06, -- с: быстрый вход
	Hold = 0.04, -- с: на пике
	FadeOut = 0.36, -- с: плавный уход (итого ~0,46 с)
}

-- Числа урона у точки попадания (coder-hs2, RA C6; ui/ra/hud/DamageNumbers). One-hit: число — «вес» попадания, как в RA.
-- Settings → HUD → Damage numbers. Цвета — HudKit.C (тело белое, хедшот золото #FFD84A), шрифт — Tokens.Font.ExtraBold.
UiConfig.DamageNumbers = {
	body = "100",
	head = "999",
	pool = 8, -- одновременно на экране (старейшее переиспользуется)
	life = 0.75, -- с жизни (RA: fade к 0,6–0,8 с)
	fade = 0.25, -- с затухания в конце
	popTime = 0.07, -- с: pop тела 1,3 → 1 (Quad Out)
	popScale = 1.3,
	headPopTime = 0.12, -- с: хедшот — крупнее и с перелётом (Back Out)
	headPopScale = 1.7,
	drift = Vector2.new(14, -26), -- design px за жизнь: вверх-вправо (Quad Out)
	sizeNear = 52, -- design px текста у цели ближе nearDist
	sizeFar = 32, -- design px дальше farDist (издалека мельче)
	headSizeMul = 1.15,
	nearDist = 15, -- studs
	farDist = 120,
	stroke = 3, -- design px обводки
	predictPad = 0.25, -- studs: локальная проверка «в голову» (= CombatConfig.HitboxPadding); сервер поправит по KnifeKill
	confirmWindow = 0.6, -- с: подтверждение сервера (Hit/Kill) ищет число той же цели
}

-- Кил-фид
UiConfig.FeedTime = 6 -- с жизни строки
UiConfig.FeedFade = 1 -- с затухания в конце
UiConfig.FeedMax = 6
UiConfig.FeedStreakIcon = 3 -- стрик убийцы, с которого рядом огонь

-- Стрик слева
UiConfig.StreakMinShow = 2

-- Экран смерти
UiConfig.ShowLobbyButton = false -- лобби в v1 нет (кнопка появится вместе с лобби)
UiConfig.KnifeName = "KNIFE" -- название ножа на карточке убийцы (1 нож в v1)
UiConfig.KnifeRarity = "COMMON"

-- Подсказки клавиш (слева снизу). key — клавиатура/мышь, pad — геймпад (по последнему вводу);
-- на телефоне подсказок нет (есть кнопки). action — подсветка золотом, когда действие активно.
export type KeyHint = { key: string, pad: string, label: string, action: string? }
UiConfig.KeyHints = {
	{ key = "C", pad = "B", label = "Slide" },
	{ key = "RMB", pad = "LT", label = "Aim", action = "aim" },
	{ key = "R", pad = "X", label = "Reload", action = "reload" },
	{ key = "F", pad = "D-Up", label = "Inspect" },
	{ key = "B", pad = "Y", label = "Loadout" }, -- ui_loadout_v1: экран Loadout
} :: { KeyHint }

-- Мобильные кнопки: центр в долях экрана (x, y), размер — design px. Двигаются/меняют размер в режиме правки.
UiConfig.MobileDefaults = {
	throw = { x = 0.88, y = 0.70, size = 100 },
	aim = { x = 0.77, y = 0.83, size = 68 },
	jump = { x = 0.90, y = 0.44, size = 76 },
	slide = { x = 0.77, y = 0.57, size = 68 },
	reload = { x = 0.66, y = 0.85, size = 56 },
	scoreboard = { x = 0.05, y = 0.24, size = 48 },
}
-- Стик движения (визуал; логика и радиус — MovementConfig.TouchStick). В покое — бледное кольцо-подсказка.
UiConfig.MobileStick = {
	IdleX = 0.16, -- центр кольца в покое, доли экрана
	IdleY = 0.72,
	IdleAlpha = 0.75, -- прозрачность заливки в покое (под пальцем — tokens.Alpha.button)
	KnobFrac = 0.45, -- радиус ручки / радиус хода
	KnobAlpha = 0.15,
}
UiConfig.MobileScaleMin = 0.6
UiConfig.MobileScaleMax = 1.6
UiConfig.MobileScaleStep = 0.1

-- Иконки. Пустой id = слот ImageLabel без картинки (картинки даёт только Daniil, загрузка — с его разрешения).
UiConfig.Icons = {
	Hourglass = "", -- таймер
	Crown = "", -- лидер топа
	KnifeAmmo = "", -- нож в ряду обоймы (полный)
	KnifeAmmoEmpty = "", -- нож брошен (если пусто — полный с прозрачностью)
	KnifeFeed = "", -- нож в строке кил-фида
	Fire = "", -- стрик (слева и в фиде)
	Skull = "", -- череп у ника жертвы / на ленте смерти
	Coin = "", -- монета в строках наград
	Crosshair = "", -- «+» (пусто — прицел из 4 тонких линий)
	Hitmarker = "", -- «X» из 4 лезвий (пусто — из 4 линий)
	EliminatedSlashes = "", -- жёлтые «///» по бокам ELIMINATED
	EliminatedGlow = "", -- жёлтая подсветка за ELIMINATED
	Vignette = "", -- виньетка смерти (пусто — градиенты по краям)
	ResultsRays = "", -- золотые лучи за VICTORY
	StatEliminations = "", -- мишень
	StatStreak = "", -- огонь
	StatDeaths = "", -- череп / крест
	MobileThrow = "",
	MobileAim = "",
	MobileJump = "",
	MobileSlide = "",
	MobileReload = "",
	MobileScoreboard = "",
	MobileStickBase = "", -- кольцо стика движения (круг, прозрачный центр)
	MobileStickKnob = "", -- ручка стика
}
-- Превью карт для голосования: [mapId] = "rbxassetid://…"
-- ui-vote 30.11: превью карт для голосования — рендер наших карт (Blender, данные maps_v5, tools/ui_vote/render_thumbs.py),
-- загружены Decal через Open Cloud (users/7814861363): Depot 93042152702146, TestSite 100465613920538, Harbor 98678066862022.
UiConfig.MapThumbs = {
	Depot = "rbxassetid://91020514555674",
	TestSite = "rbxassetid://88211860887459",
	Harbor = "rbxassetid://125988821360392",
} :: { [string]: string }

return UiConfig
