--!nonstrict
-- Registry (ui v1): window id → component. One window at a time (WindowStore).
local w = script.Parent
return {
	Shop = require(w.Shop),
	SpeedShop = require(w.SpeedShop),
	Rebirth = require(w.Rebirth),
	PetCard = require(w.PetCard),
	Index = require(w.Index),
	Offline = require(w.Offline),
}
