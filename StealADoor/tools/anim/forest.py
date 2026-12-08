"""Медведь-друид (Guardians.Forest): Sleep, Wake, Run, Hit, Cutscene, Idle."""
import math
from animlib import Anim, V

IDLE, MOVE, ACTION = 0, 1, 2
S = math.sin; TAU = 2 * math.pi

def world_limbs(a, legs=True, arms=True, feet_flat=True):
    """Ключи Leg*/Arm* задаются в МИРОВОМ наклоне (компенсируем корпус); стопы плоские."""
    def torso(t):
        v = a._keyed('Torso', t)
        for fn in a.procs.get('Torso', []): v = v + V(*[fn(t)[:3]])
        return v
    if legs:
        for s in 'LR':
            a.add('Leg' + s, lambda t: -torso(t) * [1, 0, 1, 0, 0, 0])
            if feet_flat:
                a.add('Foot' + s, (lambda s: lambda t: -a._keyed('Leg' + s, t) * [1, 0, 1, 0, 0, 0])(s))
    if arms:
        for s in 'LR':
            a.add('Arm' + s, lambda t: -torso(t) * [1, 1, 0, 0, 0, 0])

# --- позы ---
SIT_DROP = -2.9
def sit_pose(a, t, ease='io', torso=-30, head=-16, jaw=-3, breathe=0.0):
    a.k(t, ease,
        Torso=((torso + breathe * 4, 0, 0), (0, SIT_DROP + breathe * 0.15, 0)),
        LegL=(80, 0, -8), LegR=(80, 0, 8), FootL=(8, 0, 6), FootR=(8, 0, -6),
        ArmL=((22, 0, -10), (0, breathe * 0.12, 0)), ArmR=((22, 0, 10), (0, breathe * 0.12, 0)),
        ForearmL=(38, 0, 6), ForearmR=(38, 0, -6), HandL=(-18, 0, 0), HandR=(-18, 0, 0),
        Head=(head - breathe * 3, 0, 0), Jaw=(jaw, 0, 0), Tail=(0, 0, 0))

def sit_feet(a):
    # стопы подошвой вперёд (сидит), сами по себе — относительно бедра
    pass

def run_ready(a, t, ease='io'):
    a.k(t, ease,
        Torso=((-50, 0, 0), (0, 0, 0)), LegL=(8, 0, 0), LegR=(8, 0, 0),
        ArmL=(8, 0, -4), ArmR=(8, 0, 4), ForearmL=(10, 0, 0), ForearmR=(10, 0, 0),
        HandL=(-10, 0, 0), HandR=(-10, 0, 0), Head=(44, 0, 0), Jaw=(-20, 0, 0), Tail=(20, 0, 0))

def make_sleep():
    a = Anim('ForestSleep', 'Forest', 4.0, True, IDLE)
    world_limbs(a)
    a.ground = lambda t: 0.0
    sit_pose(a, 0.0, breathe=0)
    sit_pose(a, 1.6, 'sine', breathe=1, head=-14)
    a.k(2.2, 'io', Jaw=(-3, 0, 0))
    a.k(2.6, 'ob', Jaw=(-16, 0, 0))            # храп
    a.k(3.0, 'io', Head=(-24, 0, 0), Jaw=(-10, 0, 0))   # голова оседает
    a.k(3.25, 'snap', Head=(-11, 0, 0), Jaw=(-2, 0, 0)) # клевок-вздрог
    a.k(3.7, 'ob', Head=(-19, 0, 0))
    sit_pose(a, 4.0, 'sine', breathe=0)
    a.add('Tail', lambda t: (0, 7 * S(TAU * t / 2.0), 0, 0, 0, 0))
    a.add('HandL', lambda t: (3 * S(TAU * t / 4.0 - 1), 0, 0, 0, 0, 0))
    a.drag('Head', 'Torso', 0.3, 1.0, (1, 0, 0, 0, 0, 0))
    a.drag('Jaw', 'Head', 0.12, 1.2, (1, 0, 0, 0, 0, 0))
    return a

