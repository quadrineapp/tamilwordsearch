"""Builds the trailer's soundtrack: a soft original tune under the game sounds.

Usage: python3 tool/trailer_audio.py <events.log> <out.wav>
"""
import array
import math
import sys
import wave

RATE = 44100

events = [line.split() for line in open(sys.argv[1])]
length = next(int(ms) for name, ms in events if name == 'end') / 1000
mix = [0.0] * int(length * RATE)


def add(samples, at, gain):
    start = int(at * RATE)
    for i, value in enumerate(samples[: max(0, len(mix) - start)]):
        mix[start + i] += value * gain


def note(midi, seconds):
    """A plucked, marimba-like tone."""
    freq = 440 * 2 ** ((midi - 69) / 12)
    out = []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        envelope = min(1, t / 0.008) * math.exp(-5 * t / seconds)
        phase = 2 * math.pi * freq * t
        out.append(envelope * (math.sin(phase) + 0.25 * math.sin(2 * phase)))
    return out


# Four bars in C on the pentatonic scale, repeated to the end.
BEAT = 60 / 112
tune = [72, 76, 79, 76, 81, 79, 76, 74, 72, 74, 76, 79, 81, 84, 79, 76]
bass = [48, 45, 41, 43]
step = 0
while step * BEAT / 2 < length:
    add(note(tune[step % len(tune)], 0.45), step * BEAT / 2, 0.09)
    if step % 4 == 0:
        add(note(bass[step // 4 % len(bass)], 1.0), step * BEAT / 2, 0.14)
    step += 1

effects = {}
for name, ms in events:
    if name == 'end':
        continue
    if name not in effects:
        with wave.open(f'assets/sounds/{name}.wav') as f:
            data = array.array('h', f.readframes(f.getnframes()))
        effects[name] = [v / 32768 for v in data]
    add(effects[name], int(ms) / 1000, 0.8)

fade = int(1.5 * RATE)
for i in range(fade):
    mix[-1 - i] *= i / fade

peak = max(1.0, max(map(abs, mix)) / 0.95)
out = array.array('h')
for value in mix:
    sample = int(value / peak * 32767)
    out.extend((sample, sample))
with wave.open(sys.argv[2], 'wb') as f:
    f.setnchannels(2)
    f.setsampwidth(2)
    f.setframerate(RATE)
    f.writeframes(out.tobytes())
