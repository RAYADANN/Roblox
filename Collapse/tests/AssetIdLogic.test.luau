--!strict

local AssetIdLogic = require("@shared/util/AssetIdLogic")

return {
    ["isPreloadable rejects empty and zero"] = function(expect)
        expect(AssetIdLogic.isPreloadable("")).toEqual(false)
        expect(AssetIdLogic.isPreloadable("rbxassetid://0")).toEqual(false)
        expect(AssetIdLogic.isPreloadable("rbxassetid://123")).toEqual(true)
        expect(AssetIdLogic.isPreloadable("rbxthumb://type=Asset&id=1&w=420&h=420")).toEqual(true)
    end,

    ["collectFromMaps dedupes"] = function(expect)
        local ids = AssetIdLogic.collectFromMaps({
            { a = "rbxassetid://1", b = "rbxassetid://2" },
            { a = "rbxassetid://1", c = "skip" },
        })
        expect(#ids).toEqual(2)
    end,

    ["mergeUnique"] = function(expect)
        local ids = AssetIdLogic.mergeUnique({
            { "rbxassetid://1", "rbxassetid://0" },
            { "rbxassetid://1", "rbxassetid://3" },
        })
        expect(#ids).toEqual(2)
        expect(ids[1]).toEqual("rbxassetid://1")
        expect(ids[2]).toEqual("rbxassetid://3")
    end,
}
