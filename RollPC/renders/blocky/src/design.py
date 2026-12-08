import math
from lib import P, M, S
from mathutils import Euler, Vector

def blade(L, pivot, ang, m, w=0.32, th=0.07, back=0.0, tip=0.25, yrot=0.0):
    """blade long along local z, pointing out from pivot at angle ang (deg above horizontal), right side."""
    a = math.radians(ang)
    d = (math.cos(a), 0, math.sin(a))
    c = (pivot[0] + d[0] * L / 2, pivot[1] + back, pivot[2] + d[2] * L / 2)
    return P(c, (w, th, L), m, rot=(yrot, 90 - ang, 0), taper=(tip, 1))

def robot(rar, pal, style):
    B, B2, G, G2, A, E, EW = (pal[k] for k in ('B', 'B2', 'G', 'G2', 'A', 'E', 'EW'))
    L = rar == 'legend'
    lp = style == 'lowpoly'; vox = style == 'voxel'; toy = style == 'toy'
    T = (lambda a, b: (a, b)) if not lp else (lambda a, b: (a * 0.85 if a < 1 else a * 1.12, b * 0.9 if b < 1 else b))
    from lib import mirror
    R = []
    # ---------------- LEGS ----------------
    M(R, (0.48, -0.1, 0.16), (0.74, 1.08, 0.32), G, taper=T(0.92, 0.85), shift=(0, -0.02))         # foot
    M(R, (0.48, -0.52, 0.2), (0.6, 0.3, 0.26), A, taper=T(0.85, 0.6))         # toe cap
    M(R, (0.48, 0.0, 0.9), (0.6, 0.7, 1.0), B, taper=T(1.18, 1.12))                                 # shin
    M(R, (0.48, 0.0, 1.42), (0.46, 0.56, 0.28), G)                                                  # knee joint
    M(R, (0.5, -0.02, 1.8), (0.56, 0.62, 0.62), B2 if toy else B, taper=T(1.1, 1.05))               # thigh
    M(R, (0.48, -0.36, 0.95), (0.07, 0.03, 0.5), E)                                                 # shin glow
    if toy:
        M(R, (0.48, -0.37, 1.22), (0.52, 0.04, 0.05), G)                                            # panel seam
        M(R, (0.79, 0.0, 0.85), (0.04, 0.5, 0.6), G)                                                # side inset
    if L:
        M(R, (0.48, -0.42, 1.45), (0.56, 0.2, 0.5), A, taper=T(0.55, 0.7), shift=(0, -0.08))        # knee guard
        M(R, (0.5, -0.38, 0.72), (0.5, 0.12, 0.5), B2, taper=T(0.85, 1))                            # shin plate layer
        M(R, (0.82, -0.02, 1.85), (0.12, 0.5, 0.55), A, taper=T(1, 0.6), shift=(0.06, 0))           # thigh outer plate
        M(R, (0.82, 0.25, 0.55), (0.12, 0.22, 0.7), A, rot=(-25, 0, 0), taper=T(1, 0.3))            # calf fin
        M(R, (0.48, 0.48, 0.18), (0.4, 0.3, 0.2), A, taper=T(0.6, 0.6))                             # heel spur
    # ---------------- PELVIS / WAIST ----------------
    S(R, (0, 0, 2.15), (1.2, 0.66, 0.42), G)
    S(R, (0, -0.33, 2.02), (0.5, 0.14, 0.42), B, taper=T(1.7, 1))                                   # codpiece
    S(R, (0, 0, 2.48), (0.92, 0.6, 0.42), G2)
    S(R, (0, -0.3, 2.5), (0.66, 0.12, 0.2), B2)                                                     # abs
    if L:
        S(R, (0, -0.4, 2.02), (0.18, 0.04, 0.24), E)
    # ---------------- TORSO ----------------
    S(R, (0, 0, 3.08), (1.85, 1.12, 0.96), B, taper=T(1.2, 1.06))                                   # chest
    S(R, (0, -0.02, 3.62), (1.5, 0.9, 0.16), B2 if toy else G, taper=T(0.85, 0.8))                  # collar
    if toy or L:
        M(R, (0.55, -0.6, 3.3), (0.62, 0.08, 0.34), A, taper=T(1.1, 1))                             # pec blocks
    if toy:
        S(R, (0, -0.6, 2.75), (1.2, 0.05, 0.05), G)                                                 # seam
        M(R, (1.08, 0, 3.1), (0.05, 0.8, 0.7), G)                                                   # side inset
        M(R, (0.6, -0.575, 2.9), (0.05, 0.05, 0.5), G)                                              # chest seams
        M(R, (0.48, 0.0, 0.32), (0.66, 0.74, 0.06), A)                                              # ankle colour band
    if L:
        M(R, (0.82, -0.4, 3.0), (0.4, 0.3, 0.8), A, taper=T(1.25, 1), rot=(0, 0, -15))              # rib armour
        S(R, (0, -0.42, 3.62), (0.9, 0.2, 0.2), A, taper=T(1.3, 1))                                 # collar plate
        M(R, (0.33, -0.62, 3.48), (0.42, 0.03, 0.05), E)                                            # pec strip
    if lp:
        M(R, (0.47, -0.55, 3.12), (0.86, 0.16, 0.86), B2, rot=(-6, 0, -16), taper=(1.2, 1))       # V-keel chest facets
        for i, (z, w) in enumerate(((2.62, 0.72), (2.5, 0.6), (2.38, 0.48))):
            S(R, (0, -0.34 - 0.03 * i, z), (w, 0.14, 0.1), B if i % 2 == 0 else G, rot=(-10, 0, 0))   # layered abs
        M(R, (0.48, -0.37, 0.78), (0.5, 0.12, 0.62), B2, taper=(1.45, 1), rot=(4, 0, 0))            # shin V plate
        M(R, (0.5, -0.33, 1.86), (0.46, 0.1, 0.4), B2, taper=(0.5, 1), rot=(-8, 0, 0))              # thigh wedge
        M(R, (1.62, -0.02, 2.25), (0.1, 0.5, 0.55), B2, taper=(1, 0.3), rot=(0, 0, 0), shift=(0.05, 0))  # forearm fin
        S(R, (0, -0.06, 4.37), (0.6, 0.62, 0.12), B, taper=(0.55, 0.45))                           # helmet facet top
        S(R, (0, -0.4, 3.86), (0.5, 0.1, 0.16), B2, taper=(1.3, 1), rot=(14, 0, 0))                 # chin wedge
    # energy core housing (core itself added separately)
    S(R, (0, -0.57, 3.0), (0.78 if L else 0.64, 0.1, 0.78 if L else 0.64), G)
    # ---------------- HEAD ----------------
    S(R, (0, 0.05, 3.76), (0.36, 0.36, 0.24), G)
    S(R, (0, -0.04, 4.06), (0.68, 0.7, 0.56) if toy else (0.62, 0.66, 0.52), B, taper=T(0.88, 0.92))
    S(R, (0, -0.37, 4.02), (0.52, 0.04, 0.26), G)
    S(R, (0, -0.39, 4.05), (0.44, 0.04, 0.09), E)                                                   # visor
    S(R, (0, -0.2, 4.36), (0.1, 0.42, 0.12), A)                                # mohawk fin
    M(R, (0.34, 0.0, 4.02), (0.08, 0.3, 0.3), G2)                                                   # ear
    if L:
        S(R, (0, -0.4, 4.27), (0.12, 0.08, 0.12), EW)                                                # crest gem
        M(R, (0.24, -0.36, 4.5), (0.1, 0.07, 0.62), A, rot=(0, 34, 0), taper=T(0.25, 1))            # V crest
        M(R, (0.38, 0.0, 4.25), (0.07, 0.36, 0.45), A, rot=(0, -20, 0), taper=T(0.3, 0.6))          # ear fin
    # ---------------- ARMS ----------------
    M(R, (1.18, 0, 3.32), (0.42, 0.46, 0.42), G)                                                    # shoulder joint
    M(R, (1.33, 0, 2.9), (0.32, 0.34, 0.62), G2)                                                    # upper arm
    M(R, (1.36, -0.02, 2.24), (0.5, 0.56, 0.74), B, taper=T(1.12, 1.08))                            # forearm
    M(R, (1.36, -0.05, 1.74), (0.36, 0.42, 0.3), G)                                                 # hand
    M(R, (1.62, -0.02, 2.3), (0.03, 0.06, 0.45), E)                                                 # forearm glow
    if toy:
        M(R, (1.36, -0.31, 2.55), (0.4, 0.04, 0.05), G)
    if L:
        M(R, (1.66, -0.02, 2.2), (0.14, 0.5, 0.62), A, taper=T(0.5, 0.6), shift=(0.1, 0))           # arm blade
    # ---------------- SHOULDER PADS ----------------
    if lp:
        M(R, (1.36, 0, 3.55), (0.8, 0.9, 0.56), B, rot=(0, -12, 0), taper=(0.45, 0.7), shift=(0.17, 0))
        M(R, (1.62, -0.02, 3.35), (0.14, 0.86, 0.36), B2, rot=(0, -20, 0), taper=(1, 0.7))
    else:
        M(R, (1.36, 0, 3.58), (0.74, 0.86, 0.5), A if toy and not L else B, rot=(0, -12, 0), taper=T(0.8, 0.84))
    if not L:
        M(R, (1.42, -0.44, 3.55), (0.5, 0.04, 0.06), E, rot=(0, -12, 0))
    if L:
        M(R, (1.42, 0, 3.86), (0.74, 0.94, 0.16), A, rot=(0, -16, 0), taper=T(0.85, 0.9))           # top layer
        M(R, (1.74, 0, 3.4), (0.12, 0.9, 0.5), B2, rot=(0, -12, 0), taper=T(1, 0.8))                # side layer
        M(R, (1.52, 0.12, 4.18), (0.1, 0.55, 0.62), B, rot=(0, -14, 0), taper=T(1, 0.15), shift=(0, 0.12))  # spike fin
        M(R, (1.52, 0.12, 4.18), (0.13, 0.04, 0.5), E, rot=(0, -14, 0))                             # fin glow
        M(R, (1.78, -0.46, 3.5), (0.05, 0.04, 0.4), E, rot=(0, -12, 0))
    # ---------------- BACK REACTOR ----------------
    if not L:
        S(R, (0, 0.72, 3.05), (0.86, 0.34, 0.78), G2)
        M(R, (0.22, 0.9, 3.08), (0.08, 0.04, 0.5), E)
        M(R, (0.25, 0.8, 2.56), (0.26, 0.26, 0.22), G)
    else:
        S(R, (0, 0.74, 3.1), (1.05, 0.42, 1.0), G2, taper=T(1.1, 1))
        S(R, (0, 0.97, 3.1), (0.7, 0.08, 0.7), A)
        S(R, (0, 1.02, 3.1), (0.3, 0.06, 0.3), EW)
        M(R, (0.38, 0.86, 2.45), (0.3, 0.3, 0.36), G, taper=T(1.25, 1.25))                          # thrusters
        M(R, (0.38, 0.86, 2.25), (0.22, 0.22, 0.06), EW)
    # ---------------- WINGS ----------------
    if not L:
        M(R, (0.72, 0.88, 3.45), (0.1, 0.42, 0.75), B, rot=(10, -32, 0), taper=T(0.6, 0.4))
    else:
        piv = (0.55, 0.98, 3.55)
        M(R, (0.7, 0.98, 3.55), (0.5, 0.2, 0.2), G)                                                 # wing root
        for ang, ln, m, w, bk in ((58, 1.95, B, 0.55, 0.16), (32, 2.25, A, 0.6, 0.08), (6, 1.75, B, 0.5, 0.0)):
            b = blade(ln, piv, ang, m, w=w, th=0.09, back=bk, tip=0.3)
            R.append(b); R.append(mirror(b))
            g = blade(ln * 0.8, piv, ang, E if (not vox or m is A) else G, w=0.05, th=0.06, back=bk - 0.06, tip=1)
            R.append(g); R.append(mirror(g))
    return R

