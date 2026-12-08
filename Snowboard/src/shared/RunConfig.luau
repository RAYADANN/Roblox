--!strict
-- RunConfig (coder-systems): жизненный цикл заезда, проверки сервера, крах. Числа с комментариями «почему».
local RunConfig = {}

RunConfig.MetersPerStud = 0.28 -- стандарт Roblox (1 stud = 0.28 м); дистанция в UI/рекордах — метры
RunConfig.CountdownSeconds = 3 -- 3-2-1
RunConfig.CountdownLead = 0.6 -- запас на телепорт и сеть до «3» (goTime = сейчас + Lead + Countdown)
RunConfig.StartHeight = 3.5 -- над StartGate, чтобы ноги не застряли в снегу
RunConfig.RequestCooldown = 0.9 -- с между RunStartReq на сервере (клиент сам не чаще DropInDebounce)
RunConfig.ZoneCount = 3 -- участков в игре (Zone1..Zone3)

-- Проверки сервера (античит). Нарушение → значение обрезается, лог [Run] suspicious.
-- v3 (10.11, integration-v3): 165 → 240. Езда стала быстрее: RideConfig.AbsoluteMaxSpeed = 220 (потолок клиента), Comet 130×1.3 =
-- 169 (+Tuck ×1.12 ≈ 189), бустеры +35 до потолка 220. 240 = потолок клиента 220 + ~9 % запаса на шаг замера. Всё, что зависит
-- от скорости, пересчитано под это: DistanceSlack, BoneFallAllowance (ниже). Если RideConfig.AbsoluteMaxSpeed растёт — поднять и это.
-- v3 systems (coder-ride v6): RideConfig.AbsoluteMaxSpeed 265 (пики бустом) → сервер 300 (+~13 % на шаг замера).
RunConfig.AbsoluteMaxSpeed = 300 -- studs/s
RunConfig.DistanceTolerance = 1.04 -- дистанция ≤ длины трассы × 1.04 (погрешность проекции на TrackNode)
RunConfig.DistanceSlack = 75 -- studs: дистанция ≤ maxSpeed × time + slack (v3: 40 → 60; v6: → 75 = 0.25 с × 300 studs/s)
RunConfig.FinishMinFraction = 0.9 -- финиш засчитывается, если дистанция ≥ 90% трассы
RunConfig.TimeLatency = 2.5 -- с: время клиента ≤ серверного (с goTime) + это
RunConfig.FinishTimeWindow = 4 -- с: у финиша |время клиента − серверное| ≤ этого
RunConfig.MaxPickupsPerSecond = 3 -- больше снежинок за секунду не собрать
RunConfig.BoneFallAllowance = 90 -- studs/s (v6: 80 → 90 под пики 265+): скорость удара кости может быть выше maxSpeed езды (падение с обрыва; v3: 60 → 80, кувырок разгоняется на крутом склоне)
RunConfig.RunTimeoutExtra = 60 -- с: заезд без RunEnd дольше (длина/20 + это) — отменяется
RunConfig.FallbackTrackLength = 6000 -- studs, если у участка ещё нет TrackNode (блокаут не готов)

-- Крах (клиент, src/client/Crash)
-- crash-fix: живые значения — src/client/Crash/CrashConfig (MaxSeconds 8, RestSpeed 8, RestHold 0.6, MinSeconds 1.5); здесь справочно
RunConfig.CrashMaxSeconds = 8 -- GDD §4-bis «Падение v2»: максимум 8 с
RunConfig.CrashRestSpeed = 8 -- studs/s: тело «почти остановилось»
RunConfig.CrashRestHold = 0.6 -- с подряд ниже CrashRestSpeed → конец краха
RunConfig.CrashMinSeconds = 1.5 -- раньше не заканчиваем (дать насладиться падением)
RunConfig.BoneImpactSpeed = 32 -- studs/s: скачок скорости части тела при ударе для перелома
RunConfig.BoneTouchWindow = 0.12 -- с: удар засчитывается, только если часть тела касалась мира не раньше этого
RunConfig.BoneGlobalCooldown = 0.08 -- с между переломами (один удар не ломает пол-скелета)
RunConfig.CrashTumble = 4 -- рад/с случайного кувырка при начале краха
RunConfig.BoardKick = 18 -- studs/s: доска отлетает от тела вверх/вбок
RunConfig.BoardLifetime = 8 -- с: доска исчезает после краха

