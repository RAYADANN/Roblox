--!strict
-- Replay.Screen: what the screen looks like while the replay is open.
--   Enter: the camera is taken (Scriptable, FOV remembered), every other ScreenGui of PlayerGui is switched off
--   (results window, HUD, touch buttons, FxScreen) and the Roblox core UI (chat, player list, backpack…) hidden;
--   the real character is hidden locally (LocalTransparencyModifier, re-applied every frame — physics untouched).
--   Leave: everything restored exactly as it was (incl. the crash's hidden original board).
--   Also: the hint toast for «hide UI» and the temporary REPLAY button on the results screen.
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Screen = {}

local rgb = Color3.fromRGB
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)

local saved = {
	camType = Enum.CameraType.Custom,
	fov = 70,
	guis = {} :: { ScreenGui },
	core = {} :: { [Enum.CoreGuiType]: boolean },
	parts = {} :: { [BasePart]: number },
	active = false,
}
local mine: { [Instance]: boolean } = {}
local who: Player? = nil
local hiddenChar: Model? = nil
local hintGui: ScreenGui? = nil

local function hideList(player: Player)
	table.clear(saved.parts)
	who = player
	local char = player.Character
	hiddenChar = char
	if char then
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") then
				saved.parts[d] = d.LocalTransparencyModifier
			end
		end
	end
	local cb = workspace:FindFirstChild("CrashBoard")
	if cb then
		for _, d in cb:GetDescendants() do
			if d:IsA("BasePart") then
				saved.parts[d] = d.LocalTransparencyModifier
			end
		end
	end
end

function Screen.Own(gui: Instance)
	mine[gui] = true
end

function Screen.Enter(player: Player, cam: Camera)
	if saved.active then
		return
	end
	saved.active = true
	saved.camType, saved.fov = cam.CameraType, cam.FieldOfView
	table.clear(saved.guis)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, g in pg:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and not mine[g] then
				g.Enabled = false
				table.insert(saved.guis, g)
			end
		end
	end
	table.clear(saved.core)
	for _, t in Enum.CoreGuiType:GetEnumItems() do
		if t ~= Enum.CoreGuiType.All then
			local ok, on = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, t)
			saved.core[t] = ok and on
		end
	end
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, false)
	hideList(player)
	Screen.Step()
end

-- every frame: other code (Crash, Ride, Pickups…) may touch the modifier
function Screen.Step()
	local c = who and who.Character
	if c and c ~= hiddenChar then -- respawned while open (return to the lobby): hide the new body too
		hiddenChar = c
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") and saved.parts[d] == nil then
				saved.parts[d] = 0
			end
		end
	end
	for p in saved.parts do
		p.LocalTransparencyModifier = 1
	end
end

function Screen.Leave()
	if not saved.active then
		return
	end
	saved.active = false
	for p, v in saved.parts do
		if p.Parent then
			p.LocalTransparencyModifier = v
		end
	end
	table.clear(saved.parts)
	for _, g in saved.guis do
		if g.Parent then
			g.Enabled = true
		end
	end
	table.clear(saved.guis)
	for t, on in saved.core do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, on)
	end
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = saved.camType
		cam.FieldOfView = saved.fov
	end
	if hintGui then
		hintGui.Enabled = false
	end
end

function Screen.SetPanel(on: boolean, gui: ScreenGui?)
	if gui then
		gui.Enabled = on
	end
end

-- short toast in the top centre, fades out by itself (so it is gone before filming starts)
function Screen.Hint(text: string)
	local g = hintGui
	if not g then
		local ng = Instance.new("ScreenGui")
		ng.Name = "ReplayHint"
		ng.IgnoreGuiInset = true
		ng.ResetOnSpawn = false
		ng.DisplayOrder = 41
		local l = Instance.new("TextLabel")
		l.Name = "L"
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Position = UDim2.new(0.5, 0, 0, 24)
		l.Size = UDim2.fromOffset(420, 40)
		l.BackgroundColor3 = rgb(22, 34, 78)
		l.BackgroundTransparency = 0.15
		l.FontFace = FONT
		l.TextSize = 20
		l.TextColor3 = Color3.new(1, 1, 1)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 20)
		c.Parent = l
		l.Parent = ng
		ng.Parent = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
		Screen.Own(ng)
		hintGui = ng
		g = ng
	end
	local gui = g :: ScreenGui
	local l = gui:FindFirstChild("L") :: TextLabel
	gui.Enabled = true
	l.Text = text
	l.BackgroundTransparency, l.TextTransparency = 0.15, 0
	local info = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.6)
	TweenService:Create(l, info, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
end

-- temporary REPLAY button (ReplayConfig.ShowOwnButton) bottom-left over the results screen; returns a setter
function Screen.Button(parent: Instance, order: number, onClick: () -> ()): (boolean) -> ()
	local g = Instance.new("ScreenGui")
	g.Name = "ReplayButton"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = order
	g.Enabled = false
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0, 1)
	b.Position = UDim2.new(0, 18, 1, -18)
	b.Size = UDim2.fromOffset(170, 54)
	b.AutoButtonColor = false
	b.BackgroundColor3 = rgb(232, 46, 52)
	b.FontFace = FONT
	b.Text = "▶ REPLAY"
	b.TextSize = 24
	b.TextColor3 = Color3.new(1, 1, 1)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 16)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = rgb(70, 5, 10)
	s.Thickness = 3
	s.Parent = b
	local ts = Instance.new("UIStroke")
	ts.Color = rgb(70, 5, 10)
	ts.Thickness = 2
	ts.Parent = b
	b.Parent = g
	b.Activated:Connect(onClick)
	g.Parent = parent
	Screen.Own(g)
	return function(on: boolean)
		g.Enabled = on
	end
end

return Screen
