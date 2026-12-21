"""Audit geometry in the exported GLBs. Run with Python 3 and NumPy."""
import csv, json, struct, sys
from pathlib import Path
import numpy as np

def inspect(root,strict=True):
    for path in sorted((root/'game').glob('*.glb')):
        with path.open('rb') as f:
            magic, version, length, size, kind = struct.unpack('<4sIIII', f.read(20))
            assert magic == b'glTF' and version == 2 and length == path.stat().st_size
            g = json.loads(f.read(size))
            size, kind = struct.unpack('<II', f.read(8))
            data = f.read(size)
        def values(i):
            a = g['accessors'][i]
            view = g['bufferViews'][a['bufferView']]
            dtype = {5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
            width = dict(VEC3=3,SCALAR=1)[a['type']]
            step = np.dtype(dtype).itemsize
            stride = view.get('byteStride',step*width)
            pos = view.get('byteOffset',0)+a.get('byteOffset',0)
            return np.ndarray((a['count'],width),dtype,data,pos,(stride,step))
        for mesh in g['meshes']:
            count = 0
            bounds = []
            for part in mesh['primitives']:
                assert part.get('mode',4) == 4
                points = values(part['attributes']['POSITION'])
                normals = values(part['attributes']['NORMAL'])
                idx = values(part['indices'])
                assert points.shape == normals.shape and np.isfinite(points).all() and np.isfinite(normals).all(),mesh['name']
                assert len(idx)%3 == 0 and idx.max()<len(points) and idx.size>0,mesh['name']
                if strict:
                    tri=points[idx.reshape(-1,3)]
                    cross=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
                    collapsed=np.count_nonzero((cross==0).all(axis=1))
                    if collapsed:
                        raise ValueError(f"{path.name} {mesh['name']} has {collapsed} collapsed triangles")
                count += len(idx)//3
                bounds.extend([points.min(axis=0),points.max(axis=0)])
            yield (path.stem,mesh['name']), (count,*np.round(np.ptp(bounds,axis=0),5))

if __name__ == '__main__':
    models = dict(inspect(Path('.')))
    with open('geometry.csv','w',encoding='utf-8',newline='') as f:
        out = csv.writer(f)
        out.writerow(['asset','mesh','triangles','width','height','depth'])
        for key,row in sorted(models.items()):
            out.writerow([*key,*row])
    print(len(models),'meshes',sum(r[0] for r in models.values()),'triangles')
    if len(sys.argv)>1:
        previous = dict(inspect(Path(sys.argv[1]),strict=False))
        assert models.keys()==previous.keys()
        def groups(d):
            totals = {}
            for (file,name),row in d.items():
                key = file,name.split('__')[0]
                totals[key] = totals.get(key,0)+row[0]
            return totals
        a,b = groups(previous),groups(models)
        for tag in ['mob_', 'face_', 'item_', 'hall', 'pillar', 'rest_', 'coat_', 'grip_', 'crown_', 'boot_','']:
            keys = [k for k in a if k[1].startswith(tag)]
            print(tag or 'all',sum(b[k]!=a[k] for k in keys),'of',len(keys),'changed triangle counts')
