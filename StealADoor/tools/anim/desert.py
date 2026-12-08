"""Мир Desert: сфинкс (Guardians.Desert, риг 1:1 с медведем -> rig 'Forest') + Idle 6 питомцев.
Имена: Desert<Sleep|Wake|Run|Hit|Idle>, Pet<Id>Idle. Сфинкс — кошачий: лежит (сфинкс-поза), вскакивает на дыбы с раскрытыми «крыльями-лапами»,
бегает галопом на 4 лапах (руки = передние лапы), бьёт лапой-шлепком. Крылья сфинкса — часть меша Torso (отдельной кости нет)."""
import math
from animlib import Anim, V, fk
from forest import world_limbs, interp, bump, env, IDLE, MOVE, ACTION
from pets import w, burst, plant_legs, breathe, QUAD, L

S = math.sin; C = math.cos; TAU = 2 * math.pi
RIG = 'Forest'

# ---------------- сфинкс ----------------
def lie(a, t, ease='io', head=-14, breathe=0.0, jaw=-2, drop=0.0, tail=10):
    """Сфинкс-поза: корпус горизонтально, передние лапы вперёд плашмя, задние сложены. head = мировой наклон головы."""
    tor = -48
    a.k(t, ease,
        Torso=((tor + breathe * 3, 0, 0), (0, drop + breathe * 0.15, 0)),
        LegL=(62, 0, -16), LegR=(62, 0, 16),
        ArmL=(22, 0, -6), ArmR=(22, 0, 6), ForearmL=(14, 0, 0), ForearmR=(14, 0, 0), HandL=(-36, 0, 0), HandR=(-36, 0, 0),
        Head=(-tor - head - breathe * 2, 0, 0), Jaw=(jaw, 0, 0), Tail=(tail, 0, 0))

def quad(a, t, ease='io', torso=-52, head=0, jaw=-6):
    """Стойка на 4 лапах (готов к бегу)."""
    a.k(t, ease, Torso=((torso, 0, 0), (0, 0, 0)), LegL=(-24, 0, -6), LegR=(-24, 0, 6),
        ArmL=(-4, 0, -5), ArmR=(-4, 0, 5), ForearmL=(4, 0, 0), ForearmR=(4, 0, 0), HandL=(0, 0, 0), HandR=(0, 0, 0),
        Head=(-torso * 0.9 + head, 0, 0), Jaw=(jaw, 0, 0), Tail=(14, 0, 0))

def make_sleep():
    a = Anim('DesertSleep', RIG, 4.5, True, IDLE)
    world_limbs(a); a.ground = lambda t: 0.45   # +0.45: реальный меш на 0.45 ниже риг-коробки Forest (проверено в Play)
    lie(a, 0.0)
    lie(a, 2.0, 'sine', breathe=1.0, head=-16)           # медленный тяжёлый вдох
    a.k(2.6, 'io', Head=(58, 0, 0))
    a.k(3.3, 'io', Head=(62, 8, -4))                    # голова чуть сползает
    a.k(3.7, 'snap', Head=(54, 0, 0)); a.k(4.0, 'ob', Head=(59, 0, 0))   # клевок-вздрог
    lie(a, 4.5, 'sine')
    a.add('Tail', lambda t: (0, 14 * S(TAU * t / 4.5) + 8 * burst(t, 1.6, 2.4) * S(TAU * (t - 1.6) / 0.8), 0, 0, 0, 0))   # хвост лениво шевелится
    a.add('Torso', lambda t: (0, 0, 0.8 * S(TAU * t / 4.5), 0, 0, 0))
    a.drag('Head', 'Torso', 0.3, 1.0, (1, 0, 0, 0, 0, 0)); a.drag('Jaw', 'Head', 0.12, 1.2, (1, 0, 0, 0, 0, 0))
    return a

