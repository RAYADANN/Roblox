--!nonstrict
-- Scheme (ui play-race 14.11): the map V2 drawn with UI primitives only (no images): forest → canyon ground, pines,
-- canyon strata, river, finish arena, lobby dome, the DropIn arc with numbered start pins, the 5 lines (rounded
-- segments of a Catmull-Rom curve), a rider dot running down the selected line, race gates.
-- Props: w, h (px), orient "down" (lobby on top, = V2_top.png) | "right" (lobby on the left), lines (V2.Resolve),
--   selected (line id), onSelect(id), locked ({[id] = true} → faint line + lock on the pin), pins (default true),
--   runner (bool), mini (thumbnail: thin lines, no texture / pins / labels), only (id: just that line in colour, the
--   rest grey — thumbnails of the list variant), gatesOn (line id) + gates (count) → race gates, position, anchor,
--   corner (16), zIndex (base, default 2), dim (bool: whole scheme greyed, e.g. a locked map).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local FxClock = require(ui.util.FxClock)
local StrokeText = require(ui.components.StrokeText)
local V2 = require(script.Parent.V2)
local Marks = require(script.Parent.Marks)
local Unlock = require(script.Parent.Unlock)

local e = React.createElement
local rgb = Color3.fromRGB

local C = {
	forest = { rgb(92, 170, 92), rgb(52, 128, 70), rgb(36, 100, 58) },
	pine = rgb(24, 78, 44),
	canyon = { rgb(246, 178, 108), rgb(228, 136, 74), rgb(204, 104, 56) },
	strata = rgb(150, 64, 34),
	wall = rgb(110, 40, 22),
	river = { rgb(120, 210, 255), rgb(50, 150, 235) },
	arena = { rgb(244, 206, 150), rgb(226, 170, 110) },
	edge = rgb(16, 30, 40),
	grey = rgb(190, 196, 210),
	arc = rgb(255, 255, 255),
}

local PIN_COL = 92 -- "right": x of the pin column (px)

local function proj(o: string, w: number, h: number, x: number, y: number): Vector2
	local B = V2.Bounds
	local x0, x1 = B.x0, B.x1
	if o == "right" then -- on its side the scheme is short across: zoom the across axis a bit
		x0, x1 = -1680, 1680
	end
	local u = (x - x0) / (x1 - x0)
	local v = (y - B.y0) / (B.y1 - B.y0)
	if o == "right" then
		return Vector2.new(v * w, u * h)
	end
	return Vector2.new(u * w, v * h)
end

-- a band of the slope between y = a and y = b (studs), across the whole width
local function band(o: string, w: number, h: number, a: number, b: number)
	local B = V2.Bounds
	local va, vb = (a - B.y0) / (B.y1 - B.y0), (b - B.y0) / (B.y1 - B.y0)
	if o == "right" then
		return UDim2.fromOffset(va * w, 0), UDim2.fromOffset((vb - va) * w, h)
	end
	return UDim2.fromOffset(0, va * h), UDim2.fromOffset(w, (vb - va) * h)
end

