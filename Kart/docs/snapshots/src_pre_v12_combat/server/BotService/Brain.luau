--!nonstrict
-- Brain (5 Hz): picks the bot's goal and fires its card.
-- Priority: dodge an incoming harpoon/ball → attack run past the prey → ram a frozen rival close ahead (v6: the
-- frost kill) → no card: a box → card: hunt (Boss/King first) → roam far ahead. v6: no coin piles.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig"))
local CardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig"))
local Geo = require(script.Parent.Geo)
local Nav = require(script.Parent.Nav)
local Targets = require(script.Parent.Targets)
local Shoot = require(script.Parent.Shoot)

local B = Config.Bot
local DEBUG = RunService:IsStudio() -- BotGoal/BotMode attributes on bot karts for agents
local Brain = {}

local function rivals(env, kart: Model)
	local out = {}
	for _, e in env.Items.Projectiles.Karts() do
		if e.Kart ~= kart then
			table.insert(out, e)
		end
	end
	return out
end

-- incoming harpoon aimed at me / ball rolling at me → a point to the side
local function dodgeGoal(env, kart: Model, c: BasePart): Vector3?
	for _, p in env.Items.Threats(kart) do
		local pp = p.Part.Position
		local dist = (pp - c.Position).Magnitude
		if dist < 70 then
			local lane, along = Geo.Lane(pp, p.Dir, c.Position)
			if along > 0 and lane < 8 then
				local side = Geo.Unit(p.Dir:Cross(Vector3.yAxis))
				if side:Dot(c.Position - pp) < 0 then
					side = -side
				end
				return c.Position + side * 30 + Geo.Unit(c.CFrame.LookVector) * 20
			end
		end
	end
	return nil
end

