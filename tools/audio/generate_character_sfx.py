#!/usr/bin/env python3
"""Rebuild original, short procedural combat/locomotion cues (no third-party audio)."""
import math, random, wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / 'audio' / 'sfx'
RATE = 22050

def write(name, seconds, sample_fn):
    count = int(seconds * RATE)
    with wave.open(str(OUT / name), 'wb') as wav:
        wav.setnchannels(1); wav.setsampwidth(2); wav.setframerate(RATE)
        data = bytearray()
        for i in range(count):
            t = i / RATE
            x = max(-1.0, min(1.0, sample_fn(t, i, seconds)))
            data += int(x * 32767).to_bytes(2, 'little', signed=True)
        wav.writeframes(data)

def env(t, dur, attack=0.008, release=0.12):
    return min(1.0, t/max(attack,1e-4)) * max(0.0, min(1.0,(dur-t)/max(release,1e-4)))

rng = random.Random(713)
# Tight bamboo/steel-like spear cut: noisy transient plus descending tonal edge.
prev = [0.0]
def slash(t, i, d):
    n = rng.uniform(-1,1); high = n - prev[0]; prev[0] = n
    sweep = 980 - 610 * t/d
    return (0.30*high + 0.18*math.sin(2*math.pi*sweep*t))*env(t,d,0.006,0.15)
write('spear_swipe.wav', .22, slash)
# Dry, woody target contact, deliberately short for readable hit-stop.
def impact(t,i,d):
    e=env(t,d,.001,.085)
    return (0.52*math.sin(2*math.pi*96*t)*math.exp(-22*t)+0.17*math.sin(2*math.pi*212*t)*math.exp(-30*t)+rng.uniform(-1,1)*.1*math.exp(-42*t))*e
write('impact_wood.wav', .18, impact)
# Breath of water/spirit bloom: two close, soft partials and airy noise.
def spirit(t,i,d):
    e=env(t,d,.035,.24); sweep=370+180*math.sin(math.pi*t/d)
    return (0.24*math.sin(2*math.pi*sweep*t)+0.12*math.sin(2*math.pi*(sweep*1.51)*t)+rng.uniform(-1,1)*.035)*e
write('spirit_pulse.wav', .42, spirit)
# Compact directional dash.
def dodge(t,i,d):
    n=rng.uniform(-1,1); e=env(t,d,.004,.11)
    return (0.22*n+0.13*math.sin(2*math.pi*(720-420*t/d)*t))*e
write('dodge_whoosh.wav', .17, dodge)
# Low, dry dirt contact for alternating footfall cues.
def foot(t,i,d):
    e=env(t,d,.001,.07)
    return (0.36*math.sin(2*math.pi*72*t)*math.exp(-35*t)+rng.uniform(-1,1)*.14*math.exp(-50*t))*e
write('footstep_dirt.wav', .12, foot)
