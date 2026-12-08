--!strict
-- Типы состояния экранов матча. Состояние собирает ArenaBridge (клиент) или MockArena (stories).

export type Phase = "None" | "Playing" | "Results" | "Voting"

export type ScoreEntry = {
	key: string,
	name: string,
	userId: number,
	isBot: boolean,
	kills: number,
	deaths: number,
	streak: number,
	place: number,
}

export type ResultEntry = {
	key: string,
	name: string,
	userId: number,
	isBot: boolean,
	place: number,
	kills: number,
	deaths: number,
	bestStreak: number,
	headshots: number?, -- coder-hs2: хедшоты за матч (MatchEnd, колонка HS)
}

export type MapOption = { mapId: string, name: string }

export type FeedEntry = {
	id: number,
	killerName: string,
	victimName: string,
	mine: boolean, -- я убийца или жертва → золотая строка
	killerStreak: number,
	at: number, -- os.clock
	knifeKey: string?, -- ключ KnifeModel оружия убийцы ("Kunai@Grave"), UI v4
	killerIsYou: boolean?,
	victimIsYou: boolean?,
	headshot: boolean?, -- coder-hs: иконка мишени в чипе оружия
}

export type KillLine = { id: number, victimName: string, value: number, at: number, headshot: boolean? }
-- label: "Elimination" | "Headshot" (coder-hs2); total — вся награда за убийство (монета «+N» под прицелом)
export type RewardLine = { id: number, label: string, value: number, at: number, total: number? }
export type Banner = { id: number, victimName: string, multi: number, at: number, headshot: boolean? }
-- Полёт монет в банк (UI v4 fix): своё убийство с наградой от сервера (KnifeKill.coins)
export type CoinBurst = { id: number, value: number, at: number, before: number? } -- before: баланс до награды

export type Death = {
	killerName: string?,
	killerUserId: number,
	killerIsBot: boolean,
	killerKey: string?, -- ParticipantKey убийцы ("b<BotId>") — снимок головы бота в аватаре
	readyAt: number?, -- серверное время: кнопка RESPAWN активна
	autoAt: number?, -- серверное время: авто-респаун
	at: number, -- os.clock
	knifeKey: string?, -- оружие убийцы (карточка смерти, UI v4)
	headshot: boolean?, -- coder-hs2: убит в голову → тег HEADSHOT на карточке
}

-- Уровень/XP (UI v4, этап 2). Пока системы уровней нет — заглушка в редьюсере (LevelLogic), XP за своё убийство.
export type RewardTile = { kind: string, amount: number, rarity: string, knife: string?, case: string? } -- case: id CasesConfig
export type LevelUp = {
	id: number,
	level: number,
	case: string, -- ключ LevelLogic.Cases
	tiles: { RewardTile },
	win: number, -- индекс выигрыша в tiles
	at: number, -- os.clock
}
export type Weapon = { knife: string, skin: string? }

export type Results = {
	entries: { ResultEntry },
	winnerKey: string?,
	youKey: string,
	at: number,
}

export type Vote = {
	options: { MapOption },
	endsAt: number,
	counts: { number },
	yourVote: number?,
	winner: number?,
	at: number,
	voters: { VoteVoter }?, -- ui-vote: кто за что (порядок подачи) — аватарки на карточках
	wonAt: number?, -- os.clock() объявления итога
}

export type VoteVoter = { key: string, name: string, userId: number, option: number }

export type ScoreRow = {
	key: string,
	name: string,
	userId: number,
	isBot: boolean,
	kills: number,
	deaths: number,
	streak: number,
	place: number,
	isYou: boolean,
}

export type State = {
	phase: Phase,
	endsAt: number, -- серверное время конца фазы
	mode: string,
	mapName: string,
	top: { ScoreEntry },
	you: ScoreEntry?,
	knives: number,
	capacity: number,
	reloading: boolean,
	aiming: boolean,
	streak: number,
	feed: { FeedEntry },
	killLines: { KillLine },
	rewards: { RewardLine },
	banner: Banner?,
	hitSeq: number,
	hitAt: number,
	hitHead: boolean, -- coder-hs: последний хитмаркер — хедшот (золотой)
	multiCount: number,
	lastKillAt: number,
	alive: boolean,
	death: Death?,
	results: Results?,
	vote: Vote?,
	scoreboardOpen: boolean,
	scoreRows: { ScoreRow },
	editControls: boolean,
	seq: number,
	-- UI v4
	weapon: Weapon?,
	level: number,
	xp: number,
	xpNeed: number,
	levelUpAt: number, -- os.clock последнего повышения (анимация полосы)
	levelUp: LevelUp?,
	coins: number?, -- баланс монет (LoadoutSync); nil — ещё не пришёл
	coinBursts: { CoinBurst },
	levelSynced: boolean?, -- true — уровень приходит от сервера (атрибуты), заглушка XP выключена
}

-- Действия экранов (кнопки). Реальные — ArenaBridge, в stories — заглушки.
export type Actions = {
	respawn: () -> (),
	vote: (option: number) -> (),
	setScoreboard: (open: boolean) -> (),
	setEditControls: (editing: boolean) -> (),
	setTrigger: (held: boolean) -> (),
	toggleAim: () -> (),
	reload: () -> (),
	setJump: (down: boolean) -> (),
	setSlide: (down: boolean) -> (),
	openLoadout: (() -> ())?, -- экран Loadout (ui_loadout_v1); нет — кнопка не показывается
	toLobby: (() -> ())?, -- UI v4: кнопка Lobby / клавиша L (лобби ещё нет — заглушка в ArenaBridge)
}

return {}
