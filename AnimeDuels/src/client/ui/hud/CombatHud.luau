--!strict
-- Боевой HUD целиком (сборка): счёт, состояние раунда, экран между раундами, kill-feed,
-- надпись события, слоты оружия/техники. Только отображение — данные приходят пропсами.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Types = require(script.Parent.Parent.types)
local ScoreBar = require(script.Parent.ScoreBar)
local KillFeed = require(script.Parent.KillFeed)
local Callout = require(script.Parent.Callout)
local WeaponBar = require(script.Parent.WeaponBar)
local RoundStatus = require(script.Parent.RoundStatus)
local RoundEnd = require(script.Parent.RoundEnd)

local e = React.createElement

local IN_MATCH = { Countdown = true, Round = true, Dead = true, RoundEnd = true }

export type Props = {
	match: Types.MatchView,
	combat: Types.CombatView,
	feed: { Types.FeedEntry },
	roundKills: { Types.FeedEntry },
	callout: Callout.CalloutItem?,
	showKeys: boolean,
	showTech: boolean,
}

local function CombatHud(p: Props): React.Node
	local st = p.match.state
	local inMatch = IN_MATCH[st] == true and (st ~= "Countdown" or p.match.team ~= nil)
	local showWeapons = p.combat.alive and st ~= "Results" and st ~= "RoundEnd" and st ~= "Dead"
	return e("Frame", { Name = "CombatHud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		Score = if inMatch then e(ScoreBar, { match = p.match }) else nil,
		Status = if inMatch then e(RoundStatus, { match = p.match }) else nil,
		RoundEnd = if st == "RoundEnd" then e(RoundEnd, { match = p.match, kills = p.roundKills }) else nil,
		Feed = if inMatch then e(KillFeed, { entries = p.feed }) else nil,
		Callout = e(Callout, { item = p.callout }),
		Weapons = if showWeapons
			then e(WeaponBar, { combat = p.combat, showKeys = p.showKeys, showTech = p.showTech })
			else nil,
	})
end

return CombatHud
