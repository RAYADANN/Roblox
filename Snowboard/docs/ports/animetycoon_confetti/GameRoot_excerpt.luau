            end),
            Zap.MiniSpawned.On(function(data)
                local localPlayer = Players.LocalPlayer
                local forLocal = localPlayer ~= nil and data.ownerUserId == localPlayer.UserId
                ConveyorVisual.spawn(
                    data.slotIndex,
                    data.heroId,
                    data.travelSec,
                    data.ownerUserId,
                    forLocal
                )
            end),
            Zap.Notify.On(function(payload)
                TutorialController.onNotify(payload.kind)
                if payload.kind == "rolled" then
                    StandPromptBinder.markSpinAwait()
                    SoundManager.play("ui_confirm")
                elseif payload.kind == "bought" then
                    SoundManager.play("ui_confirm")
                    Notification.show({
                        text = "Container bought!",
                        color = Color3.fromRGB(80, 220, 120),
                    })
                elseif payload.kind == "boost_owned" then
                    SoundManager.play("purchase")
                    SoundManager.play("confetti_pop")
                    FxKit.confetti.play({ count = 420 })
                    Notification.show({
                        text = "Boost unlocked!",
                        color = Color3.fromRGB(80, 220, 120),
                    })
                elseif payload.kind == "robux_purchase" then
                    SoundManager.play("purchase")
                    SoundManager.play("confetti_pop")
                    FxKit.confetti.play({ count = 420 })
                    Notification.show({
                        text = "Purchase complete!",
                        color = Color3.fromRGB(80, 220, 120),
                    })
                elseif payload.kind == "placed" then
                    SoundManager.play("ui_confirm")
                    Notification.show({
                        text = "Placed on ramp!",
                        color = Color3.fromRGB(80, 220, 120),
                    })
                elseif payload.kind == "unpacked" then
                    SoundManager.play("ui_confirm")
                    HeroReveal.showFromNotifyPayload(payload.payload)
                elseif payload.kind == "sellbox_picked" then
                    SoundManager.play("ui_confirm")
                    Notification.show({
