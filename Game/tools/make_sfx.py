"""Sound effects for the anti-gravity racer, synthesized from scratch (no samples). Version 2.

Approach (after the WipEout Omega engine design, F-Zero's turbine scream and Redout's layering):
  * The pod's engine is six loops rendered at fixed speeds (0, 25, 50, 75, 100 and 125 % of
    top speed). The game crossfades between the two nearest and bends their pitch a little to
    one continuous curve, so the timbre changes with speed instead of one loop being stretched.
    Each loop has two slightly detuned engines (left and right), an anti-grav hover hum with a
    slow "wub" that settles at speed, a growl that opens up while accelerating, a turbine whine
    and jet noise. Above about half of top speed the pitch climbs slowly, the whine fades out and
    the growl turns smooth and dark under a deep jet roar (no high hum, no buzzing rumble).
    engine_layers.json lists the speeds, fundamentals and pitch curve for the game.
  * engine_strain is the growl under load with a fast tremolo, faded in while accelerating.
  * Everything tonal outside the engine is in B minor, the key of "Dimension": B D E F# A.
  * Impacts, scrapes, landings, edge zaps and fly-bys come in several variants (_1, _2, ...);
    the game picks one at random with a small pitch spread so repeats never sound identical.
  * Loops are built from whole cycles over the loop length (3 s, so every frequency is a
    multiple of 1/3 Hz) or cross-faded, so they repeat without a click.

Run: python3 tools/make_sfx.py   (needs numpy, scipy and ffmpeg with libvorbis)
"""
import json
import os
import subprocess
import numpy as np
from scipy import signal

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "sfx")
rng = np.random.default_rng(1218)
LOOP = 3.0                      # engine loop length, s

# B minor, the song's key.
B1, B2, D3, E3, FS3, B3 = 61.735, 123.47, 146.83, 164.81, 185.0, 246.94
B4, D5, E5, FS5, A5, B5, D6, FS6, B6 = 493.88, 587.33, 659.26, 739.99, 880.0, 987.77, 1174.66, 1479.98, 1975.53


# ---------------------------------------------------------------------------- helpers

def t_axis(dur):
    return np.arange(int(round(dur * SR))) / SR


def noise(dur):
    return rng.standard_normal(int(round(dur * SR)))


def pink(dur):
    n = int(round(dur * SR))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec = rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f))
    spec[1:] /= np.sqrt(f[1:])
    spec[0] = 0
    x = np.fft.irfft(spec, n)
    return x / (np.std(x) + 1e-9)


def _sos(kind, f, order):
    return signal.butter(order, f, btype=kind, fs=SR, output="sos")


def bp(x, lo, hi, order=2):
    return signal.sosfilt(_sos("band", [max(lo, 10.0), min(hi, SR * 0.45)], order), x)


def lp(x, fc, order=2):
    return signal.sosfilt(_sos("low", min(fc, SR * 0.45), order), x)


def hp(x, fc, order=2):
    return signal.sosfilt(_sos("high", fc, order), x)


def reson(x, f, q):
    """Narrow resonance (peaking band-pass) at f with quality q."""
    b, a = signal.iirpeak(f, q, fs=SR)
    return signal.lfilter(b, a, x)


def circ(fn, x, *args, **kw):
    """Filter a periodic signal as if it had always been playing: run three periods through
    the filter and keep the middle one, so the loop's end flows into its start."""
    n = len(x)
    reps = (3,) + (1,) * (x.ndim - 1)
    return fn(np.tile(x, reps), *args, **kw)[n:2 * n]


def svf(x, fc, q=1.0, kind="band"):
    """State-variable filter with a per-sample cutoff array (or a constant)."""
    n = len(x)
    fc = np.broadcast_to(np.asarray(fc, dtype=float), (n,))
    g = 2.0 * np.sin(np.pi * np.minimum(fc, SR * 0.22) / SR)
    out = np.empty(n)
    low = band = 0.0
    damp = 1.0 / q
    sel = {"band": 1, "low": 0, "high": 2}[kind]
    for i in range(n):
        high = x[i] - low - damp * band
        band += g[i] * high
        low += g[i] * band
        out[i] = band if sel == 1 else (low if sel == 0 else high)
    return out


def sweep(f0, f1, n, curve=1.0):
    return f0 * (f1 / f0) ** (np.linspace(0, 1, n) ** curve)


def env_adsr(n, a, d, s, r, sustain_len=None):
    a, d, r = int(a * SR), int(d * SR), int(r * SR)
    if sustain_len is None:
        sustain_len = max(0, n - a - d - r)
    else:
        sustain_len = int(sustain_len * SR)
    e = np.concatenate([np.linspace(0, 1, max(a, 1)), np.linspace(1, s, max(d, 1)),
                        np.full(sustain_len, s), np.linspace(s, 0, max(r, 1))])
    if len(e) < n:
        e = np.concatenate([e, np.zeros(n - len(e))])
    return e[:n]


def exp_env(n, tau, attack=0.003):
    t = np.arange(n) / SR
    return np.minimum(1.0, t / max(attack, 1e-5)) * np.exp(-t / tau)


def gauss_env(n, centre, width):
    t = np.arange(n) / SR
    return np.exp(-((t - centre) / width) ** 2)


def fm_tone(f, n, partials, attack=0.002, decay=0.4):
    t = np.arange(n) / SR
    x = sum(a * np.sin(2 * np.pi * f * r * t + i) for i, (r, a) in enumerate(partials))
    return x * exp_env(n, decay, attack)


def phase_of(freq):
    return 2 * np.pi * np.cumsum(freq) / SR


def reverb(x, size=0.35, mix=0.25, decay=1.2, bright=5000):
    """Short algorithmic tail: decaying filtered noise impulse response (mono or stereo)."""
    n = int(decay * SR)
    def ir():
        r = rng.standard_normal(n) * np.exp(-np.arange(n) / SR / (decay * 0.28))
        r = lp(r, bright)
        r[: int(0.012 * SR)] = 0.0
        return r / (np.sqrt(np.sum(r ** 2)) + 1e-9)
    if x.ndim == 1:
        wet = signal.fftconvolve(x, ir())
        dry = np.concatenate([x, np.zeros(n)])
        wet = np.concatenate([wet, np.zeros(len(dry) - len(wet))])[: len(dry)]
        return dry * (1 - mix) + wet * mix * size * 3.0
    chans = []
    for c in range(x.shape[1]):
        wet = signal.fftconvolve(x[:, c], ir())
        dry = np.concatenate([x[:, c], np.zeros(n)])
        wet = np.concatenate([wet, np.zeros(len(dry) - len(wet))])[: len(dry)]
        chans.append(dry * (1 - mix) + wet * mix * size * 3.0)
    return np.stack(chans, 1)


