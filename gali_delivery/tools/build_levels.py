#!/usr/bin/env python3
"""
Gali Delivery - level builder and solvability validator.

Run:  python3 tools/build_levels.py
Writes data/levels/level_01.json ... level_20.json and prints a report.

The neighbourhood ("Rangpur Colony") is one fixed 12x16 map; each level adds
orders, obstacles, traffic and weather on top of it. This script:
  1. builds each level's grid from the spec,
  2. checks every door is reachable from the depot,
  3. simulates EVERY delivery order (permutation) with a reference simulator
     whose rules mirror scripts/game/scooter.gd (speed, cow slowdown, rain,
     traffic collisions, delivery pause),
  4. derives deadlines + 3-star par time from the best collision-free order,
  5. fails (exit code 1) if any level is unsolvable.

NOTE: this validates the LEVEL DATA with a Python mirror of the rules.
It does not execute the GDScript. See docs/TEST_REPORT.md.
"""
import heapq, itertools, json, math, os, sys

W, H = 12, 16
START = (4, 15)
BASE_SPEED = 3.0          # tiles / second with no upgrades (worst case)
RAIN_MULT = 0.85
COW_MULT = 0.5
TRAFFIC_SPEED = 1.5
HIT_RADIUS = 0.6
HIT_STALL = 1.0
HIT_IMMUNE = 2.5
DELIVER_PAUSE = 0.4
DT = 0.02

ROAD_ROWS = {0, 5, 10, 15}
ROAD_COLS = {0, 4, 8, 11}
ALLEYS = {(1, 3), (2, 3), (3, 3), (9, 8), (10, 8), (5, 8), (6, 8), (7, 8),
          (1, 13), (2, 13), (3, 13),
          (6, 1), (6, 2), (6, 3), (6, 4), (6, 11), (6, 12), (6, 13), (6, 14)}
LANDMARKS = {  # building char -> cells
    "T": [(3, 6), (9, 11), (7, 2)],          # tea stalls
    "K": [(6, 7)],                           # temple (mandir)
    "S": [(2, 2), (10, 1), (5, 12), (10, 14), (1, 14)],  # kirana shops
    "F": [(1, 9), (7, 4), (9, 9)],           # pharmacies
}
LM_KEY = {"T": "tea", "K": "temple", "S": "kirana", "F": "pharmacy"}
PARCELS = {"box": 20, "sweets": 35, "medicine": 45}
SLACK = {"tight": 5.0, "normal": 12.0, "loose": 30.0}


