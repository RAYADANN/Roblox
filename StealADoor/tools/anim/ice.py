"""Мир Ice: йети (Guardians.Ice, риг 1:1 с медведем -> rig 'Forest') + Idle 6 питомцев. Имена: Ice<Sleep|Wake|Run|Hit|Idle>, Pet<Id>Idle.
Шаблон для нового мира (Desert): скопировать, поменять префикс/позы; питомцев — `addrigs.py <world>_rig.json`, затем записать в ALL и build.py."""
import math
from animlib import Anim, V
from forest import world_limbs, interp, bump, env, IDLE, MOVE, ACTION
from pets import w, burst, plant_legs, breathe, QUAD, L

S = math.sin; TAU = 2 * math.pi
RIG = 'Forest'   # риг йети = медведь

# ---------------- йети ----------------
SIT_DROP = -2.9
def yeti_sit(a, t, ease='io', torso=-40, head=-26, breathe=0.0, jaw=-4):
    # сгорблен вперёд, голова на груди, руки лежат на коленях
    a.k(t, ease,
        Torso=((torso + breathe * 5, 0, 0), (0, SIT_DROP + breathe * 0.2, 0)),
        LegL=(82, 0, -10), LegR=(82, 0, 10), FootL=(6, 0, 6), FootR=(6, 0, -6),
        ArmL=((30, 0, -8), (0, breathe * 0.15, 0)), ArmR=((30, 0, 8), (0, breathe * 0.15, 0)),
        ForearmL=(44, 0, 6), ForearmR=(44, 0, -6), HandL=(-22, 0, 0), HandR=(-22, 0, 0),
        Head=(head - breathe * 4, 0, 0), Jaw=(jaw, 0, 0), Tail=(0, 0, 0))

def yeti_ready(a, t, ease='io'):
    # стойка на двух для бега: корпус вперёд, кулаки опущены
    a.k(t, ease, Torso=((-28, 0, 0), (0, 0, 0)), LegL=(10, 0, -6), LegR=(10, 0, 6), FootL=(0, 0, 0), FootR=(0, 0, 0),
        ArmL=(14, 0, -22), ArmR=(14, 0, 22), ForearmL=(30, 0, 0), ForearmR=(30, 0, 0), HandL=(-12, 0, 0), HandR=(-12, 0, 0),
        Head=(26, 0, 0), Jaw=(-22, 0, 0), Tail=(14, 0, 0))

def make_sleep():
    a = Anim('IceSleep', RIG, 4.5, True, IDLE)
    world_limbs(a); a.ground = lambda t: 0.35
    yeti_sit(a, 0.0)
    yeti_sit(a, 2.0, 'sine', breathe=1.0)        # медленный тяжёлый вдох
    a.k(2.3, 'io', Jaw=(-4, 0, 0))
    a.k(2.8, 'ob', Jaw=(-18, 0, 0), Head=(-36, 0, 0))   # храп-выдох
    a.k(3.4, 'io', Jaw=(-6, 0, 0), Head=(-40, 0, 0))
    a.k(3.9, 'snap', Head=(-26, 0, 0), ArmL=(34, 0, -8))   # вздрог
    a.k(4.2, 'ob', Head=(-38, 0, 0))
    yeti_sit(a, 4.5, 'sine', breathe=0)
    a.add('Tail', lambda t: (0, 5 * S(TAU * t / 3.0), 0, 0, 0, 0))
    a.add('Torso', lambda t: (0, 0, 1.2 * S(TAU * t / 4.5), 0, 0, 0))   # еле заметное покачивание
    a.drag('Head', 'Torso', 0.35, 1.0, (1, 0, 0, 0, 0, 0)); a.drag('Jaw', 'Head', 0.15, 1.2, (1, 0, 0, 0, 0, 0))
    return a