def pan2(x, pan):
    """Equal-power pan; pan may be a constant or a per-sample array (-1 left .. 1 right)."""
    p = np.broadcast_to(np.asarray(pan, dtype=float), x.shape)
    return np.stack([x * np.cos((p + 1) * np.pi / 4), x * np.sin((p + 1) * np.pi / 4)], 1)


def widen(x, ms=0.6):
    d = int(ms * 1e-3 * SR)
    return np.stack([x, np.concatenate([np.zeros(d), x[:-d]])], 1)


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def to_rms(x, db):
    return x * 10 ** ((db - rms_db(x)) / 20)


def soft(x, drive=1.5):
    return np.tanh(x * drive) / np.tanh(drive)


def loop_xfade(x, xf=0.25):
    """Seamless loop: the last xf seconds fade into the first. Output is xf shorter."""
    k = int(xf * SR)
    a = np.sin(np.linspace(0, np.pi / 2, k)) ** 2
    if x.ndim == 2:
        a = a[:, None]
    out = x[: len(x) - k].copy()
    out[:k] = x[len(x) - k:] * (1 - a) ** 0.5 + x[:k] * a ** 0.5
    return out


def loop_noise(fn, dur, xf=0.3):
    """Noise for a loop of exactly dur seconds."""
    return loop_xfade(fn(dur + xf), xf)[: int(round(dur * SR))]


def qf(f, step=1.0):
    """Round a frequency to whole cycles over the loop (multiples of step / LOOP Hz)."""
    q = step / LOOP
    return max(q, round(f / q) * q)


def write(name, x, quality=6):
    os.makedirs(OUT, exist_ok=True)
    if x.ndim == 1:
        x = x[:, None]
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    ch = pcm.shape[1]
    path = os.path.join(OUT, name + ".ogg")
    p = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(ch),
                        "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), path], input=pcm.tobytes())
    assert p.returncode == 0, name
    print(f"{name:18s} {len(x) / SR:5.2f} s  {ch} ch  peak {20 * np.log10(np.max(np.abs(x)) + 1e-9):6.1f} dB  rms {rms_db(x):6.1f} dB")


# ---------------------------------------------------------------------------- engine

ENGINE_V = [0.0, 0.25, 0.5, 0.75, 1.0, 1.25]
ENGINE_OCT = 1.35               # octaves per unit of speed while accelerating (up to the knee)
ENGINE_KNEE = 0.5               # above half of top speed the pitch climbs much more slowly...
ENGINE_OCT_HI = 0.45            # ...so the growl never rises into a buzzing "moped" register


def engine_pitch(v):
    return B1 * 2 ** (ENGINE_OCT * min(v, ENGINE_KNEE) + ENGINE_OCT_HI * max(0.0, v - ENGINE_KNEE))


def high(v):
    """0 below 45 % of top speed, 1 above 85 %: where the engine turns from growl to jet roar."""
    x = np.clip((v - 0.45) / 0.4, 0.0, 1.0)
    return float(x * x * (3 - 2 * x))


def engine_f0(v):
    # Multiples of 4/3 Hz, so f0/2 and f0/4 also complete whole cycles in the 3 s loop.
    return qf(engine_pitch(v), 4.0)


def growl(f, v, t, seed_phase=0.0):
    """One engine's growl: a band-limited saw with subharmonic FM grit, a resonant filter
    that opens with speed, combustion roughness and drive. Up to mid speed this is the
    acceleration sound; at high speed it smooths out but keeps its pitch and bite, so the top
    speed sound is an engine, not a rush of air."""
    h_ = high(v)
    vm = min(v, 0.6)
    nh = int(min(56, 9500 / f))
    ph = 2 * np.pi * f * t + (0.35 + 0.9 * vm) * (1 - 0.5 * h_) * np.sin(2 * np.pi * (f / 2) * t + seed_phase)
    x = np.zeros_like(t)
    for h in range(1, nh + 1):
        x += np.sin(h * ph + seed_phase * h) / h
    fc = (260 + 2900 * min(v, 0.55) ** 1.15) * (1 - 0.25 * h_)
    x = circ(lp, x, fc, 2) + 0.45 * circ(bp, x, fc * 0.75, fc * 1.3, 2)
    rough = 1.0 + (0.18 + 0.22 * vm) * (1 - 0.6 * h_) * np.sin(2 * np.pi * (f / 4) * t + seed_phase) * (0.5 + 0.5 * np.sin(2 * np.pi * (f / 2) * t))
    x = x * rough
    x = x / (np.std(x) + 1e-9) * 0.45
    return soft(x, 1.1 + 2.6 * vm * (1 - 0.4 * h_))


def thrust_roar(f, t, seed):
    """High-speed jet thrust: a deep, smooth roar of air with a soft sub-tone underneath."""
    r = np.random.default_rng(seed)
    n = len(t)
    def pn():
        return loop_xfade(np.random.default_rng(r.integers(1 << 30)).standard_normal(n + int(0.3 * SR)), 0.3)[:n]
    body = circ(lp, pn(), 520, 2)
    chest = circ(bp, pn(), 90, 300, 2)
    sub = np.sin(2 * np.pi * qf(f / 2, 2.0) * t)
    return body / np.std(body) + 0.7 * chest / np.std(chest) + 0.35 * sub


def hover_hum(f, v, t):
    """The anti-grav field: a deep hum that 'wubs' while slow and settles at speed."""
    rate = qf(7.0 - 3.0 * v)
    depth = max(0.08, 0.65 - 0.5 * v)
    wub = 1.0 - depth * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t))
    x = np.sin(2 * np.pi * f * t) + 0.45 * np.sin(2 * np.pi * qf(f * 2) * t + 0.4) + 0.2 * np.sin(2 * np.pi * qf(f * 0.5) * t)
    beat = 0.5 * np.sin(2 * np.pi * qf(f * 1.007) * t)
    return (x + beat) * wub


