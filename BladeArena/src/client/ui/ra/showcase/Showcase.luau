--!strict
-- Витрина UI-кита (этап 1 UI v4): все компоненты и 3D-иконки RA-кита на одном экране с вкладками.
-- Монтируется скриптом StarterGui.UIKit_Showcase.Mount (Enabled=false по умолчанию;
-- включение: атрибут игрока UIKitShowcase=true, ScreenGui.Enabled=true или F8 в Studio).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local I = T.Icon
local e = React.createElement

type Props = { open: boolean, onClose: () -> () }

local function section(text: string, sub: string?, pos: UDim2, w: number)
	return e("Frame", { Position = pos, Size = UDim2.fromOffset(w, 40), BackgroundTransparency = 1 }, {
		T = e("TextLabel", {
			Size = UDim2.fromOffset(w, 34),
			BackgroundTransparency = 1,
			FontFace = T.Font.ExtraBold,
			Text = text,
			TextSize = 26,
			TextColor3 = T.C.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		S = if sub
			then e("TextLabel", {
				Size = UDim2.fromOffset(w, 34),
				BackgroundTransparency = 1,
				FontFace = T.Font.Bold,
				Text = sub,
				TextSize = 16,
				TextColor3 = T.C.textSecondary,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			else nil,
	})
end

local function hlist(pad: number, valign: Enum.VerticalAlignment?)
	return e("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = valign or Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, pad),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
end

-- ===== Страница «Buttons» =====
local function ButtonsPage(p: { visible: boolean, coins: number, spend: () -> () })
	local badges, setBadges = React.useState({ Cases = 3, Pass = 1, Ranked = 1 } :: { [string]: number })
	local dockActive, setDockActive = React.useState("Cases")
	local x1, setX1 = React.useState(true)
	local afford = p.coins >= 1200
	local function bump(id: string)
		setDockActive(id)
		local n = table.clone(badges)
		n[id] = (n[id] or 0) + 1
		setBadges(n)
	end
	return e(React.Fragment, nil, {
		A = e(Kit.Appear, { visible = p.visible, index = 0, position = UDim2.fromOffset(110, 262), size = UDim2.fromOffset(1700, 400) }, {
			P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), title = "Buttons", titleSize = 26 }, {
				Row1 = e("Frame", { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(1660, 92), BackgroundTransparency = 1 }, {
					L = hlist(18),
					Play = e(Kit.Button, { variant = "green", size = Vector2.new(340, 82), text = "Play", textSize = 46, shine = true, layoutOrder = 1 }),
					Open = e(Kit.Button, { variant = "green", size = Vector2.new(285, 70), text = "OPEN", textSize = 34, shine = true, layoutOrder = 2 }),
					Go = e(Kit.Button, { variant = "blue", size = Vector2.new(225, 70), text = "GO PLAY", textSize = 30, shine = true, layoutOrder = 3 }),
					Pass = e(Kit.Button, { variant = "yellow", size = Vector2.new(240, 70), text = "GET PASS", textSize = 28, shine = true, layoutOrder = 4 }),
					Daily = e(Kit.Button, { variant = "blue", size = Vector2.new(230, 64), text = "Daily Case", textSize = 24, icon = I.case_daily, iconSize = 60, layoutOrder = 5 }),
					Locked = e(Kit.Button, { variant = "grey", disabled = true, locked = true, size = Vector2.new(240, 70), text = "OPEN", textSize = 34, layoutOrder = 6 }),
				}),
				Row2 = e("Frame", { Position = UDim2.fromOffset(12, 116), Size = UDim2.fromOffset(1660, 80), BackgroundTransparency = 1 }, {
					L = hlist(18),
					Price = e(Kit.Button, {
						variant = if afford then "yellow" else "red",
						size = Vector2.new(160, 56),
						text = "1,200",
						textSize = 24,
						icon = I.coin,
						iconSize = 40,
						layoutOrder = 1,
						onClick = p.spend,
					}),
					GemPrice = e(Kit.Button, { variant = "green", size = Vector2.new(150, 56), text = "12", textSize = 24, icon = I.gem, iconSize = 40, layoutOrder = 2 }),
					X1 = e(Kit.Button, { variant = if x1 then "yellow" else "grey", size = Vector2.new(66, 56), text = "×1", textSize = 20, layoutOrder = 3, onClick = function()
						setX1(true)
					end }),
					X3 = e(Kit.Button, { variant = if x1 then "grey" else "yellow", size = Vector2.new(66, 56), text = "×3", textSize = 20, layoutOrder = 4, onClick = function()
						setX1(false)
					end }),
					Claim = e(Kit.Button, { variant = "green", size = Vector2.new(180, 56), text = "CLAIM", textSize = 26, shine = true, layoutOrder = 5 }),
					Reset = e(Kit.Button, { variant = "grey", size = Vector2.new(150, 52), text = "RESET", textSize = 20, layoutOrder = 6 }),
					Leave = e(Kit.Button, { variant = "red", size = Vector2.new(66, 62), icon = I.close_x, iconSize = 40, layoutOrder = 7 }),
					Pad = e(Kit.Button, { variant = "orange", size = Vector2.new(70, 70), icon = I.gamepad, iconSize = 54, layoutOrder = 8 }),
					Gift = e(Kit.Button, { variant = "blue", size = Vector2.new(70, 70), icon = I.ticket, iconSize = 50, layoutOrder = 9 }),
					Lobby = e(Kit.Button, { variant = "grey", size = Vector2.new(145, 56), text = "LOBBY", textSize = 22, layoutOrder = 10 }),
				}),
				Row3 = e("Frame", { Position = UDim2.fromOffset(12, 214), Size = UDim2.fromOffset(1660, 110), BackgroundTransparency = 1 }, {
					L = hlist(14),
					Hint = e("TextLabel", {
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromOffset(0, 30),
						BackgroundTransparency = 1,
						FontFace = T.Font.Bold,
						Text = "Key hints",
						TextSize = 16,
						TextColor3 = T.C.textCaps,
						LayoutOrder = 0,
					}),
					K1 = e(Kit.KeyHint, { label = "Q", layoutOrder = 1 }),
					K2 = e(Kit.KeyHint, { label = "E", layoutOrder = 2 }),
					K3 = e(Kit.KeyHint, { label = "F", layoutOrder = 3 }),
					K4 = e(Kit.KeyHint, { label = "Tab", layoutOrder = 4 }),
					K5 = e(Kit.KeyHint, { label = "Space", layoutOrder = 5 }),
					K6 = e(Kit.KeyHint, { label = "Enter", layoutOrder = 6 }),
					K7 = e(Kit.KeyHint, { label = "Bksp", layoutOrder = 7 }),
					K8 = e(Kit.KeyHint, { label = "L Ctrl", layoutOrder = 8 }),
					K9 = e(Kit.KeyHint, { label = "-", empty = true, layoutOrder = 9 }),
				}),
			}),
		}),
		B = e(Kit.Appear, { visible = p.visible, index = 1, position = UDim2.fromOffset(110, 690), size = UDim2.fromOffset(1700, 300) }, {
			P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), title = "Dock, badges (click an icon: +1 badge)", titleSize = 22 }, {
				Dock = e("Frame", {
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -24),
					Size = UDim2.fromOffset(800, 56),
					BackgroundColor3 = T.C.dock,
					BackgroundTransparency = 0.1,
					BorderSizePixel = 0,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
					L = e("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Bottom,
						Padding = UDim.new(0, 4),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					Leave = e(Kit.DockItem, { icon = I.close_x, label = "Leave", redButton = true, layoutOrder = 1 }),
					Loadout = e(Kit.DockItem, { icon = I.knife, label = "Loadout", active = dockActive == "Loadout", layoutOrder = 2, onClick = function()
						bump("Loadout")
					end, badge = badges.Loadout }),
					Cases = e(Kit.DockItem, { icon = I.case_royal, label = "Cases", active = dockActive == "Cases", badge = badges.Cases, layoutOrder = 3, onClick = function()
						bump("Cases")
					end }),
					Tasks = e(Kit.DockItem, { icon = I.calendar, label = "Tasks", active = dockActive == "Tasks", badge = badges.Tasks, layoutOrder = 4, onClick = function()
						bump("Tasks")
					end }),
					Pass = e(Kit.DockItem, { icon = I.ticket, label = "Pass", active = dockActive == "Pass", badge = badges.Pass, layoutOrder = 5, onClick = function()
						bump("Pass")
					end }),
					Ranked = e(Kit.DockItem, { icon = I.shield, label = "Ranked", active = dockActive == "Ranked", badge = badges.Ranked, layoutOrder = 6, onClick = function()
						bump("Ranked")
					end }),
					Shop = e(Kit.DockItem, { icon = I.shop, label = "Shop", active = dockActive == "Shop", badge = badges.Shop, layoutOrder = 7, onClick = function()
						bump("Shop")
					end }),
				}),
			}),
		}),
	})
