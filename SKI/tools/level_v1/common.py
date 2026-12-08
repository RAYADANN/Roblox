"""SKI level-v1: общие помощники вариантов"""
import numpy as np
from gen import smoothstep


def bump(x, c, r):
    return smoothstep(1 - np.abs(x - c) / r)


class Zone:
    """вес окна профиль-события по x: 1 в полосе центра ±half, плавно к 0 за fall; центр можно задать после профиля"""
    def __init__(self, c=0.0, half=150, fall=170):
        self.c, self.half, self.fall = c, half, fall

    def __call__(self, x):
        return smoothstep(1 - (np.abs(x - self.c) - self.half) / self.fall)


def path(mean, off, ys):
    return [(float(mean(np.array([y]))[0]) + o, y) for o, y in zip(off if hasattr(off, '__len__') else [off] * len(ys), ys)]


def rail_set(V, mean, y0, lanes, seq):
    """рельсовая секция: lanes — смещения дорожек от оси, seq — [(dy, length, kind)] по каждой дорожке (сдвиг по полосам)"""
    for j, o in enumerate(lanes):
        for (dy, L, kind) in seq[j % len(seq)]:
            y = y0 + dy
            x = float(mean(np.array([y]))[0]) + o
            V.rail_specs.append((x, y, 0, L, kind))