def turbine(f, v, t, phase=0.0):
    """Turbine whine (the F-Zero scream): blade tone and two overtones with a slight vibrato."""
    # Vibrato as phase modulation (0.25 % depth at 5 Hz), periodic over the loop.
    ph = 2 * np.pi * f * t + (0.0025 * f / 5.0) * np.sin(2 * np.pi * qf(5.0) * t + phase)
    return np.sin(ph + phase) + 0.3 * np.sin(2 * ph + 1.1) + 0.22 * np.sin(3 * ph + 2.3) + 0.08 * np.sin(5 * ph)


def engine_layer(v):
    t = t_axis(LOOP)
    f0 = engine_f0(v)
    fR = f0 + 4.0 / LOOP                                   # second engine, beating slowly against the first
    gl, gr = growl(f0, v, t, 0.3), growl(fR, v, t, 1.7)
    hum = hover_hum(f0, v, t)
    ft = qf(f0 * 7.0)
    wl, wr = turbine(ft, v, t), turbine(ft + 4.0 / LOOP, v, t, 0.9)
    blade = loop_noise(noise, LOOP)
    blade = circ(reson, blade, min(3 * ft, 12000), 30) * 0.5
    jet_c = 380 + 2200 * min(v, 0.6)
    jl = circ(bp, loop_noise(pink, LOOP), jet_c * 0.45, jet_c * 1.8, 2)
    jr = circ(bp, loop_noise(pink, LOOP), jet_c * 0.45, jet_c * 1.8, 2)
    h_ = high(v)
    rl, rr = thrust_roar(f0, t, 7), thrust_roar(f0, t, 8)
    a_hum = 1.0 - 0.62 * min(v, 1.0)
    # At top speed the growl and a thinner turbine scream lead; the noisy jet roar (which reads
    # as wind) is only a bed under them.
    a_growl = (0.55 + 0.45 * min(v, 0.6)) * (1 - 0.1 * h_)
    a_whine = (0.05 + 0.32 * v ** 1.3) * (1 - 0.55 * h_)
    a_jet = (0.04 + 0.42 * min(v, 0.8) ** 1.5) * (1 - 0.5 * h_)
    a_roar = 0.35 * h_
    def unit(x):
        return x / (np.std(x) + 1e-9)
    L = (a_growl * (unit(gl) + 0.3 * unit(gr)) + a_hum * 0.8 * unit(hum) + a_whine * (unit(wl) + 0.4 * unit(blade))
         + a_jet * unit(jl) + a_roar * unit(rl))
    R = (a_growl * (unit(gr) + 0.3 * unit(gl)) + a_hum * 0.8 * unit(hum) + a_whine * (unit(wr) + 0.4 * unit(blade))
         + a_jet * unit(jr) + a_roar * unit(rr))
    x = np.stack([L, R], 1)
    x = to_rms(x, -19.0 + 5.0 * v)
    return soft(x / 0.95, 1.2) * 0.95, f0


def engine_strain():
    """The growl under load: harder drive and a fast tremolo, faded in while accelerating."""
    v = 0.8
    t = t_axis(LOOP)
    f0 = engine_f0(v)
    x = growl(f0, 1.0, t, 0.5) + 0.6 * growl(f0 + 4.0 / LOOP, 1.0, t, 2.1)
    trem = 0.55 + 0.45 * np.sin(2 * np.pi * qf(26.0) * t) ** 2
    chug = np.sin(2 * np.pi * qf(f0 / 2, 2.0) * t) * 0.5
    x = soft((x * trem + chug) * 0.8, 1.6)
    return to_rms(np.stack([x, np.roll(x, int(0.0008 * SR))], 1), -18.0), f0


def rival_engine():
    """An opponent hologram: the same engine as yours at racing speed (jet roar, no whine), mono for 3D."""
    v = 0.9
    x, f0 = engine_layer(v)
    x = circ(hp, x.mean(1), 90)
    return to_rms(x, -16.0), f0


# Texture on top of the afterburner (boost loop and boost one-shot):
# "crackle" (sharp random sparks), "clean" (none), "flutter" (low combustion flutter),
# "sizzle" (smooth plasma hiss), "tone" (a harmonic burner hum on B), "pops" (sparse deep pops).
BOOST_TEXTURE = "pops"


def boost_texture(n, t, c, r, loop=True):
    style = BOOST_TEXTURE
    def ln(dur_n):
        x = r.standard_normal(dur_n + int(0.3 * SR))
        return loop_xfade(x, 0.3)[:dur_n] if loop else x[:dur_n]
    if style == "clean":
        return np.zeros(n)
    if style == "crackle":
        x = np.zeros(n)
        for i in r.integers(0, n - 600, int(113 * n / SR)):
            L = int(r.integers(40, 500))
            x[i:i + L] += r.uniform(-1, 1) * np.exp(-np.arange(L) / (L / 5))
        return hp(x, 1500)
    if style == "flutter":
        body = lp(hp(ln(n), 70), 320)
        rate = 17.0 + 4.0 * np.sin(2 * np.pi * qf(0.7) * t + c)
        am = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(phase_of(rate) + c)) ** 2
        return body * am
    if style == "sizzle":
        x = bp(ln(n), 2800, 7500, 2)
        return x * (0.75 + 0.25 * np.sin(2 * np.pi * qf(0.6) * t + 1.7 * c))
    if style == "tone":
        f = qf(B1, 1.0 / 3.0) if loop else B1
        x = np.zeros(n)
        for h, a in [(2, 1.0), (3, 0.55), (4, 0.4), (6, 0.22), (8, 0.12)]:
            x += a * np.sin(2 * np.pi * f * h * t * (1 + 0.0015 * c) + 0.08 * h * np.sin(2 * np.pi * qf(0.5) * t + c))
        return x * (0.85 + 0.15 * np.sin(2 * np.pi * qf(5.0) * t))
    if style == "pops":
        x = np.zeros(n)
        for i in r.integers(0, n - 4000, int(22 * n / SR)):
            L = int(r.integers(900, 3000))
            k = np.arange(L)
            x[i:i + L] += r.uniform(0.4, 1.0) * np.sin(2 * np.pi * r.uniform(70, 140) * k / SR) * np.exp(-k / (L / 5))
        return lp(x, 900)
    raise ValueError(style)