end

-- ===== Страница «Controls» =====
local function ControlsPage(p: { visible: boolean })
	local q, setQ = React.useState(3)
	local sh, setSh = React.useState(true)
	local pa, setPa = React.useState(false)
	local mv, setMv = React.useState(20)
	local mu, setMu = React.useState(12)
	local cs, setCs = React.useState(10)
	local W = 1100
	return e(Kit.Appear, { visible = p.visible, index = 0, position = UDim2.fromOffset(410, 262), size = UDim2.fromOffset(W, 640) }, {
		L = e("UIListLayout", { Padding = UDim.new(0, 13), SortOrder = Enum.SortOrder.LayoutOrder }),
		R1 = e(Kit.SettingRow, {
			icon = I.gear,
			title = "Quality",
			desc = "Lower it if the game feels slow.",
			width = W,
			layoutOrder = 1,
			control = e(Kit.Segmented, { options = { "Low", "Medium", "High" }, selected = q, onChange = setQ }),
		}),
		R2 = e(Kit.SettingRow, {
			icon = I.lightning,
			title = "Shadows",
			desc = "Turning them off helps most on slower computers.",
			width = W,
			layoutOrder = 2,
			control = e(Kit.OnOff, { on = sh, onChange = setSh }),
		}),
		R3 = e(Kit.SettingRow, {
			icon = I.fire,
			title = "Particles",
			desc = "Sparks, smoke and shells.",
			width = W,
			layoutOrder = 3,
			control = e(Kit.OnOff, { on = pa, onChange = setPa }),
		}),
		R4 = e(Kit.SettingRow, {
			icon = I.speaker,
			title = "Master volume",
			desc = "Everything at once.",
			width = W,
			layoutOrder = 4,
			control = e(Kit.SegmentSlider, { steps = 20, value = mv, onChange = setMv }),
		}),
		R5 = e(Kit.SettingRow, {
			icon = I.speaker,
			title = "Music",
			desc = "Lobby and match music.",
			width = W,
			layoutOrder = 5,
			control = e(Kit.SegmentSlider, { steps = 20, value = mu, onChange = setMu }),
		}),
		R6 = e(Kit.SettingRow, {
			icon = I.target,
			title = "Size",
			desc = "Crosshair size.",
			width = W,
			layoutOrder = 6,
			control = e(Kit.SegmentSlider, {
				steps = 14,
				value = cs,
				segW = 15,
				onChange = setCs,
				format = function(v: number)
					return tostring(v)
				end,
			}),
		}),
	})
