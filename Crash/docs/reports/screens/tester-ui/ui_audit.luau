-- Crash V2 UI audit (READ-ONLY). Paste into Studio execute_luau (Edit preview or Play client).
-- Usage:  return _G.UIAuditRun(label, {gui = <ScreenGui>, realScale = 1.0417, maxLines = 40})
-- Walks a ScreenGui (PlayerGui.CrashV2 in Play, StarterGui._UIStyleV2 in the Edit preview) and reports:
--   clipped (by ClipsDescendants / ScrollingFrame on the non-scroll axis), outside-canvas, off-screen,
--   text-overflow (TextBounds > box), small-target (< 44 pt on the target device), button-overlap,
--   text-overlap, model-clipped (3D model cut by its ViewportFrame), occluded (button/text under another
--   blocking object, via GetGuiObjectsAtPosition), chips-touch (small text plates closer than 5 units).
-- It also reports ScrollingFrames whose content is taller than the window (needs scrolling) and the
-- buttons cut by the scroll window edge at CanvasPosition 0 ("scroll-cut").
local function bbox(g)
	local c = g.AbsolutePosition + g.AbsoluteSize / 2
	local r = math.rad(g.AbsoluteRotation)
	local hw, hh = g.AbsoluteSize.X / 2, g.AbsoluteSize.Y / 2
	local w = math.abs(math.cos(r)) * hw + math.abs(math.sin(r)) * hh
	local h = math.abs(math.sin(r)) * hw + math.abs(math.cos(r)) * hh
	return { x0 = c.X - w, y0 = c.Y - h, x1 = c.X + w, y1 = c.Y + h }
end
local function inter(a, b)
	local x0, y0, x1, y1 = math.max(a.x0, b.x0), math.max(a.y0, b.y0), math.min(a.x1, b.x1), math.min(a.y1, b.y1)
	if x1 <= x0 or y1 <= y0 then
		return nil
	end
	return { x0 = x0, y0 = y0, x1 = x1, y1 = y1 }
end
local function area(r)
	return r and (r.x1 - r.x0) * (r.y1 - r.y0) or 0
end
local function hasImage(g)
	if g.Image ~= "" then
		return true
	end
	local ok, v = pcall(function()
		return g.ImageContent
	end)
	return ok and v ~= nil and v.SourceType ~= Enum.ContentSourceType.None
end
local function painted(g)
	if g:IsA("TextLabel") or g:IsA("TextButton") then
		if g.Text ~= "" and g.TextTransparency < 0.95 then
			return "text"
		end
		if g.BackgroundTransparency < 0.95 then
			return "bg"
		end
	elseif g:IsA("ImageLabel") or g:IsA("ImageButton") then
		if g.ImageTransparency < 0.95 and hasImage(g) then
			return "image"
		end
		if g.BackgroundTransparency < 0.95 then
			return "bg"
		end
	elseif g:IsA("ViewportFrame") then
		return "viewport"
	elseif (g:IsA("Frame") or g:IsA("ScrollingFrame")) and g.BackgroundTransparency < 0.95 then
		return "bg"
	end
	return nil
end
local function sides(r, clip)
	local s = {}
	if r.x0 < clip.x0 - 1 then table.insert(s, string.format("L%.0f", clip.x0 - r.x0)) end
	if r.x1 > clip.x1 + 1 then table.insert(s, string.format("R%.0f", r.x1 - clip.x1)) end
	if r.y0 < clip.y0 - 1 then table.insert(s, string.format("T%.0f", clip.y0 - r.y0)) end
	if r.y1 > clip.y1 + 1 then table.insert(s, string.format("B%.0f", r.y1 - clip.y1)) end
	return table.concat(s, ",")
end
local FX = { Rays = 1, Glow = 1, Shine = 1, Sparkle = 1, Burst = 1 }