def make_idle():
    a = Anim('ForestIdle', 'Forest', 3.0, True, IDLE)
    world_limbs(a)
    base = dict(LegL=(0, 0, -4), LegR=(0, 0, 4), ArmL=(6, 0, -6), ArmR=(6, 0, 6),
                ForearmL=(14, 0, 4), ForearmR=(14, 0, -4), HandL=(-8, 0, 0), HandR=(-8, 0, 0), Jaw=(-2, 0, 0))
    a.k(0, 'io', Torso=(-9, 0, 0), Head=(7, 0, 0), **base)
    a.k(1.0, 'io', Head=(9, 14, -4))
    a.k(1.5, 'io', Jaw=(-2, 0, 0))
    a.k(1.75, 'ob', Jaw=(-9, 0, 0))
    a.k(2.05, 'io', Jaw=(-2, 0, 0))
    a.k(2.2, 'io', Head=(5, -12, 3))
    a.k(3.0, 'io', Torso=(-9, 0, 0), Head=(7, 0, 0), **base)
    a.add('Torso', lambda t: (1.8 * S(TAU * t / 3.0), 1.5 * S(TAU * t / 3.0 + 1), 2.2 * S(TAU * t / 3.0), 0.12 * S(TAU * t / 3.0 + 0.5), 0.1 * S(TAU * t / 1.5), 0))
    a.add('Tail', lambda t: (0, 14 * S(TAU * t / 1.5), 0, 0, 0, 0))
    a.drag('Head', 'Torso', 0.25, 1.0)
    a.drag('ArmL', 'Torso', 0.2, 0.8, (1, 0, 1, 0, 0, 0)); a.drag('ArmR', 'Torso', 0.2, 0.8, (1, 0, 1, 0, 0, 0))
    a.drag('ForearmL', 'ArmL', 0.15, 1.0); a.drag('ForearmR', 'ArmR', 0.15, 1.0)
    a.drag('Jaw', 'Head', 0.1, 1.0, (1, 0, 0, 0, 0, 0))
    a.ground = lambda t: 0.0
    return a

RUN_T = 0.7
RUN_BASE_SPEED = 40  # studs/s при AdjustSpeed(1)

def make_run():
    T = RUN_T
    a = Anim('ForestRun', 'Forest', T, True, MOVE)
    world_limbs(a, feet_flat=False)
    # фазы u: 0 = передние лапы ударили, 0.5 = задние ударили
    def ph(u): return u * T
    # корпус: клевок на передних, подъём на задних, полёт
    a.k(ph(0.0), 'io', Torso=((-55, 0, 0), (0, -0.15, -0.3)))
    a.k(ph(0.22), 'io', Torso=((-49, 0, 0), (0, -0.35, 0.2)))   # сбор
    a.k(ph(0.5), 'io', Torso=((-45, 0, 0), (0, -0.05, 0)))
    a.k(ph(0.78), 'out', Torso=((-50, 0, 0), (0, 0.85, -0.4)))  # полёт, вытянут
    a.k(ph(1.0), 'in', Torso=((-55, 0, 0), (0, -0.15, -0.3)))
    a.add('Torso', lambda t: (0, 3 * S(TAU * t / T), 3 * S(TAU * t / T + 1.2), 0, 0, 0))
    # лапы — мировой угол как функция фазы (L/R со сдвигом = «ротационный» галоп)
    LEG = [(0, 22), (0.28, 30), (0.5, 0), (0.72, -38), (1.0, 22)]
    ARM = [(0, 0), (0.2, -34), (0.45, -24), (0.75, 42), (1.0, 0)]
    FOOT = [(0, 10), (0.3, 18), (0.5, 0), (0.72, -35), (0.85, -10), (1.0, 10)]
    for s, dl, da in (('L', 0.0, 0.06), ('R', 0.05, 0.0)):
        ul = (lambda d: lambda t: ((t / T) - d) % 1.0)(dl)
        ua = (lambda d: lambda t: ((t / T) - d) % 1.0)(da)
        a.add('Leg' + s, (lambda ul: lambda t: (interp(ul(t), LEG), 0, 0, 0, 0, 0))(ul))
        a.add('Foot' + s, (lambda ul: lambda t: (-interp(ul(t), LEG) + interp(ul(t), FOOT), 0, 0, 0, 0, 0))(ul))
        a.add('Arm' + s, (lambda ua: lambda t: (interp(ua(t), ARM), 0, 0, 0, 0, 0))(ua))
        a.add('Forearm' + s, (lambda ua: lambda t: (fore(ua(t)), 0, 0, 0, 0, 0))(ua))
        a.add('Hand' + s, (lambda ua: lambda t: (hand(ua(t)), 0, 0, 0, 0, 0))(ua))
    a.k(0, 'io', Head=(46, 0, 0), Jaw=(-24, 0, 0), Tail=(22, 0, 0))
    a.k(T, 'io', Head=(46, 0, 0), Jaw=(-24, 0, 0), Tail=(22, 0, 0))
    a.drag('Head', 'Torso', 0.09, 1.1, (1, 1, 1, 0, 0, 0))
    a.drag('Jaw', 'Head', 0.08, 1.6, (1, 0, 0, 0, 0, 0))
    a.drag('Tail', 'Torso', 0.12, 2.5, (1, 1, 1, 0, 0, 0))
    a.marker(0.0, 'Step', 'Front'); a.marker(ph(0.5), 'Step', 'Hind')
    a.ground = lambda t: 1.1 * bump(t / T, 0.6, 0.98) + 0.25 * bump(t / T, 0.08, 0.42)
    return a

