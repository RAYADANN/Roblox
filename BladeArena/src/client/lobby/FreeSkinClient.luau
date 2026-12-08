--!strict
-- ui-freeskin 01.12: окно FREE EPIC SKIN (как RA) — состояние и действия. Отрисовка — ui/ra/freeskin (чистая).
-- Шаги (клиентские, при Claim сервер сам перепроверяет группу и флаг профиля — server/freeskin/FreeSkinServer):
--   like  — Roblox не даёт API проверить лайк: CHECK → подсказка, шаг засчитывается через EconomyConfig.FreeSkin.likeDelay с
--           (доверительно, как RA);
--   fav   — AvatarEditorService:PromptSetFavorite(PlaceId, Asset, true) → PromptSetFavoriteCompleted(Success);
--           при открытии — тихая проверка GetFavoriteAsync (если Roblox разрешит);
--   group — GroupService:PromptJoinAsync(groupId) → Joined / AlreadyMember; при открытии — Player:IsInGroupAsync.
-- Открывается: ProximityPrompt на подарке Workspace.Lobby…Gift и кнопка FREE SKIN в HUD лобби. Награда получена
-- (атрибут Player BA_FreeSkin) — кнопка и подарок исчезают.

local AvatarEditorService = game:GetService("AvatarEditorService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Signal = require(ReplicatedStorage.Packages.Signal)
local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)

local CFG = EconomyConfig.FreeSkin
local ATTR = "BA_FreeSkin"
local player = Players.LocalPlayer

export type StepState = "todo" | "wait" | "done"
export type State = {
	open: boolean,
	claimed: boolean,
	like: StepState,
	fav: StepState,
	group: StepState,
	claiming: boolean,
	seq: number,
}

local FreeSkinClient = {}
FreeSkinClient.Changed = Signal.new() -- (State)
FreeSkinClient.Notice = Signal.new() -- (key: string) — подсказки/ошибки для тоста UI

local state: State = {
	open = false,
	claimed = player:GetAttribute(ATTR) == true,
	like = "todo",
	fav = "todo",
	group = "todo",
	claiming = false,
	seq = 0,
}

local function set(patch: { [string]: any })
	for k, v in patch do
		(state :: any)[k] = v
	end
	state.seq += 1
	FreeSkinClient.Changed:Fire(state)
end

function FreeSkinClient.getState(): State
	return state
end

function FreeSkinClient.subscribe(fn: (State) -> ()): () -> ()
	local c = FreeSkinClient.Changed:Connect(fn)
	return function()
		c:Disconnect()
	end
end

function FreeSkinClient.done(): number
	local n = 0
	for _, k in { "like", "fav", "group" } do
		if (state :: any)[k] == "done" then
			n += 1
		end
	end
	return n
end

-- Тихие проверки при открытии: уже в группе / уже в избранном.
local probing = false
local function probe()
	if probing then
		return
	end
	probing = true
	task.spawn(function()
		if state.group ~= "done" then
			local ok, res = pcall(function()
				return player:IsInGroupAsync(CFG.groupId)
			end)
			if ok and res == true then
				set({ group = "done" })
			end
		end
		if state.fav ~= "done" then
			local ok, res = pcall(function()
				return AvatarEditorService:GetFavoriteAsync(game.PlaceId, Enum.AvatarItemType.Asset)
			end)
			if ok and res == true then
				set({ fav = "done" })
			end
		end
		probing = false
	end)
end

function FreeSkinClient.open()
	if state.claimed then
		return
	end
	set({ open = true })
	probe()
end

function FreeSkinClient.close()
	if state.open then
		set({ open = false })
	end
end

-- LIKE: доверительно (API лайка нет) — подсказка и засчитать через likeDelay.
function FreeSkinClient.like()
	if state.like ~= "todo" then
		return
	end
	set({ like = "wait" })
	FreeSkinClient.Notice:Fire("likeHint")
	task.delay(CFG.likeDelay, function()
		if state.like == "wait" then
			set({ like = "done" })
		end
	end)
end

local favConn: RBXScriptConnection? = nil
function FreeSkinClient.favorite()
	if state.fav ~= "todo" then
		return
	end
	set({ fav = "wait" })
	if favConn then
		favConn:Disconnect()
	end
	favConn = AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(result: Enum.AvatarPromptResult)
		if favConn then
			favConn:Disconnect()
			favConn = nil
		end
		if result == Enum.AvatarPromptResult.Success then
			set({ fav = "done" })
		else
			set({ fav = "todo" })
		end
	end)
	local ok, err = pcall(function()
		AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
	end)
	if not ok then
		warn(`[FreeSkin] PromptSetFavorite: {err}`)
		if favConn then
			favConn:Disconnect()
			favConn = nil
		end
		set({ fav = "todo" })
		FreeSkinClient.Notice:Fire("failed")
	end
end

function FreeSkinClient.join()
	if state.group ~= "todo" then
		return
	end
	set({ group = "wait" })
	task.spawn(function()
		local ok, res = pcall(function()
			return GroupService:PromptJoinAsync(CFG.groupId)
		end)
		if ok and (res == Enum.GroupMembershipStatus.Joined or res == Enum.GroupMembershipStatus.AlreadyMember) then
			set({ group = "done" })
		else
			set({ group = "todo" })
			if ok and res == Enum.GroupMembershipStatus.JoinRequestPending then
				FreeSkinClient.Notice:Fire("pending")
			elseif not ok then
				warn(`[FreeSkin] PromptJoinAsync: {res}`)
				FreeSkinClient.Notice:Fire("failed")
			end
		end
	end)