local function seg(a: Vector2, b: Vector2, t: number, color: Color3, z: number, tr: number?)
	local d = b - a
	local mid = (a + b) / 2
	return e("Frame", {
		Size = UDim2.fromOffset(d.Magnitude + t * 0.9, t),
		Position = UDim2.fromOffset(mid.X, mid.Y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = math.deg(math.atan2(d.Y, d.X)),
		BackgroundColor3 = color,
		BackgroundTransparency = tr or 0,
		BorderSizePixel = 0,
		ZIndex = z,
	}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end

local function polyline(pts, t: number, color: Color3, z: number, kids, prefix: string, tr: number?)
	for i = 1, #pts - 1 do
		kids[prefix .. i] = seg(pts[i], pts[i + 1], t, color, z, tr)
	end
end

local function toPx(o, w, h, studs)
	local out = {}
	for i, p in studs do
		out[i] = proj(o, w, h, p.X, p.Y)
	end
	return out
end

-- cumulative arc length → point at distance s
local function measure(pts)
	local acc = { 0 }
	for i = 2, #pts do
		acc[i] = acc[i - 1] + (pts[i] - pts[i - 1]).Magnitude
	end
	return acc
end
local function at(pts, acc, s: number): (Vector2, Vector2)
	local n = #pts
	if s <= 0 then
		return pts[1], (pts[2] - pts[1]).Unit
	end
	for i = 2, n do
		if acc[i] >= s then
			local k = (s - acc[i - 1]) / math.max(1e-3, acc[i] - acc[i - 1])
			local d = pts[i] - pts[i - 1]
			return pts[i - 1] + d * k, if d.Magnitude > 0 then d.Unit else Vector2.new(0, 1)
		end
	end
	return pts[n], (pts[n] - pts[n - 1]).Unit
end

-- white rider dot running down the selected line (≈ 3.2 s, short rest at the river), alive even when idle
local function Runner(props)
	local pts = props.pts
	local pos, setPos = React.useBinding(pts[1])
	React.useEffect(function()
		local acc = measure(pts)
		local total = acc[#acc]
		local t0 = os.clock()
		local period = 3.4
		return FxClock.add(function(now)
			local k = ((now - t0) % (period + 0.6)) / period
			local p = at(pts, acc, math.min(1, k) * total)
			setPos(p)
		end)
	end, { pts })
	local s = props.size or 18
	return e("Frame", {
		Size = UDim2.fromOffset(s, s),
		Position = pos:map(function(p)
			return UDim2.fromOffset(p.X, p.Y)
		end),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = props.zIndex,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		S = e("UIStroke", { Color = props.color, Thickness = 3 }),
		Halo = e("Frame", {
			Size = UDim2.fromScale(2.1, 2.1),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.7,
			ZIndex = props.zIndex - 1,
		}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
	})
end

-- ground: forest, pines, canyon + strata + side walls, river, finish arena with a checker strip
local function Ground(props)
	local o, w, h, mini = props.orient, props.w, props.h, props.mini
	local z = props.zIndex
	local kids = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, props.corner) }),
	}
	local B = V2.Bounds
	local p, s = band(o, w, h, B.y0, V2.ForestEnd)
	local rot = if o == "right" then 0 else 90 -- gradient down the slope
	kids.Forest = e("Frame", { Position = p, Size = s, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z }, {
		G = e("UIGradient", { Color = Theme.Seq(C.forest), Rotation = rot }),
	})
	p, s = band(o, w, h, V2.ForestEnd, V2.River - 70)
	kids.Canyon = e("Frame", { Position = p, Size = s, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z }, {
		G = e("UIGradient", { Color = Theme.Seq(C.canyon), Rotation = rot }),
	})
	kids.Walls = e("Frame", { Position = p, Size = s, BackgroundColor3 = C.wall, BorderSizePixel = 0, ZIndex = z + 1 }, {
		G = e("UIGradient", {
			Rotation = if o == "right" then 90 else 0, -- across the slope
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(0.16, 1),
				NumberSequenceKeypoint.new(0.84, 1),
				NumberSequenceKeypoint.new(1, 0.2),
			}),
		}),
	})
	p, s = band(o, w, h, V2.River - 70, V2.River + 70)
	kids.River = e("Frame", { Position = p, Size = s, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z + 1 }, {
		G = e("UIGradient", { Color = Theme.Seq(C.river), Rotation = rot }),
	})
	p, s = band(o, w, h, V2.River + 70, B.y1)
	kids.Arena = e("Frame", { Position = p, Size = s, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z }, {
		G = e("UIGradient", { Color = Theme.Seq(C.arena), Rotation = rot }),
	})
	if not mini then
		-- pines: deterministic scatter in the forest (darker dots)
		for i = 1, 46 do
			local x = ((i * 7919) % 3400) - 1700
			local y = ((i * 104729) % 3000) + 80
			local q = proj(o, w, h, x, y)
			local r = 9 + (i % 4) * 3
			kids["Pine" .. i] = e("Frame", {
				Size = UDim2.fromOffset(r, r),
				Position = UDim2.fromOffset(q.X, q.Y),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = C.pine,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				ZIndex = z + 1,
			}, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		-- canyon strata: thin darker lines across the slope
		local k = 0
		for y = V2.ForestEnd + 220, V2.River - 160, 260 do
			k += 1
			local a = proj(o, w, h, B.x0, y + (k % 2) * 40)
			local b = proj(o, w, h, B.x1, y - (k % 2) * 40)
			kids["Strata" .. k] = seg(a, b, 3, C.strata, z + 1, 0.55)
		end
		-- finish: checker strip on the arena
		local fa, fb = proj(o, w, h, -520, 6080), proj(o, w, h, 520, 6080)
		local n = 12
		for i = 0, n - 1 do
			local c = fa:Lerp(fb, (i + 0.5) / n)
			kids["Chk" .. i] = e("Frame", {
				Size = UDim2.fromOffset(9, 9),
				Position = UDim2.fromOffset(c.X, c.Y),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = if i % 2 == 0 then Color3.new(1, 1, 1) else Theme.Color.Ink,
				BorderSizePixel = 0,
				ZIndex = z + 2,
			})
		end
	end
	return e("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.arena[1],
		BorderSizePixel = 0,
		GroupTransparency = if props.dim then 0.35 else 0,
		ZIndex = z,
	}, kids)
