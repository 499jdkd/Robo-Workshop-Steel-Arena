"""Verify the Octopus-only revision and the signed main-game package."""
import argparse
import ast
import hashlib
import io
import json
import re
from pathlib import Path
import wave
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / '.cache/octopus-v47/baseline-v46.zip'
ALLOWED = {
    'extensions/flet_rive/lib/src/game_scene.dart',
    'extensions/flet_rive/lib/src/robot/scene_audio.dart',
    *('src/' + n + '.py' for n in ['game_animation', 'game_session',
        'robot_preview', 'robot_catalog', 'robot_abilities']),
}
MARKERS = ['drawOctopusBody', 'drawOctopusArms', 'applyOctopusPose',
           'paintOctopusEffects', 'octopus_swarm', 'octCrown']


def sha(data):
    return hashlib.sha256(data).hexdigest()


def normalize(name, data):
    return data.replace(b'\r\n', b'\n') if Path(name).suffix in {
        '.py', '.dart', '.rml', '.json', '.svg', '.md', '.txt', '.yaml', '.yml'
    } or name in {'.dockerignore', 'server/Dockerfile'} else data


def rows(data):
    tree = ast.parse(data.decode('utf-8'))
    table = next(n.value for n in tree.body if isinstance(n, ast.Assign)
                 and any(isinstance(t, ast.Name) and t.id == '_ROWS' for t in n.targets))
    return ast.literal_eval(table)


