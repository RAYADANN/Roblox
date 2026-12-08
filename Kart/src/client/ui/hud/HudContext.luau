--!strict
-- HudContext (ui-hud 07.11): what the React HUD gets from its host.
--   game (KartUI.client):  { playerGui, kartInput, actions = DeathActions, openShop, closeShop }
--   story (Screens HUD mount): { openShop, closeShop } — Shop opens the cloned KartShop; App mounts WindowStore
--   story (Hud.Mount): {} — layers render as Frames, buttons only print
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

return React.createContext({} :: { [string]: any })
