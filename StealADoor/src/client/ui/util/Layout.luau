--!strict
-- Layout (ui v1, roblox-starter/docs/UI_ADAPTIVITY.md): design space 1280 × 720 → screen px. ONE scale for the HUD
-- (every HUD cluster has its own UIScale = Layout.Hud(size)), ONE fit-scale per window (Layout.Fit). Tier changes
-- only the STRUCTURE (phone: menu buttons smaller grid, no hover). Phones get a readability boost of the HUD scale:
-- 844 × 390 → ×0.54 by height would make 22 px text 12 px; the boost keeps it ≥ ~15 px (canon: ≥ 16 design px).
local Layout = {}

Layout.Design = Vector2.new(1280, 720)
local PHONE_BOOST = 1.3

export type Tier = "phone" | "tablet" | "desktop"

function Layout.Tier(size: Vector2): Tier
	local short = math.min(size.X, size.Y)
	if short < 500 then
		return "phone"
	elseif short < 820 and size.X / math.max(1, size.Y) < 1.5 then
		return "tablet"
	end
	return "desktop"
end

-- HUD scale (design px → screen px)
function Layout.Hud(size: Vector2): number
	local s = math.min(size.X / Layout.Design.X, size.Y / Layout.Design.Y)
	if Layout.Tier(size) == "phone" then
		s *= PHONE_BOOST
	end
	return math.clamp(s, 0.45, 1.6)
end

-- window fit: canvas (design px) inside the available rect (screen px) minus margins; never above maxScale
function Layout.Fit(canvas: Vector2, avail: Vector2, maxScale: number?): number
	local k = math.min(avail.X / canvas.X, avail.Y / canvas.Y)
	return math.clamp(k, 0.3, maxScale or 1.35)
end

return Layout
