# VFX: боевые эффекты v1 (vfx-combat, 20.11)

Studio: только «Blade Arena». Лок брал один раз: 12:00–12:06 мск, потом очистил. **Place не сохранялся, ничего не удалялось.**
Референсы: RA (`docs/references/ra/README.md` §5, `docs/references/vfx/top_weapon_fx.md`). В браузере RA не смотрел (экономия). Эффект смерти в RA по кадрам «точно не виден», поэтому смерть сделана как **вариант на выбор** (п. 4).

## 1. Свои текстуры: 6 новых, Open Cloud, аккаунт Daniil, модерация Approved
Генератор `tools/vfx/gen_combat_fx_tex_v1.py`, исходники и превью лежат в `assets/vfx/combat_fx_v1/` (`_preview_sheet.jpg`). Загружены как Decal; ниже **Image-id**, которые стоят в эффектах.
| Текстура | Image id | Где |
|---|---|---|
| T_FX_Chunk (каменная крошка, 2 тона) | 118756894846378 | бетон, земля, щепа |
| T_FX_Splinter (щепка) | 99718536931538 | дерево |
| T_FX_Puff (клуб пыли, 2 тона) | 107036978340305 | пыль, дымка смерти |
| T_FX_HitBurst (аниме-звезда удара) | 86818848189665 | попадание в игрока |
| T_FX_Shard (осколок) | 121947818927826 | попадание, растворение тела |
| T_FX_SpeedLines (веер штрихов) | 81758335204432 | срыв при броске |
Из v2 переиспользованы Glow, Star4, Spark, Ring, Crescent, Wisp, BeamHalo и BeamCore.
⚠ Open Cloud отдаёт id **Decal**, а для Texture нужен id Image. Получаем его через `game:GetObjects("rbxassetid://<decal>")[1].Texture`.

## 2. Шаблоны: `ReplicatedStorage.Assets.Vfx.Combat` (16 штук, 73 инстанса)
Каждый эффект собран в невидимой Part-держателе. Атрибуты: `Life` (время возврата в пул), у эмиттеров `EmitCount` и `EmitDelay`, у Beam и PointLight `Life` (затухание). Править числа можно прямо в Studio, код менять не нужно. Сборка: `tools/vfx/build_combat_fx_v1.luau`, в конце файла патч размеров.
| # | Шаблон | Слои | Частиц на событие |
|---|---|---|---|
| 1 | `ThrowRelease_FP` (своя рука, крошечный) / `ThrowRelease` (рука чужого игрока, ×3,5) | вспышка Glow 0,07 с, веер SpeedLines, серп-срез Crescent (свист), 3 искры | 6 |
| 1 | `Assets.Vfx.KnifeTrail` (основной, его берёт KnifePool) + `Combat.KnifeTrailGlow` (ореол 0,24) + `Combat.KnifeTrailAir` (бледная «воздушная» лента 0,6, имитация искажения) | белое ядро → лёд-cyan (под Quartz White), сужение к хвосту | 3 ленты |
| 2 | `Impact_Metal` | вспышка, Star4, 16 искр веером (гравитация, белый → оранжевый), кольцо, PointLight 0,12 с | 19 |
| 2 | `Impact_Concrete` | вспышка, 5 клубов пыли (alpha, не светятся), 8 кусков крошки, серое кольцо | 15 |
| 2 | `Impact_Wood` | вспышка, 9 щепок (VelocityParallel), опилки, 3 стружки, кольцо | 17 |
| 2 | `Impact_Dirt` (земля, песок, трава, снег), `Impact_Default` (пластик и прочее), `Impact_Shield` (на будущее) | пыль, комья, кольцо / лёгкая пыль и белые искры | ≤ 13 |
| 3 | `Hit_Player` | аниме-звезда HitBurst (белый → золото), ядро, кольцо, 7 осколков, 2 звезды, свет. **Без крови**, ZOffset к камере | 12 |
| 4 | `Death` (в момент убийства) + `DeathDissolve` (через 0,45 с) + Highlight `DeathFlash` | вспышка, вертикальный столб-сквош, кольцо 9 studs, свет; затем 26 осколков по объёму тела летят вверх, дымка, звёзды | 3 + 35 |
| 5 | `Spawn` | 2 Beam-столба (ореол + ядро, сужаются), 2 кольца на земле, вспышка, 12 звёздочек вверх, свет | 15 |
| 5 | папка `Invulnerable` | Highlight-ореол cyan (пульс 1,6 Гц) + Glow-искорки вокруг тела (Rate 9) | ≈ 9 живых |
Материал в маппинг попадает из атрибута `KnifeStick`, а без него из `Material.Name`. Metal, CorrodedMetal, DiamondPlate, Foil, Glass, Ice и Neon идут в металл. Wood, WoodPlanks, Fabric и Cardboard идут в дерево. Concrete, Brick, Rock, Slate, Granite, Cobblestone, Pavement, Asphalt, Marble, Basalt, Plaster и плитка идут в бетон. Grass, Ground, Sand, Mud и Snow идут в землю. Всё остальное получает Default.