def make_idle():
    a = Anim('IceIdle', RIG, 3.0, True, IDLE)
    world_limbs(a)
    base = dict(LegL=(0, 0, -7), LegR=(0, 0, 7), ArmL=(10, 0, -10), ArmR=(10, 0, 10),
                ForearmL=(24, 0, 4), ForearmR=(24, 0, -4), HandL=(-10, 0, 0), HandR=(-10, 0, 0), Jaw=(-3, 0, 0))
    a.k(0, 'io', Torso=(-16, 0, 0), Head=(14, 0, 0), **base)
    a.k(0.9, 'io', Head=(16, 24, -4))                      # хмуро косится влево
    a.k(1.4, 'io', Head=(14, -16, 3), ArmR=(10, 0, 10), ForearmR=(24, 0, -4))
    a.k(1.7, 'out', ArmR=(62, 0, -6), ForearmR=(78, 0, 0), HandR=(-10, 0, 0))    # кулак к груди
    a.k(1.85, 'snap', ArmR=(52, 0, -8))                    # стук
    a.k(2.0, 'out', ArmR=(62, 0, -6))
    a.k(2.15, 'snap', ArmR=(52, 0, -8))
    a.k(2.5, 'io', ArmR=(10, 0, 10), ForearmR=(24, 0, -4), Head=(12, 0, 0))
    a.k(3.0, 'io', Torso=(-16, 0, 0), Head=(14, 0, 0), **base)
    a.add('Torso', lambda t: (2.2 * S(TAU * t / 3.0), 1.2 * S(TAU * t / 3.0 + 1), 2.6 * S(TAU * t / 3.0), 0.1 * S(TAU * t / 3.0 + .5), 0.1 * S(TAU * t / 1.5), 0))
    a.add('Torso', lambda t: (1.2 * S(TAU * (t - 1.85) / 0.3) * env(t, 1.85, 2.3), 0, 0, 0, 0, 0))   # грудь дрожит от ударов
    a.add('Tail', lambda t: (0, 10 * S(TAU * t / 1.5), 0, 0, 0, 0))
    a.drag('Head', 'Torso', 0.25, 1.0)
    a.drag('ArmL', 'Torso', 0.2, 0.8, (1, 0, 1, 0, 0, 0)); a.drag('ArmR', 'Torso', 0.2, 0.8, (1, 0, 1, 0, 0, 0))
    a.drag('ForearmL', 'ArmL', 0.15, 1.0); a.drag('ForearmR', 'ArmR', 0.15, 1.0)
    a.drag('Jaw', 'Head', 0.1, 1.0, (1, 0, 0, 0, 0, 0))
    a.ground = lambda t: 0.0
    return a