end

-- ===== Страница «Cards» =====
local CASES = {
	{ name = "Daily Case", rarity = "Rare", icon = I.case_daily, status = "Ready to open", price = nil, count = 3 },
	{ name = "Royal Case", rarity = "Legendary", icon = I.case_royal, price = "4,000" },
	{ name = "Holo Case", rarity = "Mythic", icon = I.case_holo, price = "9,000" },
	{ name = "Shogun Case", rarity = "Mythic", icon = I.case_shogun, price = "20,000" },
}
local CASE_SEL = {
	Rare = { T.hex("#265992"), T.hex("#12202C") },
	Legendary = { T.hex("#8A6414"), T.hex("#2A1E08") },
	Mythic = { T.hex("#931023"), T.hex("#261617") },
}

local function CaseRow(p: { c: any, selected: boolean, onClick: () -> (), order: number })
	local c = p.c
	local st = T.Rarity[c.rarity]
	local sel = CASE_SEL[c.rarity]
	return e("TextButton", {
		Size = UDim2.fromOffset(310, 140),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = p.order,
		[React.Event.Activated] = p.onClick,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, T.R.row) }),
		Grad = e("UIGradient", {
			Rotation = 90,
			Color = if p.selected then ColorSequence.new(sel[1], sel[2]) else ColorSequence.new(T.C.row, T.hex("#191B21")),
		}),
		Stroke = e("UIStroke", { Color = if p.selected then T.C.white else T.C.rowStroke, Thickness = if p.selected then 3 else 1 }),
		Icon = e("ImageLabel", {
			Position = UDim2.fromOffset(8, 10),
			Size = UDim2.fromOffset(124, 124),
			BackgroundTransparency = 1,
			Image = c.icon,
		}),
		Title = e("TextLabel", {
			Position = UDim2.fromOffset(146, 34),
			Size = UDim2.fromOffset(160, 24),
			BackgroundTransparency = 1,
			FontFace = T.Font.ExtraBold,
			Text = c.name,
			TextSize = 19,
			TextColor3 = T.C.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Rar = e("TextLabel", {
			Position = UDim2.fromOffset(146, 62),
			Size = UDim2.fromOffset(160, 16),
			BackgroundTransparency = 1,
			FontFace = T.Font.ExtraBold,
			Text = T.spaced(string.upper(c.rarity)),
			TextSize = 11,
			TextColor3 = st.labelHi,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Status = if c.status
			then e("TextLabel", {
				Position = UDim2.fromOffset(146, 84),
				Size = UDim2.fromOffset(160, 20),
				BackgroundTransparency = 1,
				FontFace = T.Font.ExtraBold,
				Text = c.status,
				TextSize = 13,
				TextColor3 = T.C.positiveHi,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			else e("Frame", { Position = UDim2.fromOffset(144, 82), Size = UDim2.fromOffset(160, 24), BackgroundTransparency = 1 }, {
				L = hlist(4),
				C = e("ImageLabel", { Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Image = I.coin, LayoutOrder = 1 }),
				V = e("TextLabel", {
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 20),
					BackgroundTransparency = 1,
					FontFace = T.Font.ExtraBold,
					Text = c.price,
					TextSize = 14,
					TextColor3 = T.C.white,
					LayoutOrder = 2,
				}),
			}),
		Count = if c.count
			then e("TextLabel", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, 10),
				Size = UDim2.fromOffset(52, 30),
				BackgroundColor3 = T.C.white,
				FontFace = T.Font.ExtraBold,
				Text = "×" .. tostring(c.count),
				TextSize = 15,
				TextColor3 = T.C.textDark,
			}, { Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
			else nil,
	})
end

local CARDS = {
	{ "Common", "Standard", false, false, false },
	{ "Rare", "Sandbone", false, false, false },
	{ "Epic", "Verdant", false, true, false },
	{ "Legendary", "Amethyst", true, false, false },
	{ "Mythic", "Abyssal", true, false, true },
	{ "Mythic", "Demon", false, false, true, "2026" },
	{ "Rare", "Frostbite", true, false, true },
	{ "Epic", "Bloom", false, false, true },
	{ "Legendary", "Sunfire", false, false, false },
	{ "Mythic", "Celestial", false, false, true },
	{ "Common", "Rusty", true, false, false },
	{ "Epic", "Spectra", true, false, false, "2026" },
}

-- Настоящие 3D-модели в карточках (KnifeViewport): ключи KnifeModel по кругу.
local CARD_KNIVES = {
	"Kunai", "Kunai@Mecha", "Fang@Rift", "Kunai@Grave", "Kunai@Galaxy", "Kunai@Whirlwind",
	"Tactical@Ripper", "TwinFang@Aurora", "Dragon@Toxic", "RoyalStiletto@Unicorn", "Kunai@Oni", "Hunter",
}

local function CardsPage(p: { visible: boolean })
	local sel, setSel = React.useState(1)
	local filter, setFilter = React.useState("all")
	local rows: { [string]: any } = { L = e("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }) }
	for i, c in ipairs(CASES) do
		rows["C" .. i] = e(CaseRow, { c = c, selected = sel == i, order = i, onClick = function()
			setSel(i)
		end })
	end
	local grid: { [string]: any } = {
		G = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(175, 215),
			CellPadding = UDim2.fromOffset(12, 14),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, c in ipairs(CARDS) do
		grid["K" .. i] = e(Kit.RarityCard, {
			rarity = c[1] :: any,
			name = c[2] :: string,
			kind = "Kunai",
			locked = c[3] :: boolean,
			equipped = c[4] :: boolean,
			fx = c[5] :: boolean,
			year = c[6] :: string?,
			size = Vector2.new(175, 215),
			knife = CARD_KNIVES[(i - 1) % #CARD_KNIVES + 1],
			layoutOrder = i,
		})
	end
	return e(React.Fragment, nil, {
		Left = e(Kit.Appear, { visible = p.visible, index = 0, position = UDim2.fromOffset(100, 262), size = UDim2.fromOffset(354, 690) }, {
			P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), title = "Your cases", padding = 22 }, {
				Rows = e("Frame", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), BackgroundTransparency = 1 }, rows),
			}),
		}),
		Right = e(Kit.Appear, { visible = p.visible, index = 1, position = UDim2.fromOffset(500, 262), size = UDim2.fromOffset(1160, 690) }, {
			P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), padding = 22 }, {
				H = section("Knives", "5 / 58 owned", UDim2.fromOffset(14, 0), 1110),
				F = e(Kit.TabBar, {
					tabs = { { id = "all", label = "All" }, { id = "kunai", label = "Kunai" }, { id = "event", label = "Event" } },
					active = filter,
					onChange = setFilter,
					tabSize = Vector2.new(116, 38),
					textSize = 15,
					hideKeys = true,
					position = UDim2.fromOffset(14, 48),
				}),
				Grid = e("Frame", { Position = UDim2.fromOffset(14, 108), Size = UDim2.fromOffset(1110, 440), BackgroundTransparency = 1 }, grid),
			}),
		}),
		Timer = e(Kit.Appear, { visible = p.visible, index = 2, position = UDim2.fromOffset(1440, 202), size = UDim2.fromOffset(380, 44) }, {
			T = e(Kit.Timer, { label = "Season ends in", value = "10d 12h", anchorPoint = Vector2.new(1, 0.5), position = UDim2.new(1, 0, 0.5, 0) }),
		}),
	})
