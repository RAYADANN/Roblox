--!strict
-- World / FX / guides started after asset preload.

local BaseOwnerBillboards = require(script.Parent.BaseOwnerBillboards)
local CollapseFx = require(script.Parent.CollapseFx)
local DebugHotkeys = require(script.Parent.DebugHotkeys)
local EggBillboards = require(script.Parent.EggBillboards)
local EggCarryPose = require(script.Parent.EggCarryPose)
local EggHatchReveal = require(script.Parent.Parent.ui.fx.EggHatchReveal)
local EggNestIdle = require(script.Parent.EggNestIdle)
local EggPlaceClick = require(script.Parent.EggPlaceClick)
local IndexFoundStore = require(script.Parent.IndexFoundStore)
local Notification = require(script.Parent.Notification)
local PenBillboards = require(script.Parent.PenBillboards)
local SoundManager = require(script.Parent.SoundManager)
local TreadmillController = require(script.Parent.TreadmillController)
local TutorialGuide = require(script.Parent.TutorialGuide)
local WorldUpgradeBoards = require(script.Parent.WorldUpgradeBoards)
local ZonePresence = require(script.Parent.ZonePresence)

local ClientSystems = {}

function ClientSystems.start()
    SoundManager.start()
    CollapseFx.start()
    DebugHotkeys.start()
    EggPlaceClick.start()
    EggBillboards.start()
    EggNestIdle.start()
    PenBillboards.start()
    BaseOwnerBillboards.start()
    EggCarryPose.start()
    IndexFoundStore.start()
    EggHatchReveal.start()
    WorldUpgradeBoards.start()
    TreadmillController.start()
    TutorialGuide.start()
    ZonePresence.start(
        function(
            _zoneIndex: number,
            name: string,
            floor: Color3,
            wall: Color3,
            recommendedSpeedPower: number
        )
            Notification.show({
                title = name,
                speedPower = recommendedSpeedPower,
                gradientFrom = floor,
                gradientTo = wall,
                replaceGroup = "zone",
            })
        end
    )
end

return ClientSystems
