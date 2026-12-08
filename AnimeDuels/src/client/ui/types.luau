--!strict
-- Данные, которые экраны получают пропсами (из сети в игре, из моков в сторис).

export type MatchView = {
	state: string, -- Lobby | Queued | Countdown | Round | Dead | RoundEnd | Results
	mode: string?,
	team: string?, -- "A" | "B"
	scoreA: number,
	scoreB: number,
	round: number,
	aliveA: number,
	aliveB: number,
	endsAt: number, -- workspace:GetServerTimeNow()
	result: string?, -- BotOffer | A | B | Draw | Win | Lose
}

export type Profile = {
	gems: number,
	level: number,
	xp: number,
	xpToNext: number,
	vip: boolean,
	ownedTechniques: { [string]: boolean },
	ownedSkins: { [string]: boolean },
	equipped: { Technique: string, BladeSkin: string, GunSkin: string },
}

export type CombatView = {
	alive: boolean,
	weapon: string, -- "Blade" | "Gun"
	gunCd: number, -- 0..1 оставшаяся доля перезарядки пистолета
	bladeAway: number, -- 0..1 оставшаяся доля возврата клинка (0 — в руке)
	charge: number?, -- 0..1 заряд броска (nil — не заряжается)
	techId: string,
	techCd: number, -- 0..1
	techLeft: number, -- секунд
}

export type FeedEntry = {
	id: number,
	killer: string?,
	victim: string,
	cause: string, -- Shot | Slash | Throw | Ricochet | Void
	killerAlly: boolean,
	victimAlly: boolean,
	mine: boolean, -- я участник
}

export type Reward = {
	gems: number,
	xp: number,
	won: boolean,
	mvp: boolean,
	kills: number,
	levelUp: number,
	vsBot: boolean,
}

return nil
