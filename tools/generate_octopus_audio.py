"""Original seeded mechanical Kraken Foley, mono PCM with bounded peaks."""
from array import array
import hashlib,io,json,math,random,wave
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
RATE=22050
SPECS={'octopus_servo':.42,'octopus_clamp':.4,'octopus_cutter':.95,
    'octopus_anchor':.7,'octopus_charge':1.25,'octopus_swarm':1.6,
    'octopus_repair':1.2,'octopus_jet':.55,'octopus_shutdown':1.55}

def synth(name,seconds,seed):
    rng=random.Random(seed);low=phase=0.0;values=[]
    for i in range(round(seconds*RATE)):
        t=i/RATE;u=t/seconds;noise=rng.uniform(-1,1)
        low+=.10*(noise-low);high=noise-low
        frequency=100+390*u if name in {'octopus_charge','octopus_swarm'} else 220-130*u
        phase+=math.tau*frequency/RATE
        metal=math.sin(phase)+.32*math.sin(phase*2.67)+.13*math.sin(phase*4.18)
        if name in {'octopus_clamp','octopus_anchor'}:
            env=(1-math.exp(-t*300))*math.exp(-u*7)
            value=env*(.31*metal+.55*low+.27*high*math.exp(-u*15))
            value+=.22*math.sin(math.tau*68*t)*math.exp(-u*8)
            if name=='octopus_anchor':value+=.16*noise*max(0,math.cos(math.tau*24*t))**14*math.exp(-u*4)
        elif name=='octopus_cutter':
            env=math.sin(math.pi*u)**.6
            value=env*(.19*metal+.24*high+.2*low)*(.72+.28*math.sin(math.tau*85*t))
        elif name=='octopus_swarm':
            env=math.sin(math.pi*u)**.6
            comb=sum(math.exp(-((u-(.15+j*.09))/.035)**2) for j in range(8))
            value=env*(.18*metal+.3*low+.10*high)+.12*comb*high
        elif name=='octopus_repair':
            env=math.sin(math.pi*u)**.8
            value=env*(.15*metal+.22*low+.17*high*max(0,math.sin(math.tau*21*t))**8)
        elif name=='octopus_jet':
            value=math.sin(math.pi*u)**.9*(.4*low+.26*high+.05*metal)
        elif name=='octopus_shutdown':
            value=math.sin(math.pi*u)**.8*(.22*metal*(1-u)+.29*low+.05*high)
            value*=.65+.35*max(0,math.cos(math.tau*8*t))
        else:
            value=math.sin(math.pi*u)**.7*(.2*metal+.3*low+.1*high)
        values.append(math.tanh(value*1.8)*max(0,min(1,t/.012,(seconds-t)/.06)))
    gain=.62/max(.01,max(map(abs,values)))
    return array('h',[round(v*gain*32767) for v in values])

def main():
    report={}
    for i,(name,seconds) in enumerate(SPECS.items()):
        pcm=synth(name,seconds,47000+i);stream=io.BytesIO()
        with wave.open(stream,'wb') as w:
            w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes(pcm.tobytes())
        data=stream.getvalue();file=ROOT/'src/assets/audio'/f'{name}.wav'
        if file.exists() and file.read_bytes()!=data:raise RuntimeError('Preserve customized audio: '+file.name)
        file.write_bytes(data)
        report[name]=dict(seconds=seconds,bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
            peak=max(map(abs,pcm))/32767,rms=math.sqrt(sum(v*v for v in pcm)/len(pcm))/32767)
    (ROOT/'.cache/octopus-v47/audio.json').write_text(json.dumps(report,indent=2))
    print(json.dumps(dict(sounds=len(report),bytes=sum(v['bytes'] for v in report.values()))))
if __name__=='__main__':main()
