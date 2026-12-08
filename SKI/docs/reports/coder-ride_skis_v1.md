# coder-ride — этап 1 «Езда на лыжах» (SKI v1) — 15.11
(записано лидом со слов агента: связь с ПК пропала)

Зона: src/client/Ride/**, RideAudio, src/client/Crash/*, RideConfig, TrickConfig. Снимок: docs/snapshots/ride_skis_v1/. Старые Board.luau, BoardConfig.luau → _old/coder-ride_skis_v1/ (там же src_check.tgz — можно удалить).

## Сделано
- Ride/Skis.luau: SkiL/SkiR/PoleL/PoleR, у каждой своя Weld в HRP (SkiWeldL/R, PoleWeldL/R). Источник: character.Skis → Assets.Skis.<Id> + Assets.Poles.<Id>|Default → процедурная заглушка (лыжа 5.6×0.38×0.08 twin-tip, палка 3.3). Атрибуты BootLocal, GripLocal, PoleAxis, PoleLen. Серверная character.Board у себя скрыта. Алиас BoardConfig удалён → SkiConfig.
- Лицом вниз; switch = спиной. Stance/Setting_Stance удалены; кант Left/Right/Flat, симметричные EdgeRateMul, AngInDeg, Edge.Curvature, Steering.StopTurn; крах EdgeCatch.
- Rider.luau переписан: ноги на ширине таза (SkiStanceHalf 0.46), IK на ботинок своей лыжи. SkiPose.luau: внутренняя лыжа выше — ангуляция сама. Палка рукоятью в GripAttachment.
- Позы: стойка, ангуляция (AngBodyShare, SkiChestLevel), TUCK, BRAKE (Fx.BrakeSpray каждые 0.1 с), 2 толчка палками (Styles.PolePush, +6 st/s пока <55, Fx.PolePlant), switch. Новые каналы LSki/RSki X/Y/Z/Yaw/Pitch/Roll, Split, SplitZ, L/RPoleTilt/Out, L/RPoleFree(+FX..FRoll). Трюки воздуха — старые позы, переведены на пару лыж.
- Физика: SidecutRadius 170→155, EdgeRateDeg 320→340, AngInDeg 32, BoardHalfWidth 0.19, BoardThickness 0.2.
- Крах: части отстёгиваются с шансом по скорости (CrashConfig.SkiRelease*), летят физически. Все 4 → YARD SALE: TrickConfig.YardSalePoints = 1500 → Crash.Stunt{kind="YardSale", value=1500, cash=75}, totals.yardSale, атрибут CrashYardSale. Launch тип EdgeCatch.

## Проверено
loadstring всех модулей — 0 ошибок; Edit-превью 5 поз на R15; Play ×2: заезд 376 м за 12 с, крах EdgeCatch → 4 части ~185 st/s, YARD SALE. Ошибок нет.

## Не проверено
Прыжок/спин/флип/грэб/приземление в Play (нет трамплинов, клавиши MCP не доходят); luau-analyze/selene; скриншоты.

## Правки вне зоны
- UI: убрать stance и Heel/Toe из useRide; StanceTag без REGULAR/TOE/HEEL; вид YardSale в BonePopups.
- Сервер: BoardService вешает видимую всем доску — нужна серверная модель лыж; YARD SALE в деньги: yardSale в RunEnd.stunts + StuntCash + RunValidate.
- vfx: Fx.BrakeSpray, Fx.PolePlant; эффекты крепятся к скрытой доске.
- sound: Sfx.PolePush.
- coder-anim: трюки, имена Left/Right 360. Replay/Dummy клонирует Board.

## Тест Daniil
rojo serve → place «ski» → Connect → Play → съехать с TestSlope. A/D канты, W/S вес, Shift TUCK, C тормоз, F switch, Space прыжок, F8 тюнинг.
