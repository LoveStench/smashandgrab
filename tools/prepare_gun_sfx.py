"""Cuts single gunshots for the game from The Free Firearm Sound Library (CC0,
https://opengameart.org/content/the-free-firearm-sound-library).

The library's recordings are 24-bit 96 kHz stereo takes, often several shots
or a full-auto burst. For each gun this takes one shot (the n-th onset),
keeps `length` seconds from just before it, downmixes to mono, resamples to
44.1 kHz, normalises the peak to -1 dBFS, fades out the last part and writes
16-bit WAV, so the cue system can play one shot per trigger pull.

Usage (from the repo root), with the library's files extracted somewhere:
    python tools/prepare_gun_sfx.py <extracted folder>
Each source is looked up by file name under that folder.
"""

import array
import math
import os
import sys
import wave

OUT_DIR = os.path.join("godot", "assets", "audio", "sfx")
RATE = 44100
PEAK = 10 ** (-1 / 20)

# cue file -> (source file, which onset (0 = first), seconds kept, fade share)
GUNS = {
    "rifle_shot.wav": ("D_24P.wav", 2, 0.55, 0.6),  # AR-15, the isolated third shot
    "smg_shot.wav": ("G_24P.wav", 0, 0.095, 0.35),  # Carl Gustav M45, one round of a burst
    "shotgun_shot.wav": ("N_30P.wav", 0, 0.8, 0.6),  # Mossberg 500, first shot
    "revolver_shot.wav": ("S_11P.wav", 0, 0.6, 0.6),  # Ruger Single Six, first shot
}


def read_mono(path):
    """Mono samples in -1..1 and the sample rate."""
    with wave.open(path) as w:
        channels, width, rate = w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(w.getnframes())
    scale = float(2 ** (8 * width - 1))
    frame = width * channels
    out = []
    for i in range(0, len(raw) - frame + 1, frame):
        total = 0
        for c in range(channels):
            at = i + c * width
            total += int.from_bytes(raw[at : at + width], "little", signed=True)
        out.append(total / channels / scale)
    return out, rate


def onsets(samples, rate, threshold=0.3, gap_s=0.04):
    """Start indices of shots: where the level first passes `threshold` of the
    file's peak after at least `gap_s` below it."""
    peak = max(abs(s) for s in samples) or 1.0
    gap = int(gap_s * rate)
    found, last = [], -gap
    for i, s in enumerate(samples):
        if abs(s) >= threshold * peak:
            if i - last >= gap:
                found.append(i)
            last = i
    return found


def resample(samples, src_rate, dst_rate):
    """Linear interpolation; fine for short one-shots."""
    if src_rate == dst_rate:
        return list(samples)
    count = int(len(samples) * dst_rate / src_rate)
    out = []
    for k in range(count):
        pos = k * src_rate / dst_rate
        i = int(pos)
        frac = pos - i
        a = samples[i]
        b = samples[min(i + 1, len(samples) - 1)]
        out.append(a + (b - a) * frac)
    return out


def shape(samples, fade_share):
    """Normalise the peak to -1 dBFS and fade the tail to silence."""
    peak = max(abs(s) for s in samples) or 1.0
    gain = PEAK / peak
    fade_from = int(len(samples) * (1.0 - fade_share))
    out = []
    for i, s in enumerate(samples):
        level = 1.0
        if i >= fade_from:
            level = 1.0 - (i - fade_from) / max(len(samples) - fade_from, 1)
        out.append(s * gain * level * level)
    return out


def cut(path, onset_index, seconds, fade_share):
    samples, rate = read_mono(path)
    starts = onsets(samples, rate)
    if onset_index >= len(starts):
        raise SystemExit("%s: only %d shots found" % (path, len(starts)))
    start = max(starts[onset_index] - int(0.003 * rate), 0)
    clip = samples[start : start + int(seconds * rate)]
    return shape(resample(clip, rate, RATE), fade_share)


def write(path, samples):
    data = array.array("h", (int(max(-1.0, min(1.0, s)) * 32767) for s in samples))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())


def find(root, name):
    for folder, _dirs, files in os.walk(root):
        if name in files:
            return os.path.join(folder, name)
    raise SystemExit("%s not found under %s" % (name, root))


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    os.makedirs(OUT_DIR, exist_ok=True)
    for out_name, (source, onset_index, seconds, fade_share) in GUNS.items():
        samples = cut(find(sys.argv[1], source), onset_index, seconds, fade_share)
        write(os.path.join(OUT_DIR, out_name), samples)
        print("%s <- %s (%.2f s)" % (out_name, source, len(samples) / RATE))


if __name__ == "__main__":
    main()
