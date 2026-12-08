"""animator_v1: процедурно-ключевой автор анимаций -> запечённый KeyframeSequence (.rbxmx).
Оси модели: перёд = -Z, право = +X, верх = +Y. Повороты в градусах, Pose.CFrame = CFrame.Angles(rx,ry,rz) (Rx*Ry*Rz).
rx+ : нос/рука/нога вперёд-вверх, корпус назад.  ry+ : поворот влево.  rz+ : наклон верха влево (правая рука наружу, левая внутрь).
"""
import json, math, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RIGS = json.load(open(os.path.join(HERE, 'rigs.json')))
FPS = 30

# ---------- easing (сегмент К ключу) ----------
def _back_out(x, s=1.70158):
    x -= 1; return x * x * ((s + 1) * x + s) + 1
def _back_in(x, s=1.70158):
    return x * x * ((s + 1) * x - s)
EASE = {
    'lin': lambda x: x,
    'hold': lambda x: 0.0,
    'in': lambda x: x ** 3,
    'out': lambda x: 1 - (1 - x) ** 3,
    'io': lambda x: 4 * x ** 3 if x < .5 else 1 - (-2 * x + 2) ** 3 / 2,
    'sine': lambda x: -(math.cos(math.pi * x) - 1) / 2,
    'ob': _back_out,                       # перелёт (доводка)
    'ob2': lambda x: _back_out(x, 2.6),    # сильный перелёт
    'ib': _back_in,                        # упреждение (замах назад)
    'oe': lambda x: 1 if x >= 1 else (2 ** (-10 * x) * math.sin((x * 10 - .75) * (2 * math.pi) / 3) + 1),
    'snap': lambda x: 1 - (1 - x) ** 5,    # очень резкий удар
}

def V(r=(0, 0, 0), p=(0, 0, 0)):
    return np.array([*r, *p], dtype=float)

class Anim:
    def __init__(self, name, rig, length, loop, priority):
        self.name, self.rigname, self.rig = name, rig, RIGS[rig]
        self.length, self.loop, self.priority = length, loop, priority
        self.keys = {}      # joint -> [(t, vec6, ease)]
        self.procs = {}     # joint -> [fn(t)->vec6]
        self.drags = []     # (child, parent, delay, gain, mask)
        self.markers = []   # (t, name, value)
        self.ground = None  # (lift_fn) — авто-контакт с землёй: самая низкая часть = 0 (+ lift)

    # ключевая поза: k(t, ease, Joint=(rx,ry,rz) | Joint=((rx,ry,rz),(px,py,pz)))
    def k(self, t, ease='io', **joints):
        for j, v in joints.items():
            assert j in self.rig['joints'], (self.name, j)
            if len(v) == 2 and hasattr(v[0], '__len__'):
                vec = V(v[0], v[1])
            else:
                vec = V(v)
            self.keys.setdefault(j, []).append((t, vec, ease))
        return self

    def add(self, joint, fn):
        assert joint in self.rig['joints'], (self.name, joint)
        self.procs.setdefault(joint, []).append(fn); return self

    def drag(self, child, parent, delay, gain=1.0, mask=(1, 1, 1, 0, 0, 0)):
        """Захлёст: child запаздывает за мировым поворотом parent на delay с."""
        self.drags.append((child, parent, delay, gain, np.array(mask, float))); return self

    def marker(self, t, name, value=''):
        self.markers.append((t, name, value)); return self

    # ---------- evaluate ----------
    def _wrap(self, t):
        if self.loop: return t % self.length
        return min(max(t, 0.0), self.length)

    def _keyed(self, j, t):
        ks = self.keys.get(j)
        if not ks: return V()
        ks = sorted(ks, key=lambda x: x[0])
        if t <= ks[0][0]: return ks[0][1].copy()
        for (t0, v0, _), (t1, v1, e) in zip(ks, ks[1:]):
            if t <= t1:
                x = (t - t0) / (t1 - t0) if t1 > t0 else 1
                return v0 + (v1 - v0) * EASE[e](x)
        return ks[-1][1].copy()

    def _base(self, j, t):
        t = self._wrap(t)
        v = self._keyed(j, t)
        for fn in self.procs.get(j, []):
            v = v + np.array(fn(t), float)
        return v

    def _chain(self, j):
        out = []
        while j in self.rig['joints']:
            out.append(j); j = self.rig['joints'][j]['parent']
        return out

    def _world_rot(self, j, t):
        return sum((self._base(a, t) for a in self._chain(j)), V())

    def sample(self, t):
        pose = {j: self._base(j, t) for j in self.rig['joints']}
        for child, parent, delay, gain, mask in self.drags:
            now = self._world_rot(parent, t)
            past = self._world_rot(parent, t - delay if self.loop else max(0.0, t - delay))
            pose[child] = pose[child] + (past - now) * gain * mask
        if self.ground is not None:
            r = fk_pose(self, pose)
            lo = min(v[0] for v in r.values())
            pose['Torso'] = pose['Torso'] + V((0, 0, 0), (0, -lo + self.ground(self._wrap(t)), 0))
        return pose

    def frames(self):
        n = int(round(self.length * FPS))
        ts = [i / FPS for i in range(n + 1)]
        for t, _, _ in self.markers:   # точное время событий
            if all(abs(t - x) > 1e-4 for x in ts): ts.append(t)
        return sorted(ts)

