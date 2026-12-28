"""Render the v0.1 score and footstep from scratch with Python and NumPy."""
from pathlib import Path
import math
import wave

import numpy as np


OUT = Path(__file__).resolve().parents[3] / "game" / "audio"
SR = 48000
TAU = math.tau
BARS = 16
N = round(SR * BARS * 4 * 60 / 72)
PITCH = dict(G=7, A=9, B=11, D=2, E=4)


def hz(note):
    midi = 12 * (int(note[1]) + 1) + PITCH[note[0]]
    return 440 * 2 ** ((midi - 69) / 12)


def at(beat):
    # Small shared tempo changes. Both time and tempo join across the bar line.
    return beat * 60 / 72 + .068 * math.sin(TAU * beat / 16) - .038 * math.sin(TAU * beat / 8)


def axis(duration):
    return np.arange(round(duration * SR)) / SR


def ramp(x):
    return .5 - .5 * np.cos(np.pi * np.clip(x, 0, 1))


def band(rng, size, center, width):
    """Unit RMS, smoothly band-limited turbulence or impact component."""
    f = np.fft.rfftfreq(size, 1 / SR)
    spec = np.fft.rfft(rng.standard_normal(size))
    y = np.fft.irfft(spec * np.exp(-.5 * ((f - center) / width) ** 2), n=size)
    return y / np.std(y)


def add(bus, start, sound):
    # Fold every release back onto the head of the piece, including late pickups.
    i = round(start * SR) % N
    n = min(len(sound), N - i)
    bus[i:i+n] += sound[:n]
    bus[:len(sound)-n] += sound[n:]


# 湖畔行 · G 宫。每行一小节，拍位从零开始。末列是力度百分比。
# 低弦勾挑、留空，再用高音区接笛声。~ 为按弦上滑，* 为泛音。
STRINGS = [
    "0 G2 88   .49 D3 59   .96 G3 58   1.06 B3 64   1.52 D4 77   2.48 B4 81   2.94 A4 53   3.55 G4 69",
    "0 E3 77   .56 B3 58   1.21 D4~ 70   2.04 G4 68   2.78 E4 51   3.06 B3 49",
    "0 G2 79   .67 D3 60   1.4 B3 47   2.6 G3 47   3.52 D4 51",
    "0 D3 77   .48 A3 54   1.04 E4 49   2.47 B3 43   3.05 A3 57   3.61 D4 53",
    "0 E3 77   .52 B3 52   1.54 G4 48   2.62 E4 47   3.48 B3 57",
    "0 B2 70   .84 G3 47   1.02 D4 58   2.18 G4* 64   3.04 B3 54",
    "0 A2 76   .47 E3 55   1.01 A3 51   1.52 B3 57   2.47 E4 72   3.23 D4 56   3.54 B3 52",
    "0 D3 79   .46 A3 57   .97 D4 59   1.18 E4~ 69   2.06 A4 76   2.74 G4 49   3.08 D4 59",
    "0 E3 82   .49 B3 62   1.27 G4 51   2.02 B3 48   3.46 E4 57",
    "0 G2 82   .42 D3 55   .84 G3 45   1.04 B3 51   2.52 D4 53   3.08 G4* 54",
    "0 A2 76   .62 E3 53   1.52 B3 52   2.44 A3 51   3.12 E4 56   3.55 G4 46",
    "0 D3 79   .51 A3 52   1.04 D4 56   2.27 A4 74   2.78 B4 61   3.06 D5 69   3.59 B4 51",
    "0 E3 75   .62 B3 54   1.06 G4 67   1.72 E4 55   2.55 B3 50   3.43 G3 43",
    "0 B2 73   .54 D3 51   1.03 G3 48   1.62 D4 56   2.71 B3 45",
    "0 A2 72   .56 E3 52   1.04 A3 57   2.02 D3 74   2.46 A3 49   3.23 E4 54",
    "0 G2 76   .72 D3 47   1.44 G3 44   1.57 B3 48   2.54 D4* 59   3.47 D3 38",
]

# Each breath is a linked phrase. Durations are in beats, including the release.
FLUTE = [
    (7.46, "D4 .54 60   G4 1.47 86   A4 .49 75   B4 1.29 88   A4 .73 69   G4 .62 68   E4 1.78 64"),
    (15.49, "E4 .51 58   G4 1.03 79   B4 1.33 89   A4 .18 70   B4 .49 81   D5 1.72 84   B4 .77 69   A4 1.48 62"),
    (23.4, "B4 .55 63   A4 1.03 76   G4 .56 67   E4 .48 62   D4 1.32 64"),
    (31.44, "G4 .56 68   B4 1.47 89   D5 .52 83   E5 1.75 80   D5 1.22 76   B4 .56 73   A4 .52 63   G4 1.21 69"),
    (39.55, "E4 .49 59   A4 1.44 85   B4 .51 73   D5 1.08 81   B4 .61 66   A4 1.98 72"),
    (50.41, "D4 .58 62   E4 1.04 67   G4 1.36 79   A4 .17 70   G4 .49 78   D4 1.43 61"),
    (55.51, "E4 .49 56   A4 1.45 78   B4 .54 66   A4 1.01 70   D4 .96 53   G4 2.56 71"),
]