def core(rar, pal, style, c=(0, -0.62, 3.0), s=1.0, display=False):
    """energy core: a cube cage standing on its edge (diamond facing front) with a glowing heart."""
    B, G, G2, A, E, EW = (pal[k] for k in ('B', 'G', 'G2', 'A', 'E', 'EW'))
    cx, cy, cz = c
    R = []
    rz = Euler((0, math.radians(45), 0), 'XYZ').to_matrix()
    def Q(off, size, m, rot=(0, 45, 0), **k):
        o = rz @ Vector(off) if rot == (0, 45, 0) else Vector(off)
        R.append(P((cx + o.x * s, cy + o.y * s, cz + o.z * s), tuple(v * s for v in size), m, rot=rot, **k))
    if rar == 'common':
        Q((0, 0.02, 0), (0.5, 0.12, 0.5), G2, rot=(0, 0, 0))
        Q((0, -0.04, 0), (0.34, 0.1, 0.34), E, rot=(0, 0, 0))
        Q((0, -0.08, 0), (0.14, 0.06, 0.14), EW, rot=(0, 0, 0))
        return R
    h = 0.36; t = 0.07                     # cage half-size, bar thickness
    for a in (-1, 1):
        for b in (-1, 1):
            Q((a * h, b * h * 0.5, 0), (t, t, 2 * h + t), G)     # bars along z (local)
            Q((0, b * h * 0.5, a * h), (2 * h + t, t, t), G)     # bars along x
    for a in (-1, 1):
        for b in (-1, 1):
            Q((a * h, 0, b * h), (t, h + t, t), G)               # depth bars
            Q((a * h, -h * 0.5 - 0.02, b * h), (0.15, 0.06, 0.15), A)  # accent corner caps
    Q((0, 0, 0), (0.46, 0.34, 0.46), E)                          # glowing heart
    Q((0, -0.08, 0), (0.3, 0.2, 0.3), G2)                        # dark ring layer
    Q((0, -0.14, 0), (0.2, 0.14, 0.2), EW)                       # hot centre
    if display:
        import random
        for i in range(8):
            a = i / 8 * 2 * math.pi; r = 0.78
            R.append(P((cx + r * math.cos(a) * s, cy + 0.12 * math.sin(2 * a) * s, cz + r * math.sin(a) * s),
                       (0.075 * s,) * 3, EW if i % 2 else A, rot=(30 * i, 25 * i, 45)))
    return R
