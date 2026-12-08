-- KnifeFx.Apply (v3) — вешает скин на нож Kunai. docs/reports/vfx_skins_v3.md
-- Apply.apply(knifeModel, fxName, opts) / Apply.clear(knifeModel) / Apply.setVisible(knifeModel, bool)
-- Шаблон = Folder (FxVersion=3). Атрибуты шаблона:
--   SkinTexture (string rbxassetid) — рисованная текстура поверхности Body (главный слой скина, откатывается в clear);
--   GlowColor, GemColor (Color3) — перекраска Neon-мешей ножа; GlowPulse (с) — пульс энерголинии;
--   DisplayName, Rarity — для магазина / экрана открытия (Assets.Vfx.SkinReveal).
-- Дети шаблона переносятся в Body (Attachment/Beam/ParticleEmitter/Light/Script). Анимация — KnifeFx.Runtime (клиент).
-- Шаблоны собраны под нативный масштаб Kunai (KnifeFx.NativeScale); при другом масштабе эффект масштабируется вместе с ножом.
-- opts.lite = true — без света, частиц ×0.4 (чужие/летящие/дальние ножи). opts.noHighlight — совместимость с v2 (Highlight в v3 нет).
-- opts.textureOnly = true — только текстура и цвета Neon, без навесных элементов и частиц (торчащие в телах ножи, иконки).
local Apply = {}

function Apply.clear(knife: Model)
	local body = knife:FindFirstChild("Body"); if not body then return end
	for _, c in body:GetChildren() do if c:GetAttribute("KnifeFx") then c:Destroy() end end
	for _, n in {"FxScale", "KnifeFxName", "FxHidden", "FxLite", "GlowPulse"} do body:SetAttribute(n, nil) end
	if body:GetAttribute("BaseTexture") ~= nil then
		body.TextureID = body:GetAttribute("BaseTexture"); body:SetAttribute("BaseTexture", nil)
	end
	for _, n in {"Glow", "Gem"} do
		local p = body:FindFirstChild(n)
		if p and p:GetAttribute("BaseColor") then p.Color = p:GetAttribute("BaseColor") end
	end
end

function Apply.apply(knife: Model, fxName: string, opts)
	opts = opts or {}
	local tpl = script.Parent:FindFirstChild(fxName)
	local body = knife:FindFirstChild("Body")
	if not tpl or not tpl:IsA("Folder") or not body then return false end
	Apply.clear(knife)

	local tex = tpl:GetAttribute("SkinTexture")
	if tex and body:IsA("MeshPart") then
		body:SetAttribute("BaseTexture", body.TextureID)
		body.TextureID = tex
	end
	local glow, gem = body:FindFirstChild("Glow"), body:FindFirstChild("Gem")
	for _, p in {glow, gem} do if p and not p:GetAttribute("BaseColor") then p:SetAttribute("BaseColor", p.Color) end end
	if glow and tpl:GetAttribute("GlowColor") then glow.Color = tpl:GetAttribute("GlowColor") end
	if gem and tpl:GetAttribute("GemColor") then gem.Color = tpl:GetAttribute("GemColor") end
	body:SetAttribute("KnifeFxName", fxName)
	if opts.textureOnly then return true end

	local native = script.Parent:GetAttribute("NativeScale") or knife:GetScale()
	local cur = knife:GetScale()
	local rescale = math.abs(cur - native) > 1e-4
	if rescale then knife:ScaleTo(native) end

	local copy = tpl:Clone()
	for _, c in copy:GetChildren() do
		if c:IsA("Highlight") and opts.noHighlight then c:Destroy(); continue end
		if c:IsA("Highlight") then c.Adornee = knife end
		if opts.lite then
			for _, d in c:GetDescendants() do if d:IsA("Light") then d:Destroy() end end
			if c:IsA("Light") then c:Destroy(); continue end
		end
		c:SetAttribute("KnifeFx", fxName)
		c.Parent = body
	end
	copy:Destroy()

	if rescale then
		knife:ScaleTo(cur)
		local k = cur / native
		for _, d in body:GetDescendants() do
			if d:IsA("Light") and (d:GetAttribute("KnifeFx") or (d.Parent and d.Parent:GetAttribute("KnifeFx"))) then d.Range *= k end
		end
	end
	body:SetAttribute("FxScale", if rescale then cur / native else 1)
	body:SetAttribute("FxLite", opts.lite == true)
	body:SetAttribute("GlowPulse", tpl:GetAttribute("GlowPulse"))
	for _, c in body:GetChildren() do
		if c:GetAttribute("KnifeFx") and c:IsA("BaseScript") then c.Enabled = true end
	end
	return true
end

function Apply.setVisible(knife: Model, visible: boolean)
	local body = knife:FindFirstChild("Body"); if not body then return end
	if (body:GetAttribute("FxHidden") == true) == not visible then return end
	body:SetAttribute("FxHidden", not visible)
	for _, c in body:GetChildren() do
		if not c:GetAttribute("KnifeFx") then continue end
		local list = c:GetDescendants(); table.insert(list, c)
		for _, d in list do
			if d:IsA("Beam") or d:IsA("Trail") or d:IsA("Highlight") or d:IsA("Light") then
				if visible then
					if d:GetAttribute("FxWasEnabled") ~= nil then d.Enabled = d:GetAttribute("FxWasEnabled"); d:SetAttribute("FxWasEnabled", nil) end
				else
					d:SetAttribute("FxWasEnabled", d.Enabled); d.Enabled = false
				end
			elseif d:IsA("ParticleEmitter") then
				if not visible then d:Clear() end
			end
		end
	end
end

return Apply