def make_wake():
    a = Anim('IceWake', RIG, 1.0, False, ACTION)
    world_limbs(a)
    yeti_sit(a, 0.0)
    a.k(0.08, 'snap', Head=(-14, 0, 0), Torso=((-30, 0, 0), (0, SIT_DROP + 0.2, 0)), Jaw=(-8, 0, 0), ArmL=(40, 0, -8), ArmR=(40, 0, 8))   # дёрнулся
    a.k(0.22, 'io', Torso=((-46, 0, 0), (0, SIT_DROP - 0.15, 0)), Head=(-4, 0, 0), ArmL=(-30, 0, -14), ArmR=(-30, 0, 14),
        LegL=(72, 0, -10), LegR=(72, 0, 10), ForearmL=(30, 0, 0), ForearmR=(30, 0, 0))                       # упреждение: упёрся кулаками
    a.k(0.42, 'ob', Torso=((18, 0, 0), (0, 0.5, 0)), Head=(26, 0, 0), Jaw=(-46, 0, 0),
        LegL=(0, 0, -8), LegR=(0, 0, 8), FootL=(0, 0, 0), FootR=(0, 0, 0),
        ArmL=(96, 0, -62), ArmR=(96, 0, 62), ForearmL=(20, 0, 0), ForearmR=(20, 0, 0), HandL=(10, 0, 0), HandR=(10, 0, 0), Tail=(-25, 0, 0))   # встал, рёв, руки в стороны
    a.k(0.50, 'snap', Torso=((8, 0, 0), (0, 0.2, 0)), Head=(16, 0, 0), Jaw=(-40, 0, 0),
        ArmL=(58, 0, 10), ArmR=(58, 0, -10), ForearmL=(86, 0, 0), ForearmR=(86, 0, 0), HandL=(-10, 0, 0), HandR=(-10, 0, 0))   # кулаки в грудь
    a.k(0.57, 'out', Torso=((14, 0, 0), (0, 0.3, 0)), ArmL=(70, 0, -22), ArmR=(70, 0, 22), ForearmL=(60, 0, 0), ForearmR=(60, 0, 0))
    a.k(0.65, 'out', Torso=((20, 0, 0), (0, 0.45, 0)), Head=(24, 0, 0), Jaw=(-44, 0, 0), ArmL=(172, 0, -16), ArmR=(172, 0, 16),
        ForearmL=(14, 0, 0), ForearmR=(14, 0, 0), HandL=(12, 0, 0), HandR=(12, 0, 0))                      # обе руки над головой
    a.k(0.72, 'snap', Torso=((-54, 0, 0), (0, 0, -0.3)), Head=(38, 0, 0), Jaw=(-30, 0, 0),
        ArmL=(-14, 0, -12), ArmR=(-14, 0, 12), ForearmL=(-4, 0, 0), ForearmR=(-4, 0, 0), HandL=(-20, 0, 0), HandR=(-20, 0, 0),
        LegL=(8, 0, -10), LegR=(8, 0, 10), Tail=(30, 0, 0))                                                  # УДАР двумя кулаками
    a.k(0.82, 'out', Torso=((-38, 0, 0), (0, 0, -0.3)), Head=(28, 0, 0), Jaw=(-34, 0, 0))
    yeti_ready(a, 1.0, 'io')
    a.add('Head', lambda t: (0, 7 * S(TAU * 13 * t) * env(t, 0.42, 0.5), 0, 0, 0, 0))
    a.add('Torso', lambda t: (1.5 * S(TAU * 20 * t) * env(t, 0.5, 0.64), 0, 0, 0, 0, 0))
    a.drag('Head', 'Torso', 0.07, 0.9, (1, 0, 0, 0, 0, 0)); a.drag('Jaw', 'Head', 0.05, 1.0, (1, 0, 0, 0, 0, 0))
    a.drag('ForearmL', 'ArmL', 0.06, 0.7); a.drag('ForearmR', 'ArmR', 0.06, 0.7)
    a.drag('Tail', 'Torso', 0.1, 1.5, (1, 0, 0, 0, 0, 0))
    a.marker(0.42, 'Roar', ''); a.marker(0.72, 'Impact', 'Slam')
    a.ground = lambda t: 0.5 * bump(t, 0.3, 0.6) + 0.3 * max(0.0, 1 - t / 0.2)
    return a

