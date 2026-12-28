"""Render the v0.17 blade hit as a single mono cue."""
import numpy as np

from render_audio import OUT, SR, TAU, axis, band, ramp, write


def slash():
    rng = np.random.default_rng(17025)
    t = axis(.198)

    # The blade passes the listener at contact, then the air rush drops in pitch.
    source = axis(.250)
    air = band(rng, len(source), 540, 240)
    air += .48 * band(rng, len(source), 1320, 450)
    travel = t + .050 * (1 - np.exp(-t / .032))
    sweep = np.interp(travel, source, air)
    y = .38 * sweep * ramp(t / .010) * np.exp(-t / .043)

    # Immediate cut, a brief rasp and the weight of the blow underneath.
    edge = .49 * band(rng, len(t), 3900, 1200) + .21 * band(rng, len(t), 6850, 1500)
    y += edge * np.exp(-t / .010)
    phase = TAU * (138 * t + 2.2 * (1 - np.exp(-t / .009)))
    y += .80 * np.sin(phase) * np.exp(-t / .023)
    y += .24 * band(rng, len(t), 350, 130) * np.exp(-t / .018)

    # Short inharmonic steel resonances linger just beyond the rushing air.
    steel = np.zeros_like(t)
    for hz, level, decay in [(1120, .16, .047), (1847, .13, .058),
                             (2931, .09, .031), (4812, .07, .021)]:
        steel += level * np.sin(TAU * hz * t) * np.exp(-t / decay)
    y = np.tanh(1.75 * y) + steel * ramp(t / .001)
    f = np.fft.rfftfreq(len(t), 1 / SR)
    y = np.fft.irfft(np.fft.rfft(y) * ramp((f - 45) / 60) * ramp((14000 - f) / 6000))
    window = ramp(t / .0003) * ramp((t[-1] - t) / .038)
    return ((y - np.average(y, weights=window)) * window)[:, None]


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    mix = slash()
    rms = np.sqrt(np.mean(mix**2))
    peak = np.max(np.abs(mix))
    target = -2.55 + 20 * np.log10(rms / peak)
    write("slash.wav", mix, target)
    print(f"{len(mix)} frames, RMS {target:.2f} dBFS")
