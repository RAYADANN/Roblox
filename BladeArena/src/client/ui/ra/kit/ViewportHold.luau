--!strict
-- perf v2 24.11: общий флаг для KnifeViewport. Пока hold = true, вьюпорты, ставшие невидимыми (окно спрятано
-- под затемнением открытия кейса), модель не отдают: при возврате окна ножи на месте сразу, без запасных иконок.
-- perf_case 30.11: prewarm(keys, { live?, zoom?, tilt?, front? }) — фоновый прогрев эталонов моделей ножей
-- (ставит KnifeViewport при загрузке; UiPreload / CaseOpening вызывают через этот модуль).
return { hold = false, prewarm = nil :: ((keys: { string }, opts: any?) -> ())? }
