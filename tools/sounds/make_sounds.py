#!/usr/bin/env python3
"""Synthesizes the sounds of the terminal into audio/sfx (needs numpy).
Usage: python3 tools/sounds/make_sounds.py
Everything is made from scratch here, so the sounds carry no foreign licence."""
import pathlib
import wave

import numpy as np

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parents[2] / "audio" / "sfx"
rng = np.random.default_rng(112)


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def noise(seconds):
    return rng.uniform(-1, 1, int(RATE * seconds))


def square(freq, seconds):
    return np.sign(np.sin(2 * np.pi * freq * time(seconds)))


def fade(signal, decay):
    return signal * np.exp(-np.arange(len(signal)) / RATE / decay)


def low(signal, cutoff):
    """One-pole low-pass filter."""
    k = 1 - np.exp(-2 * np.pi * cutoff / RATE)
    out, y = np.empty_like(signal), 0.0
    for i, x in enumerate(signal):
        y += k * (x - y)
        out[i] = y
    return out


def mix(seconds, *parts):
    """parts: (start in seconds, signal)."""
    out = np.zeros(int(RATE * seconds))
    for start, signal in parts:
        i = int(start * RATE)
        n = min(len(signal), len(out) - i)
        out[i:i + n] += signal[:n]
    return out


def save(name, signal, peak):
    if name != "hum":
        edge = min(len(signal) // 4, 60)
        signal[:edge // 4] *= np.linspace(0, 1, edge // 4)
        signal[-edge:] *= np.linspace(1, 0, edge)
    signal = signal / np.abs(signal).max() * peak
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((signal * 32767).astype("<i2").tobytes())


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # A heavy office keyboard: the key goes down, then comes back lighter.
    body = fade(np.sin(2 * np.pi * 190 * time(.06)), .012)
    save("key_down", mix(.07, (0, fade(low(noise(.05), 3800), .006)), (.004, body * .5)), .6)
    save("key_up", fade(low(noise(.04), 5200), .005), .3)
    # A window opens: a run of ticks upwards, one for every jump of the frame.
    save("open", mix(.24, *[(i * .024, fade(square(300 + 70 * i, .02), .008)) for i in range(8)]), .28)
    save("close", mix(.24, *[(i * .024, fade(square(790 - 70 * i, .02), .008)) for i in range(8)]), .24)
    # A letter on the screen, a province picked on the map.
    save("type", fade(square(1250, .014), .005), .16)
    save("select", mix(.12, (0, fade(square(520, .05), .02)), (.045, fade(square(780, .07), .025))), .26)
    # A word laid into a field of the decree.
    save("place", mix(.1, (0, fade(low(noise(.06), 1500), .01)), (0, fade(np.sin(2 * np.pi * 260 * time(.08)), .02) * .6)), .5)
    # A seal comes down on the desk.
    thump = fade(np.sin(2 * np.pi * (95 * time(.3) - 90 * time(.3) ** 2)), .05)
    save("stamp", mix(.32, (0, thump), (0, fade(low(noise(.1), 900), .02) * 1.2)), .85)
    # A sheet of paper is folded over.
    n = int(RATE * .3)
    rustle = noise(.3) - low(noise(.3), 1800) * .6
    bumps = np.interp(np.arange(n), np.linspace(0, n, 22), rng.uniform(.15, 1, 22))
    save("paper", low(rustle, 6500)[:n] * bumps * np.sin(np.pi * np.linspace(0, 1, n)) ** .7, .4)
    # A dot-matrix printer puts out three lines.
    parts = []
    for line, length in enumerate([.34, .26, .38]):
        t = time(length)
        pins = low(noise(length), 5000) * (np.sin(2 * np.pi * 118 * t) > .1)
        letters = np.repeat(rng.uniform(.25, 1, int(length * 42) + 1), RATE // 42)[:len(t)]
        parts.append((line * .44, pins * letters + square(590, length) * .08 * letters))
        parts.append((line * .44 + length + .01, fade(low(noise(.05), 1300), .012) * 1.5))
    save("printer", mix(1.4, *parts), .42)
    # The machine wakes up: the single beep of the self-test.
    save("beep", mix(.2, (0, square(1000, .17))), .2)
    # The tube and the fan, a seamless loop: whole periods and crossfaded noise.
    t = time(4)
    tone = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(50, .6), (100, 1), (150, .25), (200, .3), (300, .1)])
    air = low(noise(5), 420)
    n, tail = len(t), RATE
    ramp = np.linspace(0, 1, tail)
    loop = air[:n].copy()
    loop[:tail] = air[:tail] * np.sqrt(ramp) + air[n:n + tail] * np.sqrt(1 - ramp)
    save("hum", tone + loop * 5, .3)
    save("turn", morning(), .6)
    # The window hangs: the same scrap of sound over and over, at wrong speeds.
    parts, at = [], 0.0
    while at < .95:
        length = rng.choice([.03, .05, .09])
        scrap = square(rng.choice([95, 140, 410, 1250]), length) * .5 + low(noise(length), rng.uniform(600, 5000))
        for _ in range(rng.integers(1, 4)):
            parts.append((at, np.round(scrap * 4) / 4 * rng.uniform(.4, 1)))
            at += length + rng.choice([0, 0, .03])
    save("glitch", mix(1.1, *[p for p in parts if p[0] < 1.0]), .4)
    # The decrees at work: a beam, what it hits, a coin, marching boots.
    t = time(.16)
    save("laser", fade(np.sign(np.sin(2 * np.pi * (1900 * t - 5200 * t ** 2))) * .5, .06), .2)
    save("boom", mix(.4, (0, fade(low(noise(.4), 700), .09) * 2), (0, fade(np.sin(2 * np.pi * (80 * time(.3) - 70 * time(.3) ** 2)), .08))), .55)
    save("coin", mix(.22, (0, fade(square(1320, .06), .03)), (.05, fade(square(1980, .16), .05))), .16)
    save("march", mix(.42, *[(i * .2, fade(low(noise(.08), 700), .018) * 1.4) for i in range(2)]), .4)


def morning():
    """A new week begins: a warm chord swells, bells climb over it and ring out.
    In the spirit of the start-up chimes of the nineties, the tune is our own."""
    length = 5.5
    t = time(length)
    swell = np.minimum(t / .9, 1) ** 1.5 * np.exp(-np.maximum(t - 1.6, 0) / 1.3)
    pad = np.zeros_like(t)
    for note in [38, 50, 57, 61, 66]:  # D major seventh, wide
        f = 440 * 2 ** ((note - 69) / 12)
        for detune in [.997, 1, 1.003]:
            for k in range(1, 5):
                pad += np.sin(2 * np.pi * f * detune * k * t + k) / k ** 2.2
    parts = [(0, pad * swell * .05)]
    for start, note, loud in [(.35, 78, .5), (.6, 73, .45), (.85, 81, .6), (1.25, 88, .7), (1.3, 76, .4), (2.0, 85, .35)]:
        f = 440 * 2 ** ((note - 69) / 12)
        tb = time(2.6)
        ring = np.sin(2 * np.pi * f * tb + 1.4 * np.exp(-tb / .25) * np.sin(2 * np.pi * f * 3.5 * tb))
        parts.append((start, ring * np.exp(-tb / .7) * np.minimum(tb / .004, 1) * loud * .4))
    dry = mix(length, *parts)
    wet = dry.copy()
    for delay, gain in [(.11, .3), (.19, .26), (.31, .22), (.47, .18), (.71, .13), (1.03, .09)]:
        shift = int(delay * RATE)
        wet[shift:] += low(dry, 3200)[:-shift] * gain
    return wet * np.minimum((length - t) / 1.2, 1)


main()