def shifted(pts, d, u_at):
    # значение кривой (с ease) в точке u_at, если кривая сдвинута на d
    from animlib import EASE
    u = (u_at - d) % 1.0
    for (u0, v0, _), (u1, v1, e) in zip(pts, pts[1:]):
        if u0 <= u <= u1:
            x = (u - u0) / (u1 - u0); return v0 + (v1 - v0) * EASE[e](x)
    return pts[0][1]

def fore(u):
    # отрицательный = предплечье назад (лапа подгибается при выносе)
    return interp(u, [(0, 4), (0.2, -10), (0.45, -70), (0.62, -40), (0.8, 18), (1.0, 4)])
def hand(u):
    return interp(u, [(0, -6), (0.2, -30), (0.45, -40), (0.7, 10), (0.85, 30), (1.0, -6)])
def foot_flick(u):
    return interp(u, [(0, 10), (0.3, 18), (0.5, 0), (0.72, -35), (0.85, -10), (1.0, 10)])
def interp(u, pts):
    for (u0, v0), (u1, v1) in zip(pts, pts[1:]):
        if u0 <= u <= u1:
            x = (u - u0) / (u1 - u0); x = x * x * (3 - 2 * x); return v0 + (v1 - v0) * x
    return pts[-1][1]

def make_wake():
    a = Anim('ForestWake', 'Forest', 1.0, False, ACTION)
    world_limbs(a)
    sit_pose(a, 0.0)
    a.k(0.08, 'snap', Head=(4, 0, 0), Torso=((-24, 0, 0), (0, SIT_DROP + 0.2, 0)), Jaw=(-6, 0, 0), ArmL=(34, 0, -10), ArmR=(34, 0, 10))   # вздрогнул
    a.k(0.22, 'io', Torso=((-36, 0, 0), (0, SIT_DROP - 0.1, 0)), Head=(-6, 0, 0), ArmL=(-28, 0, -10), ArmR=(-28, 0, 10),
        LegL=(70, 0, -8), LegR=(70, 0, 8), ForearmL=(30, 0, 0), ForearmR=(30, 0, 0))                # упреждение: сжался
    roar = dict(LegL=(0, 0, -6), LegR=(0, 0, 6), FootL=(0, 0, 0), FootR=(0, 0, 0), ArmL=(158, 0, -34), ArmR=(158, 0, 34), ForearmL=(18, 0, 0),
                ForearmR=(18, 0, 0), HandL=(20, 0, 0), HandR=(20, 0, 0), Tail=(-25, 0, 0))
    a.k(0.42, 'ob', Torso=((14, 0, 0), (0, 0.45, 0)), Head=(18, 0, 0), Jaw=(-42, 0, 0), **roar)   # вскочил, рёв
    a.k(0.6, 'io', Torso=((19, 0, 0), (0, 0.2, 0)), Head=(22, 0, 0), Jaw=(-44, 0, 0), ArmL=(172, 0, -24), ArmR=(172, 0, 24))
    slam = dict(ArmL=(-2, 0, -6), ArmR=(-2, 0, 6), ForearmL=(-4, 0, 0), ForearmR=(-4, 0, 0), HandL=(-20, 0, 0), HandR=(-20, 0, 0),
                LegL=(6, 0, -10), LegR=(6, 0, 10), Tail=(30, 0, 0))
    a.k(0.72, 'snap', Torso=((-41, 0, 0), (0, 0, -0.3)), Head=(30, 0, 0), Jaw=(-30, 0, 0), **slam)  # УДАР по земле
    a.k(0.8, 'out', Torso=((-46, 0, 0), (0, 0, -0.3)), Head=(24, 0, 0), Jaw=(-36, 0, 0))
    run_ready(a, 1.0, 'io')
    a.add('Head', lambda t: (0, (6 * S(TAU * 13 * t) * max(0.0, 1 - abs(t - 0.52) / 0.12)), 0, 0, 0, 0))  # тряска рёва
    a.drag('Head', 'Torso', 0.07, 0.9, (1, 0, 0, 0, 0, 0))
    a.drag('Jaw', 'Head', 0.05, 1.0, (1, 0, 0, 0, 0, 0))
    a.drag('ForearmL', 'ArmL', 0.06, 0.7); a.drag('ForearmR', 'ArmR', 0.06, 0.7)
    a.drag('Tail', 'Torso', 0.1, 1.5, (1, 0, 0, 0, 0, 0))
    a.marker(0.72, 'Impact', 'Slam')
    a.marker(0.42, 'Roar', '')
    a.ground = lambda t: 0.5 * bump(t, 0.3, 0.6)
    return a