TEXTURE_GAIN = {"crackle": 0.25, "clean": 0.0, "flutter": 0.45, "sizzle": 0.12, "tone": 0.3, "pops": 0.4}


def roar_loop():
    """Afterburner while boosting: deep rumble, torn flame, crackle and a tonal core on B."""
    dur = LOOP
    t = t_axis(dur)
    chans = []
    for c in range(2):
        rumble = circ(lp, loop_noise(noise, dur), 140, 3) * 2.2
        flame = circ(bp, loop_noise(noise, dur), 180, 1600, 2)
        flick = circ(lp, np.abs(loop_noise(noise, dur)), 30)
        flick = 0.6 + 0.8 * flick / (np.max(flick) + 1e-9)
        crackle = boost_texture(len(t), t, c, rng)
        core = np.sin(2 * np.pi * qf(B1) * t) + 0.5 * np.sin(2 * np.pi * qf(B2) * t + c)
        x = rumble / np.std(rumble) * 0.9 + flame / np.std(flame) * flick * 0.8 + crackle / (np.std(crackle) + 1e-9) * TEXTURE_GAIN[BOOST_TEXTURE] + core * 0.25
        chans.append(soft(x * 0.5, 2.0))
    return to_rms(np.stack(chans, 1), -15.0)


def wind_loop():
    """Air rush: broadband body with slow gusts, decorrelated left and right."""
    dur = 6.0
    t = t_axis(dur + 0.4)
    chans = []
    for c in range(2):
        n = pink(dur + 0.4)
        gust = 0.75 + 0.25 * np.sin(2 * np.pi * (0.23 + 0.11 * c) * t + c) * np.sin(2 * np.pi * 0.07 * t)
        body = bp(n, 110, 1100, 2) * gust
        mid = bp(pink(dur + 0.4), 1200, 4200, 2) * 0.35
        chans.append(body + mid)
    return to_rms(loop_xfade(np.stack(chans, 1), 0.4), -18.0)


def air_loop():
    """High air tearing past the hull at top speed."""
    dur = 4.0
    t = t_axis(dur + 0.3)
    chans = []
    for c in range(2):
        # Broadband only: no tonal whistles.
        n = lp(hp(noise(dur + 0.3), 3500, 2), 11000, 2)
        chans.append(n / np.std(n))
    return to_rms(loop_xfade(np.stack(chans, 1), 0.3), -22.0)


def brake_loop():
    """Airbrakes in the stream: a dark, steady rush of air off the flaps with a slow swell.
    No flutter, no ringing metal."""
    dur = LOOP
    t = t_axis(dur + 0.3)
    chans = []
    for c in range(2):
        body = bp(pink(dur + 0.3), 220, 1800, 2)
        breath = lp(hp(pink(dur + 0.3), 2200, 2), 6000, 2)
        rumble = lp(noise(dur + 0.3), 120, 3)
        swell = 0.85 + 0.15 * np.sin(2 * np.pi * (0.37 + 0.05 * c) * t + c)
        x = (body / np.std(body) + breath / np.std(breath) * 0.25 + rumble / np.std(rumble) * 0.35) * swell
        chans.append(x)
    return to_rms(loop_xfade(np.stack(chans, 1), 0.3), -18.0)


def brake_on():
    """The airbrakes opening: a soft pneumatic 'pff' with a small mechanical thunk."""
    dur = 0.4
    n = int(round(dur * SR))
    t = t_axis(dur)
    pff = svf(noise(dur), sweep(3200, 900, n, 0.6), q=0.9) * exp_env(n, 0.09, 0.006)
    thunk = np.sin(phase_of(sweep(190, 95, n, 0.5))) * exp_env(n, 0.035, 0.002)
    x = pff / np.std(pff) * 0.35 + thunk * 0.6
    return norm(widen(lp(x, 7000), 0.5), 0.7)


def field_hum(pan):
    """The R03-B edge field: electric hum on B with a glassy shimmer on F# and B above it."""
    t = t_axis(LOOP)
    hum = (np.sin(2 * np.pi * qf(B2) * t) * 0.6 + np.sign(np.sin(2 * np.pi * qf(B2 * 2) * t)) * 0.1
           + np.sin(2 * np.pi * qf(B2 * 3) * t) * 0.2)
    glass = (np.sin(2 * np.pi * qf(FS5) * t) + np.sin(2 * np.pi * (qf(FS5) + 1.0) * t) * 0.8
             + np.sin(2 * np.pi * qf(B5) * t + 1) * 0.4)
    trem = 0.75 + 0.25 * np.sin(2 * np.pi * qf(6.0) * t)
    crackle = circ(hp, loop_noise(noise, LOOP), 3500) * (np.abs(np.sin(2 * np.pi * qf(B2) * t)) > 0.985)
    x = circ(lp, hum, 1500) + glass * 0.18 * trem + crackle * 0.25
    return to_rms(pan2(x, pan), -16.0)


# ---------------------------------------------------------------------------- one-shots

def _countdown_tone(f, dur, hold, n_harm=(1.0, 0.18, 0.06)):
    """Clean instrument tone for the start lights: sine with two soft partials, a 3 ms
    attack, a firm hold and a short release, plus a dry tick on the attack."""
    n = int(round(dur * SR))
    t = t_axis(dur)
    ph = 2 * np.pi * f * t
    tone = sum(a * np.sin((k + 1) * ph + k) for k, a in enumerate(n_harm))
    e = env_adsr(n, 0.003, 0.04, 0.82, 0.09, hold)
    tick = bp(noise(dur), 2500, 7000) * exp_env(n, 0.002, 0.0003)
    return tone * e, tick


