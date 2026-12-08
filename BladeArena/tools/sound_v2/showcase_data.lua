return {
	{key="throw", name="Бросок", variants={
		{label="ТЕКУЩИЙ", layers={{id=9114374049, start=0.45, len=0.5, vol=0.75, speed=1.15, delay=0}}},
		{label="A сабля+плотный низ", layers={{id=9126013382, start=0.06, len=0.3, vol=0.993, speed=1.05, delay=0}, {id=9125620110, start=0.36, len=0.35, vol=0.497, speed=1, delay=0}}},
		{label="B быстрый хлёст", layers={{id=9126229255, start=0.06, len=0.4, vol=0.488, speed=1.08, delay=0}}},
		{label="C металлический свист", layers={{id=9119749145, start=0.015, len=0.35, vol=0.935, speed=1, delay=0}}}
	}},
	{key="hit", name="Попадание", variants={
		{label="ТЕКУЩИЙ", layers={{id=9113571074, start=0.05, len=0.3, vol=0.9, speed=1.02, delay=0}, {id=96690073387037, start=0, len=0.5, vol=0.5, speed=1.3, delay=0}}},
		{label="A шлепок+пинг 4 кГц (как RA)", layers={{id=9113570289, start=0, len=0.25, vol=0.97, speed=1, delay=0}, {id=9125397351, start=0, len=0.2, vol=0.582, speed=0.945, delay=0}}},
		{label="B удар+искристый динг", layers={{id=9113565281, start=0, len=0.28, vol=1.02, speed=1, delay=0}, {id=9126073001, start=0.095, len=0.35, vol=0.714, speed=1, delay=0}}},
		{label="C сухой удар+тик", layers={{id=9113483649, start=0, len=0.22, vol=2.782, speed=1, delay=0}, {id=17208408337, start=0, len=0.18, vol=1.669, speed=1.1, delay=0}}}
	}},
	{key="headshot", name="Хедшот", variants={
		{label="ТЕКУЩИЙ", layers={{id=102207687355605, start=0, len=0.7, vol=0.75, speed=1.12, delay=0}}},
		{label="A металл-звон 4 кГц+искры", layers={{id=9116653976, start=0, len=0.6, vol=0.896, speed=0.95, delay=0}, {id=9126076030, start=0, len=0.5, vol=0.537, speed=1, delay=0}}},
		{label="B наковальня+динг", layers={{id=9125361323, start=0, len=0.4, vol=1.818, speed=1, delay=0}, {id=9126073001, start=0.095, len=0.45, vol=1.273, speed=1, delay=0}}},
		{label="C щит-клэнг ниже", layers={{id=9119072660, start=0, len=0.45, vol=0.408, speed=0.88, delay=0}}}
	}},
	{key="kill", name="Убийство", variants={
		{label="ТЕКУЩИЙ", layers={{id=84745874435786, start=0, len=0.9, vol=0.7, speed=1.22, delay=0}, {id=4612374209, start=0, len=1.2, vol=0.63, speed=1.27, delay=0}}},
		{label="A глухой удар+искристый динг", layers={{id=9113484620, start=0.015, len=0.35, vol=1.67, speed=1, delay=0}, {id=9126073001, start=0.095, len=0.7, vol=1.336, speed=1, delay=0}}},
		{label="B электро-удар+искры", layers={{id=70986533633983, start=0.05, len=0.6, vol=0.554, speed=1, delay=0}, {id=9126076030, start=0, len=0.6, vol=0.388, speed=1, delay=0}}},
		{label="C бокс-удар+Roblox Purchase", layers={{id=9113565281, start=0, len=0.3, vol=1.43, speed=1, delay=0}, {id=17208380755, start=0, len=0.45, vol=1.144, speed=1, delay=0}}}
	}},
	{key="death", name="Смерть", variants={
		{label="ТЕКУЩИЙ", layers={{id=9113535297, start=0, len=0.9, vol=0.7, speed=0.85, delay=0}}},
		{label="A удар с низким гулом (одиночный)", layers={{id=70986533633983, start=0.04, len=1.6, vol=0.622, speed=1, delay=0}}},
		{label="B засос-свист → бас-дроп (как RA)", layers={{id=9119707271, start=0.06, len=0.22, vol=0.641, speed=1, delay=0}, {id=9043184557, start=0.235, len=1.5, vol=0.916, speed=1, delay=0.17}}},
		{label="C тело-удар + бас-изгиб вниз", layers={{id=9113565281, start=0, len=0.3, vol=0.665, speed=0.9, delay=0}, {id=9043356961, start=0.25, len=1.4, vol=0.831, speed=1, delay=0}}},
		{label="D засос-свист → изгиб вниз ~200 Гц (слышно на телефоне)", layers={{id=9119707271, start=0.06, len=0.22, vol=0.634, speed=1, delay=0}, {id=9043356961, start=0.3, len=1.4, vol=0.906, speed=1.5, delay=0.15}}}
	}},
	{key="match_end", name="Конец матча", variants={
		{label="ТЕКУЩИЙ", layers={{id=84745874435786, start=0, len=1.4, vol=0.7, speed=0.8, delay=0}}},
		{label="A Glamour Fanfare 2", layers={{id=1844584780, start=0.27, len=2.8, vol=1.05, speed=1, delay=0}}},
		{label="B Jupiter Ascends sting", layers={{id=102796161615963, start=0.12, len=3.5, vol=0.686, speed=1, delay=0}}},
		{label="C Big and Bang sting", layers={{id=1841488866, start=0, len=3, vol=1.172, speed=1, delay=0}}}
	}},
	{key="ui_click", name="Клик UI", variants={
		{label="ТЕКУЩИЙ", layers={{id=113397864512278, start=0, len=0.2, vol=0.45, speed=1, delay=0}}},
		{label="A Roblox GUI Select", layers={{id=17208396156, start=0, len=0.15, vol=0.793, speed=1, delay=0}}},
		{label="B Roblox GUI Tab", layers={{id=17208408337, start=0, len=0.2, vol=1.395, speed=1, delay=0}}},
		{label="C тумблер-щелчок", layers={{id=9119717523, start=0, len=0.15, vol=1.127, speed=1, delay=0}}}
	}},
	{key="case_open", name="Открытие кейса", variants={
		{label="ТЕКУЩИЙ", layers={{id=84745874435786, start=0, len=1, vol=0.6, speed=1, delay=0}}},
		{label="A электро-удар+мягкие куранты", layers={{id=70986533633983, start=0.04, len=1.2, vol=0.697, speed=1, delay=0}, {id=9116394876, start=0, len=1.5, vol=0.558, speed=1, delay=0}}},
		{label="B глубокий удар+искры", layers={{id=9113552058, start=0.3, len=1.4, vol=1.653, speed=1, delay=0}, {id=9126072453, start=0.26, len=0.6, vol=1.157, speed=1, delay=0}}},
		{label="C низкий удар+мерцание", layers={{id=9116329927, start=0.1, len=1, vol=0.994, speed=1, delay=0}, {id=9113397040, start=0, len=0.5, vol=0.696, speed=1, delay=0}}}
	}},
	{key="tick", name="Отсчёт", variants={
		{label="ТЕКУЩИЙ", layers={{id=9125397351, start=0, len=0.15, vol=0.9, speed=0.8, delay=0}}},
		{label="A финальный блип 3..1 (4,3 кГц)", layers={{id=9125397351, start=0, len=0.2, vol=0.962, speed=1, delay=0}}},
		{label="B Roblox GUI Tab", layers={{id=17208408337, start=0, len=0.18, vol=1.576, speed=1, delay=0}}},
		{label="C металлический бип", layers={{id=9116731116, start=0, len=0.25, vol=0.697, speed=1, delay=0}}}
	}},
	{key="respawn", name="Респаун", variants={
		{label="ТЕКУЩИЙ", layers={{id=9116416120, start=1.5, len=0.8, vol=0.5, speed=1, delay=0}}},
		{label="A трубчатый «зум» вверх", layers={{id=9125648149, start=0.06, len=0.5, vol=1.001, speed=1, delay=0}}}
	}}
}
