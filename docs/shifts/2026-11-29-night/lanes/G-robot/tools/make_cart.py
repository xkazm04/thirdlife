# G-robot: the robot soccer cartridge, made from hockey.regular by named changes (each with its reason in TEMPO.md).
import json, sys
W = "C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-robot"
d = json.load(open(W + "/engine/templates/rink_game/data/hockey.regular.cartridge.json"))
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
# the gym's cut: the same game, the human spawned at (-26, -15) clear of the ball on the centre spot (tests/bot_gym.gd)
if len(sys.argv) > 3:
    d["id"] = "robot-soccer-gym"
    d["title"] = "Robot Soccer gym"
    for t in d["game"]["teams"]:
        for s in t["skaters"]:
            if s["role"] == "player":
                s["spawn"] = [-26, -15]
    # his parked mates stand out of the way (a parked mate would hold a loose ball for ever: tests/bot_contact.gd)
    d["game"]["teams"][0]["skaters"][1]["spawn"] = [-22, 18]
    d["game"]["teams"][0]["skaters"][2]["spawn"] = [-14, 20]
    json.dump(d, open(sys.argv[3], "w"), indent=1)
    print("wrote", sys.argv[3])
