--!strict
-- One shared time binding for idle motion (bob, ray spin, shine), so 30 widgets do not each
-- connect to Heartbeat.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.React)

local Clock = {}
Clock.Context = React.createContext(nil :: any)

function Clock.use(): any
    return React.useContext(Clock.Context)
end

-- Settings "UI Scale" / 100 (AppV2 provides it; WindowFrame fits windows with it).
Clock.UserScale = React.createContext(1)

function Clock.useUserScale(): number
    return React.useContext(Clock.UserScale)
end

return Clock
