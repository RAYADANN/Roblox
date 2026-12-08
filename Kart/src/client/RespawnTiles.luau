--!nonstrict
-- RespawnTiles (client, 05.11): the drawing part of the Tiles respawn curtain (StarterGui.KartRespawnFx, Mode =
-- "Tiles"), split out of RespawnFx.luau unchanged so the Hoarcekat story ReplicatedStorage.UI.stories.KartRespawnFx
-- plays the very same curtain without the game. RespawnFx keeps the state machine (when to close / open).
-- attr(key) = the ScreenGui attribute with RespawnFx's DEFAULTS.
local Tiles = {}

local function backOut(u: number, s: number): number
	u -= 1
	return 1 + u * u * ((s + 1) * u + s)
end

-- grid of tiles covering `size`, centred; old tiles in `tiles` are destroyed, the list is refilled in place
function Tiles.Build(curtain: Instance, tileTpl: GuiObject, size: Vector2, rows: number, tiles)
	for _, t in tiles do
		t.F:Destroy()
	end
	table.clear(tiles)
	local cell = size.Y / rows
	local cols = math.ceil(size.X / cell)
	if (cols - rows) % 2 == 1 then
		cols += 1 -- same parity as rows: a tile sits exactly in the centre
	end
	local c0 = Vector2.new((size.X - cols * cell) * 0.5, 0)
	local mid = size * 0.5
	local dmax = mid.Magnitude
	local alt = tileTpl:GetAttribute("AltColor")
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local f = tileTpl:Clone()
			f.Name = "Tile"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			local p = c0 + Vector2.new((c + 0.5) * cell, (r + 0.5) * cell)
			f.Position = UDim2.fromOffset(p.X, p.Y)
			f.Size = UDim2.fromOffset(cell + 1, cell + 1) -- +1 px: no hairline seams when closed
			if typeof(alt) == "Color3" and (r + c) % 2 == 1 then
				f.BackgroundColor3 = alt
			end
			local s = f:FindFirstChildWhichIsA("UIScale") or Instance.new("UIScale")
			s.Scale = 0
			s.Parent = f
			f.Visible = true
			f.Parent = curtain
			table.insert(tiles, { F = f, S = s, D = math.clamp((p - mid).Magnitude / dmax, 0, 1), J = math.random() })
		end
	end
end

-- per tile: start delay by distance; close = outer first
function Tiles.DrawClose(tiles, t: number, attr): boolean
	local dur, wave, os_ = attr("CloseTime"), attr("Wave"), attr("Overshoot")
	local tileDur = math.max(dur * (1 - wave), 1e-3)
	for _, tile in tiles do
		local u = math.clamp((t - (1 - tile.D) * wave * dur) / tileDur, 0, 1)
		tile.S.Scale = u >= 1 and 1 or backOut(u, os_)
		tile.F.Rotation = 0
	end
	return t >= dur
end

-- open = centre first, + the flash ring and the white flash; screenH = curtain screen height (px)
function Tiles.DrawOpen(tiles, t: number, attr, ring: GuiObject?, ringStroke: UIStroke?, flash: GuiObject?, screenH: number): boolean
	local dur, wave, spin = attr("OpenTime"), attr("Wave"), attr("SpinDeg")
	local tileDur = math.max(dur * (1 - wave), 1e-3)
	for _, tile in tiles do
		local u = math.clamp((t - tile.D * wave * dur) / tileDur, 0, 1)
		local e = u * u
		tile.S.Scale = 1 - e
		tile.F.Rotation = spin * e * (tile.J > 0.5 and 1 or -1)
	end
	if ring then
		local rt = attr("RingTime")
		local u = math.clamp(t / rt, 0, 1)
		local e = 1 - (1 - u) ^ 3
		local d = screenH * attr("RingMaxSize") * e
		ring.Visible = u < 1
		ring.Size = UDim2.fromOffset(d, d)
		if ringStroke then
			ringStroke.Transparency = u
		end
	end
	if flash then
		local u = math.clamp(t / attr("FlashTime"), 0, 1)
		flash.Visible = u < 1
		flash.BackgroundTransparency = attr("FlashAlpha") + (1 - attr("FlashAlpha")) * u
	end
	return t >= dur and t >= (ring and attr("RingTime") or 0)
end

return Tiles
