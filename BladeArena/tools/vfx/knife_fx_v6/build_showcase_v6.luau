-- vfx-b2 23.11: витрина Workspace.VFX_Showcase.KnifeFx_v6 (верх — полный эффект, низ — LOD). Не трогает v5.
local KS = game.ReplicatedStorage.Assets.KnifeSkins
local SC = workspace.VFX_Showcase
local v5 = SC.KnifeFx_v5
assert(not SC:FindFirstChild("KnifeFx_v6"), "v6 already exists")
local M = require(game.ReplicatedStorage.shared.vfx.KnifeFxV5:Clone())
local SLOTS = {
	{ "Ripper", "Tactical", "Ripper", "Ripper" },
	{ "Chandelier", "RoyalStiletto", "Chandelier", "Chandelier" },
	{ "Rift", "Fang", "Rift", "Rift" },
	{ "Legion", "Fang", "Legion", "Legion" },
	{ "AmethystFrost", "TwinFang", "AmethystFrost", "Prism_AmethystFrost" },
	{ "RoseOpal", "TwinFang", "RoseOpal", "Prism_RoseOpal" },
	{ "Aurora", "TwinFang", "Aurora", "Prism_Aurora" },
	{ "BlackOpal", "TwinFang", "BlackOpal", "Prism_BlackOpal" },
	{ "FrostDemon", "Dragon", "FrostDemon", "FrostDemon" },
	{ "SugarRush", "Dragon", "SugarRush", "SugarRush" },
	{ "Boo", "Dragon", "Boo", "Boo" },
}
local Y0, DY = 300, 300 - 258
local SP = 10
local root = Instance.new("Model"); root.Name = "KnifeFx_v6"
root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
local stage = v5.Stage:Clone(); stage.Parent = root
for _, p in stage:GetChildren() do if p:IsA("BasePart") then p.Position += Vector3.new(0, DY, 0) end end
stage.Backdrop.Size = Vector3.new(#SLOTS * SP + 20, 26, 1)
stage.Backdrop.Position = Vector3.new(0, stage.Backdrop.Position.Y, stage.Backdrop.Position.Z) -- assemble 23.11: фон по центру слотов (у Boo справа было небо)
stage.Floor.Position = Vector3.new(0, stage.Floor.Position.Y, stage.Floor.Position.Z)
stage.Floor.Size = Vector3.new(#SLOTS * SP + 20, 1, 14)
for _, d in stage.Title:GetDescendants() do if d:IsA("TextLabel") then d.Text = "KnifeFx v6 · 8 эффектов (11 скинов) · верх — полный, низ — LOD" end end
local rot = v5.Slot1_Grave.Grave_Full:GetPivot().Rotation
local topOff = v5.Slot1_Grave.Grave_Full:GetPivot().Position - Vector3.new(-19.5, 258, -80)
local lodOff = v5.Slot1_Grave.Grave_LOD:GetPivot().Position - Vector3.new(-19.5, 258, -80)
local labelSrc = v5.Slot1_Grave.Label
for i, s in SLOTS do
	local x = (i - (#SLOTS + 1) / 2) * SP
	local slot = Instance.new("Model"); slot.Name = ("Slot%02d_%s"):format(i, s[1])
	slot:SetAttribute("KnifeFxV5", s[4])
	local lb = labelSrc:Clone()
	lb.Position = lb.Position - labelSrc.Position + Vector3.new(x, labelSrc.Position.Y + DY, labelSrc.Position.Z) - Vector3.new(0, 0, 0)
	lb.Position = Vector3.new(x + (labelSrc.Position.X + 19.5), labelSrc.Position.Y + DY, labelSrc.Position.Z)
	local info = M.INFO[s[4]]
	local tl = {}
	for _, d in lb:GetDescendants() do if d:IsA("TextLabel") then table.insert(tl, d) end end
	if tl[1] then tl[1].Text = s[1] .. " · " .. s[2] end
	if tl[2] then tl[2].Text = info and info.Layers or "" end
	for k = 3, #tl do tl[k].Text = "" end
	lb.Parent = slot
	for j, kind in { "Full", "LOD" } do
		local m = KS[s[2]][s[3]]:Clone()
		m.Name = s[1] .. "_" .. kind
		m:ScaleTo(3)
		m:PivotTo(CFrame.new(Vector3.new(x, 258 + DY, -80) + (j == 1 and topOff or lodOff)) * rot)
		-- assemble 23.11: у Tactical/RoyalStiletto/Fang ось ширины Body X смотрела в камеру → нож стоял ребром. Поворот 90° вокруг Grip→Tip.
		if math.abs(m.PrimaryPart.CFrame.XVector.Z) > 0.7 then
			local g, t = m.PrimaryPart.Grip.WorldPosition, m.PrimaryPart.Tip.WorldPosition
			m:PivotTo(CFrame.new(g) * CFrame.fromAxisAngle((t - g).Unit, math.pi / 2) * CFrame.new(-g) * m:GetPivot())
		end
		m.Parent = slot
	end
	slot.Parent = root
end
for _, n in { "ShowcaseFx", "PreviewDriver" } do v5[n]:Clone().Parent = root end
root.Parent = SC
return "built " .. #root:GetChildren()
