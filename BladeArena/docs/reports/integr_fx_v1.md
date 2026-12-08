# integr_fx_v1 (coder-интеграция)
- `src/client/viewmodel/ViewmodelKnives.luau`: при создании руки вызывается `Assets.KnifeFx.Apply.apply(model, CombatConfig.DefaultKnifeFx ("QuartzWhite"), {noHighlight = attach ~= rig.knifeR})` (Highlight только на правом ноже), всё в pcall. В `setShown` добавлен `Apply.setVisible(model, value > 0.5)` — эффект прячется на броске/смерти/за кадром и возвращается с новым кунаем. Снятие при смене ножа/смерти: эффект лежит внутри модели ножа, уничтожается вместе с rig (destroyRig).
- Летящие (KnifePool) и торчащие (BodyKnives) ножи не тронуты (без эффекта; при добавлении — `{noHighlight=true, lite=true}`).
- Доп. решение lead: `BotConfig.WalkSpeed` 18 -> 24 (игрок 26 после movement v2); код движения игрока не менялся.
- Проверка Play (~12 с): 0 ошибок; во Viewmodel 39 экземпляров Highlight/ParticleEmitter/Beam.