RUN_T = 0.7
def make_run():
    T = RUN_T
    a = Anim('IceRun', RIG, T, True, MOVE)
    world_limbs(a, feet_flat=False)
    a.k(0, 'io', Torso=((-30, 0, 0), (0, 0, 0)), Head=(28, 0, 0), Jaw=(-24, 0, 0), Tail=(18, 0, 0))
    a.k(T, 'io', Torso=((-30, 0, 0), (0, 0, 0)), Head=(28, 0, 0), Jaw=(-24, 0, 0), Tail=(18, 0, 0))
    # двухшаговый цикл: u=0 левая нога касается, u=0.5 правая
    a.add('Torso', lambda t: (3 * S(TAU * 2 * t / T + 0.6), 14 * S(TAU * t / T + 1.57), 5 * S(TAU * t / T), 0, 0, 0))   # скрутка плеч + крен
    LEG = [(0, 32), (0.38, -34), (0.55, -10), (0.8, 28), (1.0, 32)]
    FOOT = [(0, 8), (0.38, -4), (0.5, -34), (0.8, -8), (1.0, 8)]
    ARM = [(0, -52), (0.5, 56), (1.0, -52)]            # размашистая работа рук, противофаза с ногой
    FORE = [(0, 8), (0.25, 34), (0.5, 62), (0.75, 40), (1.0, 8)]
    for s, d in (('L', 0.0), ('R', 0.5)):
        ul = (lambda d: lambda t: ((t / T) - d) % 1.0)(d)
        a.add('Leg' + s, (lambda ul: lambda t: (interp(ul(t), LEG), 0, 0, 0, 0, 0))(ul))
        a.add('Foot' + s, (lambda ul: lambda t: (-interp(ul(t), LEG) + interp(ul(t), FOOT), 0, 0, 0, 0, 0))(ul))
        sg = -1 if s == 'L' else 1
        a.add('Arm' + s, (lambda ul, sg: lambda t: (interp(ul(t), ARM), 0, sg * 24, 0, 0, 0))(ul, sg))
        a.add('Forearm' + s, (lambda ul: lambda t: (interp((ul(t) + 0.0) % 1.0, FORE), 0, 0, 0, 0, 0))(ul))
        a.add('Hand' + s, (lambda ul: lambda t: (-14, 0, 0, 0, 0, 0))(ul))
    a.drag('Head', 'Torso', 0.09, 1.1, (1, 1, 1, 0, 0, 0)); a.drag('Jaw', 'Head', 0.08, 1.6, (1, 0, 0, 0, 0, 0))
    a.drag('Tail', 'Torso', 0.12, 2.5, (1, 1, 1, 0, 0, 0))
    a.marker(0.0, 'Step', 'Right'); a.marker(T / 2, 'Step', 'Left')
    # тяжёлый скачок: короткая фаза полёта между шагами
    a.ground = lambda t: 0.9 * bump((t / T * 2) % 1.0, 0.35, 0.95)
    return a

def make_hit():
    a = Anim('IceHit', RIG, 0.6, False, ACTION)
    world_limbs(a)
    yeti_ready(a, 0.0)
    a.k(0.17, 'out', Torso=((14, 0, 0), (0, 0.35, 0.2)), Head=(20, 0, 0), Jaw=(-40, 0, 0),
        ArmL=(168, 0, -18), ArmR=(168, 0, 18), ForearmL=(-10, 0, 0), ForearmR=(-10, 0, 0), HandL=(10, 0, 0), HandR=(10, 0, 0),
        LegL=(4, 0, -8), LegR=(-6, 0, 8), Tail=(-18, 0, 0))                      # поднялся, обе руки над головой
    a.k(0.23, 'io', Torso=((18, 0, 0), (0, 0.4, 0.25)), ArmL=(176, 0, -14), ArmR=(176, 0, 14), Jaw=(-44, 0, 0))   # пик замаха
    a.k(0.30, 'snap', Torso=((-56, 0, 0), (0, -0.1, -0.6)), Head=(40, 0, 0), Jaw=(-28, 0, 0),
        ArmL=(2, 0, -12), ArmR=(2, 0, 12), ForearmL=(8, 0, 0), ForearmR=(8, 0, 0), HandL=(-30, 0, 0), HandR=(-30, 0, 0),
        LegL=(10, 0, -8), LegR=(-4, 0, 8), Tail=(28, 0, 0))                      # УДАР сверху
    a.k(0.4, 'out', Torso=((-50, 0, 0), (0, -0.3, -0.6)), ArmL=(-10, 0, -12), ArmR=(-10, 0, 12), Head=(38, 0, 0))
    yeti_ready(a, 0.6, 'io')
    a.drag('Head', 'Torso', 0.06, 0.9, (1, 1, 1, 0, 0, 0))
    a.drag('ForearmL', 'ArmL', 0.05, 0.6); a.drag('ForearmR', 'ArmR', 0.05, 0.6)
    a.drag('HandL', 'ArmL', 0.07, 0.4); a.drag('HandR', 'ArmR', 0.07, 0.4)
    a.drag('Jaw', 'Head', 0.05, 1.0, (1, 0, 0, 0, 0, 0)); a.drag('Tail', 'Torso', 0.1, 1.5)
    a.marker(0.3, 'Impact', 'Swipe')
    a.ground = lambda t: 0.35 * bump(t, 0.05, 0.28)
    return a

