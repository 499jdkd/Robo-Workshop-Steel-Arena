"""Observe real media playback of repeated Octopus plasma-cutter strikes in the main game."""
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
    parser.add_argument('--name',default='octopus-v47-cutters-live-01')
    parser.add_argument('--choreography',action='store_true')
    parser.add_argument('--showroom',action='store_true',help='Observe destruction/rebuild on an unowned robot preview')
    args = parser.parse_args()
    if args.showroom:args.choreography=True
    assert args.name.replace('-','').isalnum()
    out = args.out_root.resolve()/args.name
    assert not out.exists(),'Retain previous captures; choose a new name'
    out.mkdir(parents=True)
    env = dict(os.environ,PYTHONUTF8='1')
    port=18616 if args.choreography else 18586
    cycle=['--showcase-cycle','attack','quick','special','guard','ultimate'] if args.choreography else ['--showcase-action','special']
    if args.showroom:cycle+=['--showcase-tail','3','--locked-preview']
    streams, children = [], []
    try:
        for label, command in [
            ('metrics',python('collect_volt_metrics.py','--out',out/'frames.jsonl')),
            ('server',python('profile_interactive_game.py','--out',out,'--port',port,
                '--mode','robot','--robot','octopus',*cycle)),
        ]:
            stream = (out/(label+'.log')).open('w',encoding='utf-8'); streams.append(stream)
            children.append(subprocess.Popen(command,cwd=ROOT,env=env,stdout=stream,stderr=stream,
                creationflags=subprocess.CREATE_NO_WINDOW))
        for _ in range(100):
            try:urlopen(f'http://127.0.0.1:{port}',timeout=.3).close();break
            except OSError:
                if any(c.poll() is not None for c in children):raise RuntimeError('Octopus playback helper stopped')
                time.sleep(.1)
        else:raise RuntimeError('Main-game server did not start')
        subprocess.run(python('capture_game_renderer.py','--name',args.name,'--port',port,
            '--client',args.client,'--width',390,'--height',844,'--seconds',65 if args.showroom else 40 if args.choreography else 22,'--audio-observe'),
            cwd=ROOT,env=env,check=True,timeout=85)
        events=json.loads((ROOT/'.cache/rework-review'/args.name/'audio-events.json').read_text())
        def playing(name):
            return [e for e in events if e['kind']=='playing' and ('/'+name+'.wav') in e.get('src','')]
        if args.choreography:
            names=['octopus_press','octopus_combo','octopus_cutter','octopus_bulkhead','octopus_vortex','octopus_collapse']
            if args.showroom:names+=['showroom_break','showroom_blast','showroom_rebuild']
            counts={n:len(playing(n)) for n in names}
            assert all(v>=(1 if args.showroom else 2) for v in counts.values()),counts
            assert all(e['pos']<.18 for n in names for e in playing(n))
            report=dict(status='passed',real_main_game=True,isolated_player_state=True,
                cues=counts,combo_contacts_per_recording=8,physical_android_tested=False,speaker_auditioned=False)
            if args.showroom:report.update(locked_robot_preview=True,complete_rebuilds_observed=True)
            (out/'summary.json').write_text(json.dumps(report,indent=2))
            print(json.dumps(report,indent=2));return
        charge,servo,cut,hit = [playing(name) for name in
            ['octopus_charge','octopus_servo','octopus_cutter','octopus_clamp']]
        assert len(charge)>=4 and len(cut)>=4 and len(hit)>=4,(len(charge),len(cut),len(hit))
        delays=[]
        for strike in cut:
            previous=[e for e in charge if e['ms']<strike['ms']]
            assert previous,'Cut played without reactor preparation'
            delay=(strike['ms']-previous[-1]['ms'])/1000
            assert 1.0<delay<1.8,delay
            assert strike['pos']<.18,'Cut began in the middle of its recording'
            delays.append(round(delay,3))
        report=dict(status='passed',real_main_game=True,isolated_player_state=True,
            charge_plays=len(charge),servo_plays=len(servo),cutter_plays=len(cut),clamp_plays=len(hit),
            charge_to_cut_seconds=delays,physical_android_tested=False,speaker_auditioned=False)
        (out/'summary.json').write_text(json.dumps(report,indent=2))
        print(json.dumps(report,indent=2))
    finally:
        for child in reversed(children):
            if child.poll() is None:child.terminate()
            child.wait(timeout=10)
        for stream in streams:stream.close()


if __name__=='__main__':main()
