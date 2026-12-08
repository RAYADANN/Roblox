--!strict
-- RA UI-кит (этап 1 UI v4). Источник истины: docs/references/ui/ra_full/RA_UI_SPEC.md.
local Panel = require(script.Panel)
local Toggle = require(script.Toggle)
local ScreenHeader = require(script.ScreenHeader)

return {
	Tokens = require(script.Tokens),
	Motion = require(script.Motion),
	Sfx = require(script.Sfx),
	ScaleRoot = require(script.ScaleRoot),
	Backdrop = require(script.Backdrop),
	Appear = require(script.Appear),
	Button = require(script.Button),
	KeyHint = require(script.KeyHint),
	NotifBadge = require(script.NotifBadge),
	Panel = Panel.Panel,
	Row = Panel.Row,
	SettingRow = Panel.SettingRow,
	TabBar = require(script.TabBar),
	Segmented = Toggle.Segmented,
	OnOff = Toggle.OnOff,
	SegmentSlider = require(script.SegmentSlider),
	RarityCard = require(script.RarityCard),
	VfxBadge = require(script.VfxBadge),
	Scroll = require(script.Scroll),
	KnifeViewport = require(script.KnifeViewport),
	CurrencyBar = require(script.CurrencyBar),
	DockItem = require(script.DockItem),
	ScreenHeader = ScreenHeader.Header,
	CloseButton = ScreenHeader.CloseButton,
	Timer = ScreenHeader.Timer,
}
