# Боты v2: персонажи Revolver Arena один в один (НЕ внедрено)

27.11, агент bots-ra. Задача: собрать тех же персонажей, что бегают в RA, а не «похожий стиль».

## Что выяснилось
- Персонажи в RA — это **боты с никами** (CyberCrazy48406, MasonDavi25, theEnzoTTV, Avery, Zay246978, LegendGal4xy9, SharkOutlaw, xxVihaanttv, Joaquin; игрок там один — MuraMitchiRAYA). Их видно на табло (`detail_scoreboard.png`), в топ-баре с аватарками, на карточках смерти и в кадрах k05–k23.
- Одеты они в **бесплатную классическую одежду Roblox** (creator Roblox, 0 R$). Это тот же набор, что Roblox выдаёт новичкам: Green Jersey, Denim Jacket with White Hoodie, Guitar Tee with Black Jacket, джинсы, бесплатные причёски. У двоих — бесплатные динамические головы Roblox (Woman Face, Man Face).
- Одежда повторяется между ботами: у 3–4 ботов Green Jersey, у 2–3 — денимка с рыжими волосами (theEnzoTTV, CyberCrazy48406, xxVihaanttv в k13).
- Коллаж референсов: `docs/reports/img/ra_chars_refs.jpg` (аватарка из топ-бара или карточки смерти и тело в кадре).

## Стенд `Workspace.Bots_Showcase_v2` (центр 400, 470, 400; камера с −Z)
Стандартное R15: BodyParts = 0, масштабы 1/1/1/1, BodyType и Proportion = 0. Хитбокс (CombatConfig.StandardHitbox, по имени части) не меняется. Перед каждым ботом табличка: кадры RA и вещи. Над головой ник красным, как в RA. Каталожные вещи только надеты через HumanoidDescription, ничего не загружали.
Скриншоты: `bots_v2_stand.jpg`, `bots_v2_close_1-4.jpg`, `bots_v2_close_5-8.jpg`. Сравнение «RA ↔ наш»: `docs/reports/img/bots_v2.jpg`.

| # | Бот RA | Кадры | Верх | Низ | Волосы | Голова/лицо | Кожа RGB | Точность |
|---|---|---|---|---|---|---|---|---|
| 1 | Zay246978 | k19, k20 | Green Jersey **382538059** | Black Jeans (оранж. кроссовки) **382537569** | Brown Hair **62234425** | классическая, Smile | 210,148,118 | верх и низ точно, волосы похоже |
| 2 | Avery | k14, k22 | Green Jersey 382538059 | Jean Shorts with White Shoes **382537950** | Pal Hair **63690008** | классическая | 236,206,158 | верх и волосы точно, шорты похоже |
| 3 | Joaquin | k05, k06, k23 | Green Jersey 382538059 | Black Jeans with White Shoes **398633812** | Brown Charmer Hair **376548738** | Man Face: голова **10725826963**, mood 10725833199, брови 10725837187 | 234,196,155 | верх, голова и волосы точно, низ похоже |
| 4 | theEnzoTTV | k05, k11, k17 | Denim Jacket with White Hoodie **398633584** | Black Jeans 382537569 | Red Action Ponytail **1513252656** (65 R$) | Woman Face: голова **10725626210**, mood 10725638029, брови 10725634831 | 245,195,163 | одежда и лицо точно, волосы **похоже** |
| 5 | CyberCrazy48406 | k08, k15, k20 | Denim Jacket with White Hoodie 398633584 | Black Jeans 382537569 | Red Action Ponytail 1513252656 | классическая | 124,95,82 | верх точно, остальное похоже |
| 6 | MasonDavi25 | k08, k09, k10, k15, k16 | Guitar Tee with Black Jacket **382538295** | Black Jeans with Sneakers (бирюз. кроссовки) **382538503** | Pal Hair 63690008 | классическая | 134,103,85 | точно |
| 7 | SharkOutlaw | k10, табло | ROBLOX Jacket **607785314** | Black Jeans with White Shoes 398633812 | Lavender Updo **451220849** | классическая | 245,225,195 | **похоже**: в кадре только мелкий силуэт (розовые волосы, чёрная одежда) |
| 8 | LegendGal4xy9 | топ-бар | Green Jersey 382538059 | Jean Shorts with White Shoes 382537950 | Pal Hair 63690008 | классическая | 236,206,158 | волосы и кожа по аватарке; **тело в кадрах не видно**, одежда по зелёному вороту |

Все вещи, кроме Red Action Ponytail, бесплатные (0 R$) и сделаны Roblox. Red Action Ponytail тоже от Roblox. Через HumanoidDescription в игре надевается любая вещь каталога, покупать не нужно.

Код: `tools/bots/ra_outfits.luau`, функция `M.list` / `M.build(o) -> HumanoidDescription`. Брови динамических голов задаются через `SetAccessories(..., AccessoryType.Eyebrow)`: поля `EyebrowAccessory` у HumanoidDescription нет.

## Не нашёл точно
1. **Рыжая причёска девушек** (theEnzoTTV, CyberCrazy). В RA ярко-рыжая, пучок или хвост на макушке, пряди до подбородка. Перепробовал Pony Tail – Red, Top Knot – Red, Belle of Belfast, Auburn Messy Bun и Red Action Ponytail. Ближе всего Red Action Ponytail, но хвост у неё длиннее и ниже. Возможно, в RA платная причёска не от Roblox.
2. **SharkOutlaw и LegendGal4xy9.** Тела видны плохо или не видны совсем. Для точности нужен кадр, где они крупно.
3. **xxVihaanttv** (аватарки нет) в k13 выглядит как копия денимки с рыжими волосами (= №4). В восьмёрку не включён.

## Внедрение (для coder, НЕ сделано)
- BotFactory: `desc = Outfits.build(Outfits.list[i])`, ник бота = `name`. Аниматоры не затронуты.
- В RA у ботов ещё есть красный контур и HP-бар над головой. Это из v1 (Highlight), отдельный вопрос.

## Самокритика
1. На скриншотах фиолетовая «паутина»: это визуализация рига в Studio (Edit), в игре её нет. На стенде у ботов удалены Motor6D и Attachment, все части заякорены. Это только для стенда.
2. Цвет кожи взят пипеткой с аватарок RA, поэтому возможен сдвиг на ±10 по каждому каналу.
3. Свет плейса и Lighting не трогал. В RA картинка светлее, рыжие волосы там ярче.

Place НЕ сохранён, src/ не трогал, в игру не внедрено.
