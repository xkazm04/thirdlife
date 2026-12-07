"""The ear instrument, part 2 (WP-04-02, night of 5 Dec 2026): the mix figures of one recording (record.sh).
usage: py engine/tools/audio/mix.py <file.wav> [--json]

One line: the median second's RMS (the bed), the loudest and the quietest tenth of seconds, the whole file's RMS, the
peak, the share of seconds under -50 dBFS (silence), and the level in three bands (under 300 Hz, 300 Hz to 3 kHz, over
3 kHz), all in dBFS. The functions are engine/tools/arena/loudness.py's (lane K6), by import; nothing is normalised."""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "arena"))
import loudness  # noqa: E402


def figures(path):
    a, sr = loudness.read(path)
    seconds = int(len(a) / sr)
    rows = loudness.per_second(a[: seconds * sr], sr, seconds)
    s = loudness.summary(rows, a[: seconds * sr], sr)
    s["silent_share"] = round(sum(1 for r in rows if r[0] < -50.0) / max(1, len(rows)), 3)
    s["file"] = path.replace("\\", "/")
    return s


if __name__ == "__main__":
    args = [x for x in sys.argv[1:] if x != "--json"]
    if len(args) != 1:
        print(__doc__)
        sys.exit(2)
    f = figures(args[0])
    if "--json" in sys.argv:
        print(json.dumps(f))
    else:
        print("%s: %d s, median second %.1f dB, loudest tenth %.1f, quietest tenth %.1f, whole %.1f, peak %.1f dBFS, "
              "silent seconds %.0f %%, bands %s dB" % (os.path.basename(f["file"]), f["seconds"], f["median_db"],
              f["loud_tenth_db"], f["quiet_tenth_db"], f["whole_db"], f["peak_db"], 100.0 * f["silent_share"], f["bands_db"]))
