"""Добавляет питомцев мира из assets/models/<world>_rig.json (3d-агент) в rigs.json: python3 addrigs.py ../../assets/models/ice_rig.json
Нужна только иерархия (parent) — позы это повороты вокруг Motor6D; size/pos заполняем из габаритов части."""
import json, sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
rigs = json.load(open(os.path.join(HERE, 'rigs.json')))
src = json.load(open(sys.argv[1]))
for k, v in src.items():
    if not k.startswith('Pet_'): continue
    name = k[4:]; joints = {}
    for j, (parent, pos) in v['joints'].items():
        sz = v['parts'].get(j, [0, 0, 0, 1, 1, 1])[3:]
        joints[j] = {'parent': parent, 'size': sz, 'pos': pos}
    rigs[name] = {'hrp': [1, 1, 1], 'joints': joints}
    print('rig', name, list(joints))
json.dump(rigs, open(os.path.join(HERE, 'rigs.json'), 'w'), separators=(',', ':'))
