--!strict
-- Переходы-«шторки» лобби ↔ матч (ui-victory 27.11): ui/ra/transition/LobbyTransition слушает LobbyClient.

local client = script.Parent
local lobby = require(client:WaitForChild("lobby"):WaitForChild("LobbyClient"))
local ui = client:WaitForChild("ui"):WaitForChild("ra"):WaitForChild("transition")
require(ui:WaitForChild("LobbyTransition")).start(lobby)
