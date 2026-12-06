"""Deterministic original mechanical Foley for the inspection target."""
from array import array
import hashlib, io, json, math, random, wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050
SPECS = {'octopus_press': .65, 'showroom_break': .8,
         'showroom_blast': 1.2, 'showroom_rebuild': 1.0}


def synth(name, seconds, seed):
    rng = random.Random(seed)
    low = 0.0
    values = []
    for i in range(round(seconds * RATE)):
        t = i / RATE
        n = rng.uniform(-1, 1)
        low += .07 * (n - low)
        value = 0.0
        if name == 'octopus_press':
            value = .16 * low * math.exp(-t * 9)
            for j in range(2):
                v = t - j * .024
                if v >= 0:
                    value += math.exp(-v * 17) * (.27 * n + .28 * math.sin(
                        math.tau * (145 * v - 38 * v * v)))
            value += .09 * math.sin(math.tau * 570 * t) * math.exp(-t * 15)
        elif name == 'showroom_break':
            for j in range(7):
                v = t - j * .047
                if v >= 0:
                    value += math.exp(-v * (18 + j * 2)) * (
                        .15 * n + .19 * math.sin(math.tau * (270 + j * 131) * v))
            value += .30 * low * math.exp(-t * 5)
        elif name == 'showroom_blast':
            if t < .18:
                value = (t / .18) ** .7 * (.18 * low + .16 * math.sin(
                    math.tau * (150 * t + 850 * t * t)))
            else:
                v = t - .18
                value = math.exp(-v * 6) * (.5 * low + .22 * n + .42 * math.sin(
                    math.tau * (86 * v - 21 * v * v)))
                value += .08 * math.sin(math.tau * 1230 * v) * math.exp(-v * 12)
        else:
            for j in range(8):
                v = t - j * .105
                if v >= 0:
                    value += math.exp(-v * 38) * (.10 * n + .27 * math.sin(
                        math.tau * (350 + j * 93) * v))
            value += .07 * math.sin(math.pi * t / seconds) * math.sin(
                math.tau * (280 * t + 270 * t * t))
        values.append(math.tanh(value) * max(0, min(1, t / .002, (seconds-t)/.035)))
    gain = .62 / max(.001, max(map(abs, values)))
    return array('h', [round(v * gain * 32767) for v in values])


def main():
    report = {}
    for i, (name, seconds) in enumerate(SPECS.items()):
        stream = io.BytesIO()
        with wave.open(stream, 'wb') as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(synth(name, seconds, 49000+i).tobytes())
        data = stream.getvalue()
        target = ROOT / 'src/assets/audio' / f'{name}.wav'
        if target.exists():
            assert target.read_bytes() == data, 'Preserve customized audio'
        else:
            target.write_bytes(data)
        report[name] = dict(seconds=seconds, bytes=len(data),
                            sha256=hashlib.sha256(data).hexdigest())
    output = ROOT / '.cache/showroom-v49'
    output.mkdir(parents=True, exist_ok=True)
    (output/'audio.json').write_text(json.dumps(report, indent=2))
    print(json.dumps(dict(files=len(report), bytes=sum(r['bytes'] for r in report.values()))))


if __name__ == '__main__':
    main()