def make_hit():
    a = Anim('ForestHit', 'Forest', 0.6, False, ACTION)
    world_limbs(a)
    run_ready(a, 0.0)
    a.k(0.17, 'out', Torso=((-6, 24, 0), (0, 0.3, 0.3)), Head=(12, -14, 0), Jaw=(-34, 0, 0),
        ArmR=(165, 0, 38), ForearmR=(-25, 0, 0), HandR=(-20, 0, 0),           # замах правой над головой
        ArmL=(36, 0, -14), ForearmL=(20, 0, 0), LegL=(4, 0, -8), LegR=(-6, 0, 8), Tail=(-15, 0, 0))
    a.k(0.23, 'io', Torso=((-2, 28, 0), (0, 0.35, 0.35)), ArmR=(172, 0, 34), Jaw=(-38, 0, 0))
    a.k(0.3, 'snap', Torso=((-42, -8, 0), (0, -0.1, -0.6)), Head=(32, 8, 0), Jaw=(-26, 0, 0),
        ArmR=(18, 0, 6), ForearmR=(10, 0, 0), HandR=(-30, 0, 0), ArmL=(14, 0, -12), ForearmL=(10, 0, 0),
        LegL=(10, 0, -8), LegR=(-4, 0, 8), Tail=(28, 0, 0))                      # УДАР
    a.k(0.4, 'out', Torso=((-46, -10, 0), (0, -0.3, -0.6)), ArmR=(-14, 0, 2), ForearmR=(-20, 0, 0), Head=(36, 10, 0))
    run_ready(a, 0.6, 'io')
    a.drag('Head', 'Torso', 0.06, 0.9, (1, 1, 1, 0, 0, 0))
    a.drag('ForearmR', 'ArmR', 0.05, 0.6); a.drag('HandR', 'ArmR', 0.07, 0.4)
    a.drag('Jaw', 'Head', 0.05, 1.0, (1, 0, 0, 0, 0, 0))
    a.drag('Tail', 'Torso', 0.1, 1.5)
    a.marker(0.3, 'Impact', 'Swipe')
    a.ground = lambda t: 0.35 * bump(t, 0.05, 0.28)
    return a