# ---------------- питомцы ----------------
def penguin():
    a = Anim('PetPenguinIdle', 'Penguin', L, True, IDLE)
    P = 1.25
    a.add('Body', lambda t: (1.5 * w(t), 0, 8 * w(t, P), 0, 0.05 * abs(w(t, P)), 0))      # переваливается
    plant_legs(a, ['LegL', 'LegR'])
    a.add('LegL', lambda t: (16 * max(0, w(t, P, 1.57)), 0, 0, 0, 0.08 * max(0, w(t, P, 1.57)), 0))
    a.add('LegR', lambda t: (16 * max(0, -w(t, P, 1.57)), 0, 0, 0, 0.08 * max(0, -w(t, P, 1.57)), 0))
    a.k(0, 'io', Head=(4, 0, 0)); a.k(0.8, 'io', Head=(16, 14, -6)); a.k(1.3, 'ib', Head=(-6, 0, 0))      # смотрит вверх, важно
    a.k(1.6, 'ob', Head=(18, -12, 6)); a.k(2.5, 'io', Head=(4, 0, 0))
    def flap(t): return (0.5 - 0.5 * math.cos(TAU * 3 * (t - 1.6) / 0.9)) * burst(t, 1.6, 2.5)
    a.add('WingL', lambda t: (0, 0, -6 - 52 * flap(t) - 5 * w(t, P), 0, 0, 0))     # ласты хлопают
    a.add('WingR', lambda t: (0, 0, 6 + 52 * flap(t) + 5 * w(t, P), 0, 0, 0))
    a.drag('Head', 'Body', 0.15, 1.0); a.drag('WingL', 'Body', 0.12, 1.0, (0, 0, 1, 0, 0, 0)); a.drag('WingR', 'Body', 0.12, 1.0, (0, 0, 1, 0, 0, 0))
    return a

def arctic_fox():
    a = Anim('PetArcticFoxIdle', 'ArcticFox', L, True, IDLE)
    breathe(a, 0.04, 1.5)
    # принюхивается к снегу -> замер -> прыжок-«мышкование» (нырок мордой в сугроб)
    a.k(0, 'io', Head=(4, 0, 0), Body=((0, 0, 0), (0, 0, 0)))
    a.k(0.5, 'io', Head=(-14, 10, 0)); a.k(0.9, 'io', Head=(-16, -8, 0))
    a.k(1.15, 'io', Head=(-6, 0, 0), Body=((6, 0, 0), (0, -0.1, 0.0)))        # присел, нацелился
    a.k(1.3, 'out', Head=(-30, 0, 0), Body=((-12, 0, 0), (0, 0.5, -0.25)))    # прыжок вверх-вперёд
    a.k(1.5, 'in', Head=(-34, 0, 0), Body=((-16, 0, 0), (0, 0.0, -0.3)))      # ныряет мордой
    a.k(1.7, 'ob', Head=(6, 0, 0), Body=((3, 0, 0), (0, 0, 0)))
    a.k(2.5, 'io', Head=(4, 0, 0), Body=((0, 0, 0), (0, 0, 0)))
    a.add('Head', lambda t: (3 * S(TAU * 9 * t) * (burst(t, 0.4, 1.0)), 0, 0, 0, 0, 0))   # нос шевелится
    a.add('Tail', lambda t: (10 * S(TAU * t / L), 30 * w(t, 1.25) , 12 * w(t, 1.25, -1.0), 0, 0, 0))   # пушистый хвост маятником
    a.add('Tail', lambda t: (-25 * burst(t, 1.2, 1.7), 0, 0, 0, 0, 0))
    a.add('LegFL', lambda t: (-18 * burst(t, 1.25, 1.55), 0, 0, 0, 0, 0)); a.add('LegFR', lambda t: (-18 * burst(t, 1.25, 1.55), 0, 0, 0, 0, 0))
    a.drag('Head', 'Body', 0.15, 1.0); a.drag('Tail', 'Body', 0.2, 2.0)
    plant_legs(a, QUAD); return a

