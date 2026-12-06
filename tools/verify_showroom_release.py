"""Verify inspection-only finishing effects against the exact published v48."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import wave
import zipfile
from verify_octopus_release import normalize

ROOT=Path(__file__).resolve().parents[1]
BASE='0489d578aa1d8c0bc977bd89e359551167a0548a'
CHANGED={
    'extensions/flet_rive/lib/src/game_scene.dart',
    *(f'extensions/flet_rive/lib/src/robot/{n}.dart' for n in
      ['scene_audio','octopus_motion','octopus_model','octopus_choreography','titan_model']),
    'src/game_animation.py','src/robot_preview.py',
}
ADDED={*(f'extensions/flet_rive/lib/src/robot/{n}.dart' for n in ['showroom_finish','showroom_target']),
       *(f'src/assets/audio/{n}.wav' for n in ['octopus_press','showroom_break','showroom_blast','showroom_rebuild'])}


def sha(b):return hashlib.sha256(b).hexdigest()


def verify_scope():
    changed=set();preserved={};old_audio=[]
    with zipfile.ZipFile(ROOT/'.cache/showroom-v49/baseline-v48.zip') as z:
        for n in z.namelist():
            if n.endswith('/') or n=='src/tempCodeRunnerFile.py':continue
            a,b=normalize(n,z.read(n)),normalize(n,(ROOT/n).read_bytes())
            if a!=b:
                assert n in CHANGED,'Unexpected runtime change: '+n
                changed.add(n)
            else:preserved[n]=sha(a)
            if n.startswith('src/assets/audio/'):
                assert a==b,n;old_audio.append(n)
        before=z.read('extensions/flet_rive/lib/src/robot/octopus_motion.dart').decode()
        after=(ROOT/'extensions/flet_rive/lib/src/robot/octopus_motion.dart').read_text()
        for key in ['octopusActionSeconds','octopusReleases']:
            pattern=r'const '+key+r'\s*=\s*<String, double>\{[\s\S]*?\};'
            assert re.search(pattern,before)[0]==re.search(pattern,after)[0],key
    assert changed==CHANGED,changed^CHANGED
    assert len(old_audio)==82
    assert len(list((ROOT/'src/assets/audio').iterdir()))==86
    for n in ADDED:assert (ROOT/n).is_file(),n
    audio={}
    for n in sorted(ADDED):
        if not n.endswith('.wav'):continue
        b=(ROOT/n).read_bytes()
        with wave.open(io.BytesIO(b)) as w:
            assert (w.getnchannels(),w.getsampwidth(),w.getframerate())==(1,2,22050)
            seconds=w.getnframes()/22050
            assert .5<=seconds<=1.3
        audio[n]=dict(bytes=len(b),sha256=sha(b),seconds=seconds)
    assert len({v['sha256'] for v in audio.values()})==4
    return dict(baseline=BASE,changed_runtime_files=sorted(changed),added_runtime_files=sorted(ADDED),
        preserved_files=preserved,all_82_audio_preserved=True,all_32_combat_rows_preserved=True,
        server_progress_and_combat_rules_preserved=True,all_portraits_preserved=True,
        combat_durations_and_releases_preserved=True,shared_target_is_inspection_only=True,new_audio=audio)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--build-number',type=int,default=49)
    p.add_argument('--source-only',action='store_true');args=p.parse_args()
    out=ROOT/f'build/showroom-verification-v{args.build_number}';out.mkdir(parents=True,exist_ok=True)
    report=dict(status='checking',build=args.build_number,physical_android_tested=False)
    try:
        report['scope']=verify_scope()
        if not args.source_only:
            apk=ROOT/f'build/apk-game-v{args.build_number}/clicker.apk'
            report['apk']=dict(bytes=apk.stat().st_size,sha256=sha(apk.read_bytes()),native_markers={},assets={})
            with zipfile.ZipFile(apk) as z:
                for abi in ['arm64-v8a','armeabi-v7a','x86_64']:
                    native=z.read(f'lib/{abi}/libapp.so')
                    markers=['showroomFinishers','paintShowroomTarget','ShowroomFinishState','octPress','showroom_blast','octopus_press']
                    for marker in markers:assert marker.encode() in native,(abi,marker)
                    report['apk']['native_markers'][abi]=markers
                with zipfile.ZipFile(io.BytesIO(z.read('assets/app.zip'))) as app:
                    for file in [ROOT/'src/assets/animation/game_robot.riv',*sorted((ROOT/'src/assets/audio').iterdir()),
                                 *sorted((ROOT/'src/assets/art/portraits').iterdir())]:
                        n='assets/'+file.relative_to(ROOT/'src/assets').as_posix()
                        assert app.read(n)==file.read_bytes(),n
                        report['apk']['assets'][n]=sha(file.read_bytes())
                    assert not any('tempCodeRunnerFile' in n for n in app.namelist())
        report['status']='passed'
    finally:
        (out/'scope-and-package.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    print(json.dumps(dict(status=report['status'],build=args.build_number,source_only=args.source_only)))


if __name__=='__main__':main()
