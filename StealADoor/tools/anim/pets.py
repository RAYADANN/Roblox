"""Idle питомцев Forest + эксклюзивов. Цикл 2.5 с. Ключевые черты характера на каждого."""
import math
from animlib import Anim, V

S = math.sin; TAU = 2 * math.pi
L = 2.5

def w(t, period=L, ph=0.0):
    return S(TAU * (t / period) + ph)

def burst(t, a, b):
    if t <= a or t >= b: return 0.0
    return math.sin(math.pi * (t - a) / (b - a))

def base(name, rig):
    a = Anim(f'Pet{name}Idle', rig, L, True, 0)
    return a

def plant_legs(a, legs):
    """Ноги остаются на земле, пока тело дышит/качается."""
    def body(t):
        v = a._keyed('Body', t)
        for fn in a.procs.get('Body', []): v = v + V(*[fn(t)[:3]], fn(t)[3:])
        return v
    for lg in legs:
        a.add(lg, lambda t: -body(t) * [1, 0, 1, 0, 1, 0])

def breathe(a, amp_y, amp_rx, ph=0.0):
    a.add('Body', lambda t: (amp_rx * w(t, ph=ph), 0, 0, 0, amp_y * (0.5 + 0.5 * w(t, ph=ph - 1.57)), 0))

QUAD = ['LegFL', 'LegFR', 'LegBL', 'LegBR']

def fox():
    a = base('FoxCub', 'FoxCub')
    breathe(a, 0.05, 2)
    a.add('Body', lambda t: (0, 0, 2.5 * w(t), 0, 0, 0))
    a.k(0, 'io', Head=(4, 0, 0)); a.k(0.9, 'ob', Head=(8, 10, -14))      # любопытный наклон головы
    a.k(1.6, 'io', Head=(8, 10, -14)); a.k(2.1, 'ob', Head=(2, -6, 6)); a.k(2.5, 'io', Head=(4, 0, 0))
    a.add('Tail', lambda t: (8 + 6 * w(t, 1.25), 26 * w(t, 1.25), 10 * w(t, 1.25, -0.8), 0, 0, 0))   # пушистый хвост виляет
    a.drag('Head', 'Body', 0.18, 1.0); a.drag('Tail', 'Body', 0.2, 2.0)
    plant_legs(a, QUAD); return a

def deer(name='FlowerDeer', rig='FlowerDeer', tail='Tail'):
    a = base(name, rig)
    breathe(a, 0.05, 1.5)
    a.k(0, 'io', Head=(0, 0, 0)); a.k(0.7, 'io', Head=(6, 8, -5)); a.k(1.3, 'io', Head=(-10, 4, 0))   # тянется вниз (щиплет цветы)
    a.k(1.55, 'ob', Head=(8, -6, 6)); a.k(2.5, 'io', Head=(0, 0, 0))
    a.add('Head', lambda t: (3 * burst(t, 1.3, 1.6) * S(TAU * 8 * t), 0, 0, 0, 0, 0))
    a.add(tail, lambda t: (35 * burst(t, 1.5, 1.75) + 25 * burst(t, 1.8, 2.0), 0, 0, 0, 0, 0))  # хвостик-флик
    a.k(0, 'io', LegFR=(0, 0, 0)); a.k(1.8, 'io', LegFR=(0, 0, 0)); a.k(1.98, 'ob', LegFR=(28, 0, 0)); a.k(2.2, 'in', LegFR=((-4, 0, 0), (0, 0, 0))); a.k(2.5, 'io', LegFR=(0, 0, 0))
    a.drag('Head', 'Body', 0.2, 1.0)
    plant_legs(a, QUAD); return a

def unicorn(name):
    tail = 'Tail_Neon1' if name == 'NeonUnicorn' else 'Tail'
    a = base(name, name)
    breathe(a, 0.05, 1.5)
    a.k(0, 'io', Head=(0, 0, 0)); a.k(0.55, 'ib', Head=(-6, 0, 0)); a.k(0.85, 'ob2', Head=(22, 0, 4))   # гордый взмах головой
    a.k(1.4, 'io', Head=(10, -6, 2)); a.k(2.5, 'io', Head=(0, 0, 0))
    a.add(tail, lambda t: (10 * w(t, L, 0.5), 22 * w(t, 1.25), 0, 0, 0, 0))
    # копыто роет землю
    a.k(0, 'io', LegFL=(0, 0, 0)); a.k(1.5, 'io', LegFL=(0, 0, 0)); a.k(1.68, 'out', LegFL=(32, 0, 0)); a.k(1.86, 'in', LegFL=(-14, 0, 0))
    a.k(2.02, 'out', LegFL=(26, 0, 0)); a.k(2.2, 'in', LegFL=(-8, 0, 0)); a.k(2.5, 'io', LegFL=(0, 0, 0))
    a.drag('Head', 'Body', 0.15, 1.0); a.drag(tail, 'Body', 0.18, 2.0)
    plant_legs(a, QUAD); return a