def make_idle():
    a = Anim('DesertIdle', RIG, 3.0, True, IDLE)
    world_limbs(a); a.ground = lambda t: 0.45
    lie(a, 0.0, head=2)
    lie(a, 1.5, 'sine', breathe=1.0, head=4)             # величавое дыхание
    lie(a, 3.0, 'sine', head=2)
    # медленный царственный поворот головы и взмах хвоста
    a.k(0.0, 'io', Jaw=(-2, 0, 0))
    a.add('Head', lambda t: (0, 22 * S(TAU * t / 3.0), 3 * S(TAU * t / 3.0), 0, 0, 0))
    a.add('Tail', lambda t: (0, 8 * S(TAU * t / 3.0) + 38 * bump(t, 1.2, 2.2) * S(TAU * (t - 1.2) / 1.0 + 0.0), 0, 0, 0, 0))   # взмах хвоста
    a.add('Torso', lambda t: (0, 0, 0.6 * S(TAU * t / 3.0), 0, 0, 0))
    a.drag('Head', 'Torso', 0.25, 1.0, (1, 0, 0, 0, 0, 0)); a.drag('Tail', 'Torso', 0.2, 2.0, (1, 0, 0, 0, 0, 0))
    return a

def make_wake():
    a = Anim('DesertWake', RIG, 1.0, False, ACTION)
    world_limbs(a)
    lie(a, 0.0)
    a.k(0.09, 'snap', Head=(40, 0, 0), Jaw=(-6, 0, 0))                                            # вздёрнул голову
    a.k(0.22, 'io', Torso=((-56, 0, 0), (0, -0.5, 0)), Head=(56, 0, 0), ArmL=(30, 0, -6), ArmR=(30, 0, 6),
        ForearmL=(40, 0, 0), ForearmR=(40, 0, 0), HandL=(-60, 0, 0), HandR=(-60, 0, 0),
        LegL=(100, 0, -12), LegR=(100, 0, 12), Tail=(-10, 0, 0))                                  # упреждение: подобрал лапы
    roar = dict(LegL=(0, 0, -8), LegR=(0, 0, 8), ArmL=(46, 0, -74), ArmR=(46, 0, 74), ForearmL=(10, 0, 0), ForearmR=(10, 0, 0),
                HandL=(8, 0, 0), HandR=(8, 0, 0), Tail=(-28, 0, 0))
    a.k(0.42, 'ob', Torso=((12, 0, 0), (0, 0.5, 0)), Head=(22, 0, 0), Jaw=(-48, 0, 0), **roar)    # на дыбы, лапы-«крылья» в стороны, рёв
    a.k(0.56, 'io', Torso=((18, 0, 0), (0, 0.4, 0)), Head=(26, 0, 0), ArmL=(30, 0, -50), ArmR=(160, 0, 20), ForearmR=(14, 0, 0), HandR=(10, 0, 0))   # правая лапа вверх
    a.k(0.64, 'io', Torso=((22, 0, 0), (0, 0.45, 0)), ArmR=(172, 0, 14), Head=(24, 0, 0), Jaw=(-44, 0, 0))
    a.k(0.72, 'snap', Torso=((-50, 0, 0), (0, 0, -0.3)), Head=(34, 0, 0), Jaw=(-26, 0, 0),
        ArmL=(34, 0, -22), ArmR=(-6, 0, 8), ForearmL=(10, 0, 0), ForearmR=(-4, 0, 0), HandL=(-30, 0, 0), HandR=(-20, 0, 0),
        LegL=(8, 0, -8), LegR=(8, 0, 8), Tail=(28, 0, 0))                                         # УДАР лапой
    a.k(0.84, 'out', Torso=((-56, 0, 0), (0, 0, -0.2)), Head=(46, 0, 0), Jaw=(-12, 0, 0))
    quad(a, 1.0, 'io')
    a.add('Head', lambda t: (0, 7 * S(TAU * 13 * t) * env(t, 0.42, 0.52), 0, 0, 0, 0))
    a.add('Torso', lambda t: (1.5 * S(TAU * 20 * t) * env(t, 0.5, 0.62), 0, 0, 0, 0, 0))
    a.drag('Head', 'Torso', 0.07, 0.9, (1, 0, 0, 0, 0, 0)); a.drag('Jaw', 'Head', 0.05, 1.0, (1, 0, 0, 0, 0, 0))
    a.drag('ForearmL', 'ArmL', 0.06, 0.7); a.drag('ForearmR', 'ArmR', 0.06, 0.7)
    a.drag('Tail', 'Torso', 0.1, 1.5, (1, 0, 0, 0, 0, 0))
    a.marker(0.42, 'Roar', ''); a.marker(0.72, 'Impact', 'Slam')
    a.ground = lambda t: 0.45 - 0.25 * t * t + 0.5 * bump(t, 0.3, 0.6)
    return a