end

-- ===== Страница «Icons» =====
local ICON_ORDER = {
	"coin", "gem", "case_daily", "case_royal", "case_holo", "case_shogun", "calendar", "clock",
	"lightning", "trophy", "skull", "target", "gamepad", "ticket", "shield", "shop",
	"toggles", "gear", "friends", "speaker", "fire", "close_x", "lock", "crown", "knife",
}

local function IconsPage(p: { visible: boolean })
	local cells: { [string]: any } = {
		G = e("UIGridLayout", { CellSize = UDim2.fromOffset(150, 170), CellPadding = UDim2.fromOffset(18, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, id in ipairs(ICON_ORDER) do
		cells["I" .. i] = e("Frame", { BackgroundTransparency = 1, LayoutOrder = i }, {
			Img = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.fromOffset(128, 128),
				BackgroundTransparency = 1,
				Image = (I :: any)[id],
			}),
			Cap = e("TextLabel", {
				Position = UDim2.fromOffset(0, 134),
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundTransparency = 1,
				FontFace = T.Font.Bold,
				Text = id,
				TextSize = 15,
				TextColor3 = T.C.textCaps,
			}),
		})
	end
	return e(Kit.Appear, { visible = p.visible, index = 0, position = UDim2.fromOffset(110, 262), size = UDim2.fromOffset(1700, 740) }, {
		P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), title = "3D icons · Blender · 512 px", titleSize = 24 }, {
			Grid = e("Frame", { Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -32, 1, -10), BackgroundTransparency = 1 }, cells),
		}),
	})
