"""Count triangles in exported glTF meshes once per asset (not scene instance)."""
import json,struct,pathlib,collections
def measure(root):
 counts=collections.Counter()
 for f in (pathlib.Path(root)/'game').glob('*.glb'):
  with f.open('rb') as src:
   src.seek(12)
   n,_=struct.unpack('<II',src.read(8))
   gltf=json.loads(src.read(n))
  for mesh in gltf['meshes']:
   key=mesh['name'].split('__')[0]
   family='Monsters' if key.startswith('mob_') else f.stem
   for piece in mesh['primitives']:
    counts[family]+=gltf['accessors'][piece['indices']]['count']//3
 return counts
if __name__=='__main__':
 import sys
 for p in sys.argv[1:] or ['.']:
  counts=measure(p);print(p,dict(counts),sum(counts.values()))