RUN_T = 0.7
def make_run():
    T = RUN_T
    a = Anim('DesertRun', RIG, T, True, MOVE)
    world_limbs(a, feet_flat=False)
    u = lambda t: (t / T + 0.04) % 1.0
    TORSO = [(0, -44), (0.3, -60), (0.5, -52), (0.78, -42), (1, -44)]
    ARM = [(0, 24), (0.12, 0), (0.3, -34), (0.5, -26), (0.75, 26), (1, 24)]
    FORE = [(0, 8), (0.12, 18), (0.3, 50), (0.5, 60), (0.75, 30), (1, 8)]
    LEG = [(0, -62), (0.2, -34), (0.34, 30), (0.5, 28), (0.65, 0), (0.8, -42), (1, -62)]
    CF = [(0, 1), (0.22, 1), (0.34, 0), (0.88, 0), (1.0, 1)]          # контакт передних
    CH = [(0, 0), (0.44, 0), (0.5, 1), (0.74, 1), (0.84, 0), (1, 0)]  # контакт задних
    a.add('Torso', lambda t: (interp(u(t), TORSO), 5 * S(TAU * u(t) + 1.0), 3 * S(TAU * u(t)), 0, 0, 0))
    for s, sg in (('L', -1), ('R', 1)):
        a.add('Arm' + s, (lambda sg: lambda t: (interp(u(t), ARM), 0, sg * 7, 0, 0, 0))(sg))
        a.add('Forearm' + s, lambda t: (interp(u(t), FORE), 0, 0, 0, 0, 0))
        a.add('Hand' + s, lambda t: (-(interp(u(t), ARM) + interp(u(t), FORE)) * interp(u(t), CF) + 14 * (1 - interp(u(t), CF)), 0, 0, 0, 0, 0))
        a.add('Leg' + s, (lambda sg: lambda t: (interp(u(t), LEG), 0, sg * 5, 0, 0, 0))(sg))
        a.add('Foot' + s, lambda t: (-interp(u(t), LEG) * interp(u(t), CH) + 34 * (1 - interp(u(t), CH)), 0, 0, 0, 0, 0))
    a.add('Head', lambda t: (-interp(u(t), TORSO) * 0.92 + 4 * S(TAU * u(t) + 2.0), 0, 0, 0, 0, 0))
    a.add('Jaw', lambda t: (-14, 0, 0, 0, 0, 0))
    a.add('Tail', lambda t: (16 + 8 * S(TAU * u(t) + 0.5), 0, 0, 0, 0, 0))
    a.drag('Head', 'Torso', 0.06, 0.8, (1, 1, 1, 0, 0, 0)); a.drag('Tail', 'Torso', 0.12, 2.0, (1, 1, 1, 0, 0, 0))
    a.marker(0.0, 'Step', 'Right'); a.marker(T / 2, 'Step', 'Left')
    a.ground = lambda t: 0.25 + 1.0 * bump(u(t), 0.25, 0.48) + 1.4 * bump(u(t), 0.8, 1.0)
    return a

