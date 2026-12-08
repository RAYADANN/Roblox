--!strict
-- Settings → Friends (RA 20): «Who can join me» (All friends / Chosen / Nobody), «Join my friends» OFF/ON и список
-- «Friends who can join you»: счётчик, поиск, ALL / NONE, сетка 4 колонки карточек 255×82 (аватар, имя, @ник,
-- Online/Offline, зелёный чекбокс 40; отмеченная — зелёная рамка + фон #1A2A14). Список друзей — Players:GetFriendsAsync
-- (кэш на сессию, обновление раз в 60 с), онлайн — Player:GetFriendsOnline. Галочки = friends.blocked (снятые).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local Cfg = require(script.Parent.SettingsConfig)
local RowsTab = require(script.Parent.RowsTab)
local e = React.createElement
local Tokens = Kit.Tokens

export type Friend = { id: number, name: string, display: string, online: boolean }

type Cache = { status: string, list: { Friend }, at: number }
local cache: Cache = { status = "idle", list = {}, at = -math.huge }
local waiting: { (Cache) -> () } = {}

local function fetch()
	if cache.status == "loading" or os.clock() - cache.at < 60 then
		return
	end
	cache = { status = "loading", list = cache.list, at = cache.at }
	task.spawn(function()
		local me = Players.LocalPlayer
		local list: { Friend } = {}
		local ok = pcall(function()
			local pages = Players:GetFriendsAsync(me.UserId)
			while true do
				for _, it in pages:GetCurrentPage() do
					table.insert(list, { id = it.Id, name = it.Username, display = it.DisplayName or it.Username, online = false })
				end
				if pages.IsFinished or #list >= 400 then
					break
				end
				pages:AdvanceToNextPageAsync()
			end
		end)
		local okOn, online = pcall(function()
			return me:GetFriendsOnline(200)
		end)
		if okOn and type(online) == "table" then
			local set: { [number]: boolean } = {}
			for _, o in online do
				set[o.VisitorId] = true
			end
			for _, f in list do
				f.online = set[f.id] == true
			end
		end
		table.sort(list, function(a, b)
			if a.online ~= b.online then
				return a.online
			end
			return string.lower(a.display) < string.lower(b.display)
		end)
		cache = { status = if ok then "ready" else "error", list = list, at = os.clock() }
		for _, fn in waiting do
			task.spawn(fn, cache)
		end
	end)
end

local function useFriends(): Cache
	local st, setSt = React.useState(cache)
	React.useEffect(function()
		table.insert(waiting, setSt)
		fetch()
		setSt(cache)
		return function()
			local i = table.find(waiting, setSt)
			if i then
				table.remove(waiting, i)
			end
		end
	end, {})
	return st
end

local GREEN = Color3.fromHex("#6BDD2E")

local function Card(p: { f: Friend, ticked: boolean, onClick: () -> (), order: number })
	local f = p.f
	-- ui-polish: галочка — пружинный pop, фон/обводка/коробка перетекают (Motion), без мгновенных смен
	local t = Kit.Motion.useAnimated(if p.ticked then 1 else 0, Kit.Motion.D.toggle)
	local pop = Kit.Motion.useAnimated(if p.ticked then 1 else 0, nil, "pop")
	return e("TextButton", {
		Name = "F_" .. f.name,
		BackgroundColor3 = t:map(function(v: number)
			return Tokens.C.row:Lerp(Color3.fromHex("#1A2A14"), math.clamp(v, 0, 1))
		end),
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = p.order,
		[React.Event.Activated] = function()
			if not Kit.Scroll.clickBlocked() then -- ui-fix4: отпускание после прокрутки списка
				p.onClick()
			end
		end,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Stroke = e("UIStroke", {
			Color = t:map(function(v: number)
				return Tokens.C.rowStroke:Lerp(GREEN, math.clamp(v, 0, 1))
			end),
			Thickness = t:map(function(v: number)
				return 1 + v
			end),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Avatar = e("ImageLabel", {
			Position = UDim2.fromOffset(10, 13),
			Size = UDim2.fromOffset(56, 56),
			BackgroundColor3 = Color3.fromHex("#2A3448"),
			Image = `rbxthumb://type=AvatarHeadShot&id={f.id}&w=150&h=150`,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			S = e("UIStroke", { Color = Color3.fromHex("#0F1115"), Thickness = 2 }),
		}),
		Name = e("TextLabel", {
			Position = UDim2.fromOffset(76, 12),
			Size = UDim2.fromOffset(120, 24),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = f.display,
			TextSize = 21, -- RA: прописная 12 px → 21 (ui-polish)
			TextColor3 = Tokens.C.white,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}),
		User = e("TextLabel", {
			Position = UDim2.fromOffset(76, 35),
			Size = UDim2.fromOffset(120, 16),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.Bold,
			Text = "@" .. f.name,
			TextSize = 14, -- RA: 8 px → 14
			TextColor3 = Tokens.C.textSecondary,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}),
		Status = e("TextLabel", {
			Position = UDim2.fromOffset(76, 53),
			Size = UDim2.fromOffset(120, 16),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = if f.online then Cfg.Text.online else Cfg.Text.offline,
			TextSize = 14, -- RA: 7–8 px → 14
			TextColor3 = if f.online then Tokens.C.online else Tokens.C.textCaps,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Box = e("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = t:map(function(v: number)
				return Color3.fromHex("#0F1014"):Lerp(Color3.new(1, 1, 1), math.clamp(v, 0, 1))
			end),
			BorderSizePixel = 0,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			S = e("UIStroke", {
				Color = t:map(function(v: number)
					return Tokens.C.rowStroke:Lerp(Color3.fromHex("#2B830D"), math.clamp(v, 0, 1))
				end),
				Thickness = 2,
			}),
			-- белая основа × градиент → зелёная коробка; при снятии белое гаснет в тёмное
			G = e("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.fromHex("#86EC3E"), Color3.fromHex("#5ED21E")),
				Enabled = true,
			}),
			Check = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = pop:map(function(v: number)
					local d = 34 * math.max(0, v)
					return UDim2.fromOffset(d, d)
				end),
				ImageTransparency = t:map(function(v: number)
					return 1 - math.clamp(v, 0, 1)
				end),
				BackgroundTransparency = 1,
				Image = Cfg.Icon.check,
			}),
		}),
	})