end

local function Scheme(props)
	local o = props.orient or "down"
	local w, h = props.w, props.h
	local mini = props.mini == true
	local z = props.zIndex or 2
	local corner = props.corner or 16
	local lines = props.lines or {}
	local sel = props.selected
	local locked = props.locked or {}
	local showPins = props.pins ~= false and not mini

	-- px geometry, recomputed only when the size / orientation / data change
	local geo = React.useMemo(function()
		local g = {}
		for _, l in lines do
			local studs = V2.Smooth(l.path, if mini then 2 else 4)
			g[l.id] = toPx(o, w, h, studs)
		end
		return g
	end, { w, h, o, lines } :: { any })

	local kids = {
		Ground = e(Ground, { orient = o, w = w, h = h, mini = mini, corner = corner, zIndex = z, dim = props.dim }),
		Rim = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z + 12 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, corner) }),
			S = e("UIStroke", { Color = C.edge, Thickness = if mini then 2 else 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		}),
	}

	-- lines: unselected first (each in its own CanvasGroup so a faded line does not darken at the joints), then the
	-- selected one on top over a white outline
	local lz = z + 4
	for _, l in lines do
		local pts = geo[l.id]
		if pts then
			local d = Theme.Diff[l.diff] or Theme.Diff.green
			local isSel = l.id == sel
			local faint = locked[l.id] or (props.only ~= nil and props.only ~= l.id)
			local color = if props.only ~= nil and props.only ~= l.id then C.grey else d.color
			local t = if mini then (if props.only == l.id then 4 else 2.5) else (if isSel then 9 else 6)
			local g = {}
			if isSel and not mini then
				polyline(pts, t + 7, Color3.new(1, 1, 1), 1, g, "W")
				polyline(pts, t + 11, d.edge, 0, g, "E", 0.55)
			end
			polyline(pts, t, color, 2, g, "L")
			if mini or not faint and isSel then
				kids["Line" .. l.index] = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = lz + (if isSel or props.only == l.id then 2 else 0) }, g)
			else
				kids["Line" .. l.index] = e("CanvasGroup", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					GroupTransparency = if faint then 0.55 elseif sel ~= nil then 0.3 else 0,
					ZIndex = lz,
				}, g)
			end
		end
	end

	-- race gates on one line: white bars across the line + small numbers, the last one = finish
	if props.gatesOn and geo[props.gatesOn] and (props.gates or 0) > 0 then
		local pts = geo[props.gatesOn]
		local acc = measure(pts)
		local total = acc[#acc]
		local n = props.gates
		for i = 1, n do
			local p, dir = at(pts, acc, total * (i / (n + 0.6)))
			local nrm = Vector2.new(-dir.Y, dir.X)
			local len = if mini then 12 else 26
			kids["Gate" .. i] = seg(p - nrm * len / 2, p + nrm * len / 2, if mini then 3 else 6, Color3.new(1, 1, 1), lz + 4)
			kids["GateE" .. i] = seg(p - nrm * (len / 2 + 2), p + nrm * (len / 2 + 2), if mini then 5 else 10, Theme.Color.Ink, lz + 3)
			if not mini then
				local lp = p + nrm * (len / 2 + 16)
				kids["GateN" .. i] = e(StrokeText, {
					text = tostring(i),
					textSize = 18,
					thickness = 2,
					size = UDim2.fromOffset(24, 22),
					position = UDim2.fromOffset(lp.X, lp.Y),
					anchor = Vector2.new(0.5, 0.5),
					zIndex = lz + 5,
				})
			end
		end
	end

	if not mini then
		-- lobby dome + the DropIn arc through the start pins
		local lob = proj(o, w, h, V2.Lobby.x, V2.Lobby.y)
		local arcStuds = {}
		for _, l in lines do
			table.insert(arcStuds, { l.path[1][1], l.path[1][2] })
		end
		if #arcStuds >= 2 and o ~= "right" then
			table.sort(arcStuds, function(a, b)
				return a[1] < b[1]
			end)
			local arc = toPx(o, w, h, V2.Smooth(arcStuds, 5))
			polyline(arc, 5, C.arc, lz - 1, kids, "Arc", 0.25)
		end
		kids.Lobby = e("Frame", {
			Size = if o == "right" then UDim2.fromOffset(40, math.min(170, h - 40)) else UDim2.fromOffset(112, 40),
			Position = if o == "right" then UDim2.fromOffset(28, h / 2) else UDim2.fromOffset(lob.X, lob.Y),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = lz + 6,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			S = e("UIStroke", { Color = C.edge, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			T = e(StrokeText, {
				text = "LOBBY",
				textSize = 20,
				thickness = 0,
				color = C.edge,
				size = UDim2.fromOffset(112, 40),
				position = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5),
				rotation = if o == "right" then -90 else 0,
				zIndex = lz + 7,
			}),
		})
		-- zone labels on the edge of the scheme
		local function label(key, text, x, y)
			local q = proj(o, w, h, x, y)
			kids[key] = e(StrokeText, {
				text = text,
				textSize = 18,
				thickness = 2,
				color = Color3.new(1, 1, 1),
				transparency = 0.15,
				size = UDim2.fromOffset(120, 22),
				position = UDim2.fromOffset(q.X, q.Y),
				anchor = Vector2.new(0.5, 0.5),
				rotation = if o == "right" then 0 else 0,
				zIndex = lz - 2,
			})
		end
		if o == "down" then
			label("LForest", "FOREST", -1360, 1150)
			label("LCanyon", "CANYON", -1360, 4700)
			label("LFinish", "FINISH", 0, 6200)
		else
			label("LForest", "FOREST", -1500, 1700)
			label("LCanyon", "CANYON", -1500, 4600)
			label("LFinish", "FINISH", 1250, 6100)
		end
	end

	-- the rider dot
	if props.runner and sel and geo[sel] then
		local l
		for _, x in lines do
			if x.id == sel then
				l = x
			end
		end
		kids.Runner = e(Runner, { pts = geo[sel], color = (Theme.Diff[l and l.diff or "green"] or Theme.Diff.green).edge, zIndex = lz + 8, size = if mini then 10 else 18 })
	end

	-- start pins (numbered trail marks on the DropIn arc), finger-sized hit area. On its side ("right") the arc is too
	-- short across → the pins stand in an even column next to the lobby, a short white lead goes to the line start
	if showPins then
		local hit = props.pinHit or 72
		local n = #lines
		for _, l in lines do
			local isSel = l.id == sel
			local q = proj(o, w, h, l.path[1][1], l.path[1][2])
			if o == "right" then
				local start = q
				q = Vector2.new(PIN_COL, h * (l.index - 0.5) / n)
				kids["Lead" .. l.index] = seg(q, start, 4, C.arc, lz - 1, 0.2)
			end
			kids["Pin" .. l.index] = e("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(hit, hit),
				Position = UDim2.fromOffset(q.X, q.Y),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = lz + 9 + (if isSel then 2 else 0),
				[React.Event.Activated] = function()
					if props.onSelect then
						props.onSelect(l.id)
					end
				end,
			}, {
				Mark = e(Marks.Diff, {
					diff = l.diff,
					n = l.index,
					size = if isSel then 50 else 38,
					position = UDim2.fromScale(0.5, 0.5),
					zIndex = lz + 10 + (if isSel then 2 else 0),
				}),
				Ring = isSel and e("Frame", {
					Size = UDim2.fromOffset(66, 66),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					ZIndex = lz + 10,
				}, {
					G = e(Unlock.RoundGlow, { color = Color3.new(1, 1, 1), thickness = 4, corner = 33, zIndex = lz + 10 }),
				}) or nil,
				Lock = locked[l.id] and e(Unlock.PinLock, { position = UDim2.new(0.5, 20, 0.5, -20), zIndex = lz + 14 }) or nil,
			})
		end
	end

	return e("Frame", {
		Size = UDim2.fromOffset(w, h),
		Position = props.position,
		AnchorPoint = props.anchor,
		BackgroundTransparency = 1,
		ZIndex = z,
	}, kids)
end

return Scheme
