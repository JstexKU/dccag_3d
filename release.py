"""Reproducible selection of playable assets and complete development files."""
import argparse
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

parser=argparse.ArgumentParser()
parser.add_argument("--play-only",action="store_true")
parser.add_argument("--runtime",type=Path,help="Directory with godot, GODOT-LICENSE.txt and GO-LICENSES.txt")
args=parser.parse_args()
root=Path(__file__).resolve().parent
for asset in (root/"game").glob("*.glb"):
    with asset.open("rb") as f:
        if f.read(4)!=b"glTF":
            raise RuntimeError(f"Missing Git LFS data for {asset.name}")
def playable(p):
    if p.as_posix() in ('PLAY.md','run.sh'):return True
    if p.parts[0]!='game':return False
    return not (p.stem.endswith(('_test','_review')) or p.name in ('turntable.gd','pose_contacts.gd','workshop.gd'))
files=[p.relative_to(root) for p in sorted(root.rglob('*')) if p.is_file() and not {'.godot','.git','__pycache__'}.intersection(p.parts) and p.suffix not in ('.blend1','.pyc','.zip')]
for dev in ([False] if args.play_only else [False,True]):
    kind='dev' if dev else 'linux-x86_64'
    name=root.parent/f'DCCAG-Gates-0.44.0-{kind}.zip'
    folder='DCCAG-0.44.0' if dev else 'DCCAG-0.44.0-play'
    with ZipFile(name,'w',compression=ZIP_DEFLATED,compresslevel=3) as z:
        for p in files:
            if dev or playable(p):z.write(root/p,folder+'/'+p.as_posix())
        if not dev:
            z.write(root/'source/LICENSE',folder+'/LICENSE')
            if args.runtime:
                for fn in ['godot','GODOT-LICENSE.txt','GO-LICENSES.txt']:
                    z.write(args.runtime/fn,folder+'/runtime/'+fn)
    with ZipFile(name) as z:
        assert z.testzip() is None
        assert (folder+'/Atelier.blend' in z.namelist())==dev
        assert folder+'/game/dccag-core' in z.namelist()
    print(name,name.stat().st_size,flush=True)
