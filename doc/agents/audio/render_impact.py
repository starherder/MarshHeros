"""Render the v0.161 heavy collision without rebuilding the score or steps."""
import numpy as np

from render_audio import OUT, SR, TAU, axis, band, ramp, write


def impact():
    rng = np.random.default_rng(16024)
    t = axis(.156)

    # Abrupt contact and a short, dry knock that survives small speakers.
    snap = .50 * band(rng, len(t), 1860, 850) + .24 * band(rng, len(t), 3740, 1150)
    y = snap * ramp(t / .0002) * np.exp(-t / .006)
    for hz, level, decay in [(368, .50, .016), (635, .32, .009), (1096, .23, .005)]:
        y += level * np.sin(TAU * hz * t) * np.exp(-t / decay)

    # Drop quickly from 226 to 76 Hz, keeping the thump inside the hit stop.
    phase = TAU * (76 * t + 1.2 * (1 - np.exp(-t / .008)))
    body = 1.15 * np.sin(phase) + .32 * band(rng, len(t), 173, 68)
    body += .23 * np.sin(2 * phase) * np.exp(-t / .022)
    y += body * ramp(t / .001) * np.exp(-t / .035)

    # Cloth settling against the body, with no distinct second hit.
    age = np.maximum(0, t - .008)
    rub = .15 * band(rng, len(t), 570, 260) + .065 * band(rng, len(t), 1520, 490)
    y += rub * ramp(age / .006) * np.exp(-age / .021)

    # Keep some attack outside the body saturation so the crack cuts through.
    y = np.tanh(1.85 * y) + .24 * np.tanh(2 * snap) * np.exp(-t / .004)
    f = np.fft.rfftfreq(len(t), 1 / SR)
    y = np.fft.irfft(np.fft.rfft(y) * ramp((f - 24) / 40))
    window = ramp(t / .0002) * ramp((t[-1] - t) / .042)
    y = (y - np.average(y, weights=window)) * window
    return y[:, None]


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    mix = impact()
    rms = np.sqrt(np.mean(mix**2))
    peak = np.max(np.abs(mix))
    target = min(-12.5, -2 + 20 * np.log10(rms / peak))
    write("impact.wav", mix, target)
    print(f"{len(mix)} frames, RMS {target:.2f} dBFS, peak {target + 20*np.log10(peak/rms):.2f} dBFS")
