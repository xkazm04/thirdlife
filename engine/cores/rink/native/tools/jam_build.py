#!/usr/bin/env python3
"""Rink core: the one build recipe of thirdjam's JamCore. native/SConstruct (the GDExtension, rinkcli, rinktest) and lab/SConstruct
(rinklab, rinklab-thirdlife) both import it, so the two builds compile the same sources from the same patched tree.

  sources(tree)                         JamCore's compiled sources in a copy of thirdjam (+ Private/JamPassFate.cpp when the tree has it)
  thirdlife_out(repo)                   where the thirdlife tree lives: <repo>/.tl/rink-thirdlife-core (the tree is its thirdjam/)
  make_thirdlife_tree(src, patches, out)
                                        copies native/thirdjam (thirdjam's files, byte for byte, never edited) to <out>/thirdjam and applies
                                        every <patches>/*.patch in name order with `patch -p1 --binary`. A patch that does not apply is an
                                        error: nothing is built from a half-patched tree. The copy is remade only when thirdjam's files or the
                                        patches changed (a stamp of their hashes), so SCons rebuilds only what a patch touched.
                                        Returns (code, line): 0 ready, 1 a patch failed, 2 no patches.
  lab_stamp(variant, patches)           a hash of everything the lab build compiles (engine/tools/rink.sh skips scons when it is the last build's)

CLI (python -I jam_build.py ...):
  --sources <tree>                      one source per line, relative to the tree
  --tree [<patches dir>]                makes the thirdlife tree (default patches: native/patches-thirdlife); prints the line; exit = code
  --lab-stamp <thirdlife|-> [<patches dir>]   prints the lab build's input stamp
"""
import hashlib
import os
import shutil
import subprocess
import sys

NATIVE = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
RINK = os.path.dirname(NATIVE)
REPO = os.path.normpath(os.path.join(RINK, "..", "..", ".."))
PATCHES = os.path.join(NATIVE, "patches-thirdlife")

# JamCore's simulation, rules, zones, effects, cartridge loader, JSON reader, AI core, difficulty, playtester, bot match, sim adapter and the
# tournament commandlet (native/PATCHES.md "The closure"); nothing under JamGame.
SOURCES = [
    "Private/JamSim.cpp", "Private/JamCartridge.cpp", "Private/JamJson.cpp", "Private/JamEventBus.cpp",
    "Rules/JamZones.cpp", "Rules/JamRuleSystem.cpp", "Effects/JamEffectSystem.cpp", "Effects/JamEffectTypes.cpp",
    "AI/JamSimAdapter.cpp", "AI/JamBotMatch.cpp", "AI/JamPlaytester.cpp", "AI/JamAICore.cpp", "AI/DifficultyProfile.cpp",
    "AI/DifficultyResolve.cpp", "AI/JamBotRefSim.cpp", "AI/JamTournamentCommandlet.cpp",
]
SOURCE_DIRS = ("Public", "Private", "AI", "Rules", "Effects")


def sources(tree):
    out = list(SOURCES)
    if os.path.exists(os.path.join(tree, "Private", "JamPassFate.cpp")):
        out.append("Private/JamPassFate.cpp")
    return out


def thirdlife_out(repo=REPO):
    return os.path.join(repo, ".tl", "rink-thirdlife-core")


def _shown(path):
    p = os.path.abspath(path)
    try:
        rel = os.path.relpath(p, REPO)
    except ValueError:   # another drive
        return p.replace("\\", "/")
    return (p if rel.startswith("..") else rel).replace("\\", "/")


def _hash_files(h, root, files):
    for p in files:
        h.update(os.path.relpath(p, root).replace("\\", "/").encode())
        with open(p, "rb") as f:
            h.update(f.read())


def _walk(root):
    out = []
    for d, _, files in sorted(os.walk(root)):
        out += [os.path.join(d, f) for f in sorted(files)]
    return out


def _patch_list(patches):
    return sorted(p for p in (os.listdir(patches) if os.path.isdir(patches) else []) if p.endswith(".patch"))


def make_thirdlife_tree(src, patches, out):
    plist = _patch_list(patches)
    if not plist:
        return 2, "NOT BUILT  thirdlife tree: no patches in %s" % patches
    h = hashlib.sha1()
    _hash_files(h, src, _walk(src))
    for p in plist:
        h.update(p.encode())
        with open(os.path.join(patches, p), "rb") as f:
            h.update(f.read())
    stamp = h.hexdigest()
    stamp_file = os.path.join(out, "stamp")
    tree = os.path.join(out, "thirdjam")
    if os.path.isfile(stamp_file) and open(stamp_file).read().strip() == stamp and os.path.isdir(tree):
        return 0, "PASS  thirdlife tree: up to date, %d patches (%s)" % (len(plist), _shown(tree))
    patch_exe = shutil.which("patch") or r"C:\Program Files\Git\usr\bin\patch.exe"
    if os.path.isfile(stamp_file):
        os.remove(stamp_file)
    if os.path.isdir(tree):
        shutil.rmtree(tree)
    os.makedirs(out, exist_ok=True)
    shutil.copytree(src, tree)
    for p in plist:
        r = subprocess.run([patch_exe, "-p1", "-s", "--no-backup-if-mismatch", "--binary", "-d", out, "-i", os.path.join(patches, p)],
                           capture_output=True, text=True)
        if r.returncode != 0:
            return 1, "FAIL  thirdlife tree: %s does not apply: %s" % (p, (r.stdout + r.stderr).strip().splitlines()[:3])
    with open(stamp_file, "w") as f:
        f.write(stamp)
    return 0, "PASS  thirdlife tree: %d patches applied to a copy of native/thirdjam (%s)" % (len(plist), _shown(tree))


def lab_stamp(variant, patches=PATCHES):
    h = hashlib.sha1(("tl.rink.lab-stamp/1 " + (variant or "-")).encode())
    _hash_files(h, NATIVE, _walk(os.path.join(NATIVE, "thirdjam")) + _walk(os.path.join(NATIVE, "shim")) +
                [os.path.join(NATIVE, "glue", "rink_rules.h"), os.path.join(NATIVE, "glue", "rink_rules.cpp"), os.path.abspath(__file__)])
    lab = os.path.join(RINK, "lab")
    _hash_files(h, lab, [os.path.join(lab, f) for f in sorted(os.listdir(lab)) if f == "SConstruct" or f.endswith((".cpp", ".h"))])
    if variant:
        _hash_files(h, patches, [os.path.join(patches, p) for p in _patch_list(patches)])
    return h.hexdigest()


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) == 2 and a[0] == "--sources":
        print("\n".join(sources(a[1])))
    elif 1 <= len(a) <= 2 and a[0] == "--tree":
        code, line = make_thirdlife_tree(os.path.join(NATIVE, "thirdjam"), a[1] if len(a) == 2 else PATCHES, thirdlife_out())
        print(line)
        sys.exit(code)
    elif 2 <= len(a) <= 3 and a[0] == "--lab-stamp":
        print(lab_stamp("" if a[1] == "-" else a[1], a[2] if len(a) == 3 else PATCHES))
    else:
        print(__doc__.split("CLI")[1].strip())
        sys.exit(2)
