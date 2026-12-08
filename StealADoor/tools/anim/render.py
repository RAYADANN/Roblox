import sys, numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
from animlib import fk_pose, T4, mat4
import forest
COL = {'Torso': '#7a4a2a', 'Head': '#8a5a35', 'Jaw': '#e8cfa0', 'Tail': '#6a3a20'}
def boxes(a, t):
    rig = a.rig; root = np.array(rig['root'], float); pose = a.sample(t)
    D = {'HumanoidRootPart': np.eye(4)}; order = []
    def visit(p):
        for j, d in rig['joints'].items():
            if d['parent'] == p: order.append(j); visit(j)
    visit('HumanoidRootPart')
    out = []
    for j in order:
        d = rig['joints'][j]; J = np.array(d['pos'], float) + root
        D[j] = D[d['parent']] @ T4(J) @ mat4(pose[j]) @ T4(-J)
        c = np.array(d['c'], float); h = np.array(d['size'], float) / 2
        corners = np.array([[sx, sy, sz] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]) * h + c
        P = (D[j] @ np.c_[corners, np.ones(8)].T).T[:, :3]
        faces = [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]
        out.append((j, [[P[i] for i in f] for f in faces]))
    return out
def sheet(items, fname, elev=10, azim=55):
    n = len(items); fig = plt.figure(figsize=(3.2 * n, 4.2))
    for i, (mk, t, title) in enumerate(items):
        a = mk(); ax = fig.add_subplot(1, n, i + 1, projection='3d')
        for j, faces in boxes(a, t):
            # map: x->X, model -Z (forward)->plot Y, Y->Z
            F = [[(p[0], -p[2], p[1]) for p in f] for f in faces]
            col = COL.get(j, '#9c6b45' if 'Foot' not in j and 'Hand' not in j else '#5a3a22')
            ax.add_collection3d(Poly3DCollection(F, facecolor=col, edgecolor='k', linewidths=0.3, alpha=0.95))
        ax.set_xlim(-11, 11); ax.set_ylim(-9, 13); ax.set_zlim(0, 20)
        ax.set_box_aspect((22, 22, 20)); ax.view_init(elev=elev, azim=azim); ax.set_axis_off()
        xx, yy = np.meshgrid([-11, 11], [-9, 13]); ax.plot_surface(xx, yy, np.zeros_like(xx), color='#7fbf6a', alpha=0.3)
        ax.set_title(title, fontsize=9)
    plt.tight_layout(); plt.savefig(fname, dpi=80); print('saved', fname)
if __name__ == '__main__':
    out = sys.argv[1]
    F = forest
    sheet([(F.make_sleep, 0, 'Sleep 0'), (F.make_sleep, 3.0, 'Sleep 3.0 (клевок)'), (F.make_wake, 0.22, 'Wake .22 сжался'),
           (F.make_wake, 0.45, 'Wake .45 РЁВ'), (F.make_wake, 0.72, 'Wake .72 Impact'), (F.make_wake, 1.0, 'Wake 1.0')], out + '/wake.png')
    sheet([(F.make_run, i * 0.7 / 6, f'Run u={i/6:.2f}') for i in range(6)], out + '/run.png', elev=4, azim=0)
    sheet([(F.make_hit, 0.0, 'Hit 0'), (F.make_hit, 0.2, 'Hit .2 замах'), (F.make_hit, 0.3, 'Hit .30 Impact'), (F.make_hit, 0.42, 'Hit .42 доводка'),
           (F.make_idle, 0.0, 'Idle 0'), (F.make_idle, 1.0, 'Idle 1.0')], out + '/hit_idle.png')
    sheet([(F.make_cutscene, t, f'Cut {t}') for t in (1.25, 1.62, 2.28, 2.6, 3.2, 3.42, 4.0)], out + '/cutscene.png')
