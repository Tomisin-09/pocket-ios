#!/usr/bin/env python3
"""Write stand-in recordings with known right answers for the audition path (ADR 0327).

Real recordings can't test the audition screen's measurements, because nobody knows their true
answer. These can: each is built to a number, so if the screen doesn't read that number back, the
screen is wrong. They're named as the recording brief names files, so they also exercise the name
reading, the grouping and the layers.

The AAC and Apple Lossless copies are made with `afconvert`, the converter a shipped sound would go
through, so the AAC one answers the question the backlog left open: does a converted hit still land
on the beat once the app decodes it?

Usage:
    scripts/make-audition-standins.py [output-folder]     (default: build/audition-standins)

Then AirDrop the folder's files to the phone and add them in Settings > Developer > Audition
recordings, or copy them into a simulator's app container (see ADR 0327's verification).

Standard library only, plus /usr/bin/afconvert (macOS).
"""

import math
import os
import random
import struct
import subprocess
import sys
import wave

RATE = 44_100


def decibels(value):
    return 10 ** (value / 20)


def write_wav(path, samples, rate=RATE, channels=1, bits=16):
    """Mono float samples in [-1, 1], written to every channel at `bits`."""
    scale = (1 << (bits - 1)) - 1
    frames = bytearray()
    for sample in samples:
        value = int(round(max(-1.0, min(1.0, sample)) * scale))
        packed = value.to_bytes(bits // 8, "little", signed=True)
        frames += packed * channels
    with wave.open(path, "wb") as out:
        out.setnchannels(channels)
        out.setsampwidth(bits // 8)
        out.setframerate(rate)
        out.writeframes(bytes(frames))


def fade_out(samples, rate=RATE, seconds=0.1):
    count = min(len(samples), int(seconds * rate))
    for index in range(count):
        samples[len(samples) - count + index] *= 1 - (index + 1) / count
    return samples


def kick(peak, rate=RATE, seconds=0.5):
    """A sine falling from 120 to 50 Hz, starting at full level on its first sample."""
    out, phase = [], math.pi / 2
    for index in range(int(seconds * rate)):
        time = index / rate
        frequency = 50 + 70 * math.exp(-time / 0.04)
        phase += 2 * math.pi * frequency / rate
        out.append(peak * math.sin(phase) * math.exp(-time / 0.12))
    return fade_out(out, rate)


def noise_hit(peak, decay, seconds, seed, tone=0.0, rate=RATE):
    """Noise (plus an optional 180 Hz body) decaying from full level on its first sample."""
    rng = random.Random(seed)
    out = []
    for index in range(int(seconds * rate)):
        time = index / rate
        value = rng.uniform(-1, 1) * (1 - tone) + tone * math.cos(2 * math.pi * 180 * time)
        out.append(value * math.exp(-time / decay))
    out[0] = 1.0
    top = max(abs(value) for value in out)
    return fade_out([peak * value / top for value in out], rate)


def plucked(frequency, peak, seconds, rate=RATE):
    """Six partials decaying like a plucked string."""
    out = []
    for index in range(int(seconds * rate)):
        time = index / rate
        out.append(sum(math.sin(2 * math.pi * frequency * partial * time) / partial
                       * math.exp(-time * (1.5 + partial)) for partial in range(1, 7)))
    top = max(abs(value) for value in out)
    return [peak * value / top for value in out]


def afconvert(source, target, *arguments):
    subprocess.run(["/usr/bin/afconvert", *arguments, source, target], check=True)


def main():
    folder = sys.argv[1] if len(sys.argv) > 1 else os.path.join("build", "audition-standins")
    os.makedirs(folder, exist_ok=True)
    path = lambda name: os.path.join(folder, name)
    expected = []

    for layer, level in (("s", -18), ("m", -6), ("h", -1)):
        write_wav(path(f"kick_{layer}_1.wav"), kick(decibels(level)))
        expected.append((f"kick_{layer}_1.wav", f"starts 0.0 ms, peak {level:.1f} dB"))

    late = [0.0] * int(0.05 * RATE) + noise_hit(decibels(-6), 0.08, 0.4, seed=1, tone=0.5)
    write_wav(path("snare_m_1.wav"), late)
    expected.append(("snare_m_1.wav", "starts 50.0 ms after the beat (flagged)"))

    clipped = [max(-1.0, min(1.0, 2 * value)) for value in noise_hit(1.0, 0.08, 0.4, seed=2, tone=0.5)]
    write_wav(path("snare_h_1.wav"), fade_out(clipped))
    expected.append(("snare_h_1.wav", "clipped (flagged)"))

    hat = noise_hit(decibels(-6), 0.03, 0.25, seed=3)
    write_wav(path("hat_closed_m_1.wav"), hat)
    expected.append(("hat_closed_m_1.wav", "starts 0.0 ms"))
    afconvert(path("hat_closed_m_1.wav"), path("hat_closed_m_1.m4a"), "-f", "m4af", "-d", "aac", "-b", "128000")
    expected.append(("hat_closed_m_1.m4a", "AAC by afconvert: starts within 5 ms if decoding drops "
                                           "the encoder's priming, about 48 ms (2 112 priming frames) if it doesn't"))
    afconvert(path("hat_closed_m_1.wav"), path("hat_closed_m_1.caf"), "-f", "caff", "-d", "alac")
    expected.append(("hat_closed_m_1.caf", "Apple Lossless: starts 0.0 ms"))

    write_wav(path("g3_m.wav"), plucked(196.00, decibels(-6), 3.0))
    expected.append(("g3_m.wav", "196.0 Hz, 0 cents from G3, rings about 2.6 s"))

    sharp = 329.63 * 2 ** (15 / 1200)
    write_wav(path("e4_h.wav"), plucked(sharp, decibels(-3), 1.0))
    expected.append(("e4_h.wav", "+15 cents (flagged), ends while still sounding (flagged)"))

    crash = noise_hit(decibels(-6), 0.6, 2.5, seed=4, rate=48_000)
    write_wav(path("crash_m_1.wav"), crash, rate=48_000, channels=2, bits=24)
    expected.append(("crash_m_1.wav", "48 kHz, 24-bit, stereo (flagged); still starts 0.0 ms, lasts 2.50 s"))

    write_wav(path("Kick M 2.wav"), kick(decibels(-6)))
    expected.append(("Kick M 2.wav", "not a name the brief uses (flagged)"))

    width = max(len(name) for name, _ in expected)
    print(f"Wrote {len(expected)} stand-ins to {folder}. What the audition should read:")
    for name, reading in expected:
        print(f"  {name.ljust(width)}  {reading}")


if __name__ == "__main__":
    main()
