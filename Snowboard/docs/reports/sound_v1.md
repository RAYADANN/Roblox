# sound v1 — кандидаты звуков (09.11.2026)
Статус: **звуки ждут "да" Daniil**. Ничего не загружено в Roblox, в Studio не вставлено. Только поиск Creator Store (Audio, free). Реестр: `src/shared/SfxConfig.luau`.
"?" в длительности: в описании ассета её нет, нужна проверка на слух/в Studio после "да". Слабые места отмечены.

| Назначение | Id (основной) | Название / автор | Длит. | Почему | Запас |
|---|---|---|---|---|---|
| Шорох доски (луп) | 9125964572 | Snowboard Impacts Dropping Onto Snow 18 / ProSoundEffects | 4.6 c | уже стоит в RideConfig, сходится с лупом | 9125964092 (2.6 c) |
| Ветер (луп) | 5113213873 | wind_loop_02 / WOOFER137 | ? | уже в RideConfig; автор сам советует слоить | 85352789269452 loop_wind_01 / WhistleAcousticMan |
| Скрип жёлтой зоны (луп) | 9120877442 | Wood Fence 2 / ProSoundEffects | 1.9 c | категория Creaks, скрип дерева; питч 0.9 | 9119687722 Swing Set Swing 2 (2.6 c) |
| Ускоритель | 9114377525 | Fast Whoosh Bys 2 / ProSoundEffects | 2.4 c | чистый воздушный пролёт | 9114159112 Doppler Whooshes (2.1 c) |
| Приземление в снег | 9125964297 | Snowboard Impacts 14 / ProSoundEffects | 2.2 c | уже в RideConfig, тот же набор | 9125963771 (1.2 c) |
| Удар о снег | 9125964398 | Snowboard Impacts 16 / ProSoundEffects | 1.8 c | глухой удар доски | 9119312087 Snowballs Hit 4 |
| Удар о дерево | 9119909107 | Table Hit on Wood 10 / ProSoundEffects | 0.8 c | сухой короткий | 9120877442 |
| Удар о камень | 9118597103 | Rock Hit Dirt Impact 3 / ProSoundEffects | 0.8 c | глубокий с крошкой | 9118609285 Rock Hits Rock 10 |
| Кость 1 | 9113542363 | Bone Cracks 10 / ProSoundEffects | 0.6 c | короткий сухой щелчок | |
| Кость 2 | 9113542694 | Bone Cracks 16 / ProSoundEffects | 1.2 c | средний | |
| Кость 3 | 9119560180 | Squishy Bone Cracks 10 / ProSoundEffects | 2.2 c | тяжёлый влажный (для крупных костей) | |
| Снежный взрыв краха | 9119312076 | Snowballs Hit Coat Back 2 / ProSoundEffects | 2.0 c | взрыв снега; слой с ударом о снег | Earthquake Explosion 4 (9114224593) для самых сильных |
| Пикап | 130378474223829 | Coin Pickup / Daily Sounds | ? | уже используется в Kart | 111800271424476 coinsfx / Moe21YT |
| Отсчёт 3-2-1 | 72469458991898 | VB400 Beep / QuitUnexpectedly | ? | **слабый**: простой бип | не нашёл лучше |
| GO | 9126123087 | Tone Clusters High Ringy 4 / ProSoundEffects | 0.6 c | **слабый**: светлый звон вместо GO | |
| Фанфары рекорда | 93219962075549 | levelwin / KAYAKNYA COMMUNITY | ? | короткий выигрышный джингл | 91714740388595 levelUp.wav; 9042409054 Fanfare Sting (APM, 6 c) |
| Клик UI | 88442833509532 | ui-simple-button-click / AmbientSorcery | ? | мягкий простой клик | 72467819049463 ClickUp |
| Покупка | 97539362955458 | Coin Sack Drop / Tw4_1rkMelu | ? | монеты, ощущение траты | 111800271424476 coinsfx |
| Музыка лобби | 9042040977 | Simplicity (a) / APMOfficial | 106 c | спокойная атмосфера, без слов | 1835322104 Hopeful Contemplation 60A |
| Музыка заезда | 1848107453 | Adrenalin Overkill C / APMOfficial | ? | энергичный трек | 9048541013 Battleground |

## Что исключил
Бренды и чужие игры (Stardew Valley Purchase, SCP, Skyrim Shout, StarCraft, Mega Man, Celeste), треки DistroKid без проверки на слова.

## Риски и что проверить после "да"
- Не слушал ни один звук (инструмент даёт только метаданные): тембр, громкость, шов лупа, наличие слов в музыке APM/DistroKid проверяются на слух.
- Слабые места: отсчёт и GO (ничего подходящего с «стартовым» характером), снежный взрыв (нет чистого "snow burst"), скрип (ближайшее — деревянные скрипы). Если не подойдут, искать вторым заходом или заказывать у Daniil.
- Права на APM-треки внутри Roblox ок, но на экспорт за пределы платформы нет; для Yandex переиспользовать нельзя.
- Источники записать в `docs/audio_credits.md` после утверждения.
- Подключение: Carve/Wind/Land уже в `RideConfig.Sfx`; Boost и Creak пока пустые, их id подставит coder-ride из SfxConfig после "да".
