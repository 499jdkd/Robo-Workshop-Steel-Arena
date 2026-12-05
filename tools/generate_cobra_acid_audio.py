"""Seeded original PCM for Cobra's threat hiss and bubbling acid impact."""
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


def synth(name, seconds):
    rng = random.Random(46061 if name == 'cobra_hiss' else 46062)
    bubbles = [(rng.uniform(.05, seconds-.13), rng.uniform(.035, .11),
                rng.uniform(350, 1500), rng.uniform(.1, .3)) for _ in range(24)]
    low = previous = 0.0
    values = []
    for i in range(round(seconds*RATE)):
        t = i/RATE
        u = t/seconds
        noise = rng.uniform(-1, 1)
        low += .16*(noise-low)
        high = noise-low
        if name == 'cobra_hiss':
            envelope = math.sin(math.pi*u)**.65
            value = envelope*(.24*high + .12*low +
                .035*math.sin(math.tau*(1700*t-450*t*t)))
            value *= .85 + .15*math.sin(math.tau*27*t)
        else:
            value = .09*high*(1-u)**.7
            for start, length, frequency, strength in bubbles:
                v = (t-start)/length
                if 0 < v < 1:
                    value += strength*math.sin(math.pi*v)*math.sin(
                        math.tau*frequency*length*(v-.38*v*v))
            value += .045*low
        previous += .68*(value-previous)
        fade = max(0, min(1, t/.016, (seconds-t)/.07))
        values.append(math.tanh(previous*2.2)*fade)
    gain = .58/max(.001,max(map(abs,values)))
    return array('h',[round(v*gain*32767) for v in values])


def main():
    report = {}
    for name, seconds in {'cobra_hiss':.72,'cobra_acid':1.3}.items():
        pcm = synth(name,seconds)
        output = io.BytesIO()
        with wave.open(output,'wb') as wav:
            wav.setnchannels(1);wav.setsampwidth(2);wav.setframerate(RATE)
            wav.writeframes(pcm.tobytes())
        data = output.getvalue()
        file = ROOT/'src/assets/audio'/f'{name}.wav'
        if file.exists() and file.read_bytes()!=data:
            raise RuntimeError('Preserve existing customized audio: '+file.name)
        file.write_bytes(data)
        report[name] = dict(seconds=seconds,bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
            peak=max(map(abs,pcm))/32767,rms=math.sqrt(sum(v*v for v in pcm)/len(pcm))/32767)
    (ROOT/'.cache/cobra-v46/audio.json').write_text(json.dumps(report,indent=2))
    print(json.dumps(report,indent=2))


if __name__=='__main__':
    main()