def beep():
    """Start light: a clean F#5 pip with a dry tick and a low body, short and exact."""
    dur = 0.42
    n = int(round(dur * SR))
    t = t_axis(dur)
    tone, tick = _countdown_tone(FS5, dur, 0.13)
    body = np.sin(2 * np.pi * FS3 * t) * exp_env(n, 0.05, 0.002)
    x = tone + tick / np.std(tick) * 0.03 + body * 0.35
    x = soft(lp(x, 7000), 1.2)
    return norm(reverb(widen(x, 0.35), 0.3, 0.12, 0.6), 0.8)


def engine_sweep(v_of_t, seed=0.0, tremolo=0.0, pitch_mul=1.0):
    """The pod's own growl (as in the engine loops) with the pitch following v(t):
    a band-limited saw with subharmonic grit through a filter that opens with v."""
    v = np.asarray(v_of_t)
    f = B1 * 2 ** (ENGINE_OCT * np.minimum(v, ENGINE_KNEE) + ENGINE_OCT_HI * np.maximum(0.0, v - ENGINE_KNEE)) * pitch_mul
    ph = phase_of(f)
    vm = np.minimum(v, 0.6)
    h_ = np.clip((v - 0.45) / 0.4, 0, 1)
    h_ = h_ * h_ * (3 - 2 * h_)
    ph2 = ph + (0.35 + 0.9 * vm) * (1 - 0.5 * h_) * np.sin(0.5 * ph + seed)
    nh = int(min(56, 9500 / float(np.max(f))))
    x = sum(np.sin(k * ph2 + seed * k) / k for k in range(1, nh + 1))
    fc = (260 + 2900 * np.minimum(v, 0.55) ** 1.15) * (1 - 0.25 * h_)
    x = svf(x, fc, q=0.9, kind="low") + 0.45 * svf(x, fc * 0.9, q=1.6)
    if tremolo > 0:
        x *= 1.0 - tremolo + tremolo * np.sin(2 * np.pi * 26.0 * np.arange(len(x)) / SR) ** 2
    x = x / (np.std(x) + 1e-9) * 0.45
    return soft(x, 1.1 + 2.6 * float(np.mean(vm)) * (1 - 0.4 * float(np.mean(h_)))), f


def launch():
    """Green light: the engines pulling away, as the normal acceleration sounds (the growl
    under load rising in pitch), only fuller for the first seconds off the grid."""
    dur = 2.2
    n = int(round(dur * SR))
    t = t_axis(dur)
    v = 0.18 + 0.32 * (1 - np.exp(-t / 0.9))
    gl, f = engine_sweep(v, 0.5, tremolo=0.35)
    gr, _ = engine_sweep(v * 1.003, 1.9, tremolo=0.35)
    sub = np.sin(phase_of(f / 2)) * 0.4
    e = np.minimum(1.0, t / 0.06) * np.exp(-np.maximum(t - 0.9, 0) / 0.55) * np.clip((dur - t) / 0.3, 0, 1)
    L = (gl + 0.35 * gr + sub) * e
    R = (gr + 0.35 * gl + sub) * e
    return norm(np.stack([L, R], 1), 0.85)


def flange(x, d_ms, mix=0.75):
    """Comb-filter sweep (jet flanger): x plus a copy delayed by d_ms (array, milliseconds)."""
    n = np.arange(len(x))
    idx = n - np.asarray(d_ms) * 1e-3 * SR
    return x + mix * np.interp(idx, n, x, left=0.0)


def boost():
    """Boost (also the boost pad): the burner lighting. A soft ignition whump, the pod's growl
    kicked up five semitones and settling, a little afterburner crackle and the turbine
    spooling up above it. No swoosh. Built to cut through the engine it sits on."""
    dur = 1.8
    n = int(round(dur * SR))
    t = t_axis(dur)
    kick = 1 - np.exp(-t / 0.03)
    settle = np.exp(-t / 0.7)
    pm = 2 ** ((5.0 * kick * (0.35 + 0.65 * settle)) / 12.0)
    r = np.random.default_rng(321)
    chans = []
    for c, seed in enumerate((0.4, 2.0)):
        g, f = engine_sweep(np.full(n, 0.95), seed, pitch_mul=pm * (1.0 + 0.004 * c))
        crackle = boost_texture(n, t, c, r, loop=False) * np.minimum(1, t / 0.03) * np.exp(-t / 0.6)
        spool = np.sin(phase_of(900 * 2 ** (0.9 * np.clip(t / 0.6, 0, 1) ** 0.6)))
        spool = spool * np.minimum(1, t / 0.05) * np.exp(-np.maximum(t - 0.4, 0) / 0.45)
        x = g * 0.9 + crackle / (np.std(crackle) + 1e-9) * 0.4 * TEXTURE_GAIN[BOOST_TEXTURE] + spool * 0.14
        chans.append(x)
    whump = np.sin(phase_of(sweep(95, 36, n, 0.35))) * exp_env(n, 0.22, 0.002)
    burst = bp(noise(dur), 90, 900, 2) * exp_env(n, 0.06, 0.001)
    e = np.minimum(1.0, t / 0.008) * np.exp(-np.maximum(t - 0.6, 0) / 0.45) * np.clip((dur - t) / 0.3, 0, 1)
    st = np.stack(chans, 1) * e[:, None] + (whump * 0.35 + burst / np.std(burst) * 0.12)[:, None]
    st = soft(st, 1.6)
    return norm(reverb(st, 0.35, 0.14, 0.8), 0.93)


def charge():
    """Boost energy gained: a cockpit toggle switch, a firm 'clack' and the latch 'tick'
    right after, metal on metal, dry. No tone."""
    dur = 0.25
    n = int(round(dur * SR))
    t = t_axis(dur)
    def click(at, gain, modes, tau):
        k = int(at * SR)
        exc = np.zeros(n)
        burst = rng.standard_normal(int(0.0015 * SR)) * np.linspace(1, 0, int(0.0015 * SR))
        exc[k:k + len(burst)] = burst
        ring = sum(reson(exc, f, 28) * a for f, a in modes)
        crack = hp(exc, 3000)
        e = np.zeros(n)
        e[k:] = np.exp(-np.arange(n - k) / SR / tau)
        return (ring * e * 1.0 + crack * 0.6) * gain
    x = click(0.0, 1.0, [(2150, 1.0), (3480, 0.7), (5230, 0.45), (7900, 0.25)], 0.012)
    x += click(0.022, 0.55, [(2600, 1.0), (4100, 0.6), (6600, 0.35)], 0.008)
    body = np.sin(2 * np.pi * 230 * t) * exp_env(n, 0.012, 0.0005) * 0.25
    x = x / (np.max(np.abs(x)) + 1e-9) + body
    return norm(widen(lp(x, 12000), 0.25), 0.75)