def verify_scope():
    changed, preserved, old_audio = set(), {}, []
    with zipfile.ZipFile(BASE) as z:
        for name in z.namelist():
            if name.endswith('/') or name == 'src/tempCodeRunnerFile.py':
                continue
            a, b = normalize(name, z.read(name)), normalize(name, (ROOT/name).read_bytes())
            if a != b:
                assert name in ALLOWED, 'Unexpected runtime change: ' + name
                changed.add(name)
            else:
                preserved[name] = sha(a)
            if name.startswith('src/assets/audio/'):
                old_audio.append(name)
        before = rows(z.read('src/robot_abilities.py'))
        after = rows((ROOT/'src/robot_abilities.py').read_bytes())
    assert changed == ALLOWED, changed ^ ALLOWED
    assert len(before) == len(after) == 32
    assert all(before[k] == after[k] for k in before if k != 'octopus')
    assert before['octopus'][0] == after['octopus'][0]
    assert before['octopus'][2:] == after['octopus'][2:]
    audio = {}
    for file in sorted((ROOT/'src/assets/audio').glob('octopus_*.wav')):
        data = file.read_bytes()
        with wave.open(io.BytesIO(data)) as w:
            assert (w.getnchannels(), w.getsampwidth(), w.getframerate()) == (1, 2, 22050)
            seconds = w.getnframes()/w.getframerate()
            assert .2 < seconds <= 1.6
        audio[file.name] = dict(bytes=len(data), sha256=sha(data), seconds=seconds)
    assert len(audio) == len({v['sha256'] for v in audio.values()}) == 9
    assert len(old_audio) == 68 and len(list((ROOT/'src/assets/audio').iterdir())) == 77
    portrait = (ROOT/'src/assets/art/portraits/octopus.png').read_bytes()
    assert portrait[:8] == b'\x89PNG\r\n\x1a\n'
    assert [int.from_bytes(portrait[i:i+4], 'big') for i in [16,20]] == [512,512]
    return dict(baseline='c1b7019ba721c3aaa7cf76e5bd49a48e8ec10174',
        changed_runtime_files=sorted(changed), preserved_files=preserved,
        other_31_ability_rows_preserved=True, octopus_combat_effect_preserved=True,
        all_old_audio_preserved=True, old_audio_count=len(old_audio),
        all_old_rive_and_svg_art_preserved=True, server_storage_and_balance_preserved=True,
        new_audio=audio, native_portrait=dict(size=[512,512],sha256=sha(portrait)))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--build-number', type=int, default=48)
    p.add_argument('--source-only', action='store_true')
    args=p.parse_args()
    out=ROOT/f'build/octopus-verification-v{args.build_number}'
    out.mkdir(exist_ok=True,parents=True)
    report=dict(status='checking',build=args.build_number,physical_android_tested=False)
    try:
        report['scope']=verify_choreography_scope() if args.build_number>=48 else verify_scope()
        if not args.source_only:
            apk=ROOT/f'build/apk-game-v{args.build_number}/clicker.apk'
            package=dict(bytes=apk.stat().st_size,sha256=sha(apk.read_bytes()),native_markers={},assets={})
            with zipfile.ZipFile(apk) as z:
                for abi in ['arm64-v8a','armeabi-v7a','x86_64']:
                    native=z.read(f'lib/{abi}/libapp.so')
                    markers=MARKERS+(['paintOctopusChoreography','octCombo7','octopus_combo','octopus_vortex'] if args.build_number>=48 else [])
                    for marker in markers:
                        assert marker.encode() in native, (abi,marker)
                    package['native_markers'][abi]=markers
                with zipfile.ZipFile(io.BytesIO(z.read('assets/app.zip'))) as app:
                    files=[ROOT/'src/assets/animation/game_robot.riv',
                        *sorted((ROOT/'src/assets/audio').iterdir()),
                        *sorted((ROOT/'src/assets/art/portraits').glob('*.svg')),
                        ROOT/'src/assets/art/portraits/cobra.png',ROOT/'src/assets/art/portraits/octopus.png']
                    for file in files:
                        name='assets/'+file.relative_to(ROOT/'src/assets').as_posix()
                        assert app.read(name)==file.read_bytes(), name
                        package['assets'][name]=sha(file.read_bytes())
                    assert not any('tempCodeRunnerFile' in n for n in app.namelist())
            report['apk']=package
        report['status']='passed'
    finally:
        (out/'scope-and-package.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    print(json.dumps(dict(status=report['status'],build=args.build_number,source_only=args.source_only)))


CHOREOGRAPHY_CHANGED={
    'extensions/flet_rive/lib/src/game_scene.dart',
    'extensions/flet_rive/lib/src/robot/scene_audio.dart',
    *(f'extensions/flet_rive/lib/src/robot/octopus_{n}.dart' for n in ['motion','model','effects']),
    'src/robot_preview.py',
}

def verify_choreography_scope():
    archive=ROOT/'.cache/octopus-v48/baseline-v47.zip'
    changed=set();preserved={}
    with zipfile.ZipFile(archive) as z:
        for name in z.namelist():
            if name.endswith('/') or name=='src/tempCodeRunnerFile.py':continue
            a,b=normalize(name,z.read(name)),normalize(name,(ROOT/name).read_bytes())
            if a!=b:
                assert name in CHOREOGRAPHY_CHANGED,'Unexpected change: '+name
                changed.add(name)
            else:preserved[name]=sha(a)
        assert rows(z.read('src/robot_abilities.py'))==rows((ROOT/'src/robot_abilities.py').read_bytes())
        previous=z.read('extensions/flet_rive/lib/src/robot/octopus_motion.dart').decode('utf-8')
        current=(ROOT/'extensions/flet_rive/lib/src/robot/octopus_motion.dart').read_text(encoding='utf-8')
        for key in ['octopusActionSeconds','octopusReleases']:
            pattern=r'const '+key+r'\s*=\s*<String, double>\{[\s\S]*?\};'
            assert re.search(pattern,previous)[0]==re.search(pattern,current)[0],key+' changed'
    assert changed==CHOREOGRAPHY_CHANGED,changed^CHOREOGRAPHY_CHANGED
    audio={}
    for name in ['whip','combo','bulkhead','vortex','collapse']:
        data=(ROOT/f'src/assets/audio/octopus_{name}.wav').read_bytes()
        with wave.open(io.BytesIO(data)) as w:
            assert (w.getnchannels(),w.getsampwidth(),w.getframerate())==(1,2,22050)
            seconds=w.getnframes()/22050
            assert .2<seconds<=1.6
        audio[name]=dict(seconds=seconds,sha256=sha(data),bytes=len(data))
    assert len(list((ROOT/'src/assets/audio').iterdir()))==82
    from array import array
    with wave.open(str(ROOT/'src/assets/audio/octopus_combo.wav')) as w:
        pcm=array('h',w.readframes(w.getnframes()))
    rms=lambda a,b: (sum(v*v for v in pcm[round(a*22050):round(b*22050)])/max(1,round((b-a)*22050)))**.5
    for i in range(8):
        hit=i*.088
        assert rms(hit+.006,hit+.026)>rms(hit+.060,hit+.078)*3,'Combo contact lost: '+str(i)
    return dict(baseline='2be24b47d759e90f589790d895532f69a4b070bd',
        changed_runtime_files=sorted(changed),preserved_files=preserved,
        all_32_combat_rows_preserved=True,all_77_old_audio_files_preserved=True,
        all_other_characters_and_octopus_portrait_preserved=True,
        server_progress_and_combat_rules_preserved=True,new_audio=audio,
        combo_visual_contacts=8,combat_hit_count_unchanged=True)

if __name__=='__main__':
    main()
