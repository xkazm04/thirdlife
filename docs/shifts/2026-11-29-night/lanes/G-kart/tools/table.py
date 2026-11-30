# G-kart: the table of runs.py: wins with a 95 % interval, goals, and the player's own touches, goals and own goals.
import json, glob, os, sys, collections, math
d = sys.argv[1]
cells = collections.defaultdict(list)
MAXS = int(os.environ.get("KART_MAX_SEED", "999"))
for f in sorted(glob.glob(d + "/*.json")):
    if int(os.path.basename(f).rsplit("_s", 1)[1][:-5]) > MAXS:
        continue
    name = os.path.basename(f).rsplit("_s", 1)[0]
    try:
        v = json.loads(open(f).read())
    except Exception:
        cells[name].append(None); continue
    ok = any(c["id"] == "bot.completed" and c["ok"] for c in v.get("checks", [])) and not v.get("errors")
    cells[name].append(v["bot"]["result"] if ok else None)
def ft(rs):
    v = sorted(int(r["p1_first_touch_after_go_f"]) for r in rs if int(r.get("p1_first_touch_after_go_f", -1)) >= 0)
    return ("%.1f (%d of %d)" % (v[len(v)//2] / 60.0, len(v), len(rs))) if v else "-"
print("| cell | runs done | won | goals for : against | p1 touches | p1 goals | p1 own goals | p1 first touch after GO (median, s) |")
print("|---|---|---|---|---|---|---|---|")
for name in sorted(cells, key=lambda n: (n.split("_")[0], ["idle","newcomer","regular","sharp","perfect"].index(n.split("_")[1]) if n.split("_")[1] in ["idle","newcomer","regular","sharp","perfect"] else 9)):
    rs = [r for r in cells[name] if r]
    n = len(rs); w = sum(1 for r in rs if r["won"])
    avg = lambda k: sum(float(r.get(k, 0)) for r in rs) / max(n, 1)
    p = w / max(n, 1); h = 1.96 * math.sqrt(p * (1 - p) / max(n, 1))
    print("| %s | %d of %d | %d (%d %%, %d..%d) | %.2f : %.2f | %.1f | %.2f | %.2f | %s |" % (name, n, len(cells[name]), w, round(p*100), max(0, round((p-h)*100)), min(100, round((p+h)*100)), avg("goals"), avg("against"), avg("p1_touches"), avg("p1_goals"), avg("p1_own_goals"), ft(rs)))