## 3. Код: только подписки и проигрывание
- `src/client/vfx/CombatFx.luau`: пул держателей (≤ 8 одновременно на тип, старые переиспользуются, дальше 260 studs не играет), затухание Beam/Light в одном Heartbeat, прогрев всех шаблонов при старте (нет фриза при первом показе). API: `play(name, cf)`, `playImpact(material, pos, normal)`, `playHit`, `playDeath`, `playRelease`, `impactName`.
- `src/client/CombatFxBoot.client.luau`: отдельный LocalScript, как FeelBoot. `init.client.luau` **не тронут**.
- Подписки: `CombatClient.Thrown` и `Viewmodel.onAnimEvent("release")` дают FP-срыв в точке `Viewmodel.getKnifePoint` (без неё смещение от камеры), дубли гасятся окном 0,1 с. `RemoteThrown` даёт срыв у RightHand/LeftHand чужого. `Stuck` даёт удар по материалу. `HitPredicted` и `Hit` дают импакт, повтор по той же жертве гасится за 0,35 с. `Kill` даёт смерть. Атрибут `Invulnerable` на персонажах игроков и моделях `workspace.Participants` даёт респаун-столб и ореол (снимается при false и при Died).
- След: KnifePool сам клонирует `Assets.Vfx.KnifeTrail`. Glow и Air CombatFx вешает на пуловые ножи в `workspace.KnifeFX` и включает их вместе с основным Trail (через `GetPropertyChangedSignal("Enabled")`). Код KnifePool не менялся.
- Растворение тела локальное (`LocalTransparencyModifier`): белая Highlight-заливка, потом за 0,4 с тело исчезает в осколки. Ножи в теле исчезают вместе с ним. Если та же модель снова получает `Invulnerable`, тело восстанавливается.

## 4. Решения на Daniil (через lead)
1. **Смерть:** сейчас «рэгдолл 0,45 с → тело рассыпается осколками и исчезает» (в RA тело, похоже, исчезает). Альтернатива: `Death.DissolveBody = false`, тогда рэгдолл с торчащим ножом остаётся, а осколки и дымка всё равно вылетают. `DissolveDelay` и `DissolveTime` тоже можно крутить.
2. Цвет удара по игроку: белый → золото (под жёлтый хитмаркер RA). Можно сделать белый → красный.
3. Цвет следа зашит под Quartz White (лёд). Под другие скины нужен атрибут цвета на скине, это следующая итерация, если скины уйдут в игру.

## 5. Витрина `Workspace.VFX_Showcase.Combat`
9 слотов в ряд (z = 36, рядом с KunaiSkins): срыв, след (нож летит в бетон), металл, бетон, дерево, земля, попадание (манекен), смерть (манекен, без растворения), респаун. Над каждым подпись. **Синяя плашка = повтор по клику**, плюс общий цикл каждые ~3 с (выключается атрибутом `Loop = false`). Работает в Play: Script с RunContext=Client зовёт тот же `CombatFx`. Камера для просмотра: (0; 225; 58) → (0; 223; 36).
Кадры (Edit, эмит + заморозка TimeScale): `docs/reports/img/vfx_combat_v1_impacts.jpg`, `vfx_combat_v1_hit_death_spawn.jpg`. Заморозка показывает ранний кадр, поэтому импакты выглядят меньше, чем в движении. Смотреть лучше в Play.

## 6. Проверка
- Play ~15 с: в логе `[CombatFx] play ThrowRelease / ThrowRelease_FP / Impact_Concrete / Impact_Wood / Impact_Metal / Impact_Dirt / Impact_Default / Hit_Player / Death / DeathDissolve / Spawn`. Все события сработали по сигналам. **0 ошибок скриптов.** Пуловые ножи получили 74 доп. ленты.
- Предупреждения «Asset content representation is being generated» относятся к свежим текстурам в первую минуту после загрузки и проходят сами. `rbxassetid://203785492 Asset type does not match` чужое (аксессуар аватара, было и раньше).
- Патч размеров (п. 2) применён после Play-проверки. Код не менялся, только числа шаблонов.
- В Studio лог CombatFx пишет только первые 60 событий. В релизе лога нет.

## 7. Риски и следующее
- Аддитивные слои (столб респауна, вспышки) на ярком небе почти не видны. На карте фон темнее, но стоит проверить на светлых стенах PlusYard.
- Если металлические искры летят прямо в камеру (бросок в стену в упор), VelocityParallel превращается в точки. Веер расширен до 75°, но лучше глянуть в игре.
- FP-срыв зависит от `Viewmodel.getKnifePoint`: после броска он возвращает nil (нож скрыт), тогда берётся смещение от камеры. Хорошо бы, чтобы coder-feel отдавал точку кисти и в момент release.
- Звук ведёт sound (CombatAudio уже играет по тем же событиям).
