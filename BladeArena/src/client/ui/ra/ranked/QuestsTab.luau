--!strict
-- Ranked → Quests (скрина RA нет — по B4 Daily): 4 ежедневных ranked-квеста (RankedConfig.Quests). Строка — та же,
-- что в Tasks (переиспользуем ui/ra/tasks/QuestRows.Row: иконка в круге, КАПС, описание, полоса, «+150», GO PLAY →
-- CLAIM → CLAIMED). GO PLAY = встать в очередь ranked. Claim решает сервер (RankedServer.claimQuest).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local RankedConfig = require(ReplicatedStorage.shared.config.RankedConfig)
local Kit = require(script.Parent.Parent.kit)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local QuestRows = require(script.Parent.Parent.tasks.QuestRows)
local TasksConfig = require(script.Parent.Parent.tasks.TasksConfig)
local RankedData = require(script.Parent.RankedData)
local e = React.createElement
local T = Kit.Tokens

export type Props = {
	visible: boolean,
	st: any,
	now: number,
	onGo: () -> (),
	onClaim: (id: string) -> (),
}

local W = 1308

local function QuestsTab(p: Props)
	local L = TasksConfig.L
	local rows: { [string]: any } = {}
	local q = p.st.q or {}
	local qc = p.st.qc or {}
	local y = 0
	for i, quest in RankedConfig.Quests do
		local prog = q[quest.id] or 0
		local status = if qc[quest.id] then "claimed" elseif prog >= quest.goal then "claim" else "play"
		rows["Q" .. i] = e("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(W, L.dailyRowH), BackgroundTransparency = 1 }, {
			A = e(Kit.Appear, { visible = p.visible, index = i, size = UDim2.fromOffset(W, L.dailyRowH) }, {
				R = e(QuestRows.Row, {
					quest = { id = quest.id, title = quest.name, desc = quest.desc, icon = quest.icon, goal = quest.goal, stat = quest.stat, reward = { coins = quest.coins } },
					p = prog,
					status = status,
					compact = false,
					order = i,
					width = W,
					onGo = p.onGo,
					onClaim = function()
						p.onClaim(quest.id)
					end,
				}),
			}),
		})
		y += L.dailyRowH + L.dailyGap
	end
	-- до сброса (00:00 UTC)
	local resetIn = 86400 - (math.floor(p.now) % 86400)
	rows.Reset = e(Txt.T, {
		text = "New quests in " .. Txt.hhmmss(resetIn),
		size = 18,
		font = T.Font.Bold,
		color = T.C.hint,
		anchor = Vector2.new(0.5, 0.5),
		position = UDim2.fromOffset(W / 2, y + 18),
	})
	local _ = RankedData
	return e("Frame", { Size = UDim2.fromOffset(W, 653), BackgroundTransparency = 1 }, rows)
end

return QuestsTab