def make_cutscene():
    a = Anim('ForestCutscene', 'Forest', 4.0, False, ACTION)
    world_limbs(a)
    sit_pose(a, 0.0)
    sit_pose(a, 0.55, 'sine', breathe=1, head=-14)
    sit_pose(a, 0.8, 'sine', breathe=0.3, head=-18)
    a.k(1.0, 'ob', Head=(4, 0, 0), Jaw=(-4, 0, 0))            # поднял голову
    a.k(1.25, 'io', Head=(6, 30, -6))                         # смотрит влево
    a.k(1.5, 'io', Head=(8, -16, 4))                          # вправо
    a.k(1.62, 'io', Head=(8, 0, 0), Torso=((-34, 0, 0), (0, SIT_DROP - 0.15, 0)), LegL=(80, 0, -8), LegR=(80, 0, 8),
        ArmL=(30, 0, -10), ArmR=(30, 0, 10))                 # упреждение перед подъёмом
    a.k(1.95, 'ob', Torso=((-6, 0, 0), (0, 0, 0)), LegL=(0, 0, -6), LegR=(0, 0, 6), FootL=(0, 0, 0), FootR=(0, 0, 0), Head=(6, 0, 0),
        ArmL=(14, 0, -10), ArmR=(14, 0, 10), ForearmL=(16, 0, 0), ForearmR=(16, 0, 0), HandL=(-6, 0, 0), HandR=(-6, 0, 0))
    a.k(2.28, 'ob', Torso=((15, 0, 0), (0, 0.35, 0.2)), Head=(24, 0, 0), Jaw=(-12, 0, 0),
        ArmL=(150, 0, -40), ArmR=(150, 0, 40), ForearmL=(24, 0, 0), ForearmR=(24, 0, 0), Tail=(-20, 0, 0))  # встал во весь рост, вдох
    a.k(2.4, 'snap', Torso=((2, 0, 0), (0, 0.1, -0.5)), Head=(-6, 0, 0), Jaw=(-46, 0, 0),
        ArmL=(72, 0, -72), ArmR=(72, 0, 72), ForearmL=(30, 0, 0), ForearmR=(30, 0, 0), HandL=(25, 0, 0), HandR=(25, 0, 0))  # РЁВ в камеру
    a.k(2.95, 'io', Torso=((4, 0, 0), (0, 0.1, -0.5)), Head=(-2, 0, 0), Jaw=(-42, 0, 0), ArmL=(78, 0, -66), ArmR=(78, 0, 66))
    a.k(3.2, 'out', Torso=((19, 0, 0), (0, 0.4, 0.2)), Head=(20, 0, 0), Jaw=(-22, 0, 0),
        ArmL=(172, 0, -22), ArmR=(172, 0, 22), ForearmL=(15, 0, 0), ForearmR=(15, 0, 0), HandL=(10, 0, 0), HandR=(10, 0, 0), Tail=(-25, 0, 0))
    a.k(3.42, 'snap', Torso=((-41, 0, 0), (0, 0, -0.3)), Head=(30, 0, 0), Jaw=(-34, 0, 0),
        ArmL=(-2, 0, -6), ArmR=(-2, 0, 6), ForearmL=(-4, 0, 0), ForearmR=(-4, 0, 0), HandL=(-20, 0, 0), HandR=(-20, 0, 0),
        LegL=(6, 0, -10), LegR=(6, 0, 10), Tail=(30, 0, 0))  # УДАР по земле
    a.k(3.55, 'out', Torso=((-46, 0, 0), (0, 0, -0.3)), Head=(26, 0, 0))
    a.k(4.0, 'io', Torso=((-44, 0, 0), (0, 0, 0)), Head=(42, 0, 0), Jaw=(-20, 0, 0), ArmL=(4, 0, -6), ArmR=(4, 0, 6),
        ForearmL=(8, 0, 0), ForearmR=(8, 0, 0), HandL=(-10, 0, 0), HandR=(-10, 0, 0), LegL=(6, 0, -6), LegR=(6, 0, 6), Tail=(15, 0, 0))
    a.add('Head', lambda t: (2 * S(TAU * 9 * t) * env(t, 2.4, 2.95), 6 * S(TAU * 14 * t) * env(t, 2.4, 2.95), 0, 0, 0, 0))
    a.add('Torso', lambda t: (1.5 * S(TAU * 11 * t) * env(t, 2.4, 2.95), 0, 0, 0, 0, 0))
    a.add('Torso', lambda t: (2.5 * S(TAU * (t - 3.6) / 0.8) * env(t, 3.6, 4.0), 0, 0, 0, 0.1 * S(TAU * (t - 3.6) / 0.8) * env(t, 3.6, 4.0), 0))
    a.drag('Head', 'Torso', 0.08, 0.9, (1, 0, 0, 0, 0, 0))
    a.drag('Jaw', 'Head', 0.06, 1.0, (1, 0, 0, 0, 0, 0))
    a.drag('ForearmL', 'ArmL', 0.07, 0.6); a.drag('ForearmR', 'ArmR', 0.07, 0.6)
    a.drag('Tail', 'Torso', 0.12, 1.5, (1, 0, 0, 0, 0, 0))
    a.marker(2.4, 'Roar', ''); a.marker(3.42, 'Impact', 'Slam')
    a.ground = lambda t: 0.3 * bump(t, 2.0, 2.45) + 0.35 * bump(t, 3.0, 3.35)
    return a

def bump(t, a, b):
    if t <= a or t >= b: return 0.0
    return math.sin(math.pi * (t - a) / (b - a))

def env(t, a, b):
    if t < a or t > b: return 0.0
    x = (t - a) / (b - a); return math.sin(math.pi * x) ** 0.5

ALL = [make_sleep, make_wake, make_run, make_hit, make_cutscene, make_idle]