end

export type Props = {
	settings: any,
	actions: any,
	width: number,
	height: number, -- доступная высота под строки + список
	position: UDim2,
	visible: boolean,
}

local function FriendsTab(props: Props)
	local friends = useFriends()
	local query, setQuery = React.useState("")
	local blocked: { number } = props.settings.friends.blocked
	local blockedSet: { [number]: boolean } = {}
	for _, id in blocked do
		blockedSet[id] = true
	end
	local total = #friends.list
	local can = 0
	for _, f in friends.list do
		if not blockedSet[f.id] then
			can += 1
		end
	end
	local rowsH = 2 * (RowsTab.ROW_H + RowsTab.GAP)
	local listH = math.max(260, props.height - rowsH)
	local W = props.width

	local cards: { [string]: any } = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(255, 82),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Pad = e("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 2) }),
	}
	local q = string.lower(query)
	local shown = 0
	for i, f in friends.list do
		if q == "" or string.find(string.lower(f.display), q, 1, true) or string.find(string.lower(f.name), q, 1, true) then
			shown += 1
			cards["c" .. f.id] = e(Card, {
				f = f,
				ticked = not blockedSet[f.id],
				order = i,
				onClick = function()
					props.actions.setFriendTicked(f.id, blockedSet[f.id] == true)
				end,
			})
		end
	end
	local emptyText = if friends.status == "loading" or friends.status == "idle"
		then Cfg.Text.friendsLoading
		elseif friends.status == "error" then Cfg.Text.friendsError
		elseif shown == 0 then Cfg.Text.friendsNone
		else nil
	local ids: { number } = {}
	for _, f in friends.list do
		table.insert(ids, f.id)
	end

	return e("Frame", {
		Name = "Friends",
		Position = props.position,
		Size = UDim2.fromOffset(W, props.height),
		BackgroundTransparency = 1,
	}, {
		Rows = e(RowsTab.Component, {
			rows = Cfg.FriendRows,
			settings = props.settings,
			actions = props.actions,
			width = W,
			position = UDim2.fromOffset(0, 0),
			visible = props.visible,
		}),
		List = e(Kit.Appear, {
			visible = props.visible,
			index = 3,
			size = UDim2.fromOffset(W, listH),
			position = UDim2.fromOffset(0, rowsH),
		}, {
			P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), padding = 18 }, {
				Title = e("TextLabel", {
					Position = UDim2.fromOffset(6, 0),
					Size = UDim2.fromOffset(500, 28),
					BackgroundTransparency = 1,
					FontFace = Tokens.Font.ExtraBold,
					Text = Cfg.Text.friendsTitle,
					TextSize = 25, -- RA: прописная 14 px → 25
					TextColor3 = Tokens.C.white,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),
				Count = e("TextLabel", {
					Position = UDim2.fromOffset(6, 30),
					Size = UDim2.fromOffset(560, 18),
					BackgroundTransparency = 1,
					FontFace = Tokens.Font.Bold,
					Text = string.format(Cfg.Text.friendsCount, can, total),
					TextSize = 14, -- RA: 8 px → 14
					TextColor3 = Tokens.C.positive,
					TextXAlignment = Enum.TextXAlignment.Left,
				}),
				Search = e("TextBox", {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -210, 0, 2),
					Size = UDim2.fromOffset(300, 44),
					BackgroundColor3 = Tokens.C.segBg,
					BackgroundTransparency = 0.1,
					BorderSizePixel = 0,
					ClearTextOnFocus = false,
					FontFace = Tokens.Font.Bold,
					PlaceholderText = Cfg.Text.friendsSearch,
					PlaceholderColor3 = Tokens.C.textCaps,
					Text = query,
					TextSize = 16,
					TextColor3 = Tokens.C.white,
					TextXAlignment = Enum.TextXAlignment.Left,
					[React.Change.Text] = function(rbx: TextBox)
						setQuery(rbx.Text)
					end,
				}, {
					C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
					S = e("UIStroke", { Color = Tokens.C.rowStroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
					P = e("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }),
				}),
				All = e(Kit.Button, {
					variant = "white",
					size = Vector2.new(92, 44),
					text = Cfg.Text.all,
					textSize = 16,
					anchorPoint = Vector2.new(1, 0),
					position = UDim2.new(1, -106, 0, 2),
					onClick = function()
						props.actions.setAllFriends(true, ids)
					end,
				}),
				None = e(Kit.Button, {
					variant = "grey",
					size = Vector2.new(92, 44),
					text = Cfg.Text.none,
					textSize = 16,
					anchorPoint = Vector2.new(1, 0),
					position = UDim2.new(1, -4, 0, 2),
					onClick = function()
						props.actions.setAllFriends(false, ids)
					end,
				}),
				Scroll = e(Kit.Scroll.Frame, { -- ui-fix4: плавная прокрутка кита (колесо, перетаскивание, свайп с инерцией, резиновый край)
					Position = UDim2.fromOffset(0, 62),
					Size = UDim2.new(1, 0, 1, -62),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ScrollBarThickness = 6,
					ScrollBarImageColor3 = Color3.fromHex("#5A5D66"),
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					CanvasSize = UDim2.new(),
					ScrollingDirection = Enum.ScrollingDirection.Y,
				}, cards),
				Empty = if emptyText
					then e("TextLabel", {
						Position = UDim2.fromOffset(0, 90),
						Size = UDim2.new(1, 0, 0, 30),
						BackgroundTransparency = 1,
						FontFace = Tokens.Font.Bold,
						Text = emptyText,
						TextSize = 18,
						TextColor3 = Tokens.C.textSecondary,
					})
					else nil,
			}),
		}),
	})
end

return FriendsTab