# ---------- CFrame ----------
def rotm(rx, ry, rz):
    a, b, c = map(math.radians, (rx, ry, rz))
    Rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    Ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    Rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Rx @ Ry @ Rz

def mat4(vec):
    M = np.eye(4); M[:3, :3] = rotm(*vec[:3]); M[:3, 3] = vec[3:]; return M

def T4(p):
    M = np.eye(4); M[:3, 3] = p; return M

# ---------- rbxmx ----------
def _cf_xml(vec):
    R = rotm(*vec[:3]); x, y, z = vec[3:]
    comps = [x, y, z] + [R[i, j] for i in range(3) for j in range(3)]
    tags = ['X', 'Y', 'Z', 'R00', 'R01', 'R02', 'R10', 'R11', 'R12', 'R20', 'R21', 'R22']
    return '<CoordinateFrame name="CFrame">' + ''.join(f'<{tg}>{v:.6f}</{tg}>' for tg, v in zip(tags, comps)) + '</CoordinateFrame>'

def to_rbxmx(anim):
    ref = [0]
    def nref():
        ref[0] += 1; return f'RBX{ref[0]:06d}'
    joints = anim.rig['joints']
    kids = {}
    for j, d in joints.items(): kids.setdefault(d['parent'], []).append(j)
    def pose_xml(name, pose):
        vec = pose.get(name, V())
        s = (f'<Item class="Pose" referent="{nref()}"><Properties>{_cf_xml(vec)}'
             f'<token name="EasingDirection">0</token><token name="EasingStyle">0</token>'
             f'<string name="Name">{name}</string><float name="Weight">1</float></Properties>')
        for c in sorted(kids.get(name, [])): s += pose_xml(c, pose)
        return s + '</Item>'
    out = ['<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
           f'<Item class="KeyframeSequence" referent="{nref()}"><Properties><bool name="Loop">{"true" if anim.loop else "false"}</bool>'
           f'<string name="Name">{anim.name}</string><token name="Priority">{anim.priority}</token></Properties>']
    for t in anim.frames():
        pose = anim.sample(t)
        s = f'<Item class="Keyframe" referent="{nref()}"><Properties><string name="Name">Keyframe</string><float name="Time">{t:.5f}</float></Properties>'
        for mt, mn, mv in anim.markers:
            if abs(mt - t) < 1e-4:
                s += f'<Item class="KeyframeMarker" referent="{nref()}"><Properties><string name="Name">{mn}</string><string name="Value">{mv}</string></Properties></Item>'
        s += pose_xml('HumanoidRootPart', pose) + '</Item>'
        out.append(s)
    out.append('</Item></roblox>')
    return ''.join(out)

# ---------- FK (проверка земли для медведя) ----------
def fk(anim, t):
    return fk_pose(anim, anim.sample(t))

def fk_pose(anim, pose):
    rig = anim.rig; root = np.array(rig.get('root', [0, 0, 0]), float)
    D = {'HumanoidRootPart': np.eye(4)}
    order = []
    def visit(p):
        for j, d in rig['joints'].items():
            if d['parent'] == p: order.append(j); visit(j)
    visit('HumanoidRootPart')
    for j in order:
        d = rig['joints'][j]; J = np.array(d['pos'], float) + root
        D[j] = D[d['parent']] @ T4(J) @ mat4(pose[j]) @ T4(-J)
    res = {}
    for j in order:
        d = rig['joints'][j]
        if 'c' not in d: continue
        c = np.array(d['c'], float); h = np.array(d['size'], float) / 2
        pts = [D[j] @ np.array([*(c + h * np.array(s)), 1]) for s in [(a, b, e) for a in (-1, 1) for b in (-1, 1) for e in (-1, 1)]]
        P = np.array(pts)[:, :3]
        res[j] = (P[:, 1].min(), P.mean(0))
    return res

def ground_report(anim, times=None):
    times = times or [round(i * anim.length / 8, 3) for i in range(9)]
    lines = []
    for t in times:
        r = fk(anim, t)
        lo = min(r.items(), key=lambda kv: kv[1][0])
        feet = ' '.join(f'{j}={r[j][0]:+.2f}' for j in ('FootL', 'FootR', 'HandL', 'HandR') if j in r)
        lines.append(f'  t={t:5.2f} min={lo[0]}:{lo[1][0]:+.2f} | {feet} | head=({r["Head"][1][1]:.1f},{r["Head"][1][2]:.1f})')
    return '\n'.join(lines)