def make_hit():
    a = Anim('DesertHit', RIG, 0.6, False, ACTION)
    world_limbs(a)
    quad(a, 0.0)
    a.k(0.17, 'out', Torso=((-30, 14, 0), (0, 0.3, 0)), Head=(22, -10, 0), Jaw=(-30, 0, 0),
        ArmR=(132, -26, 32), ForearmR=(-8, 0, 0), HandR=(10, 0, 0), ArmL=(70, 0, -16), ForearmL=(10, 0, 0),
        LegL=(4, 0, -8), LegR=(-4, 0, 8), Tail=(-12, 0, 0))                            # привстал, правая лапа в замахе
    a.k(0.23, 'io', Torso=((-26, 18, 0), (0, 0.35, 0)), ArmR=(140, -32, 36), Jaw=(-36, 0, 0))
    a.k(0.30, 'snap', Torso=((-50, -16, 0), (0, -0.1, 0)), Head=(40, 10, 0), Jaw=(-20, 0, 0),
        ArmR=(36, 42, -12), ForearmR=(10, 0, 0), HandR=(-40, 0, 0), ArmL=(30, 0, -10),
        LegL=(6, 0, -8), LegR=(-4, 0, 8), Tail=(26, 0, 0))                             # ШЛЕПОК лапой наискось сверху вниз
    a.k(0.40, 'out', Torso=((-56, -20, 0), (0, -0.2, 0)), ArmR=(18, 50, -14), Head=(48, 14, 0))
    quad(a, 0.6, 'io')
    a.drag('Head', 'Torso', 0.06, 0.9, (1, 1, 1, 0, 0, 0))
    a.drag('ForearmR', 'ArmR', 0.05, 0.6); a.drag('HandR', 'ArmR', 0.07, 0.4)
    a.drag('Jaw', 'Head', 0.05, 1.0, (1, 0, 0, 0, 0, 0)); a.drag('Tail', 'Torso', 0.1, 1.5)
    a.marker(0.3, 'Impact', 'Swipe')
    a.ground = lambda t: 0.07 + 0.3 * bump(t, 0.05, 0.28)
    return a

# ---------------- питомцы ----------------
WS = -1   # знак раскрытия панциря скарабея (rx<0 = задний край вверх; проверяется в Studio)

def fennec():
    a = Anim('PetFennecIdle', 'Fennec', L, True, IDLE)
    breathe(a, 0.04, 1.5)
    # «локаторы»-уши: голова с наклоном ловит звук вправо, рывок влево, потом копает песок
    a.k(0, 'io', Head=(4, 0, 0)); a.k(0.3, 'out', Head=(8, 28, -14)); a.k(0.75, 'io', Head=(8, 28, -14))
    a.k(0.9, 'snap', Head=(6, -24, 12)); a.k(1.3, 'io', Head=(6, -24, 12)); a.k(1.55, 'io', Head=(-24, 0, 0))
    a.k(2.1, 'io', Head=(-26, 0, 0)); a.k(2.5, 'io', Head=(4, 0, 0))
    a.add('Body', lambda t: (-7 * burst(t, 1.4, 2.2), 0, 0, 0, 0, 0))
    a.add('LegFL', lambda t: (30 * S(TAU * 5 * t) * burst(t, 1.5, 2.1), 0, 0, 0, 0, 0))     # копает передними лапами
    a.add('LegFR', lambda t: (30 * S(TAU * 5 * t + 3.14) * burst(t, 1.5, 2.1), 0, 0, 0, 0, 0))
    a.add('Head', lambda t: (3 * S(TAU * 8 * t) * burst(t, 0.2, 0.8), 0, 0, 0, 0, 0))
    a.add('Tail', lambda t: (8, 20 * w(t, 1.25), 8 * w(t, 1.25, -1.0), 0, 0, 0))
    a.drag('Head', 'Body', 0.15, 1.0); a.drag('Tail', 'Body', 0.2, 2.0)
    plant_legs(a, QUAD); return a

