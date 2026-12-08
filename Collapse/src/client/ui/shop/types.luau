--!strict

export type RobuxOffer = {
    productId: string,
    price: number,
    originalPrice: number?,
    label: string?,
}

export type DropPreview = {
    id: string,
    name: string,
    valueText: string,
    chanceText: string,
    rarity: "common" | "rare" | "legendary" | "limited",
    image: string?,
}

export type PackOffer = {
    id: string,
    title: string,
    subtitle: string?,
    badge: string?,
    heroImage: string?,
    drops: { DropPreview },
    buys: { RobuxOffer },
}

export type BoostOffer = {
    id: string,
    title: string,
    description: string,
    accent: Color3?,
    multiplierText: string?,
    image: string?,
    iconImage: string?,
    buyVariant: string?,
    --- Already owned (Money×2 / Grow×2) → show Owned, no buy.
    owned: boolean?,
    offer: RobuxOffer,
}

export type CashOffer = {
    id: string,
    title: string,
    valueText: string,
    image: string?,
    iconImage: string?,
    buyVariant: string?,
    --- HUD-matching speed amount (pink). Cash stays green.
    valueGradient: ColorSequence?,
    valueStrokeColor: Color3?,
    offer: RobuxOffer,
}

export type GamepassPerk = {
    icon: string?,
    text: string,
}

--- Wide SpecialPack card (StarterGui GamePass) and legacy perk rows share this type.
export type GamepassOffer = {
    id: string,
    title: string,
    description: string?,
    accent: Color3?,
    badge: string?,
    image: string?,
    icons: { string }?,
    perks: { GamepassPerk }?,
    buyVariant: string?,
    offer: RobuxOffer,
}

--- Wide Speed pass (Double Your SPEED / Upgrade Treadmill style).
export type SpeedDoubleOffer = {
    id: string,
    titleLead: string,
    titleRest: string,
    titleLeadColor: Color3?,
    --- When set, lead word uses this gradient (e.g. rainbow UPGRADE).
    titleLeadGradient: ColorSequence?,
    fromText: string,
    toText: string,
    --- Next-level digit uses this sweep (rainbow on Upgrade).
    toTextGradient: ColorSequence?,
    image: string?,
    iconImage: string?,
    buyVariant: string?,
    offer: RobuxOffer,
}

return {}