def field_zap(pan, seed):
    """Brushing the edge field: the same hum as the standby field flaring up for a moment,
    a few short discharge crackles and a soft contact thud. No bounce, no sweep."""
    r = np.random.default_rng(seed)
    dur = 0.6
    n = int(round(dur * SR))
    t = t_axis(dur)
    flare = np.exp(-t / 0.12) * np.minimum(1.0, t / 0.004)
    det = 1.0 + 0.012 * np.exp(-t / 0.06) * np.sin(2 * np.pi * r.uniform(28, 40) * t)
    hum = (np.sin(phase_of(B2 * det)) * 0.6 + np.sign(np.sin(phase_of(B2 * 2 * det))) * 0.12
           + np.sin(phase_of(B2 * 3 * det)) * 0.25)
    hum = lp(hum, 2200)
    glass = (np.sin(2 * np.pi * FS5 * t) + 0.8 * np.sin(2 * np.pi * (FS5 + 1.0) * t) + 0.4 * np.sin(2 * np.pi * B5 * t + 1))
    crackle = np.zeros(n)
    for i in r.integers(0, int(0.18 * SR), 14):
        L = int(r.integers(60, 400))
        k = np.arange(min(L, n - i))
        crackle[i:i + len(k)] += r.standard_normal(len(k)) * np.exp(-k / (L / 4)) * r.uniform(0.3, 1)
    crackle = bp(crackle, 1800, 7000) * np.exp(-t / 0.15)
    thud = lp(r.standard_normal(n), 180, 2) * exp_env(n, 0.03, 0.001)
    x = hum * flare * 1.0 + glass * flare * 0.12 + crackle / (np.std(crackle) + 1e-9) * 0.18 + thud / np.std(thud) * 0.35
    x = soft(x, 1.3)
    return norm(reverb(pan2(x, pan), 0.25, 0.1, 0.5), 0.85)


def scrape(pan, seed):
    """Grinding along the field: spark showers, a metal squeal and the field's buzz."""
    r = np.random.default_rng(seed)
    dur = 0.38
    n = int(round(dur * SR))
    t = t_axis(dur)
    sparks = np.zeros(n)
    for i in r.integers(0, n - 300, 220):
        L = int(r.integers(20, 200))
        sparks[i:i + L] += r.standard_normal(L) * np.exp(-np.arange(L) / (L / 3)) * r.uniform(0.2, 1)
    sparks = hp(sparks, 3500)
    sq_f = r.uniform(2200, 3600) * (1 + 0.02 * np.sin(2 * np.pi * r.uniform(17, 31) * t))
    squeal = np.sin(phase_of(sq_f)) * (0.5 + 0.5 * lp(np.abs(r.standard_normal(n)), 40) * 3)
    buzz = np.sign(np.sin(2 * np.pi * B2 * t)) * 0.3 + np.sin(2 * np.pi * B2 * 2 * t) * 0.2
    grit = bp(r.standard_normal(n), 900, 2500)
    x = sparks / np.std(sparks) * 0.45 + squeal * 0.18 + buzz * 0.35 + grit / np.std(grit) * 0.3
    x *= env_adsr(n, 0.008, 0.05, 0.8, 0.15)
    return norm(pan2(x, pan), 0.8)


def _modal(exc, modes, taus):
    """Metal: noise excitation through narrow resonances with their own decay (real ringing,
    not clean sine partials)."""
    n = len(exc)
    out = np.zeros(n)
    t = np.arange(n) / SR
    for (f, a), tau in zip(modes, taus):
        out += reson(exc, f, 40) * a * np.exp(-t / tau)
    return out


def _impact_core(r, dur, weight=1.0):
    """The shared heart of a hard hit and of the crash: a heavy, dark slam (low noise, not a
    sine drop), the hull panels flexing (modal metal on a noise burst), a hard crack, the
    edge field shorting out in a burst of crackle, and grit."""
    n = int(round(dur * SR))
    t = t_axis(dur)
    slam = lp(r.standard_normal(n), 160, 4) * exp_env(n, 0.09 * weight, 0.001)
    slam = slam / (np.std(slam[: int(0.1 * SR)]) + 1e-9)
    knock = bp(r.standard_normal(n), 180, 900) * exp_env(n, 0.035 * weight, 0.0007)
    knock = knock / (np.std(knock[: int(0.05 * SR)]) + 1e-9)
    exc = r.standard_normal(n) * exp_env(n, 0.006, 0.0003)
    base = r.uniform(190, 240)
    metal = _modal(exc, [(base, 1.0), (base * 2.27, 0.8), (base * 3.91, 0.6), (base * 5.6, 0.45), (base * 8.3, 0.3), (base * 11.7, 0.2)],
                   [0.32, 0.25, 0.18, 0.13, 0.09, 0.06])
    metal = metal / (np.max(np.abs(metal)) + 1e-9)
    crack = hp(r.standard_normal(n), 2500) * exp_env(n, 0.012, 0.0004)
    short = np.zeros(n)
    for i in r.integers(0, int(0.25 * SR), 30):
        L = int(r.integers(40, 350))
        k = np.arange(min(L, n - i))
        short[i:i + len(k)] += r.standard_normal(len(k)) * np.exp(-k / (L / 4)) * r.uniform(0.2, 1)
    short = bp(short, 2000, 8000) * np.exp(-t / 0.2)
    grit = bp(r.standard_normal(n), 700, 3000) * exp_env(n, 0.07, 0.001)
    x = (slam * 0.9 + knock * 0.45 + metal * 0.5 + crack / np.std(crack[: int(0.02 * SR)]) * 0.18
         + short / (np.std(short) + 1e-9) * 0.1 + grit / np.std(grit[: int(0.05 * SR)]) * 0.15)
    return x


