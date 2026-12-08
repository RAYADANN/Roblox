--!nonstrict
-- Icons (client, ui): skill cards are 2D pictures (Shared.CardIcons). A skill with no picture gets a
-- yellow NO ICON highlight instead of a 3D model. Avatars = Players:GetUserThumbnailAsync.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local CardIcons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardIcons"))

local Icons = {}
local spinning = {} -- [ViewportFrame] = speed deg/s

local MISSING = Color3.fromRGB(255, 48, 64)
local MISSING_EDGE = Color3.fromRGB(255, 220, 40)
local MISSING_TEXT = Color3.fromRGB(255, 236, 120)

local function clearCard(vf: ViewportFrame)
	for _, c in vf:GetChildren() do
		if c:IsA("Model") or c:IsA("BasePart") or c:IsA("WorldModel") or c.Name == "Icon" or c.Name == "MissingIcon" then
			c:Destroy()
		end
	end
	vf:SetAttribute("Center", nil)
end

local function missingMark(parent: Instance, name: string, size: UDim2, pos: UDim2): Frame
	local mark = Instance.new("Frame")
	mark.Name = name
	mark.Size = size
	mark.Position = pos
	mark.BackgroundColor3 = MISSING
	mark.BackgroundTransparency = 0.45
	mark.BorderSizePixel = 0
	mark.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = MISSING_EDGE
	stroke.Thickness = 3
	stroke.Parent = mark
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.92, 0.36)
	label.Position = UDim2.fromScale(0.04, 0.32)
	label.Font = Enum.Font.GothamBold
	label.Text = "NO ICON"
	label.TextColor3 = MISSING_TEXT
	label.TextScaled = true
	label.Parent = mark
	return mark
end

function Icons.SetCard(vf: ViewportFrame, cardId: string?, _fit: number?)
	if vf:GetAttribute("CardId") == (cardId or "") then
		return
	end
	vf:SetAttribute("CardId", cardId or "")
	clearCard(vf)
	if not cardId or cardId == "" then
		return
	end
	local image = CardIcons[cardId]
	if type(image) == "string" then
		local img = Instance.new("ImageLabel")
		img.Name = "Icon"
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.ScaleType = Enum.ScaleType.Fit
		img.Image = image
		img.ZIndex = vf.ZIndex + 1
		img.Parent = vf
		return
	end
	local mark = missingMark(vf, "MissingIcon", UDim2.fromScale(1, 1), UDim2.new())
	mark.ZIndex = vf.ZIndex + 1
end

function Icons.Card(parent: Instance, name: string, size: UDim2, pos: UDim2, cardId: string?, spin: number?): GuiObject
	local image = cardId and CardIcons[cardId]
	if type(image) == "string" then
		local img = Instance.new("ImageLabel")
		img.Name = name
		img.BackgroundTransparency = 1
		img.Size = size
		img.Position = pos
		img.ScaleType = Enum.ScaleType.Fit
		img.Image = image
		img.Parent = parent
		return img
	end
	if cardId and cardId ~= "" then
		return missingMark(parent, "MISSING_ICON_" .. cardId, size, pos)
	end
	local vf = Instance.new("ViewportFrame")
	vf.Name = name
	vf.Size = size
	vf.Position = pos
	vf.BackgroundTransparency = 1
	vf.Parent = parent
	if spin then
		spinning[vf] = spin
		vf.Destroying:Connect(function()
			spinning[vf] = nil
		end)
	end
	return vf
end

-- slow turntable for the main card slot only (one idle element per screen)
RunService.Heartbeat:Connect(function(dt)
	for vf, speed in spinning do
		local m = vf:FindFirstChild("Icon")
		local cam = vf.CurrentCamera
		local c = vf:GetAttribute("Center")
		if m and cam and c and vf.Visible then
			local off = cam.CFrame.Position - c
			cam.CFrame = CFrame.lookAt(c + CFrame.Angles(0, math.rad(speed * dt), 0) * off, c)
		end
	end
end)

-- avatar: circle with the kart colour; players get their head-shot, bots their initial
local function userIdOf(kartName: string): number?
	local id = tonumber(kartName)
	if id and id > 0 and Players:GetPlayerByUserId(id) then
		return id
	end
	return nil
end

function Icons.SetAvatar(holder: Frame, kart: Instance)
	local name = kart.Name
	if holder:GetAttribute("Kart") == name then
		return
	end
	holder:SetAttribute("Kart", name)
	local col = kart:GetAttribute("Color")
	holder.BackgroundColor3 = typeof(col) == "Color3" and col or Theme.PanelHi
	local img = holder:FindFirstChild("Img") :: ImageLabel
	local letter = holder:FindFirstChild("Letter") :: TextLabel
	local uid = userIdOf(name)
	if uid then
		letter.Visible = false
		img.Visible = true
		-- real head-shot through rbxthumb (no yield, cached by the engine)
		img.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(uid)
	else
		img.Visible = false
		letter.Visible = true
		-- bots: initial of the last word ("Bot Spark" → S)
		local dn = tostring(kart:GetAttribute("DisplayName") or name)
		local last = dn:match("([^%s_]+)%s*$") or dn
		local ok, cp = pcall(utf8.codepoint, last, 1, 1)
		letter.Text = ok and cp and string.upper(utf8.char(cp)) or "?"
	end
end

-- AnimeTycoon style: rounded tile (radius 10) on bg4, head-shot or bot initial in FredokaOne
function Icons.Avatar(parent: Instance, name: string, d: number, pos: UDim2): Frame
	local AT = Theme.AT
	local f = Ui.Frame(parent, name, UDim2.fromOffset(d, d), pos, AT.Colors.bg4, 0)
	f.ClipsDescendants = true
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, math.floor(d * 0.2))
	c.Parent = f
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	g.Parent = f
	local img = Instance.new("ImageLabel")
	img.Name = "Img"
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Parent = f
	local letter = Ui.Label(f, "Letter", "", UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), AT.Hud.titleWhite, math.floor(d * 0.5), true)
	letter.Visible = false
	return f
end

return Icons
