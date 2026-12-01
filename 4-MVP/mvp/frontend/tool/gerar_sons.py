"""Gera sons ambiente sintetizados (loops sem emenda) para o SlowDown."""
import sys, os, subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 32000
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(42)
DUR = 60      # segundos do loop
FADE = 3      # crossfade para emendar o fim no começo


def lp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), 'low'); return signal.lfilter(b, a, x)

def hp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), 'high'); return signal.lfilter(b, a, x)

def bp(x, f1, f2, order=2):
    b, a = signal.butter(order, [f1 / (SR / 2), f2 / (SR / 2)], 'band'); return signal.lfilter(b, a, x)

def noise(sec):
    return rng.standard_normal(int(sec * SR))

def pink(sec):
    n = int(sec * SR); w = rng.standard_normal(n)
    b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
    a = [1, -2.494956002, 2.017265875, -0.522189400]
    return signal.lfilter(b, a, w)

def brown(sec):
    x = np.cumsum(rng.standard_normal(int(sec * SR))); return hp(x, 20)

def slow_lfo(sec, rate, depth, base=1.0):
    t = np.arange(int(sec * SR)) / SR
    ph = rng.uniform(0, 2 * np.pi)
    return base + depth * np.sin(2 * np.pi * rate * t + ph)

def smooth_random(sec, step):
    """Envelope aleatório suave (pontos a cada `step` s, interpolados)."""
    n = int(sec * SR); pts = rng.uniform(0, 1, int(sec / step) + 3)
    x = np.linspace(0, len(pts) - 1, n)
    return np.interp(x, np.arange(len(pts)), pts)

def norm(x, peak=0.5):
    x = x - np.mean(x); return x / (np.max(np.abs(x)) + 1e-9) * peak