function _G.UIAuditRun(label, o)
	o = o or {}
	local gui = o.gui
	local units = gui:FindFirstChild("Units", true)
	local view = gui:FindFirstChild("View", true) or gui
	local u = units and units:FindFirstChild("S") and units.S.Scale or 1
	local screen = {
		x0 = view.AbsolutePosition.X, y0 = view.AbsolutePosition.Y,
		x1 = view.AbsolutePosition.X + view.AbsoluteSize.X, y1 = view.AbsolutePosition.Y + view.AbsoluteSize.Y,
	}
	local realScale = o.realScale or 1.0417
	local minUnits = 44 / realScale
	local issues = {}
	local function rp(g)
		local t, c = {}, g
		while c and c ~= gui do table.insert(t, 1, c.Name) c = c.Parent end
		return (table.concat(t, "."):gsub("^Letterbox%.View%.Units%.", ""):gsub("^View%.Units%.", ""))
	end
	local function add(sev, kind, g, msg)
		local last = g.Name
		if FX[last] then return end
		table.insert(issues, { sev = sev, kind = kind, path = rp(g), msg = msg })
	end
	local function inVF(g)
		local c = g.Parent
		while c and c ~= gui do
			if c:IsA("ViewportFrame") or c:IsA("SurfaceGui") then return true end
			c = c.Parent
		end
		return false
	end
	local function shown(g)
		local c = g
		while c and c ~= gui do
			if c:IsA("GuiObject") and not c.Visible then return false end
			local us = c:FindFirstChildOfClass("UIScale")
			if us and us.Scale < 0.2 then return false end
			c = c.Parent
		end
		return true
	end
	-- HUD slides off-screen while a window is open: ignore it then
	local hud = units and units:FindFirstChild("Hud")
	local winOpen = false
	if units then
		for _, c in units:GetChildren() do
			if c:IsA("GuiObject") and not ({ Hud = 1, Depth = 1, Top = 1, Banner = 1 })[c.Name] then winOpen = true end
		end
	end
	local function skip(g)
		if g.Name == "Dim" or inVF(g) then return true end
		if winOpen and hud and g:IsDescendantOf(hud) then return true end
		return false
	end
	local function clipOf(g)
		local clip, sf = nil, nil
		local c = g.Parent
		while c and c ~= gui do
			if c:IsA("GuiObject") then
				local r
				if c:IsA("ScrollingFrame") then
					local win, cv = c.AbsoluteWindowSize, c.AbsoluteCanvasSize
					r = { x0 = c.AbsolutePosition.X, y0 = c.AbsolutePosition.Y, x1 = c.AbsolutePosition.X + win.X, y1 = c.AbsolutePosition.Y + win.Y }
					if cv.Y > win.Y + 1 then r.y0, r.y1 = -1e9, 1e9 end
					if cv.X > win.X + 1 then r.x0, r.x1 = -1e9, 1e9 end
					sf = sf or c
				elseif c.ClipsDescendants then
					r = bbox(c)
				end
				if r then
					clip = clip and inter(clip, r) or r
					if not clip then return nil, sf end
				end
			end
			c = c.Parent
		end
		return clip or { x0 = -1e9, y0 = -1e9, x1 = 1e9, y1 = 1e9 }, sf
	end
	local items = {}
	for _, g in gui:GetDescendants() do
		if g:IsA("GuiObject") and not skip(g) then
			local k = painted(g)
			if k and g.AbsoluteSize.X > 0.5 and g.AbsoluteSize.Y > 0.5 and shown(g) then
				table.insert(items, { g = g, kind = k, r = bbox(g) })
			end
		end
	end
	-- 1. clipping / canvas / screen / scroll-cut
	for _, it in items do
		local g, r = it.g, it.r
		local clip, sf = clipOf(g)
		if clip == nil then
			add("major", "clipped-away", g, "fully outside a clipping ancestor")
		else
			local vis, tot = area(inter(r, clip)), area(r)
			if tot > 0 and vis / tot < 0.97 then
				local sev = (g:IsA("GuiButton") or it.kind == "text") and "major" or "minor"
				if vis / tot < 0.5 then sev = "major" end
				add(sev, "clipped", g, string.format("%s visible %.0f%% cut %s%s", it.kind, 100 * vis / tot, sides(r, clip), g:IsA("GuiButton") and " BUTTON" or ""))
			end
		end
		if sf then
			local org, cv = sf.AbsolutePosition - sf.CanvasPosition, sf.AbsoluteCanvasSize
			local cr = { x0 = org.X, y0 = org.Y, x1 = org.X + cv.X, y1 = org.Y + cv.Y }
			if r.x0 < cr.x0 - 2 or r.y0 < cr.y0 - 2 or r.x1 > cr.x1 + 2 or r.y1 > cr.y1 + 2 then
				add(g:IsA("GuiButton") and "major" or "minor", "outside-canvas", sf, string.format("%s '%s' outside CanvasSize %s", it.kind, g.Name, sides(r, cr)))
			end
			-- scroll window cut on the scroll axis at the current CanvasPosition
			local win = { x0 = sf.AbsolutePosition.X, y0 = sf.AbsolutePosition.Y, x1 = sf.AbsolutePosition.X + sf.AbsoluteWindowSize.X, y1 = sf.AbsolutePosition.Y + sf.AbsoluteWindowSize.Y }
			local vis = area(inter(r, win)) / math.max(1, area(r))
			if g:IsA("GuiButton") and g.Active and vis > 0.02 and vis < 0.97 and g.AbsoluteSize.X / u < 700 then
				add("major", "scroll-cut", g, string.format("BUTTON %.0f%% visible at scroll %.0f (window edge %s)", 100 * vis, sf.CanvasPosition.Y / u, sides(r, win)))
			elseif g:IsA("GuiButton") and g.Active and vis <= 0.02 then
				add("minor", "scroll-hidden", g, "BUTTON entirely below/above the scroll window at scroll 0 (needs scrolling)")
			end
		end
		if not (o.noScreen and o.noScreen(g)) then
			if area(inter(r, screen)) / math.max(1, area(r)) < 0.98 then
				add(g:IsA("GuiButton") and "major" or "minor", "off-screen", g, string.format("%s %s outside screen", it.kind, sides(r, screen)))
			end
		end
	end
	-- 2. text overflow
	for _, it in items do
		local g = it.g
		if it.kind == "text" and not g.TextScaled then
			local tb, ab = g.TextBounds, g.AbsoluteSize
			local msg
			if g.TextWrapped then
				if tb.Y > ab.Y + 2 then msg = string.format("wrapped %.0fx%.0f in %.0fx%.0f", tb.X, tb.Y, ab.X, ab.Y) end
			elseif tb.X > ab.X + 2 then
				msg = string.format("text %.0fx%.0f wider than box %.0fx%.0f (+%.0f%%)", tb.X, tb.Y, ab.X, ab.Y, 100 * (tb.X / ab.X - 1))
			end
			if msg and g.Name == "Main" or (msg and not g.Parent:FindFirstChild("Main")) then
				add("major", "text-overflow", g, ("'%s' "):format(g.Text:sub(1, 34)) .. msg)
			end
		end
	end
	-- 3. touch targets
	for _, it in items do
		local g = it.g
		if g:IsA("GuiButton") and g.Active and g.AbsoluteSize.X / u < 700 then
			local w, h = g.AbsoluteSize.X / u, g.AbsoluteSize.Y / u
			if math.min(w, h) < minUnits - 0.3 then
				add("major", "small-target", g, string.format("%.0fx%.0f units = %.0fx%.0f pt on target (<44)", w, h, w * realScale, h * realScale))
			end
		end
	end
	-- 4. button overlap
	local btns = {}
	for _, it in items do
		if it.g:IsA("GuiButton") and it.g.Active and it.g.AbsoluteSize.X / u < 700 then table.insert(btns, it) end
	end
	for i = 1, #btns do
		for j = i + 1, #btns do
			local a, b = btns[i], btns[j]
			if not (a.g:IsDescendantOf(b.g) or b.g:IsDescendantOf(a.g)) then
				local ov, mn = area(inter(a.r, b.r)), math.min(area(a.r), area(b.r))
				if mn > 0 and ov / mn > 0.08 then
					add("major", "button-overlap", a.g, string.format("overlaps button %s by %.0f%%", rp(b.g), 100 * ov / mn))
				end
			end
		end
	end
	-- 5. text overlap (dedupe stroke copies)
	local texts = {}
	for _, it in items do
		local g = it.g
		if it.kind == "text" then
			local tb = g.TextBounds
			local cx = g.AbsolutePosition.X + g.AbsoluteSize.X / 2
			if g.TextXAlignment == Enum.TextXAlignment.Left then cx = g.AbsolutePosition.X + tb.X / 2
			elseif g.TextXAlignment == Enum.TextXAlignment.Right then cx = g.AbsolutePosition.X + g.AbsoluteSize.X - tb.X / 2 end
			local cy = g.AbsolutePosition.Y + g.AbsoluteSize.Y / 2
			local t = { g = g, text = g.Text, r = { x0 = cx - tb.X / 2, y0 = cy - tb.Y / 2, x1 = cx + tb.X / 2, y1 = cy + tb.Y / 2 } }
			local dup = false
			for _, q in texts do
				if q.text == t.text and math.abs((q.r.x0 + q.r.x1) / 2 - cx) < 10 * u and math.abs((q.r.y0 + q.r.y1) / 2 - cy) < 10 * u then dup = true break end
			end
			if not dup then table.insert(texts, t) end
		end
	end
	for i = 1, #texts do
		for j = i + 1, #texts do
			local a, b = texts[i], texts[j]
			local ov, mn = area(inter(a.r, b.r)), math.min(area(a.r), area(b.r))
			if mn > 0 and ov / mn > 0.06 then
				add("major", "text-overlap", a.g, string.format("'%s' overlaps '%s' (%s) by %.0f%%", a.text:sub(1, 24), b.text:sub(1, 24), rp(b.g), 100 * ov / mn))
			end
		end
	end
	-- 6. 3D models cut by their ViewportFrame
	for _, vf in gui:GetDescendants() do
		if vf:IsA("ViewportFrame") and vf.CurrentCamera and shown(vf) and not (winOpen and hud and vf:IsDescendantOf(hud)) and vf.AbsoluteSize.X > 4 then
			local cam = vf.CurrentCamera
			local aspect = vf.AbsoluteSize.X / vf.AbsoluteSize.Y
			local th = math.tan(math.rad(cam.FieldOfView) / 2)
			local mnx, mxx, mny, mxy, n = 9, -9, 9, -9, 0
			for _, p in vf:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.95 and p.Size.Magnitude > 0.2 then
					local hs = p.Size / 2
					for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
						local pc = cam.CFrame:PointToObjectSpace(p.CFrame * Vector3.new(hs.X * sx, hs.Y * sy, hs.Z * sz))
						local d = -pc.Z
						if d > 0.01 then
							local nx, ny = pc.X / (d * th * aspect), pc.Y / (d * th)
							mnx, mxx, mny, mxy, n = math.min(mnx, nx), math.max(mxx, nx), math.min(mny, ny), math.max(mxy, ny), n + 1
						end
					end end end
				end
			end
			if n > 0 then
				local s = {}
				if mxy > 1.04 then table.insert(s, string.format("TOP %.0f%%", (mxy - 1) * 50)) end
				if mny < -1.04 then table.insert(s, string.format("BOTTOM %.0f%%", (-1 - mny) * 50)) end
				if mxx > 1.04 then table.insert(s, string.format("RIGHT %.0f%%", (mxx - 1) * 50)) end
				if mnx < -1.04 then table.insert(s, string.format("LEFT %.0f%%", (-1 - mnx) * 50)) end
				if #s > 0 then add("major", "model-clipped", vf, "3D model cut by its ViewportFrame: " .. table.concat(s, "; ")) end
			end
		end
	end
	-- 7. occlusion (needs the PlayerGui / StarterGui that owns gui)
	local owner = gui.Parent
	local function blocking(x)
		if not x:IsA("GuiObject") then return false end
		if x:IsA("GuiButton") and x.Active then return true end
		if x:IsA("ViewportFrame") then return true end
		if x.Active and not x:IsA("ScrollingFrame") then return true end
		return false
	end
	if owner and owner.GetGuiObjectsAtPosition then
		for _, it in items do
			local g = it.g
			local isBtn = g:IsA("GuiButton") and g.Active and g.AbsoluteSize.X / u < 700
			local isTxt = it.kind == "text" and g.Name == "Main"
			if isBtn or isTxt then
				local c = g.AbsolutePosition + g.AbsoluteSize / 2
				local pts = { c }
				if isBtn then
					local sz = g.AbsoluteSize * 0.3
					pts = { c, c + Vector2.new(-sz.X, 0), c + Vector2.new(sz.X, 0), c + Vector2.new(0, -sz.Y), c + Vector2.new(0, sz.Y) }
				end
				local cov, by = 0, nil
				for _, pt in pts do
					if pt.X >= screen.x0 and pt.X <= screen.x1 and pt.Y >= screen.y0 and pt.Y <= screen.y1 then
						local grp = isTxt and g.Parent or g
						for _, x in owner:GetGuiObjectsAtPosition(pt.X, pt.Y) do
							if x == g then break end
							if not (x:IsDescendantOf(grp) or x == grp or g:IsDescendantOf(x)) and blocking(x) and x:IsDescendantOf(gui) then
								cov += 1 by = x break
							end
						end
					end
				end
				if cov > 0 then
					add(isBtn and "major" or "minor", "occluded", g, string.format("%s '%s' covered at %d/%d sample points by %s", isBtn and "BUTTON" or "text", isTxt and g.Text:sub(1, 20) or g.Name, cov, #pts, by and rp(by) or "?"))
				end
			end
		end
	end
	-- 8. small chips touching
	local plates = {}
	for _, it in items do
		local g = it.g
		local sx, sy = g.AbsoluteSize.X / u, g.AbsoluteSize.Y / u
		if (g:IsA("Frame") or g:IsA("ImageLabel") or g:IsA("TextButton") or g:IsA("ImageButton")) and sx > 20 and sx < 260 and sy > 14 and sy < 60 and g.BackgroundTransparency < 0.5 and g.Name ~= "Fill" then
			for _, d in g:GetDescendants() do
				if d:IsA("TextLabel") and d.Text ~= "" then table.insert(plates, { g = g, t = d.Text }) break end
			end
		end
	end
	for i = 1, #plates do
		for j = i + 1, #plates do
			local a, b = plates[i], plates[j]
			if not (a.g:IsDescendantOf(b.g) or b.g:IsDescendantOf(a.g)) and a.t ~= b.t then
				local A, B = bbox(a.g), bbox(b.g)
				local gx, gy = math.max(B.x0 - A.x1, A.x0 - B.x1), math.max(B.y0 - A.y1, A.y0 - B.y1)
				local gap = math.max(gx, gy) / u
				if gap < 5 and gy < 0 then
					add(gap <= 0.5 and "major" or "minor", "chips-touch", a.g, string.format("'%s' vs '%s' (%s) gap %.1fu", a.t:sub(1, 16), b.t:sub(1, 16), rp(b.g), gap))
				end
			end
		end
	end
	-- report (prune descendants of an already-reported element of the same kind)
	local out = { string.format("== %s: %d painted, scale %.3f, view %.0fx%.0f, issues %d", label, #items, u, view.AbsoluteSize.X, view.AbsoluteSize.Y, #issues) }
	local seen, byKind = {}, {}
	for _, i in issues do
		local k = i.kind .. i.path .. i.msg
		if not seen[k] then
			seen[k] = true
			local drop = false
			for _, p in byKind[i.kind] or {} do
				if i.path:sub(1, #p + 1) == p .. "." then drop = true break end
			end
			if not drop then
				byKind[i.kind] = byKind[i.kind] or {}
				table.insert(byKind[i.kind], i.path)
				table.insert(out, string.format("[%s] %s %s :: %s", i.sev, i.kind, i.path, i.msg))
			end
		end
	end
	local max = o.maxLines or 40
	if #out > max then
		local o2 = {}
		for i = 1, max do o2[i] = out[i] end
		table.insert(o2, "... +" .. (#out - max) .. " more")
		out = o2
	end
	return table.concat(out, "\n")
end
return "UIAuditRun ready"
