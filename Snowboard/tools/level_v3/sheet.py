import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, json
plt.rcParams['font.family'] = 'DejaVu Sans'
import os
o = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'docs', 'level', 'v3') + os.sep
names = {'A': 'A «Ущелья»', 'B': 'B «Ярусы»', 'C': 'C «Пик»'}
sub = {'A': 'сеть каньонов и гребней: 4 линии сверху, ледяная пещера,\nхафпайп в каньоне, перелёты гребень→гребень над каньоном',
       'B': '3 параллельных яруса на разных высотах, склон «переламывается»\nдважды; переходы прыжками, туннель, амфитеатр из 3 кромок',
       'C': 'путешествие по биомам: открытый пик → лесной хафпайп-жёлоб →\nледник с пещерой и трещинами → кулуары → финальный обрыв 5–6 с'}
fig = plt.figure(figsize=(24, 26.5), dpi=80)
fig.patch.set_facecolor('#0f1724')
fig.text(0.5, 0.99, 'Snowboard · Zone1 v3 на Terrain — три варианта раскладки (выбор Daniil)', ha='center', va='top',
         fontsize=30, color='white', weight='bold')
fig.text(0.5, 0.972, 'зелёная — безопасная · синяя — средняя · красная — рискованная (выше, зрелищнее) · ★ гигантский прыжок (время полёта при AirGravity 60, 150 st/s)',
         ha='center', va='top', fontsize=16, color='#c9d6ea')
for i, k in enumerate('ABC'):
    st = json.load(open(f'{k}_stats.json'))
    big = [f"{j}: {v['t']:.1f} с" for j, v in st['jumps'].items() if j.startswith('J')]
    main = [v for n, v in st['lines'].items() if not n.startswith('cave') and not n.startswith('Риск')][0]
    x0 = 0.01 + i * 0.33
    ax = fig.add_axes([x0, 0.775, 0.32, 0.18]); ax.imshow(plt.imread(o + f'{k}_3d.png')); ax.axis('off')
    fig.text(x0 + 0.005, 0.768, names[k], fontsize=26, color='#ffd34d', weight='bold', va='top')
    fig.text(x0 + 0.005, 0.746, sub[k], fontsize=14, color='white', va='top')
    fig.text(x0 + 0.005, 0.712, f"главная ≈{main['time']:.0f} с · перепад {main['drop']} st\nбольшие прыжки: " + ', '.join(big),
             fontsize=14, color='#9fe0a8', va='top')
    ax = fig.add_axes([x0, 0.0, 0.32, 0.665]); ax.imshow(plt.imread(o + f'{k}_top.png')); ax.axis('off'); ax.set_anchor('N')
fig.savefig(o + 'variants_sheet.png', facecolor=fig.get_facecolor())
