# Витрины кейсов (coder-stands, 30.11)

- StandLogic.info("case:<id>") -> kind "Case", priceKind "Case", цена/название из CasesConfig (уже было).
- LobbyStands.luau: для kind "Case" табличка: Title = "RONIN CASE", Rarity = "MYTHIC CASE", Price = монеты кейса + иконка монеты; промпт "Open Cases · 20,000".
  Нажатие -> EcoData.openCase(caseId): страница Cases открывается сразу на этом кейсе.
- EcoData.luau: новое EcoData.CasesNav / EcoData.openCase(caseId); CasesPage.luau: useEffect выбирает кейс по CasesNav (и при уже открытой странице).
- priceKind "None": без цены (Price пустой, PriceIcon скрыт), промпт = note источника или "Not for sale", нажатие -> тост.
- Robux с productId 0: без изменений — "SOON" / "Coming soon", тост + Shop/Limited.
- Имена элементов Title/Rarity/Price/PriceIcon не менялись; lobby_v6.md ещё не появился — подстройка не потребовалась.
- Play-проверка (BA_StandTest Stand_9): Stand_9 Ronin 20,000, Stand_10 Nebula 9,000, ошибок LobbyStands нет, Stand_1 "SOON" как раньше.
- Копии: tools/coder_stands/_old_{LobbyStands,EcoData,CasesPage}.luau. StandOffers.luau не менял. Place не сохранён.

## Доделка (30.11, по lobby_v6)
- LobbyScene.luau: для витрины с SkinKey "case:<id>" вращается/покачивается сама Model CaseModel (без KnifeModel.clone, без подмены и без KnifeFx). Play: пивот CaseModel меняется во времени.
- LobbyStands.luau: иконка Robux на табличках — стандартный белый глиф кита (EcoData.Icon.robux, как в Shop/Pass), ImageColor3 принудительно белый (убран зелёный v5). Работает и для «SOON».
- Пишем в Logo.Plate: Title / Rarity / PriceRow.Price / PriceRow.PriceIcon (поиск по именам, проверено в Play).
- Замечание: у кейсов иконка цены = монета (в Edit-превью builder'а — гем; в Play решает код, цена монетами из CasesConfig).
- Копии: tools/coder_stands/_old_LobbyScene.luau, _old2_LobbyStands.luau. Place не сохранён.