def hit(seed):
    """Hard hit: a heavy slam into the field, hull metal flexing, the field shorting out."""
    r = np.random.default_rng(seed)
    x = _impact_core(r, 1.0)
    x = soft(x * 0.9, 2.2)
    return norm(reverb(widen(x, 0.5), 0.35, 0.16, 0.9, 3500), 0.95)


def crash():
    """Wreck: the same slam as a hard hit, then the hull breaking up, a deep boom rolling
    out, debris raining down and the pod's field dying away."""
    r = np.random.default_rng(777)
    dur = 2.6
    n = int(round(dur * SR))
    t = t_axis(dur)
    core = np.zeros(n)
    c = _impact_core(r, 1.0, 1.3)
    core[: len(c)] = c
    boom = lp(r.standard_normal(n), 120, 4) * np.minimum(1, t / 0.03) * np.exp(-t / 0.7)
    boom = boom / (np.std(boom[: int(0.4 * SR)]) + 1e-9)
    tear = svf(r.standard_normal(n), sweep(3500, 250, n, 0.5), q=0.7, kind="low") * np.exp(-t / 0.6)
    debris = np.zeros(n)
    for i in r.integers(int(0.12 * SR), int(1.9 * SR), 90):
        L = int(r.integers(300, 2500))
        k = np.arange(min(L, n - i))
        g = np.exp(-(i / SR - 0.12) / 0.9) * r.uniform(0.2, 1)
        debris[i:i + len(k)] += reson(r.standard_normal(len(k)) * np.exp(-k / (L / 6)), r.uniform(900, 4500), 18) * g
    field_down = np.sin(phase_of(sweep(B2 * 2, B1 * 0.75, n, 0.5))) * np.exp(-t / 0.8) * (0.6 + 0.4 * (r.standard_normal(n) > 1.2))
    x = (core * 1.0 + boom * 0.7 + tear / np.std(tear) * 0.25 + debris / (np.std(debris) + 1e-9) * 0.12
         + lp(field_down, 1500) * 0.12)
    x = soft(x * 0.8, 2.2)
    return norm(reverb(widen(x, 0.8), 0.55, 0.26, 1.8, 3500), 0.95)


def land(hard, seed):
    """Touchdown: a short, scaled-down scrape of the repulsors on the deck (sparks, grit and a
    touch of field buzz) over a dull low thud. Hard landings scrape longer, louder and add
    the hull's metal flex."""
    r = np.random.default_rng(seed)
    dur = 0.5 if hard else 0.26
    n = int(round(dur * SR))
    t = t_axis(dur)
    sparks = np.zeros(n)
    for i in r.integers(0, int(n * 0.6), 120 if hard else 50):
        L = int(r.integers(20, 160))
        k = np.arange(min(L, n - i))
        sparks[i:i + len(k)] += r.standard_normal(len(k)) * np.exp(-k / (L / 3)) * r.uniform(0.2, 1)
    sparks = hp(sparks, 3500)
    grit = bp(r.standard_normal(n), 700, 2600)
    buzz = np.sign(np.sin(2 * np.pi * B2 * t)) * 0.3 + np.sin(2 * np.pi * B2 * 2 * t) * 0.2
    e = exp_env(n, 0.1 if hard else 0.05, 0.002)
    skid = (sparks / (np.std(sparks) + 1e-9) * 0.35 + grit / np.std(grit) * 0.4 + buzz * 0.2) * e
    thud = lp(r.standard_normal(n), 140 if hard else 180, 4) * exp_env(n, 0.07 if hard else 0.04, 0.001)
    thud = thud / (np.std(thud[: int(0.04 * SR)]) + 1e-9)
    x = skid * 0.8 + thud * (0.75 if hard else 0.5)
    if hard:
        exc = r.standard_normal(n) * exp_env(n, 0.005, 0.0003)
        base = r.uniform(230, 280)
        metal = _modal(exc, [(base, 1.0), (base * 2.3, 0.7), (base * 3.9, 0.5), (base * 5.7, 0.3)], [0.18, 0.13, 0.09, 0.06])
        x += metal / (np.max(np.abs(metal)) + 1e-9) * 0.3
    return norm(widen(soft(x, 1.6), 0.4), 0.85 if hard else 0.6)


def chime(notes, dur, vol=0.7, rev=0.3, decay=0.2):
    n = int(round(dur * SR))
    out = np.zeros(n)
    for f, at in notes:
        i = int(at * SR)
        m = n - i
        tt = np.arange(m) / SR
        tone = (np.sin(2 * np.pi * f * tt) + 0.35 * np.sin(2 * np.pi * f * 2.003 * tt)
                + 0.12 * np.sin(2 * np.pi * f * 3.99 * tt) + 0.05 * np.sin(2 * np.pi * f * 5.4 * tt))
        out[i:] += tone * exp_env(m, decay, 0.002)
    return norm(reverb(widen(out, 0.5), 0.5, rev, 1.0), vol)


def pass_by(pan_from, seed):
    """An opponent going by close: its engine dropping in pitch (Doppler) with a whoosh,
    crossing from one side to the other."""
    r = np.random.default_rng(seed)
    dur = 1.1
    n = int(round(dur * SR))
    t = t_axis(dur)
    tc = 0.38
    a = np.exp(-((t - tc) / 0.17) ** 2)
    dop = 1.0 + 0.09 * np.tanh((tc - t) * 9)
    f = engine_f0(0.9) * dop
    ph = phase_of(f)
    tone = sum(np.sin(h * ph + 0.5 * np.sin(0.5 * ph)) / h for h in range(1, 20))
    tone = lp(tone, 1600)
    whine = 0.0
    wh = svf(r.standard_normal(n), sweep(4200, 450, n, 1.0), q=1.3)
    x = (tone / np.std(tone) * 0.55 + whine + wh / np.std(wh) * 0.6) * a
    pan = pan_from * np.cos(np.clip((t - 0.1) / 0.6, 0, 1) * np.pi)
    return norm(pan2(x, pan), 0.85)


