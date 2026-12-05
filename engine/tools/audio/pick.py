"""Figures of sound files, to pick a bank take by numbers (no builder can hear; WP-04-04, night of 5 Dec 2026).
usage: py engine/tools/audio/pick.py <file.ogg|.wav>... [--json]

Per file: duration (s), attack (ms: from the first 1 ms window over peak-40 dB to the first at peak-3 dB), ring (ms:
from the peak window until the level stays 30 dB under the peak), spectral centroid (Hz, of the whole file), peak
(dBFS) and RMS (dBFS). Decodes with the soundfile module (libsndfile reads Ogg Vorbis), else through ffmpeg."""
import json
import subprocess
import sys

import numpy as np


def read(path):
    try:
        import soundfile
        a, sr = soundfile.read(path, dtype="float64", always_2d=True)
        return a.mean(axis=1), sr
    except ImportError:
        raw = subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-threads", "2", "-i", path, "-f", "s16le",
                              "-ac", "1", "-ar", "44100", "-"], capture_output=True, check=True).stdout
        return np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0, 44100


def db(x):
    return 20.0 * np.log10(np.maximum(x, 1e-9))


def figures(path):
    a, sr = read(path)
    w = max(1, sr // 1000)
    n = len(a) // w
    env = db(np.sqrt((a[: n * w].reshape(n, w) ** 2).mean(axis=1))) if n else np.array([-180.0])
    top = float(env.max())
    i_peak = int(env.argmax())
    start = int(np.argmax(env > top - 40.0))
    near = int(np.argmax(env >= top - 3.0))
    above = np.where(env[i_peak:] > top - 30.0)[0]
    ring = int(above[-1]) if len(above) else 0
    spec = np.abs(np.fft.rfft(a * np.hanning(len(a)))) if len(a) > 1 else np.zeros(1)
    f = np.fft.rfftfreq(len(a), 1.0 / sr) if len(a) > 1 else np.zeros(1)
    centroid = float((spec * f).sum() / max(spec.sum(), 1e-12))
    return {"file": path.replace("\\", "/"), "seconds": round(len(a) / sr, 3), "attack_ms": max(0, near - start),
            "ring_ms": ring, "centroid_hz": int(round(centroid)), "peak_db": round(float(db(np.abs(a).max())) if len(a) else -180.0, 1),
            "rms_db": round(float(db(np.sqrt((a ** 2).mean()))) if len(a) else -180.0, 1)}


if __name__ == "__main__":
    args = [x for x in sys.argv[1:] if x != "--json"]
    if not args:
        print(__doc__)
        sys.exit(2)
    for p in args:
        r = figures(p)
        if "--json" in sys.argv:
            print(json.dumps(r))
        else:
            print("%-60s %6.3fs attack %4d ms ring %5d ms centroid %5d Hz peak %6.1f dB rms %6.1f dB" % (
                r["file"][-60:], r["seconds"], r["attack_ms"], r["ring_ms"], r["centroid_hz"], r["peak_db"], r["rms_db"]))
