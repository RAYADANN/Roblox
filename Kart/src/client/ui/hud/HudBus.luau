--!strict
-- HudBus (ui-hud 07.11): one-shot HUD events from the imperative Hud API (Hud/init: ItemClient, CombatClient) to the
-- React HUD (ui/hud/*). Plain module, no React.
--   HudBus.event:Fire(kind, ...)   kind = "feed" (data) | "text" (text) | "flash" (text, color?, hold?)
--     | "hit" (text, color) | "count" (n) | "hurt" (shield) | "roll" (card?, time) | "spectate" (name?) | "podium"
-- State that must survive a remount: podiumTop (Hud.Podium top list), spectate (name).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages").Signal)

local HudBus = {}
HudBus.event = Signal.new()
HudBus.podiumTop = nil :: { any }?
HudBus.spectate = nil :: string?

function HudBus.fire(kind: string, ...)
	HudBus.event:Fire(kind, ...)
end

-- React: subscribe for the lifetime of an effect → returns the cleanup
function HudBus.on(fn: (string, ...any) -> ()): () -> ()
	local c = HudBus.event:Connect(fn)
	return function()
		c:Disconnect()
	end
end

return HudBus