BED = [
    "G2 D3 B3", "E3 B3 G3", "G2 D3 G3", "D3 A3 E4",
    "E3 B3 G3", "B2 D3 G3", "A2 E3 B3", "D3 A3 E4",
    "E3 G3 B3", "G2 D3 B3", "A2 E3 A3", "D3 A3 D4",
    "E3 B3 G3", "B2 D3 G3", "D3 A3 E4", "G2 D3 G3",
]


def triples(score):
    words = score.split()
    assert len(words) % 3 == 0
    for i in range(0, len(words), 3):
        yield words[i], words[i+1], int(words[i+2]) / 100


def pluck(rng, note, power):
    f = hz(note)
    t = axis(4.8 if f < 200 else 3.9)
    # Short bright attack followed by a warmer, slowly beating soundboard decay.
    cents = rng.uniform(-2.5, 2.5) + 6 * np.exp(-42 * t)
    if note.endswith("~"):
        cents -= 126 * (1 - ramp((t - .035) / .19))
    cents += 3.6 * ramp((t - .27) / .36) * np.sin(TAU * 4.65 * t) * np.exp(-.81*t)
    phase = TAU * f / SR * np.cumsum(2 ** (cents / 1200))
    pos = rng.uniform(.155, .24)
    y = np.zeros_like(t)
    for k in range(1, 14):
        amp = math.sin(math.pi * k * pos) / (math.sin(math.pi * pos) * k ** 1.54)
        if note.endswith("*"):
            amp *= .21 if k % 2 else 1.32
        amp *= math.exp(-(f * k / 4800)**2) * power ** (.075 * (k-1))
        amp *= 1 + .43 * math.exp(-((k*f-2250)/1150)**2)
        p = k * phase * math.sqrt(1 + .000055 * (k*k-1)) + rng.uniform(-.15, .15)
        rate = (f / 240) ** .23 * (.97 + .36 * k)
        shape = .65 * np.exp(-rate * 2.1 * t) + .35 * np.exp(-rate * .64 * t)
        partial = np.sin(p)
        if k <= 3:
            partial = .81 * partial + .19 * np.sin(p * 1.0017 + .55)
        y += amp * shape * partial
    pick = axis(.065)
    y[:len(pick)] += .055 * band(rng, len(pick), 1450, 720) * np.exp(-pick*91)
    return power * y * ramp(t/.0038) * ramp((t[-1]-t)/.18)


def breath(rng, start, score):
    notes = list(triples(score))
    times = np.array([at(start+b) - at(start) for b in
                      np.cumsum([0.] + [float(d) for _, d, _ in notes])])
    t = axis(times[-1])
    pitch = np.zeros_like(t)
    level = np.zeros_like(t)
    for j, (note, _, strength) in enumerate(notes):
        a, b = np.searchsorted(t, times[j:j+2])
        age = t[a:b] - times[j]
        level[a:b] = strength * (.91 + .09 * np.sin(np.pi*age / (times[j+1]-times[j])))
        pitch[a:b] = 1200 * math.log2(hz(note)) + rng.uniform(-3, 3)
        pitch[a:b] += ramp((age-.11)/.48) * 12 * np.sin(TAU * rng.uniform(4.6, 5.23) * age)
    # Finger transitions, soft rearticulation and a slight downward breath release.
    for point in times[1:-1]:
        a, b = np.searchsorted(t, [point-.031, point+.042])
        w = ramp((t[a:b]-t[a]) / (t[b]-t[a]))
        pitch[a:b] = pitch[a]*(1-w) + pitch[b]*w
        level[a:b] = (level[a]*(1-w) + level[b]*w) * (1 - .21*np.sin(np.pi*w))
    left = t[-1] - t
    pitch -= 38 * np.exp(-t*13) + 31 * np.exp(-left*10)
    pitch += 3 * np.sin(11.3*t) + 1.7*np.sin(21.7*t)
    env = level * ramp(t/.135) * ramp(left/.35) * (1+.034*np.sin(30*t))
    phase = TAU / SR * np.cumsum(2 ** (pitch / 1200))
    tone = np.sin(phase) + .24*env*np.sin(2*phase+.32) + .22*env**2*np.sin(3*phase+.82)
    tone += env**2 * (.068*np.sin(4*phase+.7) + .04*np.sin(5*phase+.5))
    air = .026*band(rng, len(t), 1040, 520) + .009*band(rng, len(t), 2400, 690)
    return .59 * env * (tone + air)