def seal_pup():
    a = Anim('PetSealPupIdle', 'SealPup', L, True, IDLE)
    # лежит; «гусеничка» вперёд, хлопает ластами, лает
    a.add('Body', lambda t: (1.5 * w(t), 0, 2 * w(t, L, 1), 0, 0.03 * w(t), 0))
    a.k(0, 'io', Head=(6, 0, 0)); a.k(0.5, 'io', Head=(14, 12, 0)); a.k(0.9, 'ib', Head=(4, 0, 0))
    a.k(1.05, 'snap', Head=(38, 0, 0)); a.k(1.35, 'io', Head=(36, 0, 0)); a.k(1.6, 'out', Head=(6, -8, 4)); a.k(2.5, 'io', Head=(6, 0, 0))   # «гав» вверх
    a.add('Head', lambda t: (3 * S(TAU * 11 * t) * burst(t, 1.05, 1.4), 0, 0, 0, 0, 0))
    def clap(t): return (0.5 - 0.5 * math.cos(TAU * 2 * (t - 1.7) / 0.7)) * burst(t, 1.7, 2.4)
    a.add('LegFL', lambda t: (0, 0, -6 + 40 * clap(t), 0, 0, 0)); a.add('LegFR', lambda t: (0, 0, 6 - 40 * clap(t), 0, 0, 0))
    a.add('LegFL', lambda t: (0, 0, -4 * w(t, 1.25), 0, 0, 0)); a.add('LegFR', lambda t: (0, 0, 4 * w(t, 1.25, 1.0), 0, 0, 0))
    a.add('Body', lambda t: (0, 0, 0, 0, 0, -0.18 * burst(t, 0.2, 0.9)))        # ползёт «гусеничкой» назад-вперёд
    a.add('Tail', lambda t: (0, 22 * w(t, 1.25, 0.5) * 1.0, 0, 0, 0, 0) if False else (14 * w(t, 1.25), 0, 0, 0, 0, 0))
    a.drag('Head', 'Body', 0.15, 1.0)
    return a

def snow_owl():
    a = Anim('PetSnowOwlIdle', 'SnowOwl', L, True, IDLE)
    breathe(a, 0.06, 1.5)
    # спокойная, большая: плавный разворот головы почти назад, пауза, распушилась и встряхнулась
    a.k(0.0, 'io', Head=(0, 0, 0)); a.k(0.7, 'io', Head=(2, 70, 0)); a.k(1.1, 'io', Head=(4, 78, -10))
    a.k(1.5, 'io', Head=(0, 0, 0)); a.k(1.75, 'ob', Head=(6, -22, 8)); a.k(2.5, 'io', Head=(0, 0, 0))
    def fluff(t): return burst(t, 1.55, 2.25)
    a.add('WingL', lambda t: (0, 0, -6 - 20 * fluff(t) - 12 * S(TAU * 7 * (t - 1.55)) * fluff(t), 0, 0, 0))
    a.add('WingR', lambda t: (0, 0, 6 + 20 * fluff(t) + 12 * S(TAU * 7 * (t - 1.55)) * fluff(t), 0, 0, 0))
    a.add('Body', lambda t: (0, 3 * S(TAU * 7 * (t - 1.55)) * fluff(t), 0, 0, 0.12 * fluff(t), 0))   # встряхнулась
    a.add('Body', lambda t: (0, 0, 3 * w(t), 0, 0, 0))
    plant_legs(a, ['LegL', 'LegR'])
    a.drag('Head', 'Body', 0.2, 1.0); a.drag('WingL', 'Body', 0.1, 1.0, (0, 0, 1, 0, 0, 0)); a.drag('WingR', 'Body', 0.1, 1.0, (0, 0, 1, 0, 0, 0))
    return a

