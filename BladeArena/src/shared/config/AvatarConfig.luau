--!strict
-- Единый размер бойцов (gameplay_tune_v1): в шутере все одного роста и ширины, хитбокс одинаковый.
-- Владелец: coder. Внешность игрока (цвета, одежда, лицо, голова, аксессуары) сохраняется,
-- сбрасываются только масштабы и «пакеты» тела (торс/руки/ноги → стандартное R15).
-- Применяет server/match/AvatarNormalizer (игроки — PlayerSpawner, боты — BotFactory).

local AvatarConfig = {}

AvatarConfig.Enabled = true

-- Масштабы HumanoidDescription (BodyType/Proportion = 0 — классическое R15 без «Rthro»-пропорций).
AvatarConfig.Scales = {
	HeightScale = 1,
	WidthScale = 1,
	DepthScale = 1,
	HeadScale = 1,
	BodyTypeScale = 0,
	ProportionScale = 0,
}

-- Части тела HumanoidDescription, сбрасываемые в 0 (стандартное R15 Body). Голову не трогаем:
-- в ней динамическое лицо; хитбокс головы и так стандартный (CombatConfig.StandardHitbox).
AvatarConfig.ResetBodyParts = { "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }

-- coder-ra 27.11 (решение Daniil): в матче игроки — в нарядах RA из shared/config/BotOutfits (как боты),
-- свой аватар — только картинка в UI и вид в лобби. false — игроки в матче в своём аватаре (как раньше).
AvatarConfig.MatchOutfits = true

AvatarConfig.DescriptionCacheTime = 300 -- с: внешность игрока с сайта перезапрашивается не чаще

return AvatarConfig
