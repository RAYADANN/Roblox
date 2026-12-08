-- tools/respawn_fx_build.luau (coder 05.11): builds StarterGui.KartRespawnFx — the respawn transition template
-- (src/client/RespawnFx.luau animates it). Run in Studio Edit (command bar / MCP). Does NOT overwrite an existing
-- template unless FORCE = true (Daniil's hand edits are kept). Stud image = the one already on the KartDeath buttons.
local FORCE = false
local SG = game:GetService("StarterGui")
local old = SG:FindFirstChild("KartRespawnFx")
if old and not FORCE then
	return "KartRespawnFx exists — kept (set FORCE = true to rebuild)"
end
if old then
	old:Destroy()
end

local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local g = new("ScreenGui", {
	Name = "KartRespawnFx", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 20,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true,
}, nil)
for k, v in {
	CloseTime = 0.22, HoldTime = 0.08, OpenTime = 0.32, Wave = 0.55, Rows = 8, Overshoot = 1.6, SpinDeg = 90,
	RingTime = 0.38, RingMaxSize = 1.5, FlashAlpha = 0.55, FlashTime = 0.12, CarFlashTime = 0.4, MaxClosed = 1.5,
	PreClose = true,
} do
	g:SetAttribute(k, v)
end

local curtain = new("Frame", {
	Name = "Curtain", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 1,
}, g)
local tile = new("Frame", {
	Name = "Tile_Template", Size = UDim2.fromOffset(120, 120), BackgroundColor3 = Color3.fromRGB(46, 214, 58),
	BorderSizePixel = 0, Visible = false, ZIndex = 1,
}, curtain)
tile:SetAttribute("AltColor", Color3.fromRGB(30, 182, 42)) -- checker colour (remove the attribute = one colour)
new("UICorner", { CornerRadius = UDim.new(0.1, 0) }, tile)
new("UIStroke", {
	Color = Color3.fromRGB(0, 38, 0), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, tile)
new("ImageLabel", {
	Name = "Stud", Image = "rbxassetid://82527333109471", ScaleType = Enum.ScaleType.Stretch,
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2,
}, tile)
new("UIScale", { Scale = 1 }, tile)

new("Frame", {
	Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1,
	BorderSizePixel = 0, Visible = false, ZIndex = 3,
}, g)
local ring = new("Frame", {
	Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 4,
}, g)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 14 }, ring)

g.Parent = SG
return "KartRespawnFx built"