def scarab():
    a = Anim('PetScarabIdle', 'Scarab', L, True, IDLE)
    breathe(a, 0.03, 1.0)
    # катит шарик: передние лапки поочерёдно толкают, голова кивает; затем раскрывает надкрылья и жужжит
    a.k(0, 'io', Head=(6, 0, 0)); a.k(0.5, 'io', Head=(-8, 0, 0)); a.k(1.0, 'io', Head=(6, 0, 0)); a.k(1.4, 'io', Head=(10, 14, 0))
    a.k(1.7, 'io', Head=(14, 0, 0)); a.k(2.3, 'io', Head=(10, 0, 0)); a.k(2.5, 'io', Head=(6, 0, 0))
    a.add('LegFL', lambda t: (26 * S(TAU * 2 * t / 1.0) * burst(t, 0.0, 1.2), 0, 0, 0, 0, 0))
    a.add('LegFR', lambda t: (26 * S(TAU * 2 * t / 1.0 + 3.14) * burst(t, 0.0, 1.2), 0, 0, 0, 0, 0))
    a.add('Body', lambda t: (-4 * burst(t, 0.0, 1.2) * S(TAU * 2 * t), 0, 0, 0, 0, 0))
    def open_(t): return burst(t, 1.35, 2.35) ** 0.5 if 1.35 < t < 2.35 else 0.0
    def buzz(t): return S(TAU * 16 * t) * open_(t)
    a.add('WingL', lambda t: (WS * (34 * open_(t) + 5 * buzz(t)), 0, -(10 * open_(t) + 4 * buzz(t)), 0, 0, 0))
    a.add('WingR', lambda t: (WS * (34 * open_(t) + 5 * buzz(t)), 0, (10 * open_(t) + 4 * buzz(t)), 0, 0, 0))
    a.add('Body', lambda t: (0, 0, 0, 0, 0.1 * open_(t) + 0.03 * buzz(t), 0))
    a.add('LegBL', lambda t: (8 * S(TAU * 4 * t) * burst(t, 1.35, 2.35), 0, 0, 0, 0, 0)); a.add('LegBR', lambda t: (-8 * S(TAU * 4 * t) * burst(t, 1.35, 2.35), 0, 0, 0, 0, 0))
    a.drag('Head', 'Body', 0.12, 1.0)
    plant_legs(a, QUAD); return a

def camel_calf():
    a = Anim('PetCamelCalfIdle', 'CamelCalf', L, True, IDLE)
    breathe(a, 0.05, 1.5)
    a.add('Body', lambda t: (0, 0, 3 * w(t), 0, 0, 0))                                     # шатается на длинных ногах
    a.k(0, 'io', Head=(6, 0, 0)); a.k(0.5, 'io', Head=(16, 0, 0)); a.k(1.2, 'io', Head=(12, 14, -6))     # задирает нос
    a.k(1.6, 'io', Head=(-10, 0, 0)); a.k(2.0, 'ob', Head=(4, -8, 6)); a.k(2.5, 'io', Head=(6, 0, 0))
    a.add('Head', lambda t: (1.8 * S(TAU * 3 * t) , 5 * S(TAU * 3 * t + 1.57) * burst(t, 0.1, 1.4), 0, 0, 0, 0))   # жуёт
    a.k(0, 'io', LegFR=(0, 0, 0)); a.k(1.7, 'io', LegFR=(0, 0, 0)); a.k(1.9, 'ob', LegFR=(34, 0, 0)); a.k(2.1, 'in', LegFR=(-6, 0, 0)); a.k(2.5, 'io', LegFR=(0, 0, 0))   # топнул копытом
    a.add('Tail', lambda t: (6, 28 * w(t, 1.25), 0, 0, 0, 0))
    a.drag('Head', 'Body', 0.2, 1.0); a.drag('Tail', 'Body', 0.2, 2.0)
    plant_legs(a, QUAD); return a

def sand_lizard():
    a = Anim('PetSandLizardIdle', 'SandLizard', L, True, IDLE)
    # отжимается на солнце (передние лапы выпрямляются), быстрый «язык»-рывок головой, хвост S-волной
    def pu(t): return burst(t, 0.15, 1.35) * (0.5 - 0.5 * C(TAU * 2 * (t - 0.15) / 1.2))
    a.add('Body', lambda t: (16 * pu(t), 0, 0, 0, 0.12 * pu(t), 0))
    a.add('Head', lambda t: (-8 * pu(t), 0, 0, 0, 0, 0))
    a.k(0, 'io', Head=(0, 0, 0)); a.k(1.55, 'io', Head=(0, 0, 0)); a.k(1.62, 'snap', Head=(10, 20, 0)); a.k(1.72, 'snap', Head=(-4, -16, 0))
    a.k(1.82, 'snap', Head=(8, 14, 0)); a.k(2.0, 'out', Head=(0, 0, 0)); a.k(2.5, 'io', Head=(0, 0, 0))
    a.add('Tail', lambda t: (0, 28 * w(t, 1.25), 0, 0, 0, 0))
    a.add('Body', lambda t: (0.8 * w(t, 0.6), 2.5 * w(t, 1.25), 0, 0, 0, 0))
    a.add('LegBL', lambda t: (0, 0, 0, 0, 0, 0))
    a.drag('Head', 'Body', 0.1, 1.0); a.drag('Tail', 'Body', 0.15, 1.8)
    plant_legs(a, QUAD); return a