def cushion(rng, bar, chord, bus):
    start = at(4*bar) - .86
    t = axis(at(4*bar+4)-start+.86)
    for j, note in enumerate(chord.split()):
        phase = TAU * hz(note) * t
        for side in (0, 1):
            p = phase * (1 + (side-.5)*.0029) + rng.uniform(0, TAU)
            p += .27 * np.sin(rng.uniform(2, 4)*t)
            sound = np.sin(p) + .19*np.sin(2*p) + .072*np.sin(3*p)
            env = ramp(t/1.72) * ramp((t[-1]-t)/1.72)
            add(bus[:, side], start, (.115-.021*j)*sound*env)


def room(rng, dry):
    # Circular convolution gives the first notes the exact tail of the last bar.
    t = axis(2.7)
    impulse = np.zeros_like(t)
    for width, decay in [(1, .29), (5, .44), (14, .58)]:
        taps = np.convolve(rng.standard_normal(len(t)), np.ones(width)/width, "same")
        impulse += taps * np.exp(-t/decay)
    impulse *= ramp((t-.029)/.044) * ramp((t[-1]-t)/.3)
    impulse *= .27 / np.linalg.norm(impulse)
    for delay, gain in [(.023, .097), (.047, -.071), (.086, .057), (.128, .044)]:
        impulse[round(SR * delay * rng.uniform(.9, 1.1))] += gain
    return np.fft.irfft(np.fft.rfft(dry) * np.fft.rfft(impulse, n=N), n=N)


def field():
    rng = np.random.default_rng(20261223)
    strings, flute = np.zeros((2, N))
    mix = np.zeros((N, 2))
    for bar, phrase in enumerate(STRINGS):
        for beat, note, power in triples(phrase):
            onset = at(bar*4+float(beat)) + rng.uniform(-.016, .016) + .035
            add(strings, onset, pluck(rng, note, power))
        cushion(rng, bar, BED[bar], mix)
    for beat, phrase in FLUTE:
        add(flute, at(beat), breath(rng, beat, phrase))
    for side, (s, f) in enumerate(((1., .78), (.72, 1.))):
        mix[:, side] += s*strings + f*flute + room(rng, .88*strings+flute)
    # Choose a quiet crossing for initial playback, preserving the full period.
    mix -= mix.mean(axis=0)
    edges = np.arange(-864, 865)
    cost = np.maximum(abs(mix[edges]), abs(mix[edges-1])).max(axis=1)
    return np.roll(mix, -edges[np.argmin(cost)], axis=0)


def step():
    rng = np.random.default_rng(322)
    t = axis(.168)
    # Damped ground contact, followed by a smaller toe compression.
    y = np.zeros_like(t)
    for delay, strength, center in [(.009, 1., 160), (.052, .42, 237)]:
        age = np.maximum(0, t-delay)
        env = ramp(age/.009) * np.exp(-age/.024)
        body = .46 * np.sin(TAU * (101*age + 1.51*(1-np.exp(-48*age))))
        body += .32*band(rng, len(t), center, 76) + .15*band(rng, len(t), 403, 152)
        y += strength*env*body
    # Very short, staggered blade contacts. No continuous noise bed.
    for i in range(28):
        age = np.maximum(0, t-rng.triangular(0, .029, .111))
        env = ramp(age/.003) * np.exp(-age/rng.uniform(.005, .014))
        y += rng.uniform(.012, .047)*env*band(rng, len(t), rng.uniform(750, 2820), 520)
    # Suppress sub-bass, then remove residual DC inside the envelope. The
    # two endpoints must stay at zero when the one-shot player starts/stops.
    f = np.fft.rfftfreq(len(t), 1/SR)
    y = np.fft.irfft(np.fft.rfft(y) * ramp((f-35)/60))
    window = ramp(t/.008) * ramp((t[-1]-t)/.034)
    return ((y - np.average(y, weights=window)) * window)[:, None]


def write(name, mix, rms_db):
    scale = min(10**(rms_db/20)/np.sqrt(np.mean(mix**2)), .84/np.max(np.abs(mix)))
    pcm = np.rint(32767 * mix * scale).astype("<i2")
    with wave.open(str(OUT / name), "wb") as wav:
        wav.setparams((pcm.shape[1], 2, SR, len(pcm), "NONE", ""))
        wav.writeframes(pcm.tobytes())


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    write("field.wav", field(), -23)
    write("step.wav", step(), -22.5)
