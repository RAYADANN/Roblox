--!nonstrict
-- KartDeathView (client, ui 05.11): the data part of the death screen, shared by KartDeath.client.luau (game) and
-- the Hoarcekat story ReplicatedStorage.UI.stories.KartDeath (no game). Touches only what KartDeath always did:
-- Buttons.Visible, Revenge.Visible, Respawn.Dim.Visible, Respawn.Countdown.Visible/Text, Respawn.Active and
-- HoverScale.Scale. The look lives in the place: StarterGui.KartDeath (see KartDeath.client.luau).
local View = {}

local function find(root: Instance, name: string): any
	local n = root:FindFirstChild(name)
	assert(n, ("[Death] template part missing: %s.%s"):format(root:GetFullName(), name))
	return n
end

-- gui = the ScreenGui copy (game) or a Frame holding the template's children (story)
function View.Bind(gui: Instance)
	local row = find(gui, "Buttons")
	local respawn = find(row, "Respawn")
	return {
		row = row,
		revenge = find(row, "Revenge"),
		respawn = respawn,
		dim = find(respawn, "Dim"),
		countdown = find(respawn, "Countdown"),
	}
end

-- left = seconds until RESPAWN is pressable (> 0: dimmed RESPAWN + "%.3f" countdown, ≤ 0: bright RESPAWN)
function View.SetCountdown(v, left: number)
	local waiting = left > 0
	v.dim.Visible = waiting
	v.countdown.Visible = waiting
	v.respawn.Active = not waiting
	if waiting then
		v.countdown.Text = ("%.3f"):format(left)
	end
end

function View.ResetHover(v)
	for _, b in { v.respawn, v.revenge } do
		local s = b:FindFirstChild("HoverScale")
		if s then
			s.Scale = 1
		end
	end
end

-- hover: the frames with the cursor on RESPAWN show it 296 → 304 px (×1.027)
function View.Hover(btn: GuiButton)
	local s = btn:FindFirstChild("HoverScale")
	if not s then
		return
	end
	btn.MouseEnter:Connect(function()
		s.Scale = btn:GetAttribute("HoverScale") or 1
	end)
	btn.MouseLeave:Connect(function()
		s.Scale = 1
	end)
end

return View