def golden_cobra():
    a = Anim('PetGoldenCobraIdle', 'GoldenCobra', L, True, IDLE)
    breathe(a, 0.05, 1.0)
    # завороженно покачивается, откидывается и молниеносно бросается вперёд, потом снова качается
    a.add('Head', lambda t: (5 * w(t, 1.25, 0.5), 12 * w(t, L, 1.0), 14 * w(t, L), 0, 0, 0))
    a.k(0, 'io', Head=(0, 0, 0)); a.k(1.1, 'io', Head=(6, 0, 0)); a.k(1.4, 'ib', Head=(18, 0, 0))
    a.k(1.52, 'snap', Head=((-28, 0, 0), (0, -0.1, -0.6))); a.k(1.8, 'ob', Head=((10, 0, 0), (0, 0, 0))); a.k(2.5, 'io', Head=(0, 0, 0))
    a.add('Tail', lambda t: (0, 30 * w(t, 1.25, -0.6), 0, 0, 0, 0))
    a.add('Tail', lambda t: (0, 14 * S(TAU * 12 * t) * burst(t, 1.45, 1.9), 0, 0, 0, 0))   # трещит кончиком хвоста при броске
    a.add('Body', lambda t: (0, 0, 3 * w(t, L, 0.3), 0, 0, 0))
    a.drag('Head', 'Body', 0.15, 1.0)
    return a

def sphinx_cat():
    a = Anim('PetSphinxCatIdle', 'SphinxCat', L, True, IDLE)
    breathe(a, 0.04, 1.2)
    # величавая: надменно отворачивает голову, медленно «моргает» кивком, потягивается (передом вниз) и взмахивает хвостом
    a.k(0, 'io', Head=(10, 0, 0)); a.k(0.5, 'io', Head=(14, -18, 4)); a.k(0.95, 'io', Head=(14, -18, 4)); a.k(1.05, 'io', Head=(-4, -16, 4))
    a.k(1.2, 'io', Head=(14, -14, 4)); a.k(1.45, 'io', Head=(10, 0, 0)); a.k(1.8, 'io', Head=(22, 0, 0)); a.k(2.2, 'io', Head=(22, 0, 0)); a.k(2.5, 'io', Head=(10, 0, 0))
    a.add('Body', lambda t: (-13 * burst(t, 1.4, 2.3), 0, 0, 0, 0.02 * burst(t, 1.4, 2.3), 0))
    a.add('LegFL', lambda t: (26 * burst(t, 1.4, 2.3), 0, 0, 0, 0, 0)); a.add('LegFR', lambda t: (26 * burst(t, 1.4, 2.3), 0, 0, 0, 0, 0))
    a.add('Tail', lambda t: (10 * w(t, 2.5, 0.5), 20 * w(t, L), 0, 0, 0, 0))
    a.add('Tail', lambda t: (0, 40 * S(TAU * 2 * (t - 0.2)) * burst(t, 0.2, 0.9), 0, 0, 0, 0))   # резкий взмах
    a.drag('Head', 'Body', 0.18, 1.0); a.drag('Tail', 'Body', 0.22, 2.0)
    plant_legs(a, QUAD); return a

ALL = [make_sleep, make_wake, make_run, make_hit, make_idle, fennec, scarab, camel_calf, sand_lizard, golden_cobra, sphinx_cat]

def full_report(a, n=10):
    out = []
    for i in range(n + 1):
        t = round(i * a.length / n, 3); r = fk(a, t)
        lo = min(r.items(), key=lambda kv: kv[1][0])
        out.append(f't={t:5.2f} min={lo[0]}:{lo[1][0]:+.2f} ' + ' '.join(f'{j}={r[j][0]:+.1f}' for j in ('FootL', 'FootR', 'HandL', 'HandR', 'Torso', 'Head') if j in r))
    return '\n'.join(out)