-- Вылет с трассы (клиент RunClient, lead 09.11): дальше OffTrackDistance от ломаной TrackNode или ниже её
-- на OffTrackBelow → принудительный крах "offtrack" (с Ramp3 на 90 studs/s можно перелететь борт).
-- v3 systems [Решение lead 10.11] «хоть по всей карте летать»: порог 120 studs и «ниже ломаной» убраны (OffTrack.luau).
RunConfig.OffTrackFarDistance = 800 -- studs по горизонтали от любой линии TrackNode…
RunConfig.OffTrackFarSeconds = 3 -- …дольше стольких секунд → крах "far"
RunConfig.OffTrackKillDepth = 150 -- studs ниже самой низкой точки трассы = под картой
RunConfig.OffTrackBelowSeconds = 0.6 -- с под картой/рельефом подряд → крах "below" (не от одного кадра)
RunConfig.OffTrackProbe = 400 -- studs: лучи вверх/вниз для проверки «под рельефом»
RunConfig.OffTrackCheckInterval = 0.15 -- с
RunConfig.FinishGlide = 1.5 -- с скольжения после финиша до RunEnd (красивый тормоз, coder-ride FinishBrake)
RunConfig.RespawnWait = 6 -- с: ждать нового персонажа при AGAIN после краха

-- Пикапы (тег Pickup): касание ловит Ride (Ride.Event "Pickup"), RunClient считает группы и прячет их локально.
RunConfig.ResultTimeout = 8 -- с: сервер не ответил на RunEnd → в лобби (не зависаем на склоне)
RunConfig.AutoLeaveSeconds = 5 -- пока ui не взял экран итогов (RunClient.SetResultsUi), через столько с — в лобби

-- v4 drop-in (GDD §3-bis): лобби наверху, старт — шаг в зону DropIn без кнопки и отсчёта.
RunConfig.DropInDebounce = 1 -- с: не чаще одной попытки старта (дребезг касаний на краю)
RunConfig.DropInPoll = 0.1 -- с: как часто клиент проверяет, стоит ли персонаж в DropIn (надёжнее Touched)
RunConfig.DropInMargin = 1 -- studs: расширение коробки DropIn при проверке клиента
RunConfig.DropInMoveSpeed = 2 -- studs/s: скорость к склону, с которой «шагнул», а не просто стоит на краю
RunConfig.DropInMinSpeed = 10 -- studs/s: минимальная начальная скорость вниз (ходьба 16, но игрок мог упереться в край)
RunConfig.DropInServerSlack = 30 -- studs: сервер видит персонажа с задержкой сети — столько от коробки DropIn допускаем
RunConfig.StartReplyTimeout = 3 -- с: сервер не подтвердил старт → обратно в Lobby (можно шагнуть снова)
RunConfig.DevStepSeconds = 3 -- с: RequestRun (Zones RIDE / RideDevAutoStart) ставит перед DropIn и ведёт вперёд столько

-- v4 возврат наверх (после итогов / R): затемнение, телепорт к LobbyReturn, проявление
RunConfig.ReturnFadeOut = 0.4 -- с
RunConfig.ReturnFadeIn = 0.4 -- с
RunConfig.ReturnWait = 3 -- с: максимум ждать телепорта/нового персонажа под чёрным экраном
RunConfig.ReturnHeight = 3 -- studs над LobbyReturn

-- v3 пьедесталы в лобби (PodiumService): точки — Parts тег `Podium`, атрибут Rank 1..3, атрибут Board
-- "AllTime" (по умолчанию) | "Server". Рейтинг — лучший Style Score игрока (всех участков).
RunConfig.Podium = {
	OrderedStore = "StyleBest_v1", -- OrderedDataStore: ключ UserId → лучший Style
	CardStore = "PodiumCard_v1", -- DataStore: ключ UserId → экипировка/доска для статуи (оффлайн-игроки)
	RefreshSeconds = 120, -- кэш топа всех времён
	FlushSeconds = 30, -- запись рекордов в OrderedDataStore пачкой (лимиты DataStore)
	ServerRebuildDelay = 2, -- с: дебаунс перестройки статуй топа сервера
	StandOffset = 0.3, -- studs: доска над верхом точки
	Top = 10, -- lb 19.11: длина списка = строки табло TOP RIDERS; пьедестал = ранги 1–3 этого же списка
}

RunConfig.RampsEnabled = true -- GDD §12.1 (флаг для coder-ride/level-designer)

return table.freeze(RunConfig)