def bunny():
    a = base('Bunny', 'Bunny')
    # подскок: присел (упреждение) -> прыжок -> приземление со сжатием -> отпружинил
    a.k(0.0, 'io', Body=((0, 0, 0), (0, 0, 0)))
    a.k(0.75, 'io', Body=((0, 0, 0), (0, 0, 0)))
    a.k(0.95, 'io', Body=((-8, 0, 0), (0, -0.14, 0)))
    a.k(1.2, 'out', Body=((6, 0, 0), (0, 0.55, 0)))
    a.k(1.42, 'in', Body=((-2, 0, 0), (0, 0.0, 0)))
    a.k(1.55, 'out', Body=((-6, 0, 0), (0, -0.12, 0)))
    a.k(1.8, 'ob', Body=((0, 0, 0), (0, 0, 0)))
    a.k(2.5, 'io', Body=((0, 0, 0), (0, 0, 0)))
    a.add('Body', lambda t: (1.5 * w(t), 0, 0, 0, 0.03 * w(t, 0.625), 0))
    # нос-шмыг: голова мелко дрожит
    a.add('Head', lambda t: (2.5 * S(TAU * 7 * t) * (burst(t, 0.1, 0.6) + burst(t, 2.0, 2.45)), 0, 0, 0, 0, 0))
    a.k(0, 'io', Head=(0, 0, 0)); a.k(1.9, 'io', Head=(0, 0, 0)); a.k(2.1, 'ob', Head=(4, 0, -10)); a.k(2.5, 'io', Head=(0, 0, 0))
    # уши: запаздывают за вертикальной скоростью тела + ленивое покачивание
    def py(t): return a._keyed('Body', t % L)[4]
    for s, sg in (('EarL', -1), ('EarR', 1)):
        a.add(s, (lambda sg: lambda t: (90 * (py(t - 0.08) - py(t)) + 6 * w(t, L, 0.9), 0, sg * (5 + 4 * w(t, 1.25)), 0, 0, 0))(sg))
    def legs_keep(t):
        v = a._keyed('Body', t % L)
        return (-v[0], 0, 0, 0, 0, 0)
    for lg in QUAD: a.add(lg, legs_keep)
    # задние лапы — толчок, передние — тянутся при прыжке
    a.k(0, 'io', LegBL=(0, 0, 0), LegBR=(0, 0, 0), LegFL=(0, 0, 0), LegFR=(0, 0, 0))
    a.k(0.95, 'io', LegBL=(0, 0, 0), LegBR=(0, 0, 0), LegFL=(0, 0, 0), LegFR=(0, 0, 0))
    a.k(1.2, 'out', LegBL=(-35, 0, 0), LegBR=(-35, 0, 0), LegFL=(25, 0, 0), LegFR=(25, 0, 0))
    a.k(1.45, 'io', LegBL=(0, 0, 0), LegBR=(0, 0, 0), LegFL=(0, 0, 0), LegFR=(0, 0, 0))
    a.k(2.5, 'io', LegBL=(0, 0, 0), LegBR=(0, 0, 0), LegFL=(0, 0, 0), LegFR=(0, 0, 0))
    a.drag('Head', 'Body', 0.08, 0.8)
    a.marker(1.5, 'Land', '')
    return a

