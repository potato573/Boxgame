"""Membuat efek suara dan musik latar Gudang Rapi secara prosedural (tanpa aset berhak cipta)."""
import subprocess, sys, wave
import numpy as np

SR = 44100
OUT = sys.argv[1]
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=None):
    e = np.ones(n)
    na = max(1, int(SR * a))
    e[:na] = np.linspace(0, 1, na)
    nr = n - na if r is None else int(SR * r)
    e[-nr:] *= np.exp(-np.linspace(0, 6, nr))
    return e


def tone(f, d, kind="sine", a=0.005):
    x = t(d)
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(f, x.shape)) / SR
    if kind == "tri":
        s = 2 / np.pi * np.arcsin(np.sin(ph))
    elif kind == "sq":
        s = np.sign(np.sin(ph)) * 0.5
    else:
        s = np.sin(ph)
    return s * env(len(x), a)


def lowpass(s, k=0.15):
    y = np.zeros_like(s)
    acc = 0.0
    for i, v in enumerate(s):
        acc += k * (v - acc)
        y[i] = acc
    return y


def save(name, s, gain=0.8):
    s = s / (np.max(np.abs(s)) + 1e-9) * gain
    pad = np.zeros(int(SR * 0.01))
    s = np.concatenate([s, pad])
    data = (s * 32767).astype(np.int16)
    with wave.open(f"{OUT}/sfx/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(data.tobytes())


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def seq(notes, d, kind="tri", gap=0.0):
    out = []
    for f in notes:
        out.append(tone(f, d, kind))
        if gap:
            out.append(np.zeros(int(SR * gap)))
    return np.concatenate(out)

# langkah: ketukan lembut
n = int(SR * 0.05)
save("step", lowpass(rng.normal(size=n), 0.25) * env(n, 0.001) + tone(np.linspace(420, 300, n), 0.05) * 0.5, 0.35)
# dorong: dentum kayu + gesekan
n = int(SR * 0.16)
thud = tone(np.linspace(170, 90, n), 0.16) * env(n, 0.002)
scrape = lowpass(rng.normal(size=n), 0.08) * np.linspace(1, 0, n)
save("push", mix(thud, scrape * 0.6), 0.6)
# kotak masuk target: denting dua nada
save("goal", mix(seq([1046.5, 1568], 0.12, "sine"), seq([523.25], 0.25, "tri") * 0.4), 0.55)
# kotak keluar target
save("ungoal", seq([784, 523.25], 0.07, "tri"), 0.35)
# tabrak dinding
n = int(SR * 0.09)
save("bump", tone(np.linspace(110, 60, n), 0.09) * env(n, 0.001) + lowpass(rng.normal(size=n), 0.05) * env(n, 0.001), 0.5)
# mundur
save("undo", tone(np.linspace(700, 380, int(SR * 0.09)), 0.09, "tri"), 0.35)
# klik tombol
save("click", tone(1200, 0.03, "sine", 0.001) + lowpass(rng.normal(size=int(SR * 0.03)), 0.4) * env(int(SR * 0.03), 0.001) * 0.3, 0.35)
# menang: arpeggio naik
save("win", mix(seq([523.25, 659.25, 784, 1046.5], 0.1, "tri"), np.concatenate([np.zeros(int(SR * 0.4)), tone(1046.5, 0.6, "sine") * 0.6])), 0.6)
# petunjuk
save("hint", seq([880, 1174.7, 1760], 0.06, "sine"), 0.4)

# musik latar: lagu santai pentatonik, 96 bpm, 8 bar, loop mulus
bpm = 96
beat = 60 / bpm
bars = 8
total = int(SR * beat * 4 * bars)
music = np.zeros(total)
C = {"C3": 130.81, "F2": 87.31, "G2": 98.0, "A2": 110.0, "E3": 164.81}
chords = [("C3", [261.63, 329.63, 392.0]), ("A2", [220.0, 261.63, 329.63]), ("F2", [174.61, 220.0, 261.63]), ("G2", [196.0, 246.94, 293.66])] * 2
mel_scale = [523.25, 587.33, 659.25, 784.0, 880.0, 1046.5]
mrng = np.random.default_rng(3)
for b, (root, triad) in enumerate(chords):
    start = int(SR * beat * 4 * b)
    for k in range(4):  # bass per ketukan
        s = start + int(SR * beat * k)
        f = C[root] * (2 if k % 2 else 1)
        note = tone(f, beat * 0.9, "tri") * 0.35
        music[s : s + len(note)] += note[: total - s]
    for k in range(8):  # petikan akor setengah ketukan
        s = start + int(SR * beat * 0.5 * k)
        f = triad[k % 3]
        note = tone(f, beat * 0.45, "sine") * 0.12
        music[s : s + len(note)] += note[: total - s]
    idx = mrng.integers(0, len(mel_scale))
    for k in range(4):  # melodi
        if mrng.random() < 0.25:
            continue
        idx = int(np.clip(idx + mrng.integers(-2, 3), 0, len(mel_scale) - 1))
        s = start + int(SR * beat * k)
        note = tone(mel_scale[idx], beat * 0.8, "tri", 0.02) * 0.18
        music[s : s + len(note)] += note[: total - s]
music = lowpass(music, 0.35)
music = music / np.max(np.abs(music)) * 0.7
with wave.open("/tmp/music.wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((music * 32767).astype(np.int16).tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/music.wav", "-c:a", "libvorbis", "-q:a", "3", f"{OUT}/music/santai.ogg"], check=True)
print("ok")
