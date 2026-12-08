--!nonstrict
-- Dev/ShowcaseDriver (owner: vfx) — animates workspace.VfxShowcase (DevOnly). Studio only.
--   Play: started by Dev/Showcase.client.luau on the CLIENT (particle :Emit() from the server is not replicated —
--         that is why the old server Script showed nothing in Play).
--   Edit: Command Bar / execute_luau:
--         require(game.StarterPlayer.StarterPlayerScripts.Client.Dev.ShowcaseDriver:Clone()).Run()
--         (scripts don't run in Edit; lives MAX_HOURS, a new Run replaces the old one).
-- Burst units (Mount attr Burst) Emit every 2 s, trail movers (Mover / Circle) slide, cosmetic one-shots
-- (Mount attrs CosSlot / CosId) play through Shared.FxShapes → FxPro every 2.6 s (finishers 3.4 s).
-- _G.VfxShowcaseShapes = FxShapes (SetTimeScale(0) freezes everything for screenshots).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local Driver = {}
local MAX_HOURS = 8

local function loadFx()
	local FxShapes, FxPro
	local ok, err = pcall(function()
		if RunService:IsRunning() then
			FxShapes = require(RS.Shared.FxShapes)
			FxPro = require(RS.Shared.FxPro)
		else
			local f = Instance.new("Folder") -- Edit: fresh copies (require caches per instance; picks up Rojo edits)
			RS.Shared.FxCosmetic:Clone().Parent = f
			local p = RS.Shared.FxPro:Clone()
			p.Parent = f
			local m = RS.Shared.FxShapes:Clone()
			m.Parent = f
			FxShapes = require(m)
			FxPro = require(p)
		end
	end)
	if not ok then
		warn("[Showcase] FxShapes load failed:", err)
	end
	return FxShapes, FxPro
end

function Driver.Run(): string
	if not RunService:IsStudio() then
		return "not studio"
	end
	if RunService:IsRunning() and RunService:IsServer() then
		return "server: skipped (client drives the showcase)"
	end
	local root = workspace:FindFirstChild("VfxShowcase")
	if not root then
		return "no workspace.VfxShowcase"
	end
	local FxShapes, FxPro = loadFx()
	_G.VfxShowcaseShapes = FxShapes
	if FxPro then
		-- 12 units repeat every 2.6–3.4 s with life up to ~2.5 s → ~12 live at once; game default is 10
		FxPro.MAX_LIVE = math.max(FxPro.MAX_LIVE or 10, 28)
	end
	if FxShapes then
		FxShapes.MAX_FX = math.max(FxShapes.MAX_FX or 8, 16)
	end
	-- vfx-auras (11.11): ряд «Board Auras» — модели досок с тегом BoardAura. Play: их ведёт Vfx/BoardAura.client;
	-- Edit: свежая копия Shared.BoardAura, Apply("Showcase") + ручной Emit (Studio не симулирует эмиттеры в Edit).
	if not RunService:IsRunning() and RS.Shared:FindFirstChild("BoardAura") then
		local okA, errA = pcall(function()
			local f = Instance.new("Folder")
			local mod = RS.Shared.BoardAura:Clone()
			mod.Parent = f
			local BoardAura = require(mod)
			local n = 0
			for _, m in game:GetService("CollectionService"):GetTagged(BoardAura.TAG) do
				if m:IsA("Model") and m:IsDescendantOf(root) then
					if BoardAura.Apply(m, "Showcase") then
						n += 1
					end
				end
			end
			BoardAura.Start({ editEmit = true })
			_G.VfxShowcaseAura = BoardAura
			print("[Showcase] board auras (Edit):", n)
		end)
		if not okA then
			warn("[Showcase] BoardAura failed:", errA)
		end
	end
	local token = tostring(os.clock()) .. "_" .. tostring(math.random(1, 1e9))
	_G.VfxShowcaseToken = token -- local (not an attribute: the server copy of the folder must not be touched)
	if not RunService:IsRunning() then
		root:SetAttribute("_DriverToken", token) -- Edit: stops a loop of the old tools/vfx_showcase_driver.luau
	end
	local nextShape = {}
	local maxTicks = MAX_HOURS * 3600 * 30
	local t0, nextBurst = os.clock(), 0
	task.spawn(function()
		for _ = 1, maxTicks do
			if _G.VfxShowcaseToken ~= token then
				return
			end
			if not root.Parent then
				root = workspace:FindFirstChild("VfxShowcase")
				if not root then
					task.wait(1)
					continue
				end
			end
			local t = os.clock() - t0
			local burstNow = t >= nextBurst
			local cos = RS:FindFirstChild("Assets") and RS.Assets:FindFirstChild("Vfx") and RS.Assets.Vfx:FindFirstChild("Cosmetic")
			for _, unit in root:GetChildren() do
				local m = unit:FindFirstChild("Mount")
				if not (m and m:IsA("BasePart")) then
					continue
				end
				local base = m:GetAttribute("_Base")
				if m:GetAttribute("Circle") and base then
					m.CFrame = base * CFrame.Angles(0, -t * 1.5, 0) * CFrame.new(m:GetAttribute("Circle"), 0, 0)
				elseif m:GetAttribute("Mover") and base then
					m.CFrame = base * CFrame.new(math.sin(t * 1.6) * 6, math.sin(t * 3.1) * 0.4, 0)
				end
				if burstNow and m:GetAttribute("Burst") then
					for _, e in m:GetDescendants() do
						if e:IsA("ParticleEmitter") then
							local n = e:GetAttribute("Emit") or 1
							local d = e:GetAttribute("Delay")
							if type(d) == "number" and d > 0 then
								task.delay(d, function()
									if e.Parent then
										e:Emit(n)
									end
								end)
							else
								e:Emit(n)
							end
						end
					end
				end
				local id = m:GetAttribute("CosId")
				if id and cos and FxShapes and FxShapes.TimeScale > 0 then
					local due = nextShape[unit] or (m:GetAttribute("Phase") or 0)
					if t >= due then
						nextShape[unit] = t + (if m:GetAttribute("CosSlot") == "CrashFinisher" then 3.4 else 2.6)
						local sf = cos:FindFirstChild(m:GetAttribute("CosSlot"))
						local tpl = sf and sf:FindFirstChild(id)
						if tpl then
							local ok, err = pcall(FxShapes.Play, tpl, { pos = m.Position, follow = m, rider = unit:FindFirstChild("Dummy"), isLocal = false })
							if not ok then
								warn("[Showcase] " .. id, err)
							end
						end
					end
				end
			end
			if burstNow then
				nextBurst = t + 2
			end
			task.wait(1 / 30)
		end
	end)
	return "showcase driver running (" .. (if RunService:IsRunning() then "Play/client" else "Edit") .. ")"
end

function Driver.Stop()
	_G.VfxShowcaseToken = nil
end

return Driver
