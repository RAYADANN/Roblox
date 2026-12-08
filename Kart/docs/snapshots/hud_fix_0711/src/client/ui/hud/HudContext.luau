--!strict
-- HudContext (ui-hud 07.11): what the React HUD gets from its host.
--   game (KartUI.client):  { playerGui, kartInput, actions = DeathActions, openLegacy }
--   story (Hud.Mount / stories): {} — layers render as Frames, buttons only print
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

return React.createContext({} :: { [string]: any })
