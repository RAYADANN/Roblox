# Glue v1 (coder-интеграция, 20.11)

Studio: только «Blade Arena». Лок `glue 12:15 мск` взят и очищен. Place не сохранялся, ничего не удалялось. StartMap временно переключён на Bay03 и возвращён в PlusYard.

## 1. SurfaceKind
`src/shared/combat/SurfaceKind.luau`: `resolve(part, materialName) -> "metal"|"concrete"|"wood"|"ground"|"other"`, `fromName(name)`.
Порядок: атрибут KnifeStick (деталь или предок до 5 уровней), имя материала из `Stuck`, `part.Material`, иначе other.
Реальные данные карт (execute_luau): KnifeStick = Metal / Concrete / Wood / Plastic (PlusYard: Concrete, Metal, Plastic; Bay03: Concrete, Metal, Wood). Причина «other»: ~6600 деталей без атрибута с Material SmoothPlastic/Plastic/Neon. Теперь SmoothPlastic/Plastic = concrete, Neon = metal.
Подключено: `CombatAudio` (убран свой STICK_BY_MATERIAL, ground играет blade_stick_concrete, звука земли нет) и `CombatFx` (`impactName(material, part?)`, `playImpact(material, pos, normal, part?)`; Shield отдельно). В Studio оба пишут в лог `stick X -> kind`.
Проверка по логу Play: PlusYard и Bay03 — Metal -> Impact_Metal / blade_stick_metal, Concrete/Plastic/SmoothPlastic -> concrete, Wood (Bay03) -> wood, Neon -> metal, Ground -> Impact_Dirt. Бакета other в реальных втыканиях больше нет.

## 2. getKnifePoint
`Viewmodel.getKnifePoint("Right"|"Left"|"R"|"L")`: острие ножа -> Attachment KnifeR/KnifeL кисти -> кэш последнего кадра (0,5 с). Раньше возвращал nil, если у руки не было ножа/модели. Возвращает Vector3 на release/броске (проверено: Right -76.19, 4.38, -65.60). nil только при setVisible(false) или без рига. `CombatFx.playRelease` уже брал точку первым, ThrowRelease_FP играет у кисти.

## 3. След ножа
`CombatFx.addTrails`: цвет из `Assets.KnifeFx.<скин>` атрибут `TrailColor`, иначе `GlowColor`; скин = атрибут `KnifeFx` модели, иначе `CombatConfig.DefaultKnifeFx`. Нет скина/цвета — шаблонный след. Голова ленты светлее, хвост цвета скина (Main 0,2 / Glow 0,6 / Air 0,1 доли цвета у головы). Для QuartzWhite сейчас GlowColor (0,51; 0,90; 1) — след слегка отличается от старого; если нужен прежний, skinfx добавляет `TrailColor` на папку скина.

## 4. Поза кунаев (доп. задача Daniil)
`CameraConfig.Viewmodel.Pose.Knife`: было Offset (0, -0.3, -0.1), RotDeg (-75, 0, 0); стало **Offset (0, -0.22, -0.08), RotDeg (-75, 0, -45)**. Крен -45 по Z (правая; левая зеркалится кодом автоматически) — плоскость клинка с узором смотрит на камеру (проверено скриншотами: +45 даёт ребро, -45 плоскость). Сдвиг (0, +0.08, +0.02) — рукоять глубже в кулаке; +0.3 уже скрывает клинок в кулаке. Брос, перезарядка, осмотр прогнаны (throw_R, throw_L, reload, inspect), ошибок нет.

## 5. Файлы
shared/combat/SurfaceKind.luau (новый), client/audio/CombatAudio.luau, client/vfx/CombatFx.luau, client/viewmodel/Viewmodel.luau, shared/config/CameraConfig.luau, docs/contracts.md.

## 6. Заметки
- Нет отдельного звука земли — нужен blade_stick_ground (sound).
- Wood на PlusYard нет вообще.
- Правки в Play не подхватываются, нужен перезапуск Play.
