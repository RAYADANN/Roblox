--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
local Balance = require("../src/shared/config/Balance")
local DriveProfile = require("../src/shared/logic/DriveProfile")

local D, T = Balance.Drive, Balance.Timing

return {
    ["duration within 4..6 s for all rarities"] = function(expect)
        for _, speed in Balance.RarityBaseSpeed do
            local d = DriveProfile.duration(speed, D)
            expect(d >= D.MinTime - 1e-9 and d <= D.MaxTime + 1e-9).toBeTruthy()
        end
        -- самая быстрая после прокачки и мутации всё равно не короче MinTime
        expect(DriveProfile.duration(10000, D)).toBeCloseTo(D.MinTime)
    end,
    ["advance is linear before window, slowed inside"] = function(expect)
        local total = 5
        local ws = DriveProfile.windowStart(total, T)
        expect(DriveProfile.advance(0, 1, total, T)).toBeCloseTo(1)
        expect(DriveProfile.advance(ws, 1, total, T)).toBeCloseTo(ws + T.SlowScale)
        -- переход через границу окна за один шаг
        expect(DriveProfile.advance(ws - 0.5, 1, total, T)).toBeCloseTo(ws + 0.5 * T.SlowScale)
        expect(DriveProfile.advance(total - 0.01, 10, total, T)).toBeCloseTo(total)
    end,
    ["total real time includes slowdown"] = function(expect)
        local total = 5
        local real = DriveProfile.totalRealTime(total, T)
        expect(real).toBeCloseTo(total - T.WindowDriveTime + T.WindowDriveTime / T.SlowScale)
        expect(DriveProfile.tauAtRealTime(real, total, T)).toBeCloseTo(total)
    end,
    ["timing window real duration ~1-1.5 s (GDD 4.2)"] = function(expect)
        local w = T.WindowDriveTime / T.SlowScale
        expect(w >= 1 and w <= 1.5).toBeTruthy()
    end,
    ["path fraction 0..1, speed grows"] = function(expect)
        expect(DriveProfile.pathFraction(0, 5, D.AccelPower)).toBeCloseTo(0)
        expect(DriveProfile.pathFraction(5, 5, D.AccelPower)).toBeCloseTo(1)
        local v1 = DriveProfile.speedAt(1, 5, D.AccelPower, 160)
        local v2 = DriveProfile.speedAt(4, 5, D.AccelPower, 160)
        expect(v2 > v1).toBeTruthy()
    end,
    ["timing pos nil before window, 0..1 inside"] = function(expect)
        local total = 5
        local ws = DriveProfile.windowStart(total, T)
        expect(DriveProfile.timingPos(ws - 0.1, total, T)).toEqual(nil)
        expect(DriveProfile.timingPos(ws, total, T)).toBeCloseTo(0)
        expect(DriveProfile.timingPos(total, total, T)).toBeCloseTo(1)
    end,
}
