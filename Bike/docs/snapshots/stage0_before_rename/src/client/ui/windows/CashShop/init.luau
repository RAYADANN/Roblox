--!nonstrict
-- CashShop (Snowboard ui v8, 11.11, Daniil 13:56): the CASH SHOP window (id "CashShop") — only goods for in-game Cash:
-- Boards (Cash, level-locked) · Cases (Cash buttons) · Weekly (Cash items) · Gear (CosmeticConfig Source "Shop").
-- Gold accent, bills icon, the player's Cash in the header. Opens when the player walks up to the lobby SHOP hut
-- (LobbyInteract zone Opens = "CashShop"). Same building as the Robux shop: windows/Shop/Base.
-- Props (from App): args = { section = "Boards" | "Cases" | "Weekly" | "Gear", contents = caseId?, product = key? }.
return require(script.Parent.Shop.Base)("Cash")
