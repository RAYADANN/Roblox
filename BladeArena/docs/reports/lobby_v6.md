# Лобби v6: витрины (builder, 30.11)

Кадры: `docs/reports/img/lobby_v6.jpg`, 2 кадра из Play: вид со спавна и боковые витрины с кейсом Nebula.
Сцена: `ServerStorage.Lobby_v2.BladeHub`. Копия до правок: `ServerStorage.Lobby_v5_backup.BladeHub`. Иконки цен v5 сохранены в `ServerStorage._v6_icons`.
По уточнению Daniil: билборды на стенах, экраны и доски лидеров НЕ тронуты, всё как в v5. src не трогал, place не сохранял, файлы не удалял.

## 1. Табличка витрины снова как в v4
- Табличка v5 `Sign`/`SignBack` убрана со всех витрин.
- Вместо неё вернул «лого» v4 — `Logo`, клон `Showcase_*.Logo` из `Lobby_v4_backup`. Это почти невидимая плашка (Transparency 0.98), которая висит над ножом: 10.97 над пьедесталом, наклон 8° к центру зала, SurfaceGui 40 px/stud, LightInfluence 0.
- Внутри `Logo.Plate`, имена элементов прежние, StandLogic/LobbyStands их находят:
  - `Title`: имя крупно, шрифт LuckiestGuy, цвет редкости (Mythic — красный, как TOXIC в v4; Legendary — золото), тёмная обводка 5;
  - `Rarity`: белая строка FredokaOne с обводкой 3, на месте «SKIN» из v4;
  - `PriceRow.PriceIcon` + `PriceRow.Price`: новая строка цены под ней (в v4 цены не было, а коду она нужна).
- Плашка стала чуть выше: 8×3.7 вместо 8×2.6, чтобы поместилась цена.

## 2. Только Robux-скины и кейсы, по `EconomyConfig.LobbyStands`
| Stand | Что | Редкость / цена |
|---|---|---|
| 1 | Dragon@Toxic | Mythic R$199 |
| 2 | Fang@SpiderQueen | Mythic R$199 |
| 3 | Tanto@ChristmasTree | Mythic R$199 |
| 4 | Dragon@JingleBells | Mythic R$199 |
| 5 | Dragon@Sakura | Mythic R$199 |
| 6 | RoyalStiletto@Unicorn | Legendary R$79 |
| 7 | Tactical@Ripper | Legendary R$79 |
| 8 | Kunai@Whirlwind | Legendary R$79 |
| 9 | case:Ronin (новая витрина) | слева, (−31.5, 12.7) от центра |
| 10 | case:Nebula (новая витрина) | справа, (31.5, 12.7) |

- Galaxy, Vampire, Phoenix и Oni с витрин убраны.
- **Ножи-заглушки** `Skin` заменены настоящими моделями скинов (KnifeModel.clone, масштаб 5.5, `SkinPath=SkinKey`), поэтому в Edit видно правильный нож.
- **Цвета** кольца, BuyZoneRim, света и декалей перекрашены под редкость. У кейсов — под ауру кейса: Ronin розовый, Nebula голубой.
- **Атрибуты Robux-витрин:** `SkinKey`, `PriceKind=Robux`, `PriceAmount`, `Rarity`, `DisplayName`, `Showcase`, `SpinRPM`.
- **Атрибуты витрин кейсов:** `SkinKey="case:<id>"`, `PriceKind=Case`, `CaseId`, `PriceAmount` (гемы), `DisplayName`.
- **Модель кейса** `CaseModel` собрана как в CaseView: наши меши Base/Lid/Outline через SpecialMesh и текстура кейса. Ronin — форма long, Nebula — box. Стоит над пьедесталом, повёрнута к центру.
- **Места кейсов** выбраны так, чтобы с подиума они не закрывали ни одну доску лидеров: экраны досок стоят на 90°/40°/−10°/140°/190°, кейсы на ±22°, r=34. От #1-пьедестала Playtime/Wins расстояние ≥8.5 studs.

## 3. Проверка в Play
- Все 10 витрин видны. Ножи на 1–8 подменились, у кейсов свои модели. Тексты Title/Price пишет код:
  - Robux-витрины: «SOON», потому что id DevProduct = 0;
  - кейсы: «Open Cases · 20,000» и «· 9,000».
- Путь подиум → портал свободен: Runway не тронут, витрины 1–2 стоят там же, где в v4/v5.

## 4. Для coder / честно
- **В `CaseModel` нет атрибута `SkinPath`.** Причина: LobbyScene вызывал `KnifeModel.clone("case:…")`, получал крошечный нож по умолчанию и прятал кейс. Сейчас кейсы стоят неподвижно. Чтобы они крутились, LobbyScene должен понимать `case:` (вращать саму модель без клона).
- **Цена кейса:** код пишет цену в монетах (20,000 / 9,000), а иконка в моём Edit-превью — гем (200 / 90). В Play решает код. Какую валюту показывать, решают coder/экономист.
- **Иконка Robux** зелёная (ImageColor3 из v5), так было и в v5.
- **Перекрытие плашек:** с некоторых ракурсов у подиума плашка Unicorn (Stand_6) частично перекрывает плашку Nebula (Stand_10). Так же Sakura (Stand_5) перекрывает Ronin (Stand_9). Плашки кейсов опустил до 9.6, но с подиума наложение частично есть. Если мешает, можно отодвинуть кейсы дальше к стене или уменьшить их плашку.
- Текстура Nebula в лобби выглядит пересвеченной (светлая).
