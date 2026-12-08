# streaming-fix (19.11) — системная пауза «gameplay paused» посреди заезда

## Было → стало (Workspace, Place)
| Свойство | Было | Стало |
|---|---|---|
| StreamingEnabled | true | true |
| StreamingIntegrityMode | PauseOutsideLoadedArea | **Disabled** |
| StreamingMinRadius | 64 | **256** |
| StreamingTargetRadius | 1024 | 1024 |
| StreamOutBehavior | Opportunistic | Opportunistic |

**Настройки внесены в Place (Edit) и НЕ сохранены — Daniil: сохранить/опубликовать Place.**

- Disabled, а не Default: документация Roblox не описывает, чему равен Default (поведение может меняться) — Disabled гарантирует «пауз нет».
- MinRadius 256, не 512: 256 studs ≈ 1.1 с хода на 230 studs/s — это «гарантированное кольцо», а вперёд дальше тянет StreamAhead (до 600 studs). Площадь кольца растёт как r²: 512 = в 4 раза больше обязательных деталей/Terrain (9.6 тыс. деталей + много Terrain) и мешает движку ужимать стрим на телефонах (Opportunistic выгружает только то, что за MinRadius) → риск вылета по памяти на слабых телефонах. TargetRadius 1024 (дефолт) оставлен — дальний вид на ПК.

## Код
- `src/client/RunClient/StreamAhead.luau` (новый) + подключение в `src/client/RunClient/init.luau` (Heartbeat `streamAheadStep`, Reset при входе в Riding — старт, AGAIN, REVIVE).
  Раз в 0.6 с, один запрос за раз, `task.spawn` + `pcall`, таймаут 2 с: точка впереди по ломаной трассы (RunStart.track) на скорость×2.5 с (96…600 studs); без трассы — pos + скорость×2.5 с. Скорость — по смещению корня (не зависит от того, как Ride двигает тело). Сервер во время заезда не дублирует (PlayService/RunManager стримят только старт/PlayPrep/Revive).
- `src/server/Services/CharacterService.luau`: запасные персонажи → `ServerStorage._SpareChars` (было ReplicatedStorage — каждый запасной копировался всем клиентам: память и трафик × игроков × крахов).
  Мгновенный старт не ломается: меши запасного — те же MeshId/TextureId, что у живого тела владельца (шаблон снят Clone с него), они уже в кэше клиента; при `Parent = workspace` + `player.Character` долетают только инстансы (так же работает LoadCharacter). Логика UseSpare/Prepare не менялась → REVIVE/AGAIN/PLAY как раньше.

## Если земля впереди ещё не пришла
Ground/GroundStep: лучи вниз не нашли опору → `AirStep.Begin` — короткий «воздух» с гравитацией (как на старте); AirStep раз в PROBE_DT ищет землю лучом 120 studs и приземляет, как только Terrain догрузился. Ошибок/крашей нет. Худший случай (земля пришла, когда райдер уже ниже поверхности): OffTrack "below" через 0.6 с → обычный крах (камера/звук), не зависание и не пауза. При MinRadius 256 + стрим на ~575 studs вперёд это маловероятно.

## Проверка
- `luau-compile` — без ошибок; Rojo синкнул (StreamAhead, RunClient, CharacterService в Studio = диск).
- Studio «Snowboard Universe» (PlaceId 120871643737262), сеть: `IncomingReplicationLag = 0.25 с` на время Play (→ 0 после).
  - Play 1 (~50 с): PLAY 1:Center, скорость до 261 studs/s, `GameplayPaused` ни разу; `ServerStorage._SpareChars` = 1 запасной, в ReplicatedStorage нет.
  - Play 2 (~35 с): автозаезд ×2 (крах → лобби → снова заезд), запросы ~1 на 0.6 с (43 за 2 заезда), пауз 0, скорость до 256.
  - Output: 0 ошибок/предупреждений от изменённого кода (есть старое «ContentId 203785492 Asset type does not match» — не моё).
- Dev-атрибуты (RideDevAutoStart/Armed/SkipLoading) = nil; Place не сохранён. Обычные заезды в Play начислили Cash профилю тестера (как у прошлых проверок), профиль руками не менялся.

## Риски
- Disabled: если стрим всё же не успеет (очень плохая сеть), райдер секунду летит «в воздухе» или получает крах "below" вместо паузы.
- Память телефонов: MinRadius 256 — компромисс; если будут вылеты на слабых телефонах — 192. Если на ПК видны дыры впереди — поднять LOOK_TIME/MAX_AHEAD в StreamAhead, не MinRadius.
- Проверено в Studio с имитацией задержки, не на телефоне в живом сервере — нужен плейтест Daniil в опубликованной игре.