-- v11: a bot's deck never holds a Mythic card (ItemService.Give draws from the Deck attribute, so a Mythic is re-rolled here)
local function stripMythic(kart: Model)
	local raw = kart:GetAttribute("Deck")
	if type(raw) ~= "string" then
		return
	end
	local deck = CardConfig.ParseDeck(raw)
	local out, pool, changed = {}, {}, false
	for _, id in deck do
		if CardConfig.Cards[id].Rarity == "Mythic" then
			changed = true
		else
			table.insert(out, id)
		end
	end
	if not changed then
		return
	end
	for _, id in CardConfig.Order do
		local def = CardConfig.Cards[id]
		if def and def.Rarity ~= "Mythic" and not table.find(out, id) then
			table.insert(pool, id)
		end
	end
	while #out < #deck and #pool > 0 do
		table.insert(out, table.remove(pool, math.random(1, #pool)))
	end
	kart:SetAttribute("Deck", table.concat(out, ","))
end

function Brain.Decide(env, kart: Model, c: BasePart, st)
	local lvl = B.Levels[B.Difficulty]
	local W = B.Weak
	local now = os.clock()
	if W.NoMythic then
		stripMythic(kart)
	end
	local card = kart:GetAttribute("Card") or ""
	if card ~= st.LastCard then
		st.LastCard, st.CardSince = card, now
		st.CardHold = W.CardHoldMin + math.random() * (W.CardHoldMax - W.CardHoldMin) -- v11: keeps a fresh card a while
		st.FireSince = nil
	end
	local goal, goalKart, mode = nil, nil, "roam"
	st.BoxGoal = nil

	local dodge = dodgeGoal(env, kart, c)
	if dodge then
		if st.DodgeRoll == nil then
			st.DodgeRoll = math.random() < lvl.EvadeChance
		end
	else
		st.DodgeRoll = nil
	end
	if dodge and st.DodgeRoll then
		goal, mode = dodge, "dodge"
	elseif (st.ExtendUntil or 0) > now and st.ExtendGoal then
		goal, mode = st.ExtendGoal, "extend"
	end
	if not goal then
		local frozen = Targets.PickFrozen(c, rivals(env, kart))
		if frozen then
			goal, goalKart, mode = frozen.Chassis.Position, frozen.Kart, "ram"
		end
	end
	if not goal and card == "" and kart:GetAttribute("CardRolling") ~= true then
		goal = Targets.PickBox(c, st, env.Items.Boxes.Active(), env.State, function(bp)
			if Geo.Flat(bp - c.Position).Magnitude < B.OrbitRadius and math.abs(Geo.AngleTo(c, bp)) > 55 then
				return false -- inside the turning circle: orbiting it at crawl speed
			end
			local hz = env.HazardNear(bp, B.RiskyBoxRadius)
			return not hz or (env.JumpReady(c, hz) and (bp - c.Position).Magnitude < 90)
		end)
		st.BoxGoal = goal
		mode = goal and "box" or mode
	end
	if not goal then
		local prey = st.Hunt
		if not (prey and prey.Parent and prey:GetAttribute("Alive") == true) or now > (st.HuntUntil or 0) then
			prey = Targets.PickHunt(env.Round, c, st, rivals(env, kart), env.State)
			st.Hunt, st.HuntUntil = prey, now + B.HuntHold[1] + math.random() * (B.HuntHold[2] - B.HuntHold[1])
		end
		local pc = prey and prey:FindFirstChild("Chassis")
		if pc then
			goal, goalKart, mode = pc.Position, prey, "hunt"
			-- too close without a shot: drive through and away instead of circling the prey
			if (pc.Position - c.Position).Magnitude < B.CloseRange * (prey:GetAttribute("ScaleMult") or 1) then
				st.ExtendUntil = now + B.ExtendTime
				st.ExtendGoal = Targets.Roam(c, Nav.Nodes())
				st.Hunt = nil
				goal, goalKart, mode = st.ExtendGoal, nil, "extend"
			end
		end
	end
	if not goal then
		if not st.RoamGoal or Geo.Flat(st.RoamGoal - c.Position).Magnitude < B.WaypointReach * 1.5 then
			st.RoamGoal = Targets.Roam(c, Nav.Nodes())
		end
		goal = st.RoamGoal
	end
	if (st.DetourUntil or 0) > now and st.DetourGoal then
		goal, goalKart, mode = st.DetourGoal, nil, "detour"
	end
	if DEBUG then
		kart:SetAttribute("BotGoal", goal)
		kart:SetAttribute("BotMode", mode)
	end
	-- path: direct when visible, else waypoint A*
	local moved = not st.Goal or (st.Goal - goal).Magnitude > 25
	st.Goal, st.GoalKart = goal, goalKart
	if Nav.Visible(c.Position, goal) and math.abs(goal.Y - c.Position.Y) < 6 then
		st.Path = { goal }
	elseif moved or now > st.RepathAt or #st.Path == 0 then
		st.Path = Nav.Path(c.Position, goal)
		st.RepathAt = now + B.RepathInterval
	end
	-- card: the condition must hold for the reaction time, then a skill roll
	local fire, victim = Shoot.Choose(env.Round, env.Items, kart, c, st)
	if fire and card ~= "" and now - st.CardSince < (st.CardHold or 0) then
		fire = false -- v11: just picked it up
	end
	if fire then
		if not st.FireSince then
			-- v11: a fresh shot opportunity: slower reaction and a random aim error for this attempt
			st.FireSince = now
			st.FireDelay = W.ReactionMin + math.random() * (W.ReactionMax - W.ReactionMin)
		end
		if now - st.FireSince >= (st.FireDelay or lvl.Reaction) then
			local chance = lvl.FireChance * (W.Homing[card] and W.HomingChance or 1)
			if math.random() < chance then
				if env.Items.Use(kart) then
					Targets.NoteShot(env.Round, victim)
				end
				st.FireSince = nil
			else
				st.FireSince = now + 0.5 -- hesitated
				st.FireDelay = 0
			end
		end
	else
		st.FireSince = nil
		st.AimErr = nil -- next opportunity rolls a new error
	end
end

return Brain
