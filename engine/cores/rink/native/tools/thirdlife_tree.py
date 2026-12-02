#!/usr/bin/env python3
"""Rink core: the source tree of the thirdlife core, as a command (the recipe is jam_build.make_thirdlife_tree: the DLL build and the
lab build both make their tree with it). Copies native/thirdjam to <out>/thirdjam and applies every <patches>/*.patch in name order.
usage: python -I thirdlife_tree.py <native/thirdjam> <patches dir> <out dir>      prints the tree it made, or why not
exit 0 = tree ready, 1 = a patch failed, 2 = no patches (nothing to build)."""
import os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))   # -I leaves the script's folder off the path
import jam_build

code, line = jam_build.make_thirdlife_tree(sys.argv[1], sys.argv[2], sys.argv[3])
print(line)
sys.exit(code)