def loop_and_save(name, x, peak=0.5):
    n = DUR * SR; f = FADE * SR
    x = x[: n + f]
    ramp = np.linspace(0, 1, f)
    head = x[:f] * ramp + x[n:n + f] * (1 - ramp)   # fim entra no começo
    y = np.concatenate([head, x[f:n]])
    y = norm(y, peak)
    wav = f'/tmp/{name}.wav'
    wavfile.write(wav, SR, (y * 32767).astype(np.int16))
    mp3 = os.path.join(OUT, f'{name}.mp3')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-ac', '1',
                    '-codec:a', 'libmp3lame', '-b:a', '64k', mp3], check=True)
    print(name, os.path.getsize(mp3) // 1024, 'KB')

T = DUR + FADE
N = T * SR

# ── Peças reutilizáveis ────────────────────────────────────────────────────
def rain(intensity=1.0):
    base = bp(pink(T), 400, 9000) * 0.6 + lp(brown(T), 300) * 0.02
    base *= slow_lfo(T, 0.03, 0.15)
    drops = np.zeros(N)
    for _ in range(int(9000 * intensity)):
        i = rng.integers(0, N - 400); L = rng.integers(60, 300)
        drops[i:i + L] += rng.standard_normal(L) * np.exp(-np.arange(L) / (L / 5)) * rng.uniform(0.2, 1)
    drops = bp(drops, 1500, 7000)
    return norm(base, 1) + norm(drops, 0.35 * intensity)

def bird(f0, dur):
    n = int(dur * SR); t = np.arange(n) / SR
    sweep = f0 * (1 + 0.25 * np.sin(2 * np.pi * rng.uniform(8, 18) * t)) * np.linspace(1, rng.uniform(0.8, 1.3), n)
    ph = 2 * np.pi * np.cumsum(sweep) / SR
    env = np.sin(np.pi * t / dur) ** 2
    return (np.sin(ph) + 0.2 * np.sin(2 * ph)) * env

def birds(count, vol=0.25):
    out = np.zeros(N)
    for _ in range(count):
        f0 = rng.uniform(2200, 4200); start = rng.integers(0, N - SR * 2)
        for k in range(rng.integers(2, 6)):           # frase com várias notas
            d = rng.uniform(0.06, 0.22); s = start + int(k * rng.uniform(0.12, 0.3) * SR)
            b = bird(f0 * rng.uniform(0.9, 1.15), d)
            if s + len(b) < N: out[s:s + len(b)] += b * rng.uniform(0.4, 1)
    return norm(out, vol)

def wind(vol=1.0, howl=False):
    w = lp(pink(T), 700) * (0.35 + 0.65 * smooth_random(T, 4) ** 1.5)
    if howl:
        n = N; t = np.arange(n) / SR
        f = 380 + 160 * smooth_random(T, 6)
        tone = bp(noise(T), 250, 700, order=3) * 0
        res = signal.lfilter(*signal.iirpeak(450 / (SR / 2), 8), pink(T)) * smooth_random(T, 5) ** 2
        w = w + norm(res, 0.6)
    return norm(w, vol)

def fire(vol=1.0):
    base = lp(brown(T), 400) * 0.03 + bp(pink(T), 200, 2000) * 0.15
    cr = np.zeros(N)
    for _ in range(2500):
        i = rng.integers(0, N - 200); L = rng.integers(10, 120)
        cr[i:i + L] += rng.standard_normal(L) * np.exp(-np.arange(L) / (L / 4)) * rng.uniform(0.1, 1) ** 2
    for _ in range(120):                                # estalos mais fortes
        i = rng.integers(0, N - 600); L = rng.integers(100, 500)
        cr[i:i + L] += rng.standard_normal(L) * np.exp(-np.arange(L) / (L / 6)) * 2.5
    return norm(norm(base, 1) + norm(hp(cr, 800), 0.8), vol)

def waves(vol=1.0):
    t = np.arange(N) / SR
    out = np.zeros(N); period = 8.0
    for k in range(int(T / period) + 2):                # uma onda a cada ~8 s
        c = k * period + rng.uniform(-1, 1)
        env = np.exp(-((t - c) / 2.2) ** 2) + 0.6 * np.exp(-((t - c - 2.5) / 3) ** 2)
        out += env * rng.uniform(0.7, 1)
    surf = lp(pink(T), 2500) * (0.25 + out) + bp(noise(T), 3000, 9000) * 0.05 * out
    return norm(surf, vol)

def pluck(freq, dur, decay=0.996):
    n = int(dur * SR); p = int(SR / freq)
    buf = rng.uniform(-1, 1, p); out = np.zeros(n)
    for i in range(n):                                  # Karplus-Strong
        out[i] = buf[i % p]
        buf[i % p] = decay * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return lp(out, 3000)

def note(name):
    names = {'C': -9, 'D': -7, 'E': -5, 'F': -4, 'G': -2, 'A': 0, 'B': 2}
    return 440 * 2 ** ((names[name[0]] + 12 * (int(name[1]) - 4)) / 12)

# ── Sons ambiente (aba Sons) ───────────────────────────────────────────────
loop_and_save('ruido_branco', lp(noise(T), 6000) * 0.8 + pink(T) * 0.2, 0.35)
loop_and_save('chuva', rain(1.0), 0.5)
loop_and_save('natureza', wind(0.45) + birds(60, 0.3) + norm(bp(pink(T), 1500, 5000), 0.06), 0.5)

# Violão: progressão C - Am - F - G dedilhada, 4 s por acorde, 60 s exatos
chords = [['C3', 'G3', 'C4', 'E4', 'G4', 'E4'], ['A2', 'E3', 'A3', 'C4', 'E4', 'C4'],
          ['F2', 'C3', 'F3', 'A3', 'C4', 'A3'], ['G2', 'D3', 'G3', 'B3', 'D4', 'B3']]
gtr = np.zeros(N + SR * 4); step = 4.0 / 6
for bar in range(int(T / 4) + 1):
    ch = chords[bar % 4]
    for j, nm in enumerate(ch):
        s = int((bar * 4 + j * step) * SR); pl = pluck(note(nm), 3.5) * rng.uniform(0.6, 0.9)
        gtr[s:s + len(pl)] += pl[: len(gtr) - s]
gtr = gtr[:N]
# para emendar sem crossfade audível, o início já tem a cauda do último acorde
loop_and_save('acustico', gtr + lp(pink(T), 1500) * 0.01, 0.5)

# ── Paisagens dos sleepcasts ───────────────────────────────────────────────
loop_and_save('sleep_floresta_chuva', rain(0.6) + birds(10, 0.08), 0.45)

t = np.arange(N) / SR
rumble = lp(brown(T), 150) * 0.05 + lp(pink(T), 600) * 0.4
clack = np.zeros(N)
for k in np.arange(0, T, 1.6):                          # ta-tam ... ta-tam
    for off in (0, 0.18):
        i = int((k + off) * SR); L = 1500
        if i + L < N: clack[i:i + L] += bp(rng.standard_normal(L), 150, 1200) * np.exp(-np.arange(L) / 300)
loop_and_save('sleep_trem_noturno', norm(rumble, 1) + norm(clack, 0.5), 0.45)

loop_and_save('sleep_ondas_do_mar', waves(1.0), 0.5)
loop_and_save('sleep_biblioteca_antiga', fire(0.6) + norm(lp(pink(T), 400), 0.25), 0.4)
loop_and_save('sleep_cabana_na_neve', wind(0.7, howl=True) + fire(0.5), 0.45)
