# coder-systems v1.2 — 2-й этаж, табличка владельца, Index
17.11.2026 · coder-systems. luau-lsp strict — 0 ошибок; Zap перегенерирован; Play не запускался. Только моя зона; мои файлы с v1.1 никто не менял. Снапшот: `docs/snapshots/coder-systems_v1/after_v1_2.tgz`.

## Сделано
1. **2-й этаж** (BaseService): пока у владельца `Floors` < 2 или база свободна, модель `Base<N>.Floor2` убрана в `ServerStorage.HiddenFloors`, барьер `Floor2Gate` стоит. Когда `Floors` ≥ 2, `Floor2` возвращается в базу, а `Floor2Gate` выключается: CanCollide и CanQuery false, Transparency 1, его SurfaceGui и свет скрыты; исходная прозрачность сохранена в атрибуте `OrigTransparency`. Срабатывает на каждое обновление базы: покупка 11-го места, вход и выход владельца.
2. **Табличка владельца — код не писал, чтобы не дублировать.** ui (`world/BaseSigns`) уже рисует над базой billboard «YOUR BASE» / «Name's Base» / «Free base» с таймером LOCKED по атрибутам базы `OwnerName` / `OwnerUserId`. Физическая вывеска builder `OwnerSign.Gui` остаётся с заглушкой «Empty Base». Решение lead: либо ui пишет в `OwnerSign.Gui` вместо billboard, либо builder/ui скрывает текст заглушки. Если нужно, чтобы писал сервер, — это 10 строк, скажи.
3. **Index «когда-либо получал»**: в данных `Data.Index` (PetId → набор мутаций, "None" = обычный); DataVersion 3. Питомец записывается при любом получении: распаковка, доставленная кража, эксклюзив за Robux, через `BaseService.PlaceItem` и `LootboxService`. Миграция: битые записи чистятся, старым профилям засчитываются питомцы на базе и в очереди. Синк: `PlayerDataSync.index: IndexEntry[..64]` ({pet, mutations: Mutation[..4]}, порядок PetConfig.List). Клиент: `Systems.Data.index` и `Systems.HasIndexed(petId, mutation?)`.
4. **Защита** — только на плите LockButton, как и было (событие `LockBase` из HUD работает рядом с плитой).
5. Попутно ответ на вопрос 3 ui: на модель базы добавлен атрибут `CashMult` — множитель перерождений владельца для подписи дохода над питомцами (Income × CashMult).

## Для contracts.md
`ServerStorage.HiddenFloors` (runtime, сюда убирается Floor2 при закрытом этаже); атрибуты модели базы `+CashMult`; `PlayerDataSync.index`.

6. **Вывеска OwnerSign** (решение lead): сервер пишет в `OwnerSign.Gui` (TextLabel `Label` или первый TextLabel) «<Name>'s Base» / «Free Base» при каждом обновлении базы; billboard ui над базой остаётся.