end

local TABS = {
	{ id = "buttons", label = "Buttons", icon = I.target },
	{ id = "controls", label = "Controls", icon = I.toggles },
	{ id = "cards", label = "Cards", icon = I.case_royal },
	{ id = "icons", label = "Icons", icon = I.gem },
}

local function Showcase(props: Props)
	local tab, setTab = React.useState(function()
		local v = Players.LocalPlayer:GetAttribute("UIKitTab")
		return if type(v) == "string" then v else "buttons"
	end)
	-- атрибут игрока UIKitTab = "buttons"|"controls"|"cards"|"icons" — переключение вкладки снаружи (скриншоты агентов)
	React.useEffect(function()
		local player = Players.LocalPlayer
		local conn = player:GetAttributeChangedSignal("UIKitTab"):Connect(function()
			local v = player:GetAttribute("UIKitTab")
			if type(v) == "string" then
				setTab(v)
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, {})
	local coins, setCoins = React.useState(1980)
	local gems, setGems = React.useState(0)
	local open = props.open
	return e("Frame", { Name = "UIKit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Backdrop = e(Kit.Backdrop, { active = open, size = 20 }),
		Dim = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = T.hex("#0B0C12"),
			BackgroundTransparency = if open then 0.45 else 1,
			BorderSizePixel = 0,
			ZIndex = 0,
		}),
		Canvas = e(Kit.ScaleRoot, nil, {
			Header = e(Kit.Appear, { visible = open, index = 0, size = UDim2.fromOffset(760, 120), position = UDim2.fromOffset(0, 0) }, {
				H = e(Kit.ScreenHeader, { icon = I.toggles, title = "UI Kit", subtitle = "Stage 1 · components and 3D icons", position = UDim2.fromOffset(110, 50) }),
			}),
			Currency = e(Kit.Appear, { visible = open, index = 0, size = UDim2.fromOffset(360, 70), position = UDim2.fromOffset(790, 36) }, {
				C = e(Kit.CurrencyBar, {
					coins = coins,
					gems = gems,
					position = UDim2.fromOffset(6, 4),
					onPlus = function()
						setCoins(coins + 500)
						setGems(gems + 10)
					end,
				}),
			}),
			Tabs = e(Kit.Appear, { visible = open, index = 1, size = UDim2.fromOffset(1000, 90), position = UDim2.fromOffset(460, 160) }, {
				T = e(Kit.TabBar, {
					tabs = TABS,
					active = tab,
					onChange = setTab,
					bindKeys = open,
					anchorPoint = Vector2.new(0.5, 0.5),
					position = UDim2.new(0.5, 0, 0.5, 8),
				}),
			}),
			Close = e(Kit.Appear, { visible = open, index = 1, size = UDim2.fromOffset(140, 70), position = UDim2.fromOffset(1670, 72) }, {
				B = e(Kit.CloseButton, { onClose = props.onClose, bindKey = open, position = UDim2.fromOffset(4, 4) }),
			}),
			Buttons = e(ButtonsPage, {
				visible = open and tab == "buttons",
				coins = coins,
				spend = function()
					if coins >= 1200 then
						setCoins(coins - 1200)
					end
				end,
			}),
			Controls = e(ControlsPage, { visible = open and tab == "controls" }),
			Cards = e(CardsPage, { visible = open and tab == "cards" }),
			Icons = e(IconsPage, { visible = open and tab == "icons" }),
		}),
	})
end

return Showcase
