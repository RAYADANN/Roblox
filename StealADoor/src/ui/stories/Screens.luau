--!nonstrict
-- Screens (stories): story factories — every *.story file is one line `return Screens.X(...)`. Real UI components on
-- the mock bridge (mount.luau / MockBridge.luau). No game, no players, no network, no purchases.
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)

local Screens = {}

-- common setup: player data + my base (+ overrides)
local function fill(env, opts)
	opts = opts or {}
	local now = env.Mock.now()
	env.Mock.setData(Mocks.player(opts.data))
	env.Mock.setBase(Mocks.base(now, opts.base and opts.base(now) or nil))
	if opts.luck then
		env.Mock.setLuck(now + opts.luck, "CoolBuilder")
	end
	if opts.state then
		env.Mock.setState(opts.state)
	end
end

local function root(env, props)
	return env.React.createElement(env.req("Root"), props or {})
end

-- ── HUD (+ windows open from its buttons) ──────────────────────────────────────────────────────────────────
-- opts: data, base(now) → overrides, luck (s left), state, train (loop +Speed floaters)
function Screens.Hud(kind: string?, opts)
	opts = opts or {}
	return mount.story(kind or "pc", function(env)
		fill(env, opts)
		if opts.train then
			env.loop(0.5, function()
				env.Bridge.Systems.SpeedTrain:Fire({ speed = 5900, gain = 19.2 * 0.5 })
			end)
		end
	end, function(env)
		return root(env)
	end)
end

-- ── a window (id from ui/windows/Registry) ────────────────────────────────────────────────────────────────
function Screens.Window(id: string, args, kind: string?, opts)
	return mount.story(kind or "pc", function(env)
		fill(env, opts)
	end, function(env)
		return root(env, { initial = { id = id, args = args }, noHud = opts == nil or opts.hud ~= true })
	end)
end

-- ── unpack popup: «You got X!» looping every 5.5 s ─────────────────────────────────────────────────────────
function Screens.Unpack(kind: string?, pet: string, rarity: string, mutation: string?)
	return mount.story(kind or "pc", function(env)
		fill(env)
		env.loop(5.5, function()
			env.Bridge.Systems.Unpacked:Fire({ base = 1, slot = 9, pet = pet, rarity = rarity, mutation = mutation or "None", world = "Forest" })
		end)
	end, function(env)
		return root(env)
	end)
end

-- ── chase hints in a world: hint = "Run" | "Safe" | "Caught" | "Done" (static) or "loop" (grab → safe → done) ──
function Screens.Chase(kind: string?, hint: string)
	return mount.story(kind or "pc", function(env)
		fill(env, { state = "InWorld" })
		if hint == "loop" then
			local R = env.Bridge.Run
			env.loop(9, function()
				R.LootboxGrabbed:Fire()
				task.wait(3.5)
				R.Caught:Fire()
				task.wait(2)
				R.LootboxGrabbed:Fire()
				task.wait(2)
				R.Safe:Fire()
				task.wait(1.4)
				R.RunDone:Fire("Forest")
			end)
		end
	end, function(env)
		return root(env, { chase = if hint ~= "loop" then hint else nil })
	end)
end

-- ── world banner (+ Skip button) ───────────────────────────────────────────────────────────────────────────
function Screens.Banner(kind: string?, world: string, withSkip: boolean?)
	return mount.story(kind or "pc", function(env)
		fill(env, { state = "InWorld" })
		env.loop(4, function()
			env.Bridge.Run.WorldEntered:Fire(world, false, false)
		end)
	end, function(env)
		return root(env, { skip = withSkip })
	end)
end

-- ── toasts + server announcements, all kinds in a loop ────────────────────────────────────────────────────
function Screens.Feed(kind: string?)
	return mount.story(kind or "pc", function(env)
		fill(env)
		local S = env.Bridge.Systems
		env.loop(9, function()
			S.Notify:Fire({ kind = "Success", text = "Treadmill level 4!" })
			task.wait(0.6)
			S.StealAlert:Fire({ kind = "Stolen", other = "Thief99", pet = "WoodDragon", lootbox = false })
			task.wait(0.6)
			S.Notify:Fire({ kind = "Error", text = "Not enough cash!" })
			S.Announcement:Fire({ kind = "Unpack", player = "LuckyKid", pet = "GalaxyDragon", rarity = "Secret", mutation = "Rainbow", untilAt = 0 })
			task.wait(4.5)
			S.Announcement:Fire({ kind = "Luck", player = "CoolBuilder", pet = "", rarity = nil, mutation = "None", untilAt = 0 })
			S.Notify:Fire({ kind = "Protect", text = "Your items are protected for 60 seconds!" })
		end)
	end, function(env)
		return root(env)
	end)
end

