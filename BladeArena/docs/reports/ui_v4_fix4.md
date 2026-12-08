# UI v4 fix4 (ui-fix4, 23.11) — сохранено lead из отчёта агента (ПК был офлайн)

- Прокрутка: новый kit/Scroll (Engine с пружинами, инерцией, резиновым краем; Scroll.Frame вместо ScrollingFrame; Scroll.useCarousel). Подключено: Battle Pass, Ranked Pass, Shop, Cases, Loadout (фильтр+сетка), Leaderboard, Friends, GiftPicker. Причина бага Pass: колесо ловилось через InputChanged с processed=true над Active GUI.
- «+VFX»: kit/VfxBadge + иконка ic_vfx (Image 131421698690536, Tokens.Icon.vfx). Показ: RarityCard, Cases, открытие кейса, Shop Limited, Pass. EcoData.item теперь fx = VfxBadge.has(id).
- Плавность: Button (смена варианта цветом), RarityCard (рамка/EQUIPPED pop), PassParts CLAIM, PlaytimeTab, DailyQuests полоса, ranked PassTab, прокрутки на пружинах.
- ПРОВЕРИТЬ: grep -n ui-fix4 src/client/ui/ra/lobby/parts/PlayCluster.luau src/client/ui/ra/kit/Motion.luau (Tooltip Sine InOut; Motion.S release 0.62, pop 0.52) — могла не записаться.
- Не сделано: кроссфейд смены кейса, точки PlaytimeTab, обход HUD.
- Риски: не компилировалось и не запускалось; Scroll.Frame оборачивает детей в Content.
- Решение lead: у карточек Kill FX бейдж «+VFX» убрать (они сами эффект).
