--!nonstrict
-- Shop (Snowboard ui v8, 11.11): the ROBUX SHOP window (id "Shop") — only Robux goods: Featured (Starter Pack, weekly
-- teaser, best bundle) · Passes · Cases (R$) · Bundles · Weekly (R$) · Boards (R$) · Cash packs (v9 order). Green accent, Robux icon.
-- Opens from the HUD shop tile, the Cash plate (section "Cash") and the lobby Robux showcase zones (Opens = "Shop" +
-- Section / Product). The Cash goods live in windows/CashShop (lobby SHOP hut). Shared building: Shop/Base.
-- Props (from App): args = { section, contents = caseId?, product = ProductConfig key? }, visible, onClosed.
return require(script.Base)("Robux")
