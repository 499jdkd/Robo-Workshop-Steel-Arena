"""Observe real media playback of repeated Cobra acid strikes in the main game."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import time
from urllib.request import urlopen
from run_volt_profile_comparison import python

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--client',type=Path,required=True)
    parser.add_argument('--out-root',type=Path,required=True)
    parser.add_argument('--name',default='cobra-v46-acid-live-01')
    args = parser.parse_args()
    assert args.name.replace('-','').isalnum()
    out = args.out_root.resolve()/args.name
    assert not out.exists(),'Retain previous captures; choose a new name'
    out.mkdir(parents=True)
    env = dict(os.environ,PYTHONUTF8='1')
    streams, children = [], []
    try:
        for label, command in [
            ('metrics',python('collect_volt_metrics.py','--out',out/'frames.jsonl')),
            ('server',python('profile_interactive_game.py','--out',out,'--port',18586,
                '--mode','robot','--robot','cobra','--showcase-action','special')),
        ]:
            stream = (out/(label+'.log')).open('w',encoding='utf-8'); streams.append(stream)
            children.append(subprocess.Popen(command,cwd=ROOT,env=env,stdout=stream,stderr=stream,
                creationflags=subprocess.CREATE_NO_WINDOW))
        for _ in range(100):
            try:urlopen('http://127.0.0.1:18586',timeout=.3).close();break
            except OSError:
                if any(c.poll() is not None for c in children):raise RuntimeError('Acid playback helper stopped')
                time.sleep(.1)
        else:raise RuntimeError('Main-game server did not start')
        subprocess.run(python('capture_game_renderer.py','--name',args.name,'--port',18586,
            '--client',args.client,'--width',390,'--height',844,'--seconds',22,'--audio-observe'),
            cwd=ROOT,env=env,check=True,timeout=85)
        events=json.loads((ROOT/'.cache/rework-review'/args.name/'audio-events.json').read_text())
        def playing(name):
            return [e for e in events if e['kind']=='playing' and ('/'+name+'.wav') in e.get('src','')]
        hiss,spit,acid = playing('cobra_hiss'),playing('cobra_spit'),playing('cobra_acid')
        assert len(hiss)>=4 and len(acid)>=4 and len(spit)>=4,(len(hiss),len(spit),len(acid))
        delays=[]
        for hit in acid:
            previous=[e for e in spit if e['ms']<hit['ms']]
            assert previous,'Acid played without an emitted spit'
            delay=(hit['ms']-previous[-1]['ms'])/1000
            assert .65<delay<1.6,delay
            assert hit['pos']<.18,'Acid impact began in the middle of its recording'
            delays.append(round(delay,3))
        report=dict(status='passed',real_main_game=True,isolated_player_state=True,
            hiss_plays=len(hiss),spit_plays=len(spit),acid_plays=len(acid),
            observed_spit_to_impact_seconds=delays,physical_android_tested=False,speaker_auditioned=False)
        (out/'summary.json').write_text(json.dumps(report,indent=2))
        print(json.dumps(report,indent=2))
    finally:
        for child in reversed(children):
            if child.poll() is None:child.terminate()
            child.wait(timeout=10)
        for stream in streams:stream.close()


if __name__=='__main__':main()
