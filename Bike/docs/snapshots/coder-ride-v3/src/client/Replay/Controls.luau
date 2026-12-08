--!strict
-- Replay.Controls: camera input while the replay is open (not through the game's Input — Ride is idle).
--   PC: hold RMB + mouse = look (orbit / free), wheel = zoom, WASD = move (free), Q/E = down/up, Shift = fast.
--   Touch: drag on the left half = move stick (free), drag on the right half = look, pinch = zoom.
--   Touches that start on the panel (gameProcessed) are ignored.
local UserInputService = game:GetService("UserInputService")

local Controls = {}

local look = Vector2.zero
local zoom = 0
local stickOrigin: Vector2? = nil
local stickInput: InputObject? = nil
local stick = Vector2.zero
local lookTouches: { [InputObject]: Vector2 } = {}
local pinchDist: number? = nil
local rmb = false
local conns: { RBXScriptConnection } = {}
local stickRadius = 70
local camHalf = function(): number
	local cam = workspace.CurrentCamera
	return if cam then cam.ViewportSize.X / 2 else 400
end

local function countTouches(): number
	local n = 0
	for _ in lookTouches do
		n += 1
	end
	return n
end

local function pinch(): number?
	local a: Vector2?, b: Vector2? = nil, nil
	for _, p in lookTouches do
		if not a then
			a = p
		elseif not b then
			b = p
		end
	end
	return if a and b then (a - b).Magnitude else nil
end

local function began(input: InputObject, gp: boolean)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and not gp then
		rmb = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
	elseif input.UserInputType == Enum.UserInputType.Touch and not gp then
		local p = Vector2.new(input.Position.X, input.Position.Y)
		if p.X < camHalf() and not stickInput then
			stickInput, stickOrigin, stick = input, p, Vector2.zero
		else
			lookTouches[input] = p
			pinchDist = pinch()
		end
	end
end

local function changed(input: InputObject, _gp: boolean)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseMovement and rmb then
		look += Vector2.new(input.Delta.X, input.Delta.Y)
	elseif t == Enum.UserInputType.MouseWheel then
		zoom -= input.Position.Z
	elseif t == Enum.UserInputType.Touch then
		local p = Vector2.new(input.Position.X, input.Position.Y)
		if input == stickInput and stickOrigin then
			local d = p - stickOrigin
			stick = if d.Magnitude > stickRadius then d.Unit else d / stickRadius
		elseif lookTouches[input] then
			if countTouches() >= 2 then
				local before = pinchDist
				lookTouches[input] = p
				pinchDist = pinch()
				if before and pinchDist then
					zoom -= (pinchDist - before) / 40
				end
			else
				look += p - lookTouches[input]
				lookTouches[input] = p
			end
		end
	end
end

local function ended(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		rmb = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	elseif input == stickInput then
		stickInput, stickOrigin, stick = nil, nil, Vector2.zero
	elseif lookTouches[input] then
		lookTouches[input] = nil
		pinchDist = pinch()
	end
end

function Controls.Start(radius: number)
	Controls.Stop()
	stickRadius = radius
	table.insert(conns, UserInputService.InputBegan:Connect(began))
	table.insert(conns, UserInputService.InputChanged:Connect(changed))
	table.insert(conns, UserInputService.InputEnded:Connect(ended))
end

function Controls.Stop()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	table.clear(lookTouches)
	stickInput, stickOrigin, stick, pinchDist = nil, nil, Vector2.zero, nil
	look, zoom = Vector2.zero, 0
	if rmb then
		rmb = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end

-- (look delta px, isTouch), zoom steps — consumed once per frame
function Controls.TakeLook(): (Vector2, number)
	local l, z = look, zoom
	look, zoom = Vector2.zero, 0
	return l, z
end

-- move in camera space: x right, y up, z forward; fast multiplier flag
function Controls.Move(): (Vector3, boolean)
	if UserInputService:GetFocusedTextBox() then
		return Vector3.zero, false
	end
	local function key(k: Enum.KeyCode): number
		return if UserInputService:IsKeyDown(k) then 1 else 0
	end
	local x = key(Enum.KeyCode.D) - key(Enum.KeyCode.A) + stick.X
	local z = key(Enum.KeyCode.W) - key(Enum.KeyCode.S) - stick.Y
	local y = key(Enum.KeyCode.E) - key(Enum.KeyCode.Q)
	local fast = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	return Vector3.new(x, y, z), fast
end

function Controls.TouchSens(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

return Controls
