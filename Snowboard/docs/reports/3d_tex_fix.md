# 3d-tex-fix — серые доски NeonViper / Comet / Glacier / Phoenix (11.11)

## Что за поля
`MeshPart.TextureID` у `<Id>_Board` (SurfaceAppearance у досок нет). Neon-меши без текстуры.

## Диагностика
- Studio: `GetAssetFetchStatus` = **Failure** для 4 старых id; у остальных 25 текстур Assets.Boards — Success.
- Open Cloud `GET /assets/v1/assets/{id}` для всех 4 старых id: `assetType=Image` (не Decal), `moderationState=Approved`, `state=Active`, владелец user 7814861363 = владелец place (CreatorType User). Рабочая доска Rookie (112106039421595) — точно такие же метаданные.
- PNG-исходники (1024², RGB 8 бит) такие же, как у рабочих досок; проверены глазами — только графика досок и надписи-названия, ничего запрещённого.
- **Вывод:** тип id, модерация и права — в порядке. Сбой на стороне доставки/обработки картинки у конкретных ревизий (у NeonViper ревизия от 11.11 09:57 UTC — импорт 3d-v4); Studio кеширует Failure на всю сессию. Лечится только новыми ассетами.

## Фикс
Перезалил наши PNG через Open Cloud (`assetType: Image`, все Approved сразу):

| Доска | старый id (Failure) | новый Image id | исходник |
|---|---|---|---|
| NeonViper | 89248468131229 | **91779846129943** | assets/models/boards4/NeonViper_color.png |
| Comet | 81595765108799 | **77464659313711** | assets/models/boards/Comet_color.png |
| Glacier | 95353248287749 | **78325260496337** | assets/models/boards/Glacier_color.png |
| Phoenix | 80886813886438 | **100717717499186** | assets/models/boards/Phoenix_color.png |

Заменено 22 MeshPart.TextureID по всему place: Assets.Boards ×4; workspace.Lobby (PremiumBoards Item_NeonViper/Item_Comet, Showcase Item_Phoenix/Item_Glacier, Huts.Hut_SHOP Goods.Board_Glacier); VfxShowcase.BoardAuras.Aura_Comet; снимки ServerStorage._Snapshots (lobby_v2/v21/robux_showcase_before). В src/ старых id нет.

## Проверка загрузки — НЕ подтверждена
В этой сессии Studio загрузчик картинок завис: `PreloadAsync` не возвращается, новые id остаются `None` (не Failure), и даже ни разу не грузившиеся **рабочие** текстуры (Deck_Pine_Retro 120250065002910) тоже висят в None, а меши грузятся Success. Значит, проверить новые id в этой сессии нельзя — это не признак их поломки. Play ~25 с (ImageLabel-тест) — то же самое (старый 89248468131229 = Failure, новые = None).
Остальные доски Assets.Boards: 25/25 текстур Success (кроме этих 4 других битых нет). screen_capture завис (таймаут 80 с) — кадра boards_tex_fix.jpg нет.

**Нужно:** после сохранения place Daniil/lead — перезапуск Studio и проверка: `GetAssetFetchStatus` 4 новых id = Success / доски на витрине цветные. Если снова Failure — значит проблема в самих картинках, тогда перерисовать (сменить содержимое) и залить заново.

## Studio
1 Play ~25 с; временный workspace.__TexFixShot удалён; RideDevAutoStart/Armed = nil; Place не сохранён.
