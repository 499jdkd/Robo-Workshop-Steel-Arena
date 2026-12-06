"""Seeded mechanical Cobra Foley: servos, sliding armor, magnetic locks and crush.

No sampled recordings. Mono PCM remains small and is shared by both fighters.
"""
from array import array
import hashlib
import io
import json
import math
from pathlib import Path
import random
import wave

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050
SPECS = {"cobra_servo": .34, "cobra_slide": .58, "cobra_bite": .43,
         "cobra_whip": .42, "cobra_charge": 1.2, "cobra_spit": .48,
         "cobra_lock": .46, "cobra_crush": .65, "cobra_shutdown": 1.5}


def synth(name, seconds, seed):
    rng = random.Random(seed)
    low = phase = 0.0
    samples = []
    for i in range(round(seconds * RATE)):
        t = i / RATE
        u = t / seconds
        noise = rng.uniform(-1, 1)
        low += .075 * (noise - low)
        high = noise - low
        freq = 100 + 220 * u if name == "cobra_charge" else 210 - 130 * u
        phase += math.tau * freq / RATE
        metal = math.sin(phase) + .30 * math.sin(phase * 2.71) + .12 * math.sin(phase * 4.13)
        if name in {"cobra_bite", "cobra_lock", "cobra_crush"}:
            env = (1 - math.exp(-t * 260)) * math.exp(-u * 6)
            ratchet = max(0, math.cos(t * math.tau * 37)) ** 12
            value = env * (.37 * metal + .23 * high * math.exp(-u * 13) + .55 * low)
            value += .17 * ratchet * noise * math.exp(-u * 4)
            if name == "cobra_crush":
                value += .28 * math.sin(t * math.tau * 79) * math.exp(-u * 5)
        elif name in {"cobra_slide", "cobra_whip", "cobra_spit"}:
            env = math.sin(math.pi * u) ** .8
            value = env * (.35 * low + .19 * high + .08 * metal)
            if name == "cobra_whip":
                value += .42 * noise * math.exp(-((u - .57) / .025) ** 2)
        elif name == "cobra_charge":
            env = math.sin(math.pi * u) ** .6
            value = env * (.16 * metal + .45 * low + .07 * high * u)
        elif name == "cobra_shutdown":
            env = math.sin(math.pi * u) ** .7
            value = env * (.19 * math.sin(phase * (1 - .6 * u)) + .3 * low + .09 * high * (1 - u))
        else:
            env = math.sin(math.pi * u) ** .8
            value = env * (.17 * metal + .27 * low + .12 * high * max(0, math.sin(t * math.tau * 23)) ** 8)
        fade = max(0, min(1, t / .012, (seconds - t) / .035))
        samples.append(math.tanh(value * 1.8) * fade)
    gain = .70 / max(.01, max(abs(s) for s in samples))
    return array("h", [round(s * gain * 32767) for s in samples])


def main():
    report = {}
    for i, (name, seconds) in enumerate(SPECS.items()):
        pcm = synth(name, seconds, 44500 + i)
        memory = io.BytesIO()
        with wave.open(memory, "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(pcm.tobytes())
        data = memory.getvalue()
        path = ROOT / "src/assets/audio" / f"{name}.wav"
        if path.exists() and path.read_bytes() != data:
            raise RuntimeError(f"Retain customized sound: {path.name}")
        path.write_bytes(data)
        report[name] = dict(seconds=seconds, bytes=len(data), sha256=hashlib.sha256(data).hexdigest(),
                            rms=round(math.sqrt(sum(v * v for v in pcm) / len(pcm)) / 32767, 4))
    out = ROOT / ".cache/cobra-v44/audio.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps({"sounds": len(report), "bytes": sum(v["bytes"] for v in report.values())}))


if __name__ == "__main__":
    main()