def flyby(side, size, seed):
    """Passing close to a tower, fin or landmark: a short air 'vwoom' that drops in pitch,
    deeper and longer for big structures. size 0 small .. 1 large."""
    r = np.random.default_rng(seed)
    w = 0.07 + 0.09 * size
    dur = 0.12 + 6 * w
    n = int(round(dur * SR))
    t = t_axis(dur)
    c = 0.05 + 2.2 * w
    a = np.exp(-((t - c) / w) ** 2) * (t < c) + np.exp(-((t - c) / (w * 1.8)) ** 2) * (t >= c)
    hi = 3800 - 1800 * size
    wh = svf(r.standard_normal(n), hi * (0.35 + 0.65 / (1 + np.exp((t - c) / (w * 0.5)))), q=1.6 + size)
    body = svf(r.standard_normal(n), sweep(260, 110, n, 1.0), q=2.0, kind="low") * size
    x = (wh / np.std(wh) + body / (np.std(body) + 1e-9) * 0.6 * size) * a
    pan = side * (0.75 - 0.3 * np.clip((t - c) / (3 * w), 0, 1))
    return norm(pan2(x, pan), 0.8)


def _ui_click(dur, body_f, body_tau, click_hp, click_tau, gain_body=0.6):
    n = int(round(dur * SR))
    t = t_axis(dur)
    click = hp(noise(dur), click_hp) * exp_env(n, click_tau, 0.0002)
    # A damped knock, not a tone: low-passed noise with a hint of pitch.
    knock = lp(noise(dur), body_f * 1.5, 4) * exp_env(n, body_tau, 0.0008)
    knock = knock / (np.max(np.abs(knock)) + 1e-9)
    body = np.sin(2 * np.pi * body_f * t) * exp_env(n, body_tau * 0.5, 0.0008)
    return click / (np.max(np.abs(click)) + 1e-9) * 0.5 + (knock * 0.7 + body * 0.3) * gain_body


def ui_move():
    """Menu move: a short, dry instrument-panel tick. No pitch, no sweetening."""
    x = _ui_click(0.08, 520, 0.012, 2500, 0.0025, 0.35)
    return norm(widen(lp(x, 9000), 0.2), 0.45)


def ui_select():
    """Menu select: a firm, damped two-stage 'clunk-click', like seating a switch: a low body,
    then the latch."""
    dur = 0.22
    n = int(round(dur * SR))
    a = _ui_click(dur, 180, 0.016, 1800, 0.004, 0.8)
    b = np.zeros(n)
    k = int(0.03 * SR)
    b[k:] = _ui_click(dur, 900, 0.006, 3500, 0.0018, 0.2)[: n - k] * 0.6
    return norm(widen(lp(a + b, 8000), 0.3), 0.6)


def ui_back():
    """Menu back: the select's counterpart, lower and softer, the latch first, then the body."""
    dur = 0.2
    n = int(round(dur * SR))
    a = _ui_click(dur, 700, 0.005, 3000, 0.0015, 0.15) * 0.5
    b = np.zeros(n)
    k = int(0.025 * SR)
    b[k:] = _ui_click(dur, 140, 0.015, 1500, 0.003, 0.7)[: n - k]
    return norm(widen(lp(a + b, 6000), 0.3), 0.5)


# ---------------------------------------------------------------------------- main

if __name__ == "__main__":
    import sys
    ONLY = None
    for arg in sys.argv[1:]:
        if arg.startswith("--only="):
            ONLY = set(arg[7:].split(","))
    def want(*names):
        return ONLY is None or any(nm in ONLY for nm in names)
    if want("engine"):
        layers = {"loop": LOOP, "octaves": ENGINE_OCT, "knee": ENGINE_KNEE, "octaves_hi": ENGINE_OCT_HI,
                  "base": B1, "v": [], "f0": []}
        for i, v in enumerate(ENGINE_V):
            x, f0 = engine_layer(v)
            write("engine_v%d" % i, x)
            layers["v"].append(v)
            layers["f0"].append(round(f0, 4))
        x, f0 = engine_strain()
        write("engine_strain", x)
        layers["strain_f0"] = round(f0, 4)
        x, f0 = rival_engine()
        write("rival_engine", x)
        layers["rival_f0"] = round(f0, 4)
        with open(os.path.join(OUT, "engine_layers.json"), "w") as fh:
            json.dump(layers, fh, indent=1)
    if want("loops"):
        write("roar_loop", roar_loop())
        write("wind_loop", wind_loop())
        write("air_loop", air_loop())
        write("brake_loop", brake_loop())
        write("brake_on", brake_on())
        write("field_hum_l", field_hum(-0.85))
        write("field_hum_r", field_hum(0.85))
    if want("beep"):
        write("beep", beep())
    if want("launch"):
        write("launch", launch())
    if want("boost"):
        b = boost()
        write("boost", b)
        write("pad", b)          # the boost pad uses the boost sound
    if want("charge"):
        write("charge", charge())
    if want("zap"):
        for k in range(2):
            write("field_zap_l_%d" % (k + 1), field_zap(-0.8, 10 + k))
            write("field_zap_r_%d" % (k + 1), field_zap(0.8, 20 + k))
    if want("scrape"):
        for k in range(3):
            write("scrape_l_%d" % (k + 1), scrape(-0.8, 30 + k))
            write("scrape_r_%d" % (k + 1), scrape(0.8, 40 + k))
    if want("hit"):
        for k in range(3):
            write("hit_%d" % (k + 1), hit(50 + k))
    if want("land"):
        for k in range(3):
            write("land_%d" % (k + 1), land(False, 60 + k))
        for k in range(2):
            write("land_hard_%d" % (k + 1), land(True, 70 + k))
    if want("pass"):
        for k in range(2):
            write("pass_l_%d" % (k + 1), pass_by(-0.9, 80 + k))
            write("pass_r_%d" % (k + 1), pass_by(0.9, 90 + k))
    if want("flyby"):
        for k, size in enumerate([0.0, 0.5, 1.0]):
            write("flyby_l_%d" % (k + 1), flyby(-1.0, size, 100 + k))
            write("flyby_r_%d" % (k + 1), flyby(1.0, size, 110 + k))
    if want("crash"):
        write("crash", crash())
    if want("ui"):
        write("ui_move", ui_move())
        write("ui_select", ui_select())
        write("ui_back", ui_back())
