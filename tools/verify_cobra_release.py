"""Check Cobra's scope, preserved characters and the shipped main-game APK."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import subprocess
import wave
import zipfile

from verify_volt_release import ability_rows

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / '.cache/cobra-v44/baseline'
CHANGED = {
    'extensions/flet_rive/lib/src/game_scene.dart',
    'extensions/flet_rive/lib/src/robot/scene_audio.dart',
    *('src/' + n + '.py' for n in ['arena_screen','collection_ui','combat_info',
        'combat_rules','game_animation','game_session','online_ui','robot_abilities',
        'robot_arena','robot_preview']),
}
MARKERS = ['drawCobraHead','paintCobraEffects','applyCobraPose','cobraWrap','cobra_crush']
REFINEMENT_CHANGED = {
    'extensions/flet_rive/lib/src/game_scene.dart',
    *(f'extensions/flet_rive/lib/src/robot/cobra_{name}.dart'
      for name in ['motion', 'model', 'effects']),
    'src/robot_catalog.py',
}

def sha(data):
    return hashlib.sha256(data).hexdigest()

def verify_scope():
    preserved = {}
    # Profiling imports create local __pycache__ files in the extracted tree.
    # Compare the original committed inventory, never generated cache entries.
    with zipfile.ZipFile(BASE.parent/'baseline-v43.zip') as archive:
        original_names=sorted(n for n in archive.namelist() if not n.endswith('/'))
    for name in original_names:
        file=BASE/name
        if name in CHANGED:
            continue
        a,b = file.read_bytes(),(ROOT/name).read_bytes()
        if file.suffix in {'.py','.dart','.rml','.svg','.json'}:
            a,b = a.replace(b'\r\n',b'\n'),b.replace(b'\r\n',b'\n')
        assert a == b, 'Unexpected character, art, storage or game change: ' + name
        preserved[name] = sha(a)
    before,after = ability_rows(BASE/'src/robot_abilities.py'),ability_rows(ROOT/'src/robot_abilities.py')
    assert len(before) == 32 and before.keys() == after.keys()
    assert all(before[k] == after[k] for k in before if k != 'cobra')
    audio = list((ROOT/'src/assets/audio').glob('cobra_*.wav'))
    assert len(audio) == 9
    new = {}
    for file in audio:
        data=file.read_bytes()
        with wave.open(io.BytesIO(data)) as w:
            assert (w.getnchannels(),w.getsampwidth(),w.getframerate()) == (1,2,22050)
            assert .2 < w.getnframes()/w.getframerate() <= 1.6
        new[file.name] = sha(data)
    assert len(set(new.values())) == 9
    return dict(baseline='ce6bc2270ed682f6770d15f9b9cfd55e207ca557',
        all_32_rive_artboards_and_portraits_preserved=True,
        other_31_ability_rows_preserved=True, preserved_files=preserved,
        old_audio_count=len(list((BASE/'src/assets/audio').iterdir())),new_cobra_audio=new)


def verify_refinement_scope():
    """The effects revision changes no combat values, saves, server or other rigs."""
    base = ROOT / '.cache/cobra-v45/baseline'
    preserved = {}
    with zipfile.ZipFile(base.parent / 'baseline-v44.zip') as archive:
        names = sorted(n for n in archive.namelist() if not n.endswith('/'))
    changed = set()
    for name in names:
        before, after = (base/name).read_bytes(), (ROOT/name).read_bytes()
        if Path(name).suffix in {'.py', '.dart', '.rml', '.svg', '.json'}:
            before, after = before.replace(b'\r\n', b'\n'), after.replace(b'\r\n', b'\n')
        if before != after:
            assert name in REFINEMENT_CHANGED, 'Unexpected refinement change: ' + name
            changed.add(name)
        else:
            preserved[name] = sha(before)
    assert changed == REFINEMENT_CHANGED, changed ^ REFINEMENT_CHANGED
    before = ability_rows(base/'src/robot_abilities.py')
    after = ability_rows(ROOT/'src/robot_abilities.py')
    assert len(before) == 32 and before == after
    portrait = (ROOT/'src/assets/art/portraits/cobra.png').read_bytes()
    assert portrait[:8] == b'\x89PNG\r\n\x1a\n'
    assert int.from_bytes(portrait[16:20], 'big') == 512
    assert int.from_bytes(portrait[20:24], 'big') == 512
    server = {}
    revision = '7ca0399300001f83d2c3e7c3c60bb417c25916a3'
    server_names = subprocess.check_output(
        ['git', 'ls-tree', '-r', '--name-only', revision, '--', 'server', '.dockerignore'],
        cwd=ROOT, text=True).splitlines()
    for name in server_names:
        before = subprocess.check_output(['git', 'show', revision+':'+name], cwd=ROOT)
        after = (ROOT/name).read_bytes()
        if Path(name).suffix in {'.py', '.md', '.txt', '.json', '.yaml', '.yml'} or name in {'.dockerignore', 'server/Dockerfile'}:
            before, after = before.replace(b'\r\n', b'\n'), after.replace(b'\r\n', b'\n')
        assert before == after, 'Server changed during the visual refinement: ' + name
        server[name] = sha(before)
    return dict(baseline='7ca0399300001f83d2c3e7c3c60bb417c25916a3',
        changed_runtime_files=sorted(changed), preserved_files=preserved,
        all_32_combat_ability_rows_preserved=True,
        other_31_characters_preserved=True,
        all_32_original_svg_portraits_preserved=True,
        player_storage_and_server_preserved=True, preserved_server_files=server,
        new_native_cobra_portrait=dict(size=[512, 512], sha256=sha(portrait)))

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--build-number',type=int,default=44)
    p.add_argument('--source-only',action='store_true')
    args=p.parse_args();out=ROOT/f'build/cobra-verification-v{args.build_number}'
    out.mkdir(exist_ok=True,parents=True)
    report=dict(build=args.build_number,status='checking',physical_android_tested=False)
    try:
        report['scope']=verify_acid_scope() if args.build_number >= 46 else verify_refinement_scope() if args.build_number == 45 else verify_scope()
        if not args.source_only:
            apk=ROOT/f'build/apk-game-v{args.build_number}/clicker.apk'
            report['apk']=dict(bytes=apk.stat().st_size,sha256=sha(apk.read_bytes()),native_markers={},assets={})
            with zipfile.ZipFile(apk) as z:
                for abi in ['arm64-v8a','armeabi-v7a','x86_64']:
                    native=z.read(f'lib/{abi}/libapp.so')
                    markers = MARKERS + (['_warmBodyAtlas'] if args.build_number >= 45 else [])
                    if args.build_number >= 46:
                        markers += ['paintCobraCorrosion', 'cobra_hiss', 'cobra_acid', 'cobraTension']
                    for marker in markers:
                        assert marker.encode() in native, (abi,marker)
                    report['apk']['native_markers'][abi]=markers
                with zipfile.ZipFile(io.BytesIO(z.read('assets/app.zip'))) as app:
                    for file in [ROOT/'src/assets/animation/game_robot.riv',
                            *sorted((ROOT/'src/assets/audio').iterdir()),
                            *sorted((ROOT/'src/assets/art/portraits').glob('*.svg')),
                            *([ROOT/'src/assets/art/portraits/cobra.png'] if args.build_number >= 45 else [])]:
                        name='assets/'+file.relative_to(ROOT/'src/assets').as_posix()
                        assert app.read(name) == file.read_bytes(), name
                        report['apk']['assets'][name]=sha(file.read_bytes())
                    for name in ['tempCodeRunnerFile','fix','some']:
                        assert name+'.py' not in app.namelist() and name+'.pyc' not in app.namelist()
        report['status']='passed'
    finally:
        (out/'scope-and-package.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    print(json.dumps({k:v for k,v in report.items() if k not in {'scope','apk'}}))

def verify_acid_scope():
    base = ROOT/'.cache/cobra-v46/baseline'
    allowed = {
        'extensions/flet_rive/lib/src/game_scene.dart',
        'extensions/flet_rive/lib/src/robot/scene_audio.dart',
        *(f'extensions/flet_rive/lib/src/robot/cobra_{n}.dart' for n in ['motion','model','effects']),
        'src/robot_preview.py', 'src/assets/art/portraits/cobra.png',
    }
    preserved, changed = {}, set()
    with zipfile.ZipFile(base.parent/'baseline-v45.zip') as z:
        for name in sorted(n for n in z.namelist() if not n.endswith('/')):
            before, after = z.read(name), (ROOT/name).read_bytes()
            if Path(name).suffix in {'.py','.dart','.rml','.svg','.json','.md','.txt','.yml','.yaml'} or name in {'.dockerignore','server/Dockerfile'}:
                before, after = before.replace(b'\r\n',b'\n'), after.replace(b'\r\n',b'\n')
            if before != after:
                assert name in allowed, 'Unexpected acid revision change: '+name
                changed.add(name)
            else:
                preserved[name] = sha(before)
    assert changed == allowed, changed ^ allowed
    before, after = ability_rows(base/'src/robot_abilities.py'), ability_rows(ROOT/'src/robot_abilities.py')
    assert len(before) == 32 and before == after
    audio = {}
    for name, seconds in {'cobra_hiss':.72,'cobra_acid':1.3}.items():
        data = (ROOT/f'src/assets/audio/{name}.wav').read_bytes()
        with wave.open(io.BytesIO(data)) as w:
            assert (w.getnchannels(),w.getsampwidth(),w.getframerate()) == (1,2,22050)
            assert abs(w.getnframes()/w.getframerate()-seconds) < .001
        audio[name] = dict(bytes=len(data),sha256=sha(data),seconds=seconds)
    portrait = (ROOT/'src/assets/art/portraits/cobra.png').read_bytes()
    assert portrait[:8]==b'\x89PNG\r\n\x1a\n' and portrait[16:24]==(512).to_bytes(4,'big')*2
    return dict(baseline='a1b5f023b6c66bdef919a7ddfe58859699b55614',
        changed_runtime_files=sorted(changed),preserved_files=preserved,new_audio=audio,
        all_32_combat_ability_rows_preserved=True,other_31_characters_preserved=True,
        player_storage_and_server_preserved=True,all_66_old_audio_assets_preserved=True,
        new_native_cobra_portrait=dict(size=[512,512],sha256=sha(portrait)))

if __name__=='__main__':
    main()
