--!strict
-- Subscribes a component to ClientStore. Re-renders on every store revision.
-- Runs from the PlayerScripts copy of ui/ (like GameRoot → net), where client/core is a sibling.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ClientStore = require(script.Parent.Parent.Parent.core.ClientStore)

local function useClientStore(): ClientStore.State
    local state, setState = React.useState(ClientStore.get())
    React.useEffect(function()
        setState(ClientStore.get())
        return ClientStore.subscribe(setState)
    end, {})
    return state
end

return useClientStore
