"""Original mechanical eight-contact Foley; existing audio is never rewritten."""
from array import array
import hashlib,io,json,math,random,wave
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
RATE=22050
SPECS={'octopus_whip':.55,'octopus_combo':.73,'octopus_bulkhead':.9,
       'octopus_vortex':1.6,'octopus_collapse':.85}

def synth(name,seconds,seed):
    rng=random.Random(seed);low=0.0;values=[]
    for i in range(round(seconds*RATE)):
        t=i/RATE;u=t/seconds;n=rng.uniform(-1,1);low+=.08*(n-low)
        if name=='octopus_combo':
            value=0.0
            for j in range(8):
                v=t-j*.088
                if v<0:continue
                env=(1-math.exp(-v*1800))*math.exp(-v*65)
                value+=env*(.4*math.sin(math.tau*(360+j*47)*v)+.5*n+.15*math.sin(math.tau*92*v))
        elif name=='octopus_bulkhead':
            value=.15*low*math.sin(math.pi*u)
            for j in range(8):
                v=t-j*.035
                if v>=0:value+=math.exp(-v*25)*(.15*math.sin(math.tau*(150+j*28)*v)+.12*n*math.exp(-v*50))
        elif name=='octopus_vortex':
            env=math.sin(math.pi*u)**.7
            value=env*(.23*low+.11*n+.18*math.sin(math.tau*(78*t+38*t*t))
                +.13*math.sin(math.tau*(230*t+130*t*t)))*(.7+.3*math.sin(math.tau*(8*t+9*t*t)))
        elif name=='octopus_whip':
            env=math.exp(-u*6)*(1-math.exp(-t*1200))
            value=env*(.5*n+.3*math.sin(math.tau*(220*t-130*t*t)))
            value+=.17*low*math.sin(math.pi*u)
        else:
            env=math.exp(-u*6)*(1-math.exp(-t*1600))
            value=env*(.38*math.sin(math.tau*(100*t-32*t*t))+.34*low+.22*n)
            value+=math.sin(math.pi*u)*.07*math.sin(math.tau*(440*t-210*t*t))
        values.append(math.tanh(value)*max(0,min(1,t/.002,(seconds-t)/.04)))
    gain=.62/max(.001,max(map(abs,values)))
    return array('h',[round(v*gain*32767) for v in values])

def main():
    report={}
    for i,(name,seconds) in enumerate(SPECS.items()):
        pcm=synth(name,seconds,48000+i);stream=io.BytesIO()
        with wave.open(stream,'wb') as w:
            w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes(pcm.tobytes())
        data=stream.getvalue();p=ROOT/'src/assets/audio'/f'{name}.wav'
        if p.exists():assert p.read_bytes()==data,'Never overwrite customized audio'
        else:p.write_bytes(data)
        report[name]=dict(seconds=seconds,bytes=len(data),sha256=hashlib.sha256(data).hexdigest())
    (ROOT/'.cache/octopus-v48/audio.json').write_text(json.dumps(report,indent=2))
    print(json.dumps(dict(files=len(report),bytes=sum(v['bytes'] for v in report.values()))))
if __name__=='__main__':main()
