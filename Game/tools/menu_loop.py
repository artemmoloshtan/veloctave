# Menu loop for Anti Gravity Racer (usage: python3 menu_loop.py out.wav, then encode to Ogg Vorbis): 16 bars at 100 BPM in F minor, seamless loop.
# Soft half-time kick, a filtered saw bass, a wide detuned pad and a plucked arpeggio with a
# dotted-eighth echo. Pure numpy, rendered once.
import numpy as np
from scipy.signal import butter, sosfilt
import wave, sys

SR = 44100
BPM = 100.0
BEAT = 60.0 / BPM
BARS = 16
N = int(round(SR * BEAT * 4 * BARS))
rng = np.random.default_rng(7)
L = np.zeros(N); R = np.zeros(N)

def midi(m): return 440.0 * 2 ** ((m - 69) / 12)
def at(beat): return int(round(beat * BEAT * SR))

def add(sig, start, l=1.0, r=1.0):
    # Wrap around the loop end so tails continue into the start (seamless loop).
    n = len(sig)
    idx = (np.arange(n) + start) % N
    np.add.at(L, idx, sig * l)
    np.add.at(R, idx, sig * r)

def lp(x, fc, order=2):
    return sosfilt(butter(order, fc / (SR / 2), 'low', output='sos'), x)
def hp(x, fc, order=2):
    return sosfilt(butter(order, fc / (SR / 2), 'high', output='sos'), x)
def bp(x, lo, hi):
    return sosfilt(butter(2, [lo / (SR / 2), hi / (SR / 2)], 'band', output='sos'), x)

def env(n, a, d, s_level, rel):
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), s_level + (1 - s_level) * np.exp(-(t - a) / max(d, 1e-4)))
    tail = int(rel * SR)
    if tail > 0 and tail < n:
        e[-tail:] *= np.linspace(1, 0, tail)
    return e

def saw(f, n, phase=0.0):
    t = np.arange(n) / SR
    return 2.0 * ((t * f + phase) % 1.0) - 1.0

# Chords: Fm, Db, Ab, Eb (two bars each), voiced around middle C.
chords = [[53, 56, 60, 65], [49, 53, 56, 61], [56, 60, 63, 68], [51, 55, 58, 63]]
roots = [41, 37, 44, 39]

# Pad: 3 detuned saws per note, slow attack, low-passed, wide.
for bar in range(0, BARS, 2):
    ch = chords[(bar // 2) % 4]
    n = at(8) + int(1.5 * SR)
    sig_l = np.zeros(n); sig_r = np.zeros(n)
    for note in ch:
        f = midi(note)
        for k, det in enumerate([-0.11, 0.0, 0.12]):
            v = saw(f * 2 ** (det / 12), n, rng.random())
            if k == 0: sig_l += v
            elif k == 2: sig_r += v
            else: sig_l += v * 0.6; sig_r += v * 0.6
    e = env(n, 1.2, 3.0, 0.75, 1.5)
    add(lp(sig_l, 1400) * e * 0.035, at(bar * 4), 1, 0)
    add(lp(sig_r, 1400) * e * 0.035, at(bar * 4), 0, 1)

# Kick: half-time (beats 1 and 3), plus a pickup at the end of every 4th bar.
def kick():
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    f = 46 + 70 * np.exp(-t * 28)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-t * 7.5) * 0.9 + np.sin(ph * 2) * np.exp(-t * 40) * 0.1
K = kick()
kick_beats = []
for bar in range(BARS):
    for b in [0, 2]:
        kick_beats.append(bar * 4 + b)
    if bar % 4 == 3:
        kick_beats.append(bar * 4 + 3.5)
for b in kick_beats:
    pass

# Sidechain-style duck on everything already there (pad), keyed by the kick.
duck = np.ones(N)
for b in kick_beats:
    s = at(b); n = int(0.35 * SR)
    idx = (np.arange(n) + s) % N
    duck[idx] = np.minimum(duck[idx], 1 - 0.45 * np.exp(-np.arange(n) / SR * 9))
L *= duck; R *= duck
for b in kick_beats:
    add(K * 0.42, at(b))   # kick itself is not ducked

# Bass: filtered saw, root on the chord, 8th-note pulse with octave pops, from bar 3.
for bar in range(2, BARS):
    root = roots[(bar // 2) % 4]
    pattern = [0, 0, 12, 0, 0, 7, 0, 12]
    for e8, iv in enumerate(pattern):
        n = int(BEAT * 0.5 * SR * 0.9)
        f = midi(root + iv - 12 + 12)
        v = saw(f, n) * 0.6 + np.sin(2 * np.pi * f * np.arange(n) / SR) * 0.6
        e = env(n, 0.004, 0.12, 0.35, 0.03)
        add(lp(v, 500) * e * 0.2, at(bar * 4 + e8 * 0.5))

# Arpeggio: plucked triangle-ish tones on chord tones, 16ths, with a dotted-8th echo, from bar 5.
arp_l = np.zeros(N); arp_r = np.zeros(N)
for bar in range(4, BARS):
    ch = chords[(bar // 2) % 4]
    seq = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[3] + 12, ch[2] + 12, ch[1] + 12, ch[3] + 12, ch[2] + 24]
    for i in range(16):
        n = int(0.22 * SR)
        f = midi(seq[i % 8])
        t = np.arange(n) / SR
        v = (2 * np.abs(2 * ((t * f) % 1) - 1) - 1) * np.exp(-t * 14)
        v = lp(v, 2600)
        s = at(bar * 4 + i * 0.25)
        idx = (np.arange(n) + s) % N
        g = 0.085 if i % 4 else 0.11
        np.add.at(arp_l, idx, v * g * (0.7 if i % 2 else 1.0))
        np.add.at(arp_r, idx, v * g * (1.0 if i % 2 else 0.7))
d = at(0.75)
echo_l = np.roll(arp_r, d) * 0.45 + np.roll(arp_l, 2 * d) * 0.22
echo_r = np.roll(arp_l, d) * 0.45 + np.roll(arp_r, 2 * d) * 0.22
ARP_GAIN = 0.56   # about -5 dB: sits behind the pad
L += (arp_l + lp(echo_l, 1800)) * ARP_GAIN; R += (arp_r + lp(echo_r, 1800)) * ARP_GAIN

# Gentle master: low-cut, soft saturation, normalise to -1 dBFS.
L = hp(L, 30); R = hp(R, 30)
L = np.tanh(L * 1.4) / 1.4; R = np.tanh(R * 1.4) / 1.4
peak = max(np.max(np.abs(L)), np.max(np.abs(R)))
g = 10 ** (-1 / 20) / peak
data = (np.stack([L, R], 1) * g * 32767).astype(np.int16)
with wave.open(sys.argv[1], 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
print("seconds", N / SR)
