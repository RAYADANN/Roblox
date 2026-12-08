--!strict
-- Серия ударов (GDD 9.3): удар продолжает серию, если с прошлого прошло меньше Window.

export type Cfg = { Window: number, MultPerPoint: number }

local ComboTracker = {}
ComboTracker.__index = ComboTracker

export type ComboTracker = typeof(setmetatable(
    {} :: {
        cfg: Cfg,
        points: number,
        hits: number,
        lastHit: number,
        best: number,
        totalHits: number,
    },
    ComboTracker
))

function ComboTracker.new(cfg: Cfg): ComboTracker
    return setmetatable(
        { cfg = cfg, points = 0, hits = 0, lastHit = -math.huge, best = 0, totalHits = 0 },
        ComboTracker
    )
end

function ComboTracker.hit(self: ComboTracker, now: number, points: number)
    if now - self.lastHit > self.cfg.Window then
        self.points = 0
        self.hits = 0
    end
    self.points += points
    self.hits += 1
    self.totalHits += 1
    self.lastHit = now
    self.best = math.max(self.best, self.points)
end

-- Обрыв серии, если давно не было ударов. Возвращает true, если серия оборвалась сейчас.
function ComboTracker.update(self: ComboTracker, now: number): boolean
    if self.points > 0 and now - self.lastHit > self.cfg.Window then
        self.points = 0
        self.hits = 0
        return true
    end
    return false
end

function ComboTracker.mult(self: ComboTracker): number
    return 1 + self.points * self.cfg.MultPerPoint
end

return ComboTracker