def base_grid():
    g = [["H"] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            if y in ROAD_ROWS or x in ROAD_COLS or (x, y) in ALLEYS:
                g[y][x] = "a" if (x, y) in ALLEYS and not (y in ROAD_ROWS or x in ROAD_COLS) else "."
    for ch, cells in LANDMARKS.items():
        for (x, y) in cells:
            assert g[y][x] == "H", (ch, x, y)
            g[y][x] = ch
    return g


def number_houses(g):
    nums, n = {}, 0
    for y in range(H):
        for x in range(W):
            if g[y][x] == "H":
                n += 1
                nums[(x, y)] = n
    return nums


def nearest_landmark(cell):
    best = None
    for ch, cells in LANDMARKS.items():
        for c in cells:
            d = abs(c[0] - cell[0]) + abs(c[1] - cell[1])
            if best is None or d < best[0]:
                best = (d, LM_KEY[ch])
    return best[1]


def passable(g, x, y):
    return 0 <= x < W and 0 <= y < H and g[y][x] in ".aW"


def tile_cost(g, x, y):
    return 2.0 if g[y][x] == "W" else 1.0


def dijkstra(g, src, dst):
    """Cheapest tile path src->dst (cow tiles cost 2). Fixed neighbour order
    (up,right,down,left) so GDScript and Python choose the same path."""
    pq = [(0.0, 0, src)]
    best = {src: 0.0}
    prev = {}
    cnt = 0
    while pq:
        d, _, cur = heapq.heappop(pq)
        if cur == dst:
            break
        if d > best.get(cur, 1e9):
            continue
        for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
            nx, ny = cur[0] + dx, cur[1] + dy
            if not passable(g, nx, ny):
                continue
            nd = d + tile_cost(g, nx, ny)
            if nd < best.get((nx, ny), 1e9) - 1e-9:
                best[(nx, ny)] = nd
                prev[(nx, ny)] = cur
                cnt += 1
                heapq.heappush(pq, (nd, cnt, (nx, ny)))
    if dst not in best:
        return None
    path, c = [dst], dst
    while c != src:
        c = prev[c]
        path.append(c)
    return path[::-1]


def traffic_pos(tr, t):
    p = tr["path"]
    L = len(p) - 1
    s = (TRAFFIC_SPEED * t + tr.get("phase", 0)) % (2 * L)
    i = s if s <= L else 2 * L - s
    a = int(math.floor(i))
    b = min(a + 1, L)
    f = i - a
    return (p[a][0] + (p[b][0] - p[a][0]) * f, p[a][1] + (p[b][1] - p[a][1]) * f)


def simulate(g, orders, order_idx, traffic, rain):
    """Reference run of one delivery order. Returns dict(time, hits, arrivals, damaged)."""
    t, pos, cur = 0.0, (float(START[0]), float(START[1])), START
    hits, immune_until, arrivals, damaged = 0, -1.0, {}, set()
    speed = BASE_SPEED * (RAIN_MULT if rain else 1.0)
    for oi in order_idx:
        door = tuple(orders[oi]["door"])
        path = dijkstra(g, cur, door)
        if path is None:
            return None
        for k in range(1, len(path)):
            tx, ty = path[k]
            v = speed * (COW_MULT if g[ty][tx] == "W" else 1.0)
            while True:
                dx, dy = tx - pos[0], ty - pos[1]
                dist = math.hypot(dx, dy)
                if dist < 1e-6:
                    break
                step = v * DT
                pos = (tx, ty) if step >= dist else (pos[0] + dx / dist * step, pos[1] + dy / dist * step)
                t += DT
                for tr in traffic:
                    q = traffic_pos(tr, t)
                    if t >= immune_until and math.hypot(q[0] - pos[0], q[1] - pos[1]) < HIT_RADIUS:
                        hits += 1
                        immune_until = t + HIT_IMMUNE
                        for o2 in order_idx:               # fragile cargo still on board
                            if o2 not in arrivals and orders[o2]["parcel"] == "sweets":
                                damaged.add(o2)
                        t += HIT_STALL
                if step >= dist:
                    break
            cur = (tx, ty)
        t += DELIVER_PAUSE
        arrivals[oi] = round(t, 2)
    return {"time": round(t, 2), "hits": hits, "arrivals": arrivals, "damaged": damaged}


def spec(n, name_en, name_hi, orders, obstacles=(), traffic=(), rain=False, hint=None):
    return dict(n=n, en=name_en, hi=name_hi, orders=orders, obstacles=list(obstacles),
                traffic=list(traffic), rain=rain, hint=hint)


# order tuple: (house_x, house_y, parcel, urgency)
# obstacle tuple: (x, y, char)   P=parked vehicle, C=construction, W=stray cow
# traffic: dict(axis 'h'/'v', line, a, b, phase)
LEVELS = [
    spec(1, "First Delivery", "पहली डिलीवरी", [(10, 12, "box", "loose")], hint="tutorial"),
    spec(2, "Two Parcels", "दो पार्सल", [(3, 12, "box", "loose"), (1, 11, "box", "loose")], hint="order"),
    spec(3, "Chai Corner", "चाय का नुक्कड़", [(3, 12, "box", "loose"), (9, 12, "box", "normal"), (5, 9, "box", "normal")]),
    spec(4, "Narrow Gali", "संकरी गली", [(2, 4, "box", "normal"), (1, 1, "box", "normal"), (3, 7, "box", "normal")], hint="alley"),
    spec(5, "Cow Crossing", "गाय का रास्ता", [(5, 3, "box", "normal"), (9, 7, "sweets", "normal"), (1, 4, "box", "normal")],
         obstacles=[(0, 8, "W"), (4, 3, "W")]),
    spec(6, "Parked Scooters", "खड़ी गाड़ियाँ", [(2, 9, "box", "normal"), (10, 3, "box", "normal"), (1, 12, "box", "normal")],
         obstacles=[(4, 12, "P"), (8, 10, "P"), (4, 7, "P")], hint="parked"),
    spec(7, "Market Morning", "बाज़ार की सुबह", [(9, 12, "box", "normal"), (7, 9, "sweets", "normal"), (3, 4, "box", "normal"), (10, 2, "box", "normal")],
         obstacles=[(8, 13, "P"), (4, 8, "P"), (8, 4, "P")]),
    spec(8, "Road Work", "सड़क का काम", [(2, 11, "box", "normal"), (9, 6, "box", "normal"), (5, 1, "medicine", "tight")],
         obstacles=[(4, 13, "C"), (8, 8, "C"), (2, 5, "C")], hint="construction"),
    spec(9, "Diversion", "डायवर्ज़न", [(3, 14, "box", "normal"), (7, 11, "sweets", "normal"), (10, 7, "box", "normal"), (1, 2, "medicine", "tight")],
         obstacles=[(4, 11, "C"), (8, 6, "C"), (4, 3, "P"), (9, 10, "P")]),
    spec(10, "Sweet Rush", "मिठाई की भागदौड़", [(10, 12, "sweets", "normal"), (3, 8, "sweets", "normal"), (7, 3, "box", "normal"), (1, 1, "medicine", "tight")],
         obstacles=[(0, 12, "P"), (8, 9, "C"), (5, 5, "P"), (4, 2, "W")]),
    spec(11, "Auto Rickshaw", "ऑटो रिक्शा", [(3, 12, "box", "normal"), (10, 9, "box", "normal"), (7, 3, "box", "normal")],
         traffic=[dict(axis="h", line=10, a=1, b=10, phase=1)], hint="traffic"),
    spec(12, "Busy Chowk", "व्यस्त चौक", [(1, 4, "box", "normal"), (10, 7, "sweets", "normal"), (7, 12, "box", "normal")],
         traffic=[dict(axis="h", line=5, a=0, b=11, phase=0), dict(axis="v", line=8, a=0, b=10, phase=5)]),
    spec(13, "Rush Hour", "भीड़ का समय", [(3, 12, "sweets", "normal"), (9, 3, "box", "normal"), (7, 9, "box", "normal"), (1, 6, "medicine", "tight")],
         obstacles=[(4, 13, "P"), (11, 7, "P")], traffic=[dict(axis="h", line=10, a=0, b=8, phase=0), dict(axis="v", line=4, a=0, b=9, phase=0)]),
    spec(14, "Dug-up Road", "खुदी सड़क", [(2, 12, "box", "normal"), (10, 9, "sweets", "normal"), (5, 4, "box", "normal"), (9, 1, "box", "normal"), (1, 8, "medicine", "tight")],
         obstacles=[(8, 12, "C"), (4, 8, "C"), (11, 3, "C"), (2, 10, "P")], traffic=[dict(axis="h", line=5, a=0, b=8, phase=1), dict(axis="v", line=11, a=4, b=15, phase=0)]),
    spec(15, "First Rain", "पहली बारिश", [(3, 12, "box", "normal"), (9, 7, "box", "normal"), (5, 2, "box", "normal")], rain=True, hint="rain"),
    spec(16, "Wet Lanes", "भीगी गलियाँ", [(1, 12, "box", "normal"), (10, 6, "sweets", "normal"), (3, 2, "box", "normal"), (7, 11, "medicine", "tight")],
         obstacles=[(4, 11, "P"), (8, 3, "P"), (0, 6, "P")], rain=True),
    spec(17, "Monsoon Traffic", "बरसात का ट्रैफ़िक", [(3, 12, "box", "normal"), (9, 4, "sweets", "normal"), (5, 7, "box", "normal"), (10, 11, "box", "normal")],
         traffic=[dict(axis="h", line=10, a=0, b=11, phase=0), dict(axis="v", line=4, a=0, b=15, phase=6)], rain=True),
    spec(18, "Puddles & Cows", "पानी और गायें", [(2, 11, "box", "normal"), (7, 9, "sweets", "normal"), (3, 4, "box", "normal"), (10, 2, "box", "normal"), (9, 12, "medicine", "tight")],
         obstacles=[(4, 12, "W"), (8, 10, "W"), (0, 2, "C"), (6, 0, "P")], traffic=[dict(axis="h", line=5, a=0, b=11, phase=4)], rain=True),
    spec(19, "Festival Evening", "त्योहार की शाम", [(1, 12, "box", "normal"), (10, 11, "sweets", "normal"), (7, 6, "box", "normal"), (3, 1, "box", "normal"), (10, 3, "medicine", "tight")],
         obstacles=[(4, 13, "C"), (4, 3, "C"), (11, 8, "P"), (0, 9, "P")], traffic=[dict(axis="h", line=10, a=0, b=11, phase=0), dict(axis="v", line=8, a=0, b=15, phase=2)], rain=True),
    spec(20, "Gali Champion", "गली चैंपियन", [(2, 12, "box", "normal"), (10, 12, "sweets", "normal"), (1, 6, "box", "normal"), (7, 3, "box", "normal"),
                                              (9, 2, "sweets", "normal"), (5, 9, "medicine", "tight")],
         obstacles=[(4, 12, "C"), (11, 13, "P"), (4, 6, "P"), (10, 0, "C"), (0, 4, "W"), (11, 10, "W")],
         traffic=[dict(axis="h", line=5, a=0, b=11, phase=2), dict(axis="v", line=8, a=0, b=15, phase=0), dict(axis="h", line=10, a=0, b=8, phase=5)], rain=True),
]


def expand_traffic(t):
    if t["axis"] == "h":
        path = [(x, t["line"]) for x in range(t["a"], t["b"] + 1)]
    else:
        path = [(t["line"], y) for y in range(t["a"], t["b"] + 1)]
    return {"path": path, "phase": t.get("phase", 0)}


def build(level):
    g = base_grid()
    nums = number_houses(g)
    errors = []
    for (x, y, ch) in level["obstacles"]:
        if g[y][x] not in ".a":
            errors.append(f"obstacle {ch}@{x},{y} not on road")
        elif (x, y) == START:
            errors.append("obstacle on start")
        else:
            g[y][x] = ch
    traffic = [expand_traffic(t) for t in level["traffic"]]
    for tr in traffic:
        for (x, y) in tr["path"]:
            if g[y][x] not in ".W":
                errors.append(f"traffic path crosses blocked/alley tile {x},{y}")
    orders = []
    for i, (hx, hy, parcel, urg) in enumerate(level["orders"]):
        if (hx, hy) not in nums:
            errors.append(f"order {i} target {hx},{hy} is not a numbered house")
            continue
        door = None
        for pref in (".", "a", "W"):                       # roads first, then alleys
            for dx, dy in ((0, 1), (-1, 0), (1, 0), (0, -1)):
                nx, ny = hx + dx, hy + dy
                if 0 <= nx < W and 0 <= ny < H and g[ny][nx] == pref:
                    door = (nx, ny)
                    break
            if door:
                break
        if door is None:
            errors.append(f"order {i} has no reachable door")
            continue
        orders.append(dict(id=i + 1, house=nums[(hx, hy)], cell=[hx, hy], door=list(door),
                           landmark=nearest_landmark((hx, hy)), parcel=parcel, urgency=urg, coins=PARCELS[parcel]))
    return g, orders, traffic, errors


def main():
    outdir = os.path.join(os.path.dirname(__file__), "..", "data", "levels")
    os.makedirs(outdir, exist_ok=True)
    failed = False
    print(f"{'Lvl':>3} {'orders':>6} {'perms ok':>9} {'best(s)':>8} {'par(s)':>7}  notes")
    for L in LEVELS:
        g, orders, traffic, errors = build(L)
        for o in orders:                              # every door reachable from depot
            if dijkstra(g, START, tuple(o["door"])) is None:
                errors.append(f"door of order {o['id']} unreachable from depot")
        if errors:
            failed = True
            print(f"{L['n']:>3} ERROR: {'; '.join(errors)}")
            continue
        rain = L["rain"]
        runs = []
        for perm in itertools.permutations(range(len(orders))):
            r = simulate(g, orders, perm, traffic, rain)
            if r is None:
                errors.append("a route is blocked")
                break
            runs.append((perm, r))
        if errors:
            failed = True
            print(f"{L['n']:>3} ERROR: {errors}")
            continue
        clean = [x for x in runs if x[1]["hits"] == 0] or runs
        best_perm, best = min(clean, key=lambda x: x[1]["time"])
        for i, o in enumerate(orders):                # deadlines from the best clean run
            o["deadline"] = round(best["arrivals"][i] + SLACK[o["urgency"]], 1)
        feasible = 0
        for perm, r in runs:
            if all(r["arrivals"][i] <= orders[i]["deadline"] for i in range(len(orders))):
                feasible += 1
        par = round(best["time"] * 1.15 + 1.0, 1)
        note = []
        if best["hits"]:
            note.append("no collision-free run (3-star needs luck)")
        if feasible == 0:
            failed = True
            note.append("UNSOLVABLE")
        data = {
            "id": L["n"], "name_en": L["en"], "name_hi": L["hi"], "cols": W, "rows": H,
            "grid": ["".join(row) for row in g], "start": list(START), "rain": rain,
            "hint": L["hint"], "orders": orders,
            "traffic": [{"path": [list(p) for p in t["path"]], "phase": t["phase"]} for t in traffic],
            "par_time": par, "best_order": [orders[i]["id"] for i in best_perm],
            "feasible_orders": feasible, "total_orders_permutations": len(runs),
        }
        with open(os.path.join(outdir, f"level_{L['n']:02d}.json"), "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=1)
        print(f"{L['n']:>3} {len(orders):>6} {feasible:>4}/{len(runs):<4} {best['time']:>8} {par:>7}  {'; '.join(note)}")
    print("\nRESULT:", "FAILED" if failed else "all 20 levels solvable (Python reference simulation)")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
