# helmet_fix — шлем поверх шляпы, «чёрная голова» (coder, 11.11)

## Причина
- «Шляпа» Daniil (аватар MuraMitchiRAYA) — это один аксессуар **типа Hair** `Accessory (mascara 5)`: колпак шута + маска с лицом.
  Голова аватара сама по себе чёрная (HeadColor 17,17,17 в HumanoidDescription), лицо и белый грим — на этом аксессуаре.
- Любое скрытие Hat/Hair снимало колпак **вместе с лицом** → голова становилась чёрной. Скрывали:
  1. `client/ui/util/Cosmetics.luau` → `Cosmetics.rider` (превью LOCKER) всегда удалял Hat/Hair у клона при надетом шлеме (`CosmeticConfig.SlotHides`), независимо от опции;
  2. старый `Util/Gear` (v3) делал то же на сервере (в Studio-сессии он ещё сидел в кэше require — воспроизвёл: Hair исчезал, подъёма не было);
  3. `HatHide` при включённой опции Hide Hats (по умолчанию выкл.).
- Даже без скрытия шлем сидел на голове **внутри** колпака (кадр `helmet_v1_hidden_inside.jpg`) — со стороны это выглядело так, будто шлема нет.

## Что сделано
- **Новый `src/shared/HeadFit.luau`**: посадка предмета слота Head поверх аватарных аксессуаров головы.
  Лучами сверху вниз (центр + 3 кольца × 8) мерит поверхность шляпы/волос в пространстве головы; купол шлема — эллипсоид
  с макушкой на макушке головы; подъём = чтобы все точки шляпы в пределах купола оказались под ним (SINK 0.12 — можно чуть примять).
  Шляпа шире купола → шлем увеличивается до ×1.25 (рожки/поля торчат наружу). Лучи не сработали → подъём по верху bounding box.
  Сдвиг через `HatAttachment` шлема (AccessoryWeld), аксессуары аватара не трогаются. Атрибуты `HeadFitLift/HeadFitScale` на шлеме.
- **`src/server/Util/Gear.luau`**: Head → `HeadFit.Prepare` перед `AddAccessory`; пересадка при догрузке аксессуаров аватара
  (ChildAdded) и через 0.5 с после надевания (сварка встала на место).
- **`src/client/ui/util/Cosmetics.luau`** (превью LOCKER): шляпы/волосы больше не удаляются (только при Hide Hats); та же посадка
  HeadFit (лучи по живому персонажу); аттачмент тела ищется у частей тела, а не внутри аксессуаров.
- **`src/client/HatHide.client.luau`**: Hide Hats остаётся (по умолчанию выкл.); при скрытии шляп локально убирает подъём шлема
  (C0 сварки), чтобы шлем не парил над пустотой.
- `CosmeticConfig.SlotHides` — комментарий: теперь только для Hide Hats.

## Проверка
- `luau-compile` — 0 ошибок (HeadFit, Gear, HatHide, Cosmetics, CosmeticConfig).
- Edit-риги из HumanoidDescription Daniil и дефолтного R15 (временная `workspace.__HelmetShots`, удалена):
  Daniil: Glacier lift 1.26, Comet 1.28, Phoenix 1.34, scale 1.25 — колпак и лицо на месте, шлем сверху. R15: lift 0 (как раньше).
- Play (2 захода, ~60 с суммарно): Glacier → Comet → Phoenix → снять → Comet. Колпак `mascara 5` и TextureID головы целы на каждом шаге,
  LocalTransparencyModifier = 0, Setting_HideHats = false; ошибок Gear/HeadFit в консоли нет.
- RideDevAutoStart/Armed = nil; Place не сохранён; ничего не загружено.

## Кадры (docs/reports/shots)
- `helmet_before_hat.jpg` — Daniil без шлема (колпак + лицо).
- `helmet_after_over_hat.jpg` — Glacier / Comet / Phoenix поверх колпака, лицо на месте.
- `helmet_r15_default.jpg` — дефолтный R15: без шлема / Thunder / Comet.
- `helmet_v1_hidden_inside.jpg` — промежуточная версия (подъём по bounding box): шлем утонул в колпаке — поэтому перешёл на лучи.
- `helmet_play_lobby.jpg` — Play: Pine поверх колпака в лобби (общий план; крупный кадр в Play не получился — игровая камера перебивает Scriptable).

## Замечания
- Helmet_Pine в Edit не рендерится (MeshId 91109718235176 / TextureID 129313456621568) — в Play виден. Вероятно, загрузчик ассетов Studio (см. 3d-tex-fix). Для 3d.
- Шлем над большим колпаком выглядит как «шапка на шапке» — так и просили; если Daniil захочет ниже — крутить `HeadFit.SINK` (больше = глубже) и `MAX_SCALE`.
- Hide Hats скрывает и Hair-аксессуары: у аватаров, где лицо на Hair (как у Daniil), при включённой опции голова будет без лица. Опция выключена по умолчанию; решение — за Daniil (оставить только Hat?).