-- ── world labels on a 2D stage (door signs, pet / lootbox tags, upgrade board) ───────────────────────────────
-- Billboards are drawn as fixed-size frames (≈ how they look 12 studs away); the real ones scale with distance.
function Screens.World(kind: string?)
	return mount.story(kind or "pc", function(env)
		fill(env, { base = function(now)
			return { protectedUntil = now + 42 }
		end })
	end, function(env)
		return function(stage: Frame)
			local DoorSign = env.req("world.DoorSign")
			local ItemTags = env.req("world.ItemTags")
			local BaseSigns = env.req("world.BaseSigns")
			local now = env.Mock.now()
			local function box(x, y, w, h, title)
				local f = Instance.new("Frame")
				f.BackgroundTransparency = 1
				f.Position = UDim2.fromOffset(x, y)
				f.Size = UDim2.fromOffset(w, h)
				f.Name = title
				f.Parent = stage
				return f
			end
			local doors = { { "Common", "$100" }, { "Rare", "$1.5K" }, { "Epic", "$30K" }, { "Legendary", "$300K" }, { "Mythic", "Your door" } }
			for i, d in doors do
				DoorSign.Fill(box(30 + (i - 1) * 300, 30, 270, 168, "Door" .. d[1]), d[1], d[2])
			end
			local items = {
				{ Kind = "Pet", Pet = "Hedgehog", Rarity = "Common", Mutation = "None", Level = 3, Income = 1.6, Base = 2, Protected = false },
				{ Kind = "Pet", Pet = "FoxCub", Rarity = "Common", Mutation = "Gold", Level = 1, Income = 2.3, Base = 1, Protected = true },
				{ Kind = "Pet", Pet = "WoodDragon", Rarity = "Uncommon", Mutation = "Rainbow", Level = 5, Income = 25, Base = 2 },
				{ Kind = "Pet", Pet = "GalaxyDragon", Rarity = "Secret", Mutation = "Crystal", Level = 1, Income = 39200, Base = 2 },
				{ Kind = "Lootbox", World = "Forest", Door = "Rare", ReadyAt = now + 45, Base = 2 },
				{ Kind = "Lootbox", World = "Ice", Door = "Common", ReadyAt = now - 1, Base = 2 },
			}
			local live = {}
			for i, a in items do
				local timer, lock, lockText = ItemTags.Fill(box(30 + (i - 1) * 250, 260, 230, 150, "Item" .. i), a)
				table.insert(live, { t = { timer = timer, lock = lock, lockText = lockText }, a = a })
			end
			local up = box(30, 460, 400, 240, "UpgradeMine")
			BaseSigns.FillUpgrade(up, { mine = true, owner = "You", slots = 10, price = 2500, cash = 12480 }, function()
				print("[story] UpgradeBase")
			end)
			local up2 = box(470, 460, 400, 240, "UpgradePoor")
			BaseSigns.FillUpgrade(up2, { mine = true, owner = "You", slots = 13, price = 6400, cash = 1200 }, function() end)
			local up3 = box(910, 460, 400, 240, "UpgradeOther")
			BaseSigns.FillUpgrade(up3, { mine = false, owner = "Thief99", slots = 12 }, function() end)
			local up4 = box(1350, 460, 400, 240, "UpgradeMax")
			BaseSigns.FillUpgrade(up4, { mine = true, owner = "You", slots = 20, price = nil, cash = 0 }, function() end)
			local alive = true
			task.spawn(function()
				while alive do
					local t = env.Mock.now()
					for _, l in live do
						ItemTags.Tick(l.t, l.a, t)
					end
					env.req("world.Gui").Sway(os.clock())
					task.wait(0.05)
				end
			end)
			return function()
				alive = false
			end
		end
	end)
end

-- ── v1.1 lobby leaderboards: rows built like LeaderboardService (Row1..10 → Rank / Name / Value), styled by ui ──
function Screens.Leaderboards(kind: string?)
	return mount.story(kind or "pc", function(env)
		fill(env)
	end, function(env)
		return function(stage: Frame)
			local Leaderboards = env.req("world.Leaderboards")
			local names = { "LuckyKid", "CoolBuilder", "Thief99", "DoorMaster", "PetQueen", "Speedy", "Noob123", "ProRunner", "", "" }
			for b, board in { "CashBoard", "SpeedBoard" } do
				local gui = Instance.new("Frame")
				gui.Name = board
				gui.Size = UDim2.fromOffset(820, 900)
				gui.Position = UDim2.fromOffset(40 + (b - 1) * 880, 40)
				gui.BackgroundColor3 = Color3.fromRGB(60, 34, 16)
				gui.Parent = stage
				local rows = Instance.new("Frame")
				rows.Name = "Rows"
				rows.BackgroundTransparency = 1
				rows.Position = UDim2.fromScale(0.05, 0.22)
				rows.Size = UDim2.fromScale(0.9, 0.74)
				rows.Parent = gui
				local list = Instance.new("UIListLayout")
				list.SortOrder = Enum.SortOrder.LayoutOrder
				list.Parent = rows
				for i = 1, 10 do
					local r = Instance.new("Frame")
					r.Name = "Row" .. i
					r.LayoutOrder = i
					r.BackgroundTransparency = 1
					r.Size = UDim2.fromScale(1, 1 / 10)
					r:SetAttribute("Rank", i)
					r.Parent = rows
					local function label(name, x, w, align, text)
						local l = Instance.new("TextLabel")
						l.Name = name
						l.BackgroundTransparency = 1
						l.Position = UDim2.fromScale(x, 0)
						l.Size = UDim2.fromScale(w, 1)
						l.TextScaled = true
						l.TextXAlignment = align
						l.Font = Enum.Font.FredokaOne
						l.TextColor3 = Color3.new(1, 1, 1)
						l.Text = text
						l.Parent = r
					end
					local has = names[i] ~= ""
					label("Rank", 0, 0.12, Enum.TextXAlignment.Left, if has then "#" .. i else "")
					label("Name", 0.14, 0.56, Enum.TextXAlignment.Left, names[i])
					label("Value", 0.72, 0.28, Enum.TextXAlignment.Right, if not has then "" elseif board == "CashBoard" then "$" .. (12 - i) .. "." .. i .. "M" else (40 - i * 3) .. "K")
				end
				Leaderboards.StyleRows(rows, board)
			end
			return function() end
		end
	end)
end

return Screens
