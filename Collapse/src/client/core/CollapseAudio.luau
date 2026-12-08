--!strict

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local CollapseConfig = require(ReplicatedStorage.shared.data.CollapseConfig)

local CollapseAudio = {}

local _whoosh: Sound? = nil

local function playOneShot(soundId: string, volume: number, parent: Instance?)
    if soundId == "" or soundId == "rbxassetid://0" or volume <= 0 then
        return
    end
    local sound = Instance.new("Sound")
    sound.SoundId = soundId
    sound.Volume = volume
    sound.PlaybackSpeed = 0.92 + math.random() * 0.16
    sound.Parent = parent or SoundService
    local ok = pcall(function()
        sound:Play()
    end)
    if not ok then
        sound:Destroy()
        return
    end
    Debris:AddItem(sound, 4)
end

function CollapseAudio.playCrack()
    playOneShot(CollapseConfig.SoundCrack, CollapseConfig.SoundCrackVolume, SoundService)
end

function CollapseAudio.playDebris()
    -- PartDrop removed — no per-tile debris SFX.
end

function CollapseAudio.startWhoosh()
    if _whoosh and _whoosh.Parent then
        return
    end
    local sound = Instance.new("Sound")
    sound.Name = "CollapseWhoosh"
    sound.SoundId = CollapseConfig.SoundWhoosh
    sound.Volume = CollapseConfig.SoundWhooshVolume
    sound.Looped = true
    sound.Parent = SoundService
    local ok = pcall(function()
        sound:Play()
    end)
    if not ok then
        sound:Destroy()
        return
    end
    _whoosh = sound
end

function CollapseAudio.stopWhoosh()
    local sound = _whoosh
    _whoosh = nil
    if not sound then
        return
    end
    -- Short fade
    task.spawn(function()
        local start = sound.Volume
        for i = 1, 6 do
            if not sound.Parent then
                return
            end
            sound.Volume = start * (1 - i / 6)
            task.wait(0.05)
        end
        sound:Destroy()
    end)
end

return CollapseAudio
