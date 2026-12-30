# Generates the game's 8-bit style sound effects as 16-bit mono WAV files
import sys, wave
import numpy as np

RATE = 22050
OUT = sys.argv[1]
rng = np.random.default_rng(7)

def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE

def square(freq, seconds, duty=0.5):
    """freq can be a number or an array (for sweeps)"""
    n = int(RATE * seconds)
    f = np.full(n, freq, dtype=float) if np.isscalar(freq) else np.asarray(freq, dtype=float)
    phase = np.cumsum(f) / RATE
    return np.where((phase % 1.0) < duty, 1.0, -1.0)

def envelope(n, attack=0.005, release=0.6):
    env = np.ones(n)
    a = max(1, int(RATE * attack))
    env[:a] = np.linspace(0, 1, a)
    r = int(n * release)
    if r:
        env[-r:] *= np.linspace(1, 0, r) ** 1.5
    return np.round(env * 15) / 15      # the console had 16 volume steps

def noise(seconds, period=2):
    """The noise channel: one random level held for `period` samples"""
    n = int(RATE * seconds)
    return np.repeat(rng.choice([-1.0, 1.0], n // period + 1), period)[:n] * 0.7

def lowpass(x, amount):
    """Deeper noise: the same channel, held for longer"""
    return noise(len(x) / RATE, max(2, int(1.2 / amount)))[:len(x)] * 0.35

def note(freq, seconds, volume=0.5, duty=0.5, release=0.6):
    s = square(freq, seconds, duty)
    return s * envelope(len(s), release=release) * volume

def save(name, samples):
    samples = np.clip(samples, -1, 1)
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((samples * 32000).astype("<i2").tobytes())

silence = lambda s: np.zeros(int(RATE * s))

# Start lights: a beep per red light, a higher longer one for "¡ARRANCA!"
save("beep", note(523, 0.18, 0.45, release=0.4))
save("go", note(1047, 0.55, 0.45, release=0.7))
# Jump: quick rising sweep
save("jump", note(np.linspace(320, 640, int(RATE * 0.12)), 0.12, 0.25, duty=0.25))
# Losing: falling sweep with some noise
fall = note(np.linspace(700, 90, int(RATE * 0.45)), 0.45, 0.4, duty=0.5, release=0.8)
save("death", fall + noise(0.45) * envelope(int(RATE * 0.45), release=0.9) * 0.12)
# Coin: the classic two-tone
save("coin", np.concatenate([note(988, 0.06, 0.35, release=0.1), note(1319, 0.2, 0.35, release=0.8)]))
# Crossing the finish line: arpeggio
save("finish", np.concatenate([note(f, 0.09, 0.4, release=0.3) for f in (523, 659, 784)] + [note(1047, 0.4, 0.4, release=0.8)]))
# Results table: two short chords
chord = lambda freqs, s: sum(note(f, s, 0.22, release=0.7) for f in freqs)
save("results", np.concatenate([chord((392, 494, 587), 0.16), silence(0.04), chord((523, 659, 784), 0.4)]))
# Champion: fanfare
fanfare = [(523, 0.12), (523, 0.12), (523, 0.12), (659, 0.36), (587, 0.12), (659, 0.12), (784, 0.6)]
save("champion", np.concatenate([np.concatenate([note(f, s * 0.9, 0.4, release=0.4), silence(s * 0.1)]) for f, s in fanfare]))
# Cannon shot: low-passed noise burst with a thump
boom = lowpass(noise(0.3), 0.15) * envelope(int(RATE * 0.3), release=0.9) * 1.8
save("cannon", boom + note(np.linspace(140, 50, int(RATE * 0.3)), 0.3, 0.3, release=0.9))
# Falling platform starting to give way: crackle
crack = noise(0.25) * (rng.uniform(0, 1, int(RATE * 0.25)) > 0.85) * envelope(int(RATE * 0.25), release=0.8)
save("crack", crack * 0.9)
# Trap button: short click
save("click", np.concatenate([note(1800, 0.02, 0.4, release=0.5), note(900, 0.05, 0.3, release=0.8)]))
# Spikes coming out: quick metallic rising scrape
save("spikes", note(np.linspace(900, 1700, int(RATE * 0.12)), 0.12, 0.25, duty=0.125) + noise(0.12) * envelope(int(RATE * 0.12)) * 0.1)
# Crusher hitting the floor: heavy thud
thud = lowpass(noise(0.35), 0.08) * envelope(int(RATE * 0.35), release=0.95) * 2.2
save("slam", thud + note(np.linspace(90, 40, int(RATE * 0.35)), 0.35, 0.4, release=0.9))
# Fan: filtered noise swell
whoosh = lowpass(noise(1.0), 0.05) * 1.0
swell = np.concatenate([np.linspace(0, 1, int(RATE * 0.3)), np.ones(int(RATE * 0.4)), np.linspace(1, 0, int(RATE * 0.3))])
save("wind", whoosh * swell[:len(whoosh)] * 0.8)
# Squashing an enemy: soft boing
save("stomp", note(np.linspace(500, 180, int(RATE * 0.12)), 0.12, 0.35, duty=0.5, release=0.6))
# Menu button: a round little pop
pop = note(np.linspace(600, 1100, int(RATE * 0.05)), 0.05, 0.3, duty=0.5, release=0.7)
save("ui_click", np.concatenate([pop, note(1320, 0.04, 0.15, duty=0.25, release=0.9)]))
# Pointing at a button: a tiny tick
save("ui_hover", note(1700, 0.025, 0.15, duty=0.25, release=0.8))
# Power-ups. Item box: quick rising arpeggio
save("item_box", np.concatenate([note(f, 0.05, 0.3, duty=0.25, release=0.3) for f in (523, 659, 784, 1047, 1319)]))
# Turbo: engine-like rising buzz
save("turbo", note(np.linspace(180, 900, int(RATE * 0.45)), 0.45, 0.3, duty=0.125, release=0.4))
# Star: sparkly fast arpeggio up and down
sparkle = [1047, 1319, 1568, 2093, 1568, 1319, 1568, 2093]
save("star", np.concatenate([note(f, 0.045, 0.22, duty=0.25, release=0.4) for f in sparkle]))
# Lightning: noisy crack and a low rumble
crackle = noise(0.5) * envelope(int(RATE * 0.5), attack=0.001, release=0.95) * 0.9
save("zap", crackle + lowpass(noise(0.5), 0.04) * envelope(int(RATE * 0.5), release=0.9) * 2.5)
# Portal: warbling sweep
warble = 600 + 300 * np.sin(np.arange(int(RATE * 0.5)) / RATE * 2 * np.pi * 14) + np.linspace(0, 600, int(RATE * 0.5))
save("portal", note(warble, 0.5, 0.25, duty=0.5, release=0.5))
# Slipping on a peel: wobbly falling slide
slide = 900 - np.linspace(0, 600, int(RATE * 0.4)) + 80 * np.sin(np.arange(int(RATE * 0.4)) / RATE * 2 * np.pi * 9)
save("slip", note(slide, 0.4, 0.3, duty=0.25, release=0.6))
# Shield breaking: glassy crash
glass = noise(0.3) * envelope(int(RATE * 0.3), attack=0.001, release=0.9) * 0.6
save("shield_break", glass + note(np.linspace(2400, 1200, int(RATE * 0.3)), 0.3, 0.2, duty=0.125, release=0.8))
# Balloons: a flap of the arms, and one popping
save("flap", note(np.linspace(260, 420, int(RATE * 0.07)), 0.07, 0.2, duty=0.25, release=0.8))
save("pop", noise(0.06) * envelope(int(RATE * 0.06), attack=0.001, release=0.9) * 0.6
     + note(np.linspace(1500, 500, int(RATE * 0.06)), 0.06, 0.3, duty=0.5, release=0.8))
# The pea shooter
save("pew", note(np.linspace(1250, 420, int(RATE * 0.07)), 0.07, 0.2, duty=0.25, release=0.7))
print("ok")
