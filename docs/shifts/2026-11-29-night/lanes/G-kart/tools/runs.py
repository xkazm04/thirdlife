# G-kart: every ladder cell of the copy that tools/ladder.sh makes, over N seeds, each run's own result kept (touches,
# goals, own goals: what tl ladder's table does not show). python runs.py <out dir> <seeds> <par> [cell filter]
#   then: python table.py <out dir>
import json, os, subprocess, sys, concurrent.futures as cf
W = "C:/Users/kazda/kiro/third-life/.claude/worktrees/d29-kart"
P = os.environ.get("KART_PACK", W + "/.tl/kart/ladderpack")
# the night governor: every Godot run is its own `slot.sh 1 kart` claim; start it through run.sh (par at most 2)
SLOT = "C:/Users/kazda/kiro/third-life/.claude/worktrees/d25-main/docs/shifts/2026-11-29-night/tools/slot.sh"
out, seeds, par = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
filt = sys.argv[4] if len(sys.argv) > 4 else ""
if os.environ.get("KART_SLOTS") != str(par) or par > 2:
    sys.exit("runs.py: start it through run.sh (slot.sh holds the slots); par at most 2")
os.makedirs(out, exist_ok=True)
tests = [t for t in json.load(open(P + "/pack.json"))["tests"] if "bot_ladder_" in t and any(x in t for x in filt.split(","))]
def run(job):
    t, s = job
    f = "%s/%s_s%d.json" % (out, os.path.basename(t)[len("bot_ladder_"):-3], s)
    if os.path.exists(f) and os.path.getsize(f) > 2:
        return
    r = subprocess.run(["C:/Program Files/Git/bin/bash.exe", SLOT, "1", "kart", "--", "bash", W + "/engine/tools/tl.sh", "bot", "--pack=" + P, "--test=" + t,
                        "--seed=%d" % s, "--frames=40000"], capture_output=True, text=True, env=dict(os.environ, TL_QUIET="1"))
    open(f, "w").write(r.stdout.strip().splitlines()[-1] if r.stdout.strip() else "{}")
with cf.ThreadPoolExecutor(par) as ex:
    list(ex.map(run, [(t, s) for t in tests for s in range(1, seeds + 1)]))
print("done")