end

local Zap: any = nil
function FreeSkinClient.claim()
	if state.claimed or state.claiming or FreeSkinClient.done() < 3 or not Zap then
		return
	end
	set({ claiming = true })
	Zap.FreeSkinClaim.Fire({ v = 1 })
	task.delay(8, function() -- сервер не ответил — снова можно нажать
		if state.claiming then
			set({ claiming = false })
		end
	end)
end

-- Ответ сервера (ShopResult action "freeSkin").
local function onResult(r: any)
	if r.action ~= "freeSkin" then
		return
	end
	if r.ok then
		set({ claiming = false, claimed = true, open = false })
		FreeSkinClient.Notice:Fire("success")
	else
		local patch: { [string]: any } = { claiming = false }
		if r.reason == "group" then
			patch.group = "todo"
		elseif r.reason == "claimed" then
			patch.claimed = true
			patch.open = false
		end
		set(patch)
		FreeSkinClient.Notice:Fire(if r.reason == "claimed" then "already" else (r.reason or "failed"))
	end
end

-- ===== Подарок в лобби: ProximityPrompt, после получения — прячем =====
local gift: Model? = nil
local giftPrompt: ProximityPrompt? = nil
local giftConn: RBXScriptConnection? = nil
local hidden: { [Instance]: Instance } = {} -- подарок, убранный локально → его родитель

local function hideGift(m: Model)
	if hidden[m] or not m.Parent then
		return
	end
	hidden[m] = m.Parent :: Instance
	m.Parent = nil -- только у этого клиента; LobbyScene сам отпустит (IsDescendantOf)
end

local function attachGift(m: Model)
	if state.claimed then
		hideGift(m)
		return
	end
	local part = m:FindFirstChild("Box", true) or m:FindFirstChild("Pad", true) or m:FindFirstChildWhichIsA("BasePart", true)
	if not part or not part:IsA("BasePart") then
		return
	end
	gift = m
	local p = part:FindFirstChildWhichIsA("ProximityPrompt")
	if not p then
		local np = Instance.new("ProximityPrompt")
		np.Name = "BA_FreeSkinPrompt"
		np.ActionText = "Free Skin"
		np.ObjectText = "Gift"
		np.HoldDuration = 0
		np.MaxActivationDistance = 12
		np.RequiresLineOfSight = false
		np.KeyboardKeyCode = Enum.KeyCode.E
		np.Parent = part
		p = np
	end
	giftPrompt = p
	if giftConn then
		giftConn:Disconnect()
	end
	giftConn = (p :: ProximityPrompt).Triggered:Connect(function()
		FreeSkinClient.open()
	end)
end

local function scanGift()
	if gift and not gift:IsDescendantOf(Workspace) then
		gift, giftPrompt = nil, nil
	end
	if gift then
		if state.claimed then
			hideGift(gift)
			gift = nil
		end
		return
	end
	local lobby = Workspace:FindFirstChild(MatchConfig.LobbyFolder)
	if not lobby then
		return
	end
	for _, d in lobby:GetDescendants() do
		if d.Name == "Gift" and d:IsA("Model") then
			attachGift(d)
			return
		end
	end
end

local started = false
function FreeSkinClient.start(economy: any?)
	if started then
		return
	end
	started = true
	local ok, z = pcall(require, script.Parent.Parent.net.NetClient)
	if ok then
		Zap = z
	end
	if economy and economy.Result then
		economy.Result:Connect(onResult)
	end
	player:GetAttributeChangedSignal(ATTR):Connect(function()
		local c = player:GetAttribute(ATTR) == true
		if c ~= state.claimed then
			set({ claimed = c, open = if c then false else state.open })
		end
		if not c then -- Studio-сброс: подарок вернуть
			for m, parent in hidden do
				m.Parent = parent
			end
			table.clear(hidden)
			set({ like = "todo", fav = "todo", group = "todo" })
		end
	end)
	task.spawn(function()
		while true do
			scanGift()
			task.wait(1)
		end
	end)
	-- Studio-проверка без клика: LocalPlayer.BA_FreeSkinTest:Invoke("open"|"close"|"like"|"done"|"claim"|"state")
	if RunService:IsStudio() then
		local bf = Instance.new("BindableFunction")
		bf.Name = "BA_FreeSkinTest"
		bf.OnInvoke = function(cmd: string): any
			if cmd == "open" then
				FreeSkinClient.open()
			elseif cmd == "close" then
				FreeSkinClient.close()
			elseif cmd == "like" then
				FreeSkinClient.like()
			elseif cmd == "done" then -- все шаги отмечены (prompts в Studio не работают)
				set({ like = "done", fav = "done", group = "done" })
			elseif cmd == "claim" then
				FreeSkinClient.claim()
			end
			return string.format("open=%s claimed=%s like=%s fav=%s group=%s claiming=%s gift=%s", tostring(state.open), tostring(state.claimed), state.like, state.fav, state.group, tostring(state.claiming), tostring(gift ~= nil and giftPrompt ~= nil))
		end
		bf.Parent = player
	end
end

return FreeSkinClient
