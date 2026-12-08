--!strict
-- Таблица локализации: ключ → { ru, en }. {name} — подстановки (Locale.t(key, { name = ... })).
-- Все тексты UI только отсюда.

export type Entry = { ru: string, en: string }

local Strings: { [string]: Entry } = {
    proto_tag = { ru = "прототип", en = "prototype" },

    -- HUD хаба
    hub_coins = { ru = "Монеты", en = "Coins" },
    hub_best = { ru = "Рекорд: {depth} м", en = "Best: {depth} m" },
    hub_garage = { ru = "Гараж", en = "Garage" },
    hub_vehicle = { ru = "Машина: {name}", en = "Vehicle: {name}" },
    hub_no_vehicle = { ru = "Машина не выбрана", en = "No vehicle selected" },
    hub_ragdoll = { ru = "Рэгдолл: {mode}", en = "Ragdoll: {mode}" },
    hub_dev = { ru = "DEV", en = "DEV" },

    -- Тайминг
    timing_title = { ru = "Жми в зелёной зоне!", en = "Press in the green zone!" },
    timing_hint_touch = { ru = "Тап", en = "Tap" },
    timing_hint_kbm = { ru = "Пробел / ЛКМ", en = "Space / Click" },
    timing_hint_pad = { ru = "Кнопка A", en = "Button A" },

    -- Полёт
    flight_depth = { ru = "{depth} м", en = "{depth} m" },
    flight_combo = { ru = "Комбо ×{n}", en = "Combo ×{n}" },
    flight_combo_word = { ru = "КОМБО!", en = "COMBO!" },
    flight_combo_mult = { ru = "деньги ×{m}", en = "money ×{m}" },
    crit_word = { ru = "КРИТ!", en = "CRIT!" },
    res_crits = { ru = "Криты", en = "Crits" },
    flight_zone = { ru = "Зона {n}: {name}", en = "Zone {n}: {name}" },
    stopped_skip_touch = { ru = "Тап — пропустить", en = "Tap to skip" },
    stopped_skip_kbm = { ru = "Пробел — пропустить", en = "Space to skip" },
    stopped_skip_pad = { ru = "A — пропустить", en = "A to skip" },

    -- Итоги
    res_title = { ru = "Итоги захода", en = "Run results" },
    res_depth = { ru = "Глубина", en = "Depth" },
    res_record = { ru = "Новый рекорд!", en = "New record!" },
    res_best = { ru = "Рекорд: {depth} м", en = "Best: {depth} m" },
    res_combo = { ru = "Лучшее комбо", en = "Best combo" },
    res_bones = { ru = "Сломано костей", en = "Bones broken" },
    res_coins = { ru = "Монеты", en = "Coins" },
    res_potion = { ru = "Зелье удачи!", en = "Luck potion!" },
    res_again = { ru = "Ещё раз", en = "Again" },
    unit_m = { ru = "{n} м", en = "{n} m" },
    unit_x = { ru = "×{n}", en = "×{n}" },

    -- Гараж
    gar_title = { ru = "Гараж", en = "Garage" },
    gar_slots = { ru = "Места ({used}/{total})", en = "Slots ({used}/{total})" },
    gar_collection = { ru = "Коллекция ({n})", en = "Collection ({n})" },
    gar_empty = { ru = "Пусто", en = "Empty" },
    gar_buy_slot = { ru = "Новое место — ${price}", en = "New slot — ${price}" },
    gar_queue = { ru = "Кейсов в очереди: {n}", en = "Cases in queue: {n}" },
    gar_case = { ru = "Кейс зоны {n}", en = "Zone {n} case" },
    gar_case_ready = { ru = "Готов!", en = "Ready!" },
    gar_level = { ru = "Ур. {lvl}/{max}", en = "Lv {lvl}/{max}" },
    gar_selected = { ru = "Выбрана", en = "Selected" },
    gar_no_vehicles = { ru = "Машин пока нет", en = "No vehicles yet" },
    close = { ru = "Закрыть", en = "Close" },
    back = { ru = "Назад", en = "Back" },

    -- Карточка машины
    veh_rarity = { ru = "Редкость", en = "Rarity" },
    veh_mutation = { ru = "Мутация", en = "Mutation" },
    veh_speed = { ru = "Скорость", en = "Speed" },
    veh_level = { ru = "Уровень", en = "Level" },
    veh_upgrade = { ru = "Прокачать — ${price}", en = "Upgrade — ${price}" },
    veh_maxed = { ru = "Максимальный уровень", en = "Max level" },
    veh_select = { ru = "Выбрать", en = "Select" },
    veh_selected = { ru = "Выбрана", en = "Selected" },
    veh_speed_value = { ru = "{n} ст/с", en = "{n} studs/s" },

    -- Карточка кейса
    case_timer = { ru = "Откроется через {t}", en = "Opens in {t}" },
    case_ready = { ru = "Кейс готов!", en = "Case is ready!" },
    case_open = { ru = "Открыть", en = "Open" },
    case_speedup = { ru = "Ускорить — ${price}", en = "Speed up — ${price}" },
    case_skip_robux = { ru = "Пропустить за Robux", en = "Skip for Robux" },
    case_odds = { ru = "Шансы", en = "Odds" },

    -- Открытие кейса
    open_title = { ru = "Новая машина!", en = "New vehicle!" },
    open_ok = { ru = "Отлично", en = "Great" },

    -- Новая зона
    zone_title = { ru = "Открыта новая зона!", en = "New zone unlocked!" },
    zone_name = { ru = "Зона {n}: {name}", en = "Zone {n}: {name}" },
    zone_reward = { ru = "Награда", en = "Reward" },
    zone_reward_coins = { ru = "${n}", en = "${n}" },
    zone_reward_case = { ru = "Кейс зоны {n}", en = "Zone {n} case" },
    zone_ok = { ru = "Дальше", en = "Continue" },

    -- Обучение
    tut_start = {
        ru = "Подойди к стартовой площадке",
        en = "Walk to the launch pad",
    },
    tut_timing = {
        ru = "Жми, когда бегунок в зелёной зоне",
        en = "Press when the marker is in the green zone",
    },

    -- Редкости и мутации
    rarity_Common = { ru = "Обычный", en = "Common" },
    rarity_Rare = { ru = "Редкий", en = "Rare" },
    rarity_Epic = { ru = "Эпический", en = "Epic" },
    rarity_Legendary = { ru = "Легендарный", en = "Legendary" },
    rarity_Mythic = { ru = "Мифический", en = "Mythic" },
    rarity_Secret = { ru = "Секретный", en = "Secret" },
    rarity_Uncommon = { ru = "Необычный", en = "Uncommon" },
    rarity_Exclusive = { ru = "Эксклюзивный", en = "Exclusive" },
    mutation_None = { ru = "Нет", en = "None" },
    mutation_Gold = { ru = "Золотая", en = "Gold" },
    mutation_Neon = { ru = "Неоновая", en = "Neon" },
    mutation_Rainbow = { ru = "Радужная", en = "Rainbow" },

    -- Табличка гаража
    sign_garage = { ru = "Гараж {name}", en = "{name}'s garage" },
    sign_free = { ru = "Свободный гараж", en = "Free garage" },

    -- Результат тайминга
    timing_perfect = { ru = "Идеально!", en = "Perfect!" },
    timing_good = { ru = "Хорошо", en = "Good" },

    -- Обучение (по шагам)
    tut_press_start_touch = {
        ru = "Нажми кнопку «Старт»",
        en = "Tap the «Start» button",
    },
    tut_press_start_kbm = { ru = "Нажми E — старт", en = "Press E to start" },
    tut_press_start_pad = { ru = "Нажми A — старт", en = "Press A to start" },

    -- Инвентарь кейсов, автосбор
    gar_inventory = { ru = "Кейсы в запасе ({n})", en = "Stored cases ({n})" },
    gar_place = { ru = "Поставить", en = "Place" },
    gar_no_free_slot = { ru = "Нет места", en = "No free slot" },
    case_luck = {
        ru = "Зелье удачи: Легендарный и выше ×2",
        en = "Luck potion: Legendary and above ×2",
    },

    -- Уведомления сервера (notice.key, contracts §10; {value} — число)
    ["notice.case_unpacking"] = {
        ru = "Кейс ещё распаковывается",
        en = "The case is still unpacking",
    },
    ["notice.not_enough_coins"] = { ru = "Не хватает денег", en = "Not enough money" },
    ["notice.all_slots_open"] = {
        ru = "Все места уже открыты",
        en = "All slots are already open",
    },
    ["notice.no_free_slot"] = { ru = "Нет свободного места", en = "No free slot" },
    ["notice.max_level"] = { ru = "Максимальный уровень", en = "Max level" },
    -- v3 (coder core-v3 stage 1 §4)
    ["notice.case_locked_rebirth"] = {
        ru = "Нужно перерождение {value}",
        en = "Unlocks at Rebirth {value}",
    },
    ["notice.cant_sell_exclusive"] = {
        ru = "Эксклюзив нельзя продать",
        en = "Exclusive rides can't be sold",
    },
    ["notice.cash_collected"] = { ru = "+${value} из кассы", en = "+${value} collected" },
    ["notice.offline_income"] = {
        ru = "Пока тебя не было: +${value}",
        en = "While you were away: +${value}",
    },
    ["notice.rebirth_done"] = { ru = "Перерождение {value}!", en = "Rebirth {value}!" },
    ["notice.rebirth_need_zone"] = {
        ru = "Сначала долети до Crystal Caves",
        en = "Reach Crystal Caves first",
    },
    ["notice.rebirth_max"] = {
        ru = "Все перерождения пройдены",
        en = "Max rebirth reached",
    },
    ["notice.robux_unavailable"] = {
        ru = "Покупка за Robux пока недоступна",
        en = "Robux purchases are not available yet",
    },
    ["notice.case_to_queue"] = {
        ru = "Гараж полон — кейс в очереди",
        en = "Garage is full — case added to the queue",
    },
    ["notice.case_to_inventory"] = {
        ru = "Гараж и очередь полны — кейс в запасе",
        en = "Garage and queue are full — case stored",
    },

    -- Пересмотр ядра (§12–§14): деньги за кости и машину
    money = { ru = "${n}", en = "${n}" },
    money_plus = { ru = "+${n}", en = "+${n}" },
    flight_run_money = { ru = "За заход", en = "This run" },
    break_car = { ru = "Деталь", en = "Part" },
    bone_Skull = { ru = "Череп", en = "Skull" },
    bone_Spine = { ru = "Позвоночник", en = "Spine" },
    bone_Ribs = { ru = "Рёбра", en = "Ribs" },
    bone_Pelvis = { ru = "Таз", en = "Pelvis" },
    bone_Arm = { ru = "Рука", en = "Arm" },
    bone_Leg = { ru = "Нога", en = "Leg" },
    res_bones_money = { ru = "Кости", en = "Bones" },
    res_bone_row = { ru = "{name} ×{n}", en = "{name} ×{n}" },
    res_car_money = { ru = "Машина: деталей {n}", en = "Vehicle: {n} parts" },
    res_total = { ru = "Итого", en = "Total" },
    res_no_bones = {
        ru = "Ни одной кости — повезло!",
        en = "No broken bones — lucky!",
    },

    -- Кейсы по уровням
    tier_Common = { ru = "Обычный", en = "Common" },
    tier_Rare = { ru = "Редкий", en = "Rare" },
    tier_Epic = { ru = "Эпический", en = "Epic" },
    tier_Legendary = { ru = "Легендарный", en = "Legendary" },
    tier_Mythic = { ru = "Мифический", en = "Mythic" },
    tier_Robux = { ru = "Robux", en = "Robux" },
    -- v3: кейсы по CaseId (contracts §26); case_name = "{tier} case" -> "Junk Crate case"
    tier_JunkCrate = { ru = "Junk Crate", en = "Junk Crate" },
    tier_Toolbox = { ru = "Toolbox", en = "Toolbox" },
    tier_GarageVault = { ru = "Garage Vault", en = "Garage Vault" },
    tier_NitroEngine = { ru = "Nitro Engine", en = "Nitro Engine" },
    tier_CrystalCore = { ru = "Crystal Core", en = "Crystal Core" },
    tier_DragonEgg = { ru = "Dragon Egg", en = "Dragon Egg" },
    tier_GoldenTrophy = { ru = "Golden Trophy", en = "Golden Trophy" },
    case_name = { ru = "Кейс «{tier}»", en = "{tier} case" },
    case_unknown = { ru = "Кейс", en = "Case" },

    -- Магазин кейсов
    shop_cases = { ru = "Магазин кейсов", en = "Case shop" },
    shop_buy = { ru = "Купить — ${price}", en = "Buy — ${price}" },
    shop_buy_robux = { ru = "Купить — R$ {price}", en = "Buy — R$ {price}" },
    shop_unpack = { ru = "Распаковка {t}", en = "Unpacks in {t}" },
    shop_guaranteed_mut = {
        ru = "Мутация гарантирована",
        en = "Guaranteed mutation",
    },
    shop_robux_tag = { ru = "Robux", en = "Robux" },
    shop_open = { ru = "Магазин кейсов", en = "Case shop" },

    -- Машины недели
    weekly_title = { ru = "Машины недели", en = "Vehicles of the week" },
    weekly_open = { ru = "Машины недели", en = "Weekly vehicles" },
    weekly_ends = { ru = "Смена через {t}", en = "Changes in {t}" },
    weekly_buy = { ru = "Купить — R$ {price}", en = "Buy — R$ {price}" },

    -- Продажа машины
    near_upgrade = { ru = "Улучшить — ${price}", en = "Upgrade — ${price}" },
    veh_sell_price = { ru = "Цена продажи", en = "Sell price" },
    veh_sell = { ru = "Продать — ${price}", en = "Sell — ${price}" },
    veh_sell_confirm = {
        ru = "Продать «{name}» за ${price}?",
        en = "Sell «{name}» for ${price}?",
    },
    veh_sell_yes = { ru = "Да, продать", en = "Yes, sell" },
    veh_sell_no = { ru = "Отмена", en = "Cancel" },

    ["notice.case_bought"] = {
        ru = "Кейс куплен — он в гараже",
        en = "Case bought — it's in your garage",
    },
    ["notice.vehicle_sold"] = {
        ru = "Машина продана: +${value}",
        en = "Vehicle sold: +${value}",
    },
    ["notice.cant_sell_last"] = {
        ru = "Нельзя продать последнюю машину",
        en = "You can't sell your last vehicle",
    },
    ["notice.cant_sell_selected"] = {
        ru = "Нельзя продать выбранную машину — сначала выбери другую",
        en = "You can't sell the selected vehicle — select another one first",
    },
    ["notice.no_vehicle"] = { ru = "Машина не найдена", en = "Vehicle not found" },

    -- Монетизация (coder-monetization.md §4)
    ["notice.product_not_configured"] = {
        ru = "Скоро в продаже",
        en = "Coming soon to the store",
    },
    ["notice.product_disabled"] = {
        ru = "Сейчас недоступно",
        en = "Not available right now",
    },
    ["notice.product_unknown"] = { ru = "Товар не найден", en = "Item not found" },
    ["notice.already_owned"] = { ru = "Уже есть", en = "You already own this" },
    ["notice.pack_unavailable"] = {
        ru = "Набор больше недоступен",
        en = "This pack is no longer available",
    },
    ["notice.purchases_restored"] = {
        ru = "Покупки проверены: {value}",
        en = "Purchases restored: {value}",
    },
    ["notice.open_now_used"] = {
        ru = "Открыто сразу ({value} мин)",
        en = "Opened now ({value} min)",
    },
    ["notice.open_now_saved"] = {
        ru = "Open Now сохранён ({value} мин)",
        en = "Open Now saved ({value} min)",
    },
    ["notice.open_now_vip"] = {
        ru = "VIP: бесплатное открытие",
        en = "VIP: free Open Now",
    },
    ["notice.no_case_to_open"] = {
        ru = "Нет кейса для открытия",
        en = "No case to open",
    },
    ["notice.daily_claimed"] = {
        ru = "Награда дня {value} получена!",
        en = "Day {value} reward claimed!",
    },
    ["notice.daily_already"] = {
        ru = "Сегодня уже забрано",
        en = "Already claimed today",
    },
    ["notice.gift_claimed"] = { ru = "Подарок открыт!", en = "Gift claimed!" },
    ["notice.gift_not_ready"] = {
        ru = "Подарок ещё не готов",
        en = "This gift isn't ready yet",
    },
    ["notice.gift_already"] = {
        ru = "Подарок уже забран",
        en = "Gift already claimed",
    },
    ["notice.gift_unknown"] = { ru = "Подарок не найден", en = "Gift not found" },
    ["notice.group_claimed"] = {
        ru = "Награда группы получена!",
        en = "Group reward claimed!",
    },
    ["notice.group_already"] = {
        ru = "Награда группы уже забрана",
        en = "Group reward already claimed",
    },
    ["notice.group_join_first"] = {
        ru = "Сначала вступи в группу",
        en = "Join the group first",
    },
    ["notice.group_not_configured"] = {
        ru = "Группа скоро появится",
        en = "Group reward coming soon",
    },
    ["notice.group_check_failed"] = {
        ru = "Не удалось проверить группу",
        en = "Couldn't check the group, try again",
    },
    ["notice.cosmetic_not_owned"] = {
        ru = "Сначала купи этот предмет",
        en = "Buy this item first",
    },

    -- Отладка (только Studio)
    dev_mock = { ru = "Мок", en = "Mock" },
}

return Strings
