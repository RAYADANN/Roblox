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
RunConfig.AbsoluteMaxSpeed = 240 -- studs/s
RunConfig.DistanceTolerance = 1.04 -- дистанция ≤ длины трассы × 1.04 (погрешность проекции на TrackNode)
RunConfig.DistanceSlack = 60 -- studs: дистанция ≤ maxSpeed × time + slack (v3: 40 → 60; 0.25 с рассинхрона замера × 240 studs/s)
RunConfig.FinishMinFraction = 0.9 -- финиш засчитывается, если дистанция ≥ 90% трассы
RunConfig.TimeLatency = 2.5 -- с: время клиента ≤ серверного (с goTime) + это
RunConfig.FinishTimeWindow = 4 -- с: у финиша |время клиента − серверное| ≤ этого
RunConfig.MaxPickupsPerSecond = 3 -- больше снежинок за секунду не собрать
RunConfig.BoneFallAllowance = 80 -- studs/s: скорость удара кости может быть выше maxSpeed езды (падение с обрыва; v3: 60 → 80, кувырок разгоняется на крутом склоне)
RunConfig.RunTimeoutExtra = 60 -- с: заезд без RunEnd дольше (длина/20 + это) — отменяется
RunConfig.FallbackTrackLength = 6000 -- studs, если у участка ещё нет TrackNode (блокаут не готов)

-- Крах (клиент, src/client/Crash)
RunConfig.CrashMaxSeconds = 6 -- GDD §5: максимум 6 с
RunConfig.CrashRestSpeed = 3 -- studs/s: тело «почти остановилось»
RunConfig.CrashRestHold = 0.7 -- с подряд ниже CrashRestSpeed → конец краха
RunConfig.CrashMinSeconds = 1.2 -- раньше не заканчиваем (дать насладиться падением)
RunConfig.BoneImpactSpeed = 32 -- studs/s: скачок скорости части тела при ударе для перелома
RunConfig.BoneTouchWindow = 0.12 -- с: удар засчитывается, только если часть тела касалась мира не раньше этого
RunConfig.BoneGlobalCooldown = 0.08 -- с между переломами (один удар не ломает пол-скелета)
RunConfig.CrashTumble = 4 -- рад/с случайного кувырка при начале краха
RunConfig.BoardKick = 18 -- studs/s: доска отлетает от тела вверх/вбок
RunConfig.BoardLifetime = 8 -- с: доска исчезает после краха

-- Вылет с трассы (клиент RunClient, lead 09.11): дальше OffTrackDistance от ломаной TrackNode или ниже её
-- на OffTrackBelow → принудительный крах "offtrack" (с Ramp3 на 90 studs/s можно перелететь борт).
RunConfig.OffTrackDistance = 120 -- studs по горизонтали от ближайшего отрезка ломаной
RunConfig.OffTrackBelow = 45 -- studs ниже ломаной (трасса-коридор, поперечный уклон мал)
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

RunConfig.RampsEnabled = true -- GDD §12.1 (флаг для coder-ride/level-designer)

return table.freeze(RunConfig)
