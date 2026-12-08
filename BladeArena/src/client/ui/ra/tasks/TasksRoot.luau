--!strict
-- Корень окна Tasks (ScreenGui TasksUI, монтирует client/QuestBoot). Открыто, пока страница лобби = "Tasks".
-- Данные — QuestClient (задания, таймеры, время в игре), валюта — LoadoutController. Действия: Claim (сервер решает),
-- GO PLAY (в лобби — PLAY, в матче — закрыть окно), док/Leave — LobbyClient. Полёт монет — CoinFly.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local PageFrame = require(script.Parent.Parent.lobby.parts.PageFrame)
local LobbyConfig = require(script.Parent.Parent.lobby.LobbyConfig)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local TasksPage = require(script.Parent.TasksPage)
local CoinFly = require(script.Parent.CoinFly)
local e = React.createElement

export type Props = { quests: any, lobby: any, loadout: any? }

local function useSub(src: any?, pick: (any) -> any, def: any): any
	local st, setSt = React.useState(if src then pick(src.getState()) else def)
	React.useEffect(function()
		if not src then
			return nil
		end
		setSt(pick(src.getState()))
		return src.subscribe(function(s: any)
			setSt(pick(s))
		end)
	end, {})
	return st
end

-- Звук через SoundManager (ids — SoundDatabase; свои звуки не добавлял).
local function sfx(id: string, pitch: number?)
	local ps = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerScripts")
	local client = ps and ps:FindFirstChild("client")
	local core = client and client:FindFirstChild("core")
	local mod = core and core:FindFirstChild("SoundManager")
	if mod and mod:IsA("ModuleScript") then
		local ok, sm = pcall(require, mod)
		if ok and type(sm) == "table" and sm.playWithPitch then
			pcall(sm.playWithPitch, id, pitch or 1)
		end
	end
end

local function TasksRoot(props: Props)
	local open = useSub(props.lobby, function(s: any)
		return s.page == "Tasks"
	end, false)
	local money = useSub(props.loadout, function(s: any)
		return { coins = s.coins or 0, gems = s.gems or 0 }
	end, { coins = 0, gems = 0 })
	local qs = useSub(props.quests, function(s: any)
		return s
	end, props.quests.getState())
	local mounted = PageFrame.usePresence(open, 0.16)
	local tab, setTab = React.useState("Daily")
	local now = Txt.useNow()
	local flights, setFlights = React.useState({} :: { CoinFly.Flight })
	local hold, setHold = React.useState(nil :: { value: number, till: number }?)
	local slots = React.useRef({} :: { [string]: GuiObject? })
	local currencyRef = React.useRef(nil :: GuiObject?)
	local seq = React.useRef(0)

	-- Награда выдана сервером → полёт монет из кнопки в плашку; число в плашке держим до прилёта первой монеты.
	React.useEffect(function()
		local conn = props.quests.Claimed:Connect(function(ev: any)
			local slot = slots.current[`{ev.kind}:{ev.id}`]
			local target = currencyRef.current
			sfx("ui_claim")
			local coins = tonumber(ev.coins) or 0
			if coins <= 0 or not slot or not target or not slot.Parent then
				return
			end
			local scale = target.AbsoluteSize.X / 346
			local from = slot.AbsolutePosition + slot.AbsoluteSize / 2
			local to = target.AbsolutePosition + Vector2.new(28, 30) * scale
			local n = CoinFly.count(coins)
			seq.current += 1
			local id = seq.current
			local f: CoinFly.Flight = { id = id, from = from, to = to, n = n, size = 54 * scale, at = os.clock() }
			setFlights(function(list)
				local out = table.clone(list)
				table.insert(out, f)
				return out
			end)
			local cur = (props.loadout and props.loadout.getState().coins) or 0
			setHold({ value = cur - coins, till = os.clock() + 0.05 + 0.16 + 0.5 })
			task.delay(0.71, function()
				setHold(nil)
			end)
			task.delay(CoinFly.duration(n) + 0.1, function()
				setFlights(function(list)
					local out = {}
					for _, x in list do
						if x.id ~= id then
							table.insert(out, x)
						end
					end
					return out
				end)
			end)
		end)
		return function()
			conn:Disconnect()
		end
	end, {})

	if not mounted and #flights == 0 then
		return nil
	end
	local q = qs.q
	local badges = table.clone(LobbyConfig.StubBadges)
	local ready = props.quests.readyCount(now)
	badges.Tasks = if ready > 0 then ready else nil
	local coinsShown = if hold and os.clock() < hold.till then hold.value else money.coins
	return e("Frame", { Name = "TasksRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Page = if mounted
			then e(TasksPage, {
				visible = open,
				q = q,
				resets = qs.resets,
				pt = props.quests.playtime(now),
				now = now,
				coins = coinsShown,
				gems = money.gems,
				badges = badges,
				tab = tab,
				setTab = setTab,
				currencyRef = currencyRef,
				onClaim = function(kind: string, id: string, slot: GuiObject?)
					slots.current[`{kind}:{id}`] = slot
					props.quests.claim(kind, id)
				end,
				onGo = function()
					if props.lobby.getState().inLobby then
						props.lobby.play()
					else
						props.lobby.closePage()
					end
				end,
				onClose = props.lobby.closePage,
				onDock = function(id: string)
					props.lobby.openPage(id)
				end,
				onPlus = function()
					props.lobby.openPage("Shop")
				end,
			})
			else nil,
		Fly = e(CoinFly.Layer, { flights = flights }),
	})
end

return TasksRoot