def ice_wolf():
    a = Anim('PetIceWolfIdle', 'IceWolf', L, True, IDLE)
    breathe(a, 0.05, 1.5)
    # настороженный: голова держит стойку, медленное принюхивание, короткий вой вверх, дрожь по хвосту
    a.k(0, 'io', Head=(6, 0, 0)); a.k(0.5, 'io', Head=(10, 16, 0)); a.k(0.9, 'io', Head=(12, -14, 0))
    a.k(1.15, 'ib', Head=(0, 0, 0)); a.k(1.5, 'out', Head=(44, 0, 0)); a.k(2.1, 'io', Head=(46, 0, 0)); a.k(2.5, 'io', Head=(6, 0, 0))   # вой
    a.add('Head', lambda t: (1.5 * S(TAU * 6 * t) * burst(t, 1.5, 2.1), 0, 0, 0, 0, 0))
    a.add('Body', lambda t: (-3 * burst(t, 1.3, 2.2), 0, 0, 0, 0, 0))
    a.add('Tail', lambda t: (6 * w(t, L), 14 * w(t, 2.5, 0.5), 0, 0, 0, 0))
    a.add('Tail', lambda t: (0, 0, 0, 0, 0, 0))
    a.k(0, 'io', LegFR=(0, 0, 0)); a.k(0.2, 'io', LegFR=(0, 0, 0)); a.k(0.4, 'out', LegFR=(26, 0, 0)); a.k(0.7, 'in', LegFR=(26, 0, 0)); a.k(0.9, 'io', LegFR=(0, 0, 0)); a.k(2.5, 'io', LegFR=(0, 0, 0))   # переступил лапой
    a.drag('Head', 'Body', 0.18, 1.0); a.drag('Tail', 'Body', 0.22, 2.0)
    plant_legs(a, [l for l in QUAD if l != 'LegFR'])
    a.add('LegFR', lambda t: tuple(-x for x in a._keyed('Body', t)[:3]) + (0, 0, 0) if False else (0, 0, 0, 0, 0, 0))
    return a

def frost_dragon():
    a = Anim('PetFrostDragonIdle', 'FrostDragon', L, True, IDLE)
    P = L / 2
    # лёгкий ледяной дракон: широкий медленный взмах + дрожь (мороз), дыхание-«пуф» вперёд
    a.add('WingR', lambda t: (0, 6 * w(t, P, 0.6), 20 + 18 * w(t, P), 0, 0, 0))
    a.add('WingL', lambda t: (0, -6 * w(t, P, 0.6), -20 - 18 * w(t, P), 0, 0, 0))
    def shiver(t): return S(TAU * 12 * t) * burst(t, 0.2, 0.8)
    a.add('WingR', lambda t: (0, 0, 7 * shiver(t), 0, 0, 0)); a.add('WingL', lambda t: (0, 0, -7 * shiver(t), 0, 0, 0))
    a.add('Body', lambda t: (1.5 * w(t, P, -2.0), 2 * shiver(t), 0, 0, 0.1 * (0.5 + 0.5 * w(t, P, -2.2)), 0))
    a.k(0, 'io', Head=(6, 0, 0)); a.k(1.0, 'io', Head=(10, 16, -4)); a.k(1.45, 'ib', Head=(26, 0, 0))     # откинул голову, вдох
    a.k(1.62, 'snap', Head=((-14, 0, 0), (0, -0.1, -0.3)))                                                 # выдох льдом вперёд
    a.k(1.9, 'ob', Head=((8, 0, 0), (0, 0, 0))); a.k(2.5, 'io', Head=(6, 0, 0))
    a.add('Tail', lambda t: (6 * w(t, P, -2.6), 24 * w(t, L), 0, 0, 0, 0))
    a.add('Tail', lambda t: (-14 * burst(t, 1.5, 2.0), 0, 0, 0, 0, 0))
    a.drag('Head', 'Body', 0.15, 1.0); a.drag('Tail', 'Body', 0.2, 2.0)
    plant_legs(a, QUAD); return a

ALL = [make_sleep, make_wake, make_run, make_hit, make_idle, penguin, arctic_fox, seal_pup, snow_owl, ice_wolf, frost_dragon]