def hedgehog():
    a = base('Hedgehog', 'Hedgehog')
    a.add('Body', lambda t: (2 * w(t), 0, 6 * w(t, 1.25), 0, 0.06 * (0.5 + 0.5 * w(t, 1.25, -1.57)), 0))  # переваливается с боку на бок
    a.k(0, 'io', Head=((0, 0, 0), (0, 0, 0))); a.k(0.6, 'ob', Head=((10, 0, 0), (0, 0.05, -0.18)))   # высунул нос
    a.k(1.5, 'io', Head=((6, 12, 0), (0, 0.05, -0.18))); a.k(1.9, 'in', Head=((-6, 0, 0), (0, -0.05, 0.12)))  # спрятал
    a.k(2.5, 'ob', Head=((0, 0, 0), (0, 0, 0)))
    a.add('Head', lambda t: (4 * S(TAU * 8 * t) * burst(t, 0.6, 1.3), 0, 0, 0, 0, 0))   # нюхает
    a.drag('Head', 'Body', 0.12, 1.0)
    # лапки семенят в такт качанию
    for lg, ph in (('LegFL', 0), ('LegBR', 0), ('LegFR', 3.14), ('LegBL', 3.14)):
        a.add(lg, (lambda ph: lambda t: (14 * w(t, 1.25, ph), 0, -6 * w(t, 1.25), 0, 0.05 * max(0, w(t, 1.25, ph)), 0))(ph))
    return a

def owlet():
    a = base('Owlet', 'Owlet')
    breathe(a, 0.06, 2)
    # резкие «совиные» повороты головы с фиксацией + наклон
    a.k(0.0, 'io', Head=(0, 0, 0)); a.k(0.35, 'io', Head=(0, 0, 0)); a.k(0.5, 'snap', Head=(0, 45, 0))
    a.k(0.95, 'io', Head=(0, 45, -18)); a.k(1.1, 'snap', Head=(0, -35, 0)); a.k(1.55, 'io', Head=(4, -35, 16))
    a.k(1.7, 'snap', Head=(0, 0, 0)); a.k(2.5, 'io', Head=(0, 0, 0))
    a.add('Head', lambda t: (0, 0, 0, 0, 0.04 * w(t, 1.25), 0))
    # трепет крыльями (4 взмаха) и подпрыг на лапках
    def flap(t): return (0.5 - 0.5 * math.cos(TAU * 8 * (t - 1.85))) * burst(t, 1.85, 2.35)
    a.add('WingR', lambda t: (0, 0, 8 + 45 * flap(t), 0, 0, 0))
    a.add('WingL', lambda t: (0, 0, -8 - 45 * flap(t), 0, 0, 0))
    a.add('Body', lambda t: (0, 0, 0, 0, 0.22 * burst(t, 1.9, 2.35), 0))
    a.add('Body', lambda t: (0, 0, 4 * w(t), 0, 0, 0))
    plant_legs(a, ['LegL', 'LegR'])
    a.drag('WingL', 'Body', 0.1, 1.0, (0, 0, 1, 0, 0, 0)); a.drag('WingR', 'Body', 0.1, 1.0, (0, 0, 1, 0, 0, 0))
    return a

def dragon(name, regal=False):
    a = base(name, name)
    k = 1.25 if regal else 1.0
    period = L / 2   # 2 взмаха за цикл
    def flap(t): return w(t, period)
    a.add('WingR', lambda t: (0, 8 * w(t, period, 0.6), 18 + 22 * k * flap(t), 0, 0, 0))
    a.add('WingL', lambda t: (0, -8 * w(t, period, 0.6), -18 - 22 * k * flap(t), 0, 0, 0))
    # взмах вниз приподнимает тело (с запаздыванием)
    a.add('Body', lambda t: (2 * w(t, period, -2.0), 0, 0, 0, 0.1 * (0.5 + 0.5 * w(t, period, -2.2)), 0))
    a.add('Tail', lambda t: (6 * w(t, period, -2.6), 20 * w(t, L), 0, 0, 0, 0))
    lift = 12 if regal else 6
    a.k(0, 'io', Head=(lift, 0, 0)); a.k(1.0, 'io', Head=(lift + 6, 14, -6)); a.k(1.25, 'ib', Head=(lift - 4, 10, 0))
    a.k(1.55, 'ob2', Head=(lift + 10, -4, 4)); a.k(2.5, 'io', Head=(lift, 0, 0))   # горделивый «рык»-кивок
    a.drag('Head', 'Body', 0.15, 1.0); a.drag('Tail', 'Body', 0.2, 2.0)
    plant_legs(a, QUAD); return a

ALL = [hedgehog, fox, owlet, bunny, lambda: deer(), lambda: dragon('WoodDragon'),
       lambda: unicorn('CrystalUnicorn'), lambda: unicorn('NeonUnicorn'), lambda: dragon('CrownDragon', regal=True)]
