--!nonstrict
-- FxCards.MachineGun — VFX batch 1 (owner: vfx, 04.11). Replaces Fx.MachineGunShot and the CardHit look for "MachineGun".
-- Look and timing live in READY TEMPLATES (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.MachineGun.
--   Muzzle   — muzzle star flipbook + forward fire jets + sparks + smoke puff + brass casing to the right + light
--   Tracer   — neon bolt + trail + glints (moved by `follow` at 220 st/s, stops at walls / karts)
--   Hit      — on a kart (server CardHit): white star core, anime spark-burst flipbook, ring, sparks, light
--   Ricochet — wall / floor: small spark burst along the surface normal + dust puff
-- Code only clones, positions, emits and cleans up (FxTemplate). Budget per bullet: muzzle ≈ 12, hit ≈ 14 particles.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

-- coder-combat 04.11 (Daniil "bullets too fast, not attached to the car"): speed comes from the server (4th arg,
-- fallback CardConfig.MachineGun.Speed); the tracer starts at the kart's CURRENT muzzle as THIS client sees it
-- (CardConfig.Muzzle on the local chassis), and the muzzle flash rides along with the kart.
local okCC, CardConfig = pcall(require, ReplicatedStorage.Shared:WaitForChild("CardConfig"))
local MG = okCC and CardConfig.Cards and CardConfig.Cards.MachineGun or {}
local SPEED, RANGE = MG.Speed or 130, MG.Range or 200

return function(kit)
	local baseHit = kit.impl.CardHit -- previous CardHit (other cards keep it)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local function MachineGunShot(kart: Model?, from: Vector3?, dir: Vector3?, speed: number?)
		if typeof(from) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 1e-3 then return end
		dir = dir.Unit
		local SPEED = tonumber(speed) or SPEED
		local c = okCC and kit.chassisOf(kart)
		if c then from = CardConfig.Muzzle(c) end
		local cf = CFrame.lookAt(from, from + dir)
		local from0 = from
		T.play(T.get("MachineGun", "Muzzle"), cf, c and {
			follow = function(): Vector3?
				return c.Parent and (CardConfig.Muzzle(c) - from0) or nil
			end,
		} or nil)
		kit.sfx("MGShot", from, { vol = 1, pitch = 1 + math.random() * 0.1 })
		if kit.isLocal(kart) then kit.shake(0.04) end

		local ignore = { kit.runtimeFolder() }
		if kart then table.insert(ignore, kart) end
		local pf = workspace:FindFirstChild("Projectiles")
		if pf then table.insert(ignore, pf) end
		local t0, travelled, done = os.clock(), 0, false
		local h
		local function finish()
			done = true
			if not h then return end
			for _, p in h.Parts do
				if p:IsA("BasePart") then p.Transparency = 1 end
			end
			h.Stop()
		end
		h = T.play(T.get("MachineGun", "Tracer"), cf, {
			duration = RANGE / SPEED,
			follow = function(): Vector3?
				if done then return nil end
				local want = math.min((os.clock() - t0) * SPEED, RANGE)
				if want > travelled then
					params.FilterDescendantsInstances = ignore
					local hit = workspace:Raycast(from + dir * travelled, dir * (want - travelled), params)
					if hit then
						travelled = (hit.Position - from).Magnitude
						-- karts get the real CardHit from the server; walls / floor get a ricochet here
						if not (hit.Instance and hit.Instance:FindFirstAncestor("Karts")) then
							T.play(T.get("MachineGun", "Ricochet"), CFrame.lookAt(hit.Position, hit.Position + hit.Normal))
						end
						task.defer(finish)
						return dir * travelled
					end
					travelled = want
				end
				if travelled >= RANGE then task.defer(finish) end
				return dir * travelled
			end,
		})
	end

	local function CardHit(cardId: string, pos: Vector3?, victimKart: Model?)
		if cardId ~= "MachineGun" then return baseHit(cardId, pos, victimKart) end
		if typeof(pos) ~= "Vector3" then
			local c = kit.chassisOf(victimKart)
			if not c then return end
			pos = c.Position
		end
		local cam = workspace.CurrentCamera
		local cf = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos) -- sparks fly back at the viewer
		T.play(T.get("MachineGun", "Hit"), cf)
		kit.sfx("DartHit", pos, { vol = 0.55, pitch = 1.45 })
	end

	return { MachineGunShot = MachineGunShot, CardHit = CardHit }
end
