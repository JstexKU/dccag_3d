"""Reproducible selection of playable assets and complete development files."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root=Path(__file__).resolve().parent
def playable(p):
    if p.as_posix() in ('PLAY.md','run.sh'):return True
    if p.parts[0]!='game':return False
    return not (p.stem.endswith(('_test','_review')) or p.name in ('turntable.gd','pose_contacts.gd','workshop.gd'))
files=[p.relative_to(root) for p in sorted(root.rglob('*')) if p.is_file() and not {'.godot','.git','__pycache__'}.intersection(p.parts) and p.suffix not in ('.blend1','.pyc','.zip')]
for dev in [False,True]:
    kind='dev' if dev else 'linux-x86_64'
    name=root.parent/f'DCCAG-Gates-0.43.5-{kind}.zip'
    folder='DCCAG-0.43.5' if dev else 'DCCAG-0.43.5-play'
    with ZipFile(name,'w',compression=ZIP_DEFLATED,compresslevel=3) as z:
        for p in files:
            if dev or playable(p):z.write(root/p,folder+'/'+p.as_posix())
    with ZipFile(name) as z:
        assert z.testzip() is None
        assert (folder+'/Atelier.blend' in z.namelist())==dev
        assert folder+'/game/dccag-core' in z.namelist()
    print(name,name.stat().st_size,flush=True)
