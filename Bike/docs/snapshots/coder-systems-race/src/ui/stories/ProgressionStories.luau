--!nonstrict
-- ProgressionStories (progression 11.11): сторис заданий / наград за время / табло (Hoarcekat, ReplicatedStorage.UI.stories).
-- Мок-данные здесь же (без сервера). Квесты — те же тексты, что даёт сервер (QuestLogic.Text).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local mount = require(script.Parent.mount)

local S = {}

local function q(id, kind, text, icon, progress, goal, cash, xp, caseId, done)
	return { id = id, kind = kind, text = text, icon = icon, progress = progress, goal = goal, done = done == true, cash = cash, xp = xp, caseId = caseId or "" }
end

function S.Quests()
	return {
		q("D1_Flips", "Daily", "Land 3 flips", "Star", 2, 3, 300, 60),
		q("D2_GrabOne", "Daily", "Land 4 Method grabs", "Gift", 4, 4, 600, 120, nil, true),
		q("D3_StyleRun", "Daily", "Score 12,000 Style in one run", "Star", 7450, 12000, 1000, 220),
		q("W_Bones", "Weekly", "Break 200 bones", "Skull", 64, 200, 6000, 1200, "Gear"),
		q("C4_Ubers", "Chain", "Land 2 Uber tricks", "Crown", 1, 2, 800, 200, "Style"),
	}
end

local function lobby(kind, playtime)
	return mount.story(kind, nil, function(env)
		local e = env.React.createElement
		local now = os.time()
		return e(env.req("hud.Canvas"), {
			mode = "hud",
			render = function(dw, dh, tier)
				return {
					List = e(env.req("hud.QuestList"), {
						quests = S.Quests(),
						dayEndsAt = now + 5 * 3600 + 12 * 60,
						now = now,
						dense = tier == "phone",
						playtime = playtime,
						onRewards = function()
							print("[story] REWARDS")
						end,
						position = UDim2.fromOffset(dw - 16, dh * 0.5),
						anchor = Vector2.new(1, 0.5),
					}),
				}
			end,
		})
	end)
end

function S.Lobby(kind)
	return lobby(kind or "pc", { label = "02:31", ready = false, count = 0 })
end
function S.LobbyReady(kind)
	return lobby(kind or "pc", { label = "CLAIM!", ready = true, count = 2 })
end

function S.Ride(kind, touch)
	return mount.story(kind or "pc", nil, function(env)
		local e = env.React.createElement
		return e(env.req("hud.Canvas"), {
			mode = "hud",
			render = function(dw, dh)
				return {
					Hud = e(env.req("hud.RideHud"), { dw = dw, dh = dh, tier = "phone", touch = touch, phase = "Riding" }),
					Touch = touch and e(env.req("hud.TouchControls"), { dh = dh, scale = 1 }) or nil,
					List = e(env.req("hud.QuestList"), {
						quests = S.Quests(),
						compact = true,
						maxRows = if touch then 1 else 3, -- телефон: справа сверху помещается 1 строка (ниже — BOOST / TUCK)
						width = if touch then 200 else 250,
						position = if touch then UDim2.fromOffset(dw - 90, 18) else UDim2.fromOffset(dw - 16, dh * 0.5),
						anchor = if touch then Vector2.new(1, 0) else Vector2.new(1, 0.5),
					}),
				}
			end,
		})
	end)
end

function S.Toast(kind)
	return mount.story(kind or "pc", nil, function(env)
		local e = env.React.createElement
		local React = env.React
		local function Loop()
			local queue, setQueue = React.useState({})
			React.useEffect(function()
				local alive, n = true, 0
				task.spawn(function()
					while alive do
						local list = {}
						for _, x in { S.Quests()[2], S.Quests()[4] } do
							n += 1
							local c = table.clone(x)
							c.seq = n
							table.insert(list, c)
						end
						setQueue(list)
						task.wait(8)
					end
				end)
				return function()
					alive = false
				end
			end, {})
			return e(env.req("hud.Canvas"), {
				mode = "hud",
				render = function(dw)
					return {
						Toast = e(env.req("hud.QuestToast"), {
							queue = queue,
							position = UDim2.fromOffset(dw - 16, 84),
							anchor = Vector2.new(1, 0),
							onDone = function(done)
								setQueue(function(old)
									local out = {}
									for _, x in old do
										if x.seq ~= done.seq then
											table.insert(out, x)
										end
									end
									return out
								end)
							end,
						}),
					}
				end,
			})
		end
		return e(Loop)
	end)
end

function S.Playtime(kind, seconds, claimed)
	return mount.story(kind or "pc", nil, function(env)
		local e = env.React.createElement
		return e(env.req("context.WindowContext").Provider, { value = { open = function() end, close = function() end } }, {
			W = e(env.req("windows.Playtime"), {
				visible = true,
				args = { playtime = { seconds = seconds or 7 * 60, claimed = claimed or { "p1" }, dayEndsAt = os.time() + 6 * 3600 } },
				onClosed = function() end,
			}),
		})
	end)
end

function S.Boards()
	return mount.story("board", nil, function(env)
		return function(stage)
			local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal"))
			local names = { "SnowQueen", "Rex_99", "PowderKing", "Mia", "Toast", "LeoBoard", "Kitsune", "BigAir", "Yeti", "Nova" }
			local data = { Spenders = {}, Played = {} }
			for i, n in names do
				table.insert(data.Spenders, { userId = i, name = n, value = math.floor(12000 / i) })
				table.insert(data.Played, { userId = 100 + i, name = names[11 - i], value = math.floor(3000 / i) })
			end
			local source = { Board = function(k)
				return data[k]
			end, BoardChanged = Signal.new() }
			local hosts = {}
			for i, k in { "Spenders", "Played" } do
				local host = Instance.new("Frame")
				host.Size = UDim2.fromOffset(585, 335)
				host.Position = UDim2.fromOffset(0, (i - 1) * 335)
				host.BackgroundTransparency = 1
				host.Parent = stage
				hosts[k] = host
			end
			local stop = env.req("world.StatBoards").Start(stage, source, hosts)
			return function()
				stop()
				for _, h in hosts do
					h:Destroy()
				end
			end
		end
	end)
end

return S
