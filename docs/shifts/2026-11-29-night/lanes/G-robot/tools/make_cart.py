# G-robot: the robot soccer cartridge, made from hockey.regular by named changes (each with its reason in TEMPO.md).
import json, sys
W = "C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-robot"
d = json.load(open(W + "/engine/packs/robot_soccer/data/hockey.regular.cartridge.json"))
d["id"] = "robot-soccer"
d["title"] = "Robot Soccer"
d["theme"] = d.get("theme", {})
g = d["game"]
over = json.load(open(sys.argv[1]))          # the tuned rows: {"game.skater.speed": 9, ...}
for k, v in over.items():
    path = k.split(".")
    node = d
    for p in path[:-1]:
        node = node.setdefault(p, {})
    if v is None:
        node.pop(path[-1], None)
    else:
        node[path[-1]] = v
json.dump(d, open(sys.argv[2], "w"), indent=1)
print("wrote", sys.argv[2], len(json.dumps(d)), "bytes")
