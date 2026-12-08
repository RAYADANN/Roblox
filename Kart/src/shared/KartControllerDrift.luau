--!nonstrict
-- KartControllerDrift: auto-drift methods mixed into KartController (split for size). Owner: coder-kart.
-- v3 (Daniil 03.11 23:44): drift stays — engages by itself on a held sharp turn, tyre marks + spark levels —
-- but ending it pays NO mini-turbo / speed of any kind.
local Config = require(script.Parent.KartConfig)

local Drift = {}

function Drift.Install(C)
	-- Auto-drift: held near-full lock at speed for AutoDriftHold → drift. Ends on release (short grace), held
	-- counter-steer, brake, spin or low speed. v3: ending pays nothing (no mini-turbo).
	function C:_updateDrift(dt: number, grounded: boolean, vF: number)
		local P = self.P
		local steer = self.Steer
		self.DriftCooldown = math.max(self.DriftCooldown - dt, 0)
		if not self.Drifting then
			local steep = math.abs(steer) >= Config.AutoDriftSteer
			local canDrift = grounded and self.SpinTime <= 0 and not self.Frozen and not self.Iced and self.DriftCooldown <= 0
				and self.Throttle > Config.AutoDriftMinThrottle and vF > P.AutoDriftMinSpeed
			local dir = steer > 0 and 1 or -1
			if steep and canDrift then
				if dir ~= self.EntryDir then
					self.EntryTime = 0
				end
				self.EntryDir = dir
				self.EntryTime += dt
				if self.EntryTime >= P.AutoDriftHold then
					self.Drifting, self.DriftDir = true, dir
					self.DriftTime, self.DriftLevel, self.ExitTime, self.OppTime, self.EntryTime = 0, 0, 0, 0, 0
				end
			else
				self.EntryTime = 0
			end
			return
		end
		local into = steer * self.DriftDir
		self.ExitTime = math.abs(steer) < Config.AutoDriftExitSteer and self.ExitTime + dt or 0
		self.OppTime = into < -0.5 and self.OppTime + dt or 0
		if self.SpinTime > 0 or self.Throttle < -0.05 or vF < Config.DriftMinSpeed * 0.6
			or self.ExitTime > Config.AutoDriftExitGrace or self.OppTime > Config.AutoDriftOppositeTime then
			self:_endDrift()
		elseif grounded then
			local outward = self.SteerSmooth * self.DriftDir < -0.3
			self.DriftTime += dt * (outward and Config.DriftChargeOutwardMul or 1)
			local t = Config.SparkTimes
			self.DriftLevel = (self.DriftTime >= t[3] and 3) or (self.DriftTime >= t[2] and 2) or (self.DriftTime >= t[1] and 1) or 0
		end
	end

	function C:_endDrift()
		if self.Drifting then
			self.DriftCooldown = Config.AutoDriftCooldown
		end
		self.Drifting, self.DriftLevel, self.DriftTime, self.DriftDir, self.EntryTime = false, 0, 0, 0, 0
	end

	function C:_bodyYawTarget(): number
		if not self.Drifting then
			return 0
		end
		local into = self.SteerSmooth * self.DriftDir
		local angle = Config.DriftVisualAngle + self.P.DriftAngleAdd + Config.DriftVisualAngleRange * into
		return (self.SlipYaw or 0) - self.DriftDir * math.rad(angle) -- measured against the real travel direction
	end
end

return Drift
