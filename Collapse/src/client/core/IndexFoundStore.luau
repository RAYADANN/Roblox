--!strict
-- Session Index unlocks (base hero name). Mutated hatch still unlocks the Normal card.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local IndexLogic = require(ReplicatedStorage.shared.util.IndexLogic)

local IndexFoundStore = {}

local _found: { string } = {}
local _listeners: { () -> () } = {}

local function notify()
    for _, fn in _listeners do
        fn()
    end
end

function IndexFoundStore.getKeys(): { string }
    return table.clone(_found)
end

function IndexFoundStore.getJson(): string
    return HttpService:JSONEncode(_found)
end

function IndexFoundStore.onChanged(fn: () -> ()): () -> ()
    table.insert(_listeners, fn)
    return function()
        local i = table.find(_listeners, fn)
        if i then
            table.remove(_listeners, i)
        end
    end
end

--- Unlock Normal index card for this hero (ignore mutation).
function IndexFoundStore.noteHero(heroId: string): boolean
    if typeof(heroId) ~= "string" or heroId == "" or heroId == "Hero" then
        return false
    end
    if not IndexLogic.addFound(_found, heroId) then
        return false
    end
    notify()
    return true
end

local function scanHatched()
    local folder = BaseLayout.findRuntimeFolder("HatchedHeroes")
    if not folder then
        return
    end
    for _, child in folder:GetChildren() do
        if child:IsA("Model") then
            local base = child:GetAttribute("BaseHeroName")
            if typeof(base) == "string" then
                IndexFoundStore.noteHero(base)
            elseif child.Name ~= "" then
                IndexFoundStore.noteHero(child.Name)
            end
        end
    end
end

function IndexFoundStore.start()
    scanHatched()
    local folder = BaseLayout.findRuntimeFolder("HatchedHeroes")
    if folder then
        folder.ChildAdded:Connect(function(child)
            if child:IsA("Model") then
                task.defer(function()
                    local base = child:GetAttribute("BaseHeroName")
                    if typeof(base) == "string" then
                        IndexFoundStore.noteHero(base)
                    else
                        IndexFoundStore.noteHero(child.Name)
                    end
                end)
            end
        end)
    else
        local function watch(parent: Instance)
            parent.ChildAdded:Connect(function(child)
                if child.Name == "HatchedHeroes" and child:IsA("Folder") then
                    IndexFoundStore.start()
                elseif child.Name == "Base" or string.match(child.Name, "^Base%d+$") then
                    watch(child)
                    local nested = child:FindFirstChild("HatchedHeroes")
                    if nested and nested:IsA("Folder") then
                        IndexFoundStore.start()
                    end
                end
            end)
        end
        watch(Workspace)
        local primary = BaseLayout.getPrimary()
        if primary then
            watch(primary)
        end
    end
end

return IndexFoundStore
