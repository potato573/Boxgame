"""Membuat assets/levels.json: 5 level buatan tangan + level acak (port persis dari gen() di Gudang Rapi HTML).
Tiap level menyimpan peta, par (jumlah langkah solusi) dan satu solusi (dipakai untuk petunjuk cadangan)."""
import json, sys
from collections import deque

HAND = [
    ["#######", "#     #", "# .$@ #", "#     #", "#######"],
    ["#######", "#  .  #", "#  $  #", "# .$@ #", "#     #", "#######"],
    ["########", "#  #   #", "# $  $ #", "#. ##. #", "#   @  #", "########"],
    ["#######", "#.   .#", "# $#$ #", "#  @  #", "# $#  #", "#  . ##", "######"],
    ["########", "###   ##", "#.@$  ##", "### $.##", "#.##$ ##", "# # . ##", "#$ *$$.#", "#   .  #", "########"],
]


def gen(n):
    seed = n * 7919 + 13

    def rnd(m):
        nonlocal seed
        seed = (seed * 48271) % 2147483647
        return seed % m

    S = 7
    D = [-1, 1, -S, S]
    nb = 2 if n < 12 else 3
    t = 0
    while True:
        wall = []
        for i in range(S * S):
            x, y = i % S, i // S
            wall.append(x == 0 or y == 0 or x == S - 1 or y == S - 1)
        i = 3 + rnd(3) if t < 100 else 0
        while i > 0:
            a = (1 + rnd(5)) * S
            wall[a + 1 + rnd(5)] = True
            i -= 1
        free = [k for k in range(S * S) if not wall[k]]
        goals = []
        while len(goals) < nb:
            g = free[rnd(len(free))]
            if g not in goals:
                goals.append(g)
        goals.sort()
        q = []
        seen = set()

        def add(p, b, d):
            k = (p, tuple(b))
            if k not in seen:
                seen.add(k)
                q.append((p, b, d))

        for p in free:
            if p not in goals:
                add(p, goals, 0)
        best = None
        bd = 0
        h = 0
        while h < len(q) and len(q) < 60000:
            p, b, d = q[h]
            if d > bd and all(x not in goals for x in b):
                best = q[h]
                bd = d
            for v in D:
                to = p - v
                if wall[to] or to in b:
                    continue
                add(to, b, d + 1)
                if (p + v) in b:
                    add(to, sorted(p if x == p + v else x for x in b), d + 1)
            h += 1
        if bd < (12 if t < 200 else 1):
            t += 1
            continue
        rows = []
        for y in range(S):
            r = ""
            for x in range(S):
                i = y * S + x
                g = i in goals
                if wall[i]:
                    r += "#"
                elif i in best[1]:
                    r += "*" if g else "$"
                elif best[0] == i:
                    r += "+" if g else "@"
                else:
                    r += "." if g else " "
            rows.append(r)
        return rows, bd


DIRS = {"u": (0, -1), "d": (0, 1), "l": (-1, 0), "r": (1, 0)}


def parse(m):
    walls, goals, boxes = set(), set(), set()
    p = None
    for y, r in enumerate(m):
        for x, c in enumerate(r):
            if c == "#": walls.add((x, y))
            if c in ".*+": goals.add((x, y))
            if c in "$*": boxes.add((x, y))
            if c in "@+": p = (x, y)
    return walls, goals, frozenset(boxes), p


def solve_moves(m, cap=2_000_000):
    """BFS per langkah: hasil optimal dalam jumlah langkah."""
    walls, goals, boxes, p = parse(m)
    start = (p, boxes)
    prev = {start: None}
    q = deque([start])
    while q:
        if len(prev) > cap:
            return None
        s = q.popleft()
        pp, bb = s
        if bb <= goals:
            path = []
            while prev[s]:
                s, mv = prev[s]
                path.append(mv)
            return "".join(reversed(path))
        for k, (dx, dy) in DIRS.items():
            n = (pp[0] + dx, pp[1] + dy)
            if n in walls:
                continue
            nb = bb
            if n in bb:
                f = (n[0] + dx, n[1] + dy)
                if f in walls or f in bb:
                    continue
                nb = (bb - {n}) | {f}
            ns = (n, frozenset(nb))
            if ns not in prev:
                prev[ns] = (s, k)
                q.append(ns)
    return None


def main(out):
    levels = []
    for i, m in enumerate(HAND):
        sol = solve_moves(m)
        print("hand", i + 1, len(sol) if sol else None, file=sys.stderr)
        levels.append({"map": m, "par": len(sol) if sol else 0, "sol": sol or ""})
    for n in range(5, 155):
        m, bd = gen(n)
        sol = solve_moves(m)
        assert sol is not None and len(sol) == bd, (n, bd, sol)
        levels.append({"map": m, "par": bd, "sol": sol})
        if n % 25 == 0:
            print("gen", n + 1, bd, file=sys.stderr)
    json.dump(levels, open(out, "w"), separators=(",", ":"))


if __name__ == "__main__":
    main(sys.argv[1])
