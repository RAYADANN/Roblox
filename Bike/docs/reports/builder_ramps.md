# Bike — рампы v2 на карте V2 (builder-ramps, 14.11 12:33–12:58 мск)

## 1. CollisionFidelity — НЕ исправлено, нужен Daniil
- Прямое присваивание в Edit молча игнорируется (остаётся Default).
- `AssetService:CreateMeshPartAsync(...)` + `ApplyMesh` (`tools/studio/fix_ramp_fidelity.luau`, с повторами, через MeshContent/строку id) → `Failed to load mesh asset` для 13 мешей `*_Col`. Через `CreateEditableMeshAsync` тот же меш читается, т.е. это не сеть, а доступ CreateMeshPartAsync к этим id (вероятно, владелец ассетов ≠ владелец места). Меш Quarter_Col грузится нормально.
- `MeshId` из скрипта писать нельзя (NotAccessible); `InsertService:LoadAsset` модели даёт тот же Default.
- Сейчас уже верно: Quarter_Col, StartTower_ColRail = PreciseConvexDecomposition; NS_Support7/10_Col = Box.
- **Что сделать Daniil (≈3 мин)** в `ReplicatedStorage.Assets.Ramps`, окно Properties → CollisionFidelity:
  - PreciseConvexDecomposition: RampS_Col, RampM_Col, RampL_Col, Step_ColKick, NS_TurnL_Col, NS_TurnR_Col, StartTower_ColRoll;
  - Hull: Step_ColLand;
  - Box: Rail_Col, NS_Straight_Col, NS_Drop_Col, NS_Support4_Col, StartTower_ColDeck.
  - Потом агенту/в командной строке: вставить `tools/builder/place_ramps_v2.luau` и выполнить `shore()`, `place()`, `decor()` — копии на карте пересоздадутся с правильной коллизией. (Копии, стоящие сейчас, — с Default.)

## 2. Расстановка (workspace.Map_V2.Ramps)
- Блокаут (105 частей) → `ServerStorage._snapshots.Blockout_V2`; теги сняты в атрибут `_Tags` (иначе GetTagged/Tutorial видели бы его). Откат: `_G.BikeRamps.restore()`.
- 38 моделей: Ramp S×6, M×5, L×6, Quarter×18, Rail×3, Step×1 (step-up). Атрибуты Src/Line/Note/Pitch. Теги — на `*_Col` из шаблонов (в workspace: Ramp 17, Quarter 18, Rail 3, Step 169).
- Посадка: ход как у блокаута, Lip в точке кромки блокаута, тангаж по рельефу (−4…−32°), крен по косогору ≤10°, Entry на 0.15 ниже рельефа. Висение: макс. зазор под дном ≤0.6 (было до 5.8 у квотеров на косогоре) — опускание + досыпка Terrain под дном (`R.pad`).
- Остаток «утопания»: у 14 элементов (в основном квотеры, Ramp_M_02, Ramp_L_12/14) рельеф на 1–1.9 studs выше полотна в первых 3–6 studs от въезда (точность Terrain — воксель 4 studs; точная вырезка WriteVoxels не помогла). Ступеньки нет — колесо едет по рельефу и выходит на дугу; нужен заезд Daniil.
- Квотеры Quarter_M_01/06/07 стояли прямо на старте north-shore — сдвинуты вбок на 16 studs.
- North-shore: 3 линии = 57+57+47 NS_Straight по полилиниям блокаута (шаг 15.6, перекрытие 0.4 закрывает щели на изломах), высота +7 над рельефом (въезд вровень, подъём на первых 42 studs), 158 опор (4/7/10 по высоте, излишек в землю, висящих 0), NS_Drop в конце (дроп 8.8–9.6). Повороты NS_TurnL/R не понадобились: кривизна линий ≤12° на 42 studs.
- Step-down (Step_M_02, у Kit нет step-down) = 2 настила + NS_Drop, дроп 6.5.
- StartTower на карту не ставил (в блокауте его нет, тег DropIn — решение coder).

## 3. Антураж (Map_V2.Ramps.Decor, 73 шт., без коллизии/запросов)
- У 6 RampL, 5 RampM и Step: с одной стороны баннер вдоль трассы + тюки, с другой покрышки + камни (у L/Step ещё флажки вдоль въезда). Только от въезда до кромки, по бокам; проверка: в коридоре полёта (|x|<9, 45 studs за кромкой) — 0 пропов.
- Старт линий (веер у 0, −3020): по внешним флангам баннеры ×1.4, тюки, камни, покрышки, по 2 флажка. У старта каждой NS-линии баннер + камни.
- Ориентацию лицевой стороны баннеров проверить на кадре.

## 4. Скрипт
`tools/builder/place_ramps_v2.luau` — порядок: `snapshot()` → `shore()` → `place()` → `decor()`; `report()`, `restore()`. Пересборка Terrain (`build_map_v2.luau`) стирает площадки — после неё снова `place()`.

## Скриншоты
Не сняты: `screen_capture` 2 раза не ответил за 80 с (как у import-ramps-gear — ПК, видимо, заблокирован). Камеры (Edit, camera → look_at):
- большой кикер Ramp_L_16: (1226, 1127.5, 494.5) → (1172.3, 1115.5, 529.2);
- кикеры главной Ramp_M_08: (142, 1182.6, 443.6) → (164.8, 1176.6, 479.8); Ramp_S_09: (−167.5, 1017.8, 889.3) → (−196.6, 1013.8, 903.3);
- north-shore NS1: (−58.2, 2198, −2137) → (−60.1, 2190, −2076.6).

Place не сохранён, Play не запускался.
