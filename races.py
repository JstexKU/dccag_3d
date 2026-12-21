"""Shape both detail levels after export. Coordinates are Godot X, up, forward."""
import json, os, struct
from pathlib import Path
import numpy as np
from tempfile import NamedTemporaryFile

# Waist, rib cage, depth, neck. Coordinate fields are continuous across surfaces,
# including eyes, hair and jaw seams, and identical for covered / bare faces.
BUILD={
 'human':((.96,1.04,1.02,1.02),(.88,.98,1.,.96)),
 'elf':((.88,.97,.94,.91),(.82,.93,.91,.89)),
 'dwarf':((1.10,1.09,1.14,1.14),(1.02,1.06,1.12,1.07)),
 'beastman':((.94,1.08,1.04,1.09),(.87,1.02,1.02,1.02)),
 'demonkin':((.89,1.06,.97,1.),(.84,.95,.94,.92)),
 'dragonkin':((.96,1.09,1.11,1.13),(.91,1.04,1.06,1.07)),
 'olongr':((1.08,1.15,1.16,1.19),(1.,1.11,1.12,1.14))}
def ramp(a,b,u):
    t=np.clip((u-a)/(b-a),0,1)
    return t*t*(3-2*t)
def field(v,part,r,f):
    x,y,z=v.T
    w=np.abs(x)
    waist,chest,depth,neck=BUILD[r][f]
    if part=='base':
        width=waist+(chest-waist)*ramp(.16,.43,y)
        blend=ramp(.43,.58,y)
        return np.stack((x*(width+(neck-width)*blend),y,z*(depth+(neck-depth)*blend)),1)
    if part=='tail':
        t=ramp(.24,1.03,-z)
        if r=='beastman':
            return np.stack((x+t*(.095 if f else -.068),y+t*(.085 if f else -.045),z-.045*t),1)
        return np.stack((x+t*(.11 if f else -.085),y+t*(.048 if f else -.033),z-t*(.045 if f else .082)),1)
    front=ramp(.02,.19,z)
    jaw=front*(1-ramp(.0,.175,y))
    cheek=front*np.exp(-((y-.118)/.072)**2)*ramp(.065,.19,w)
    nose=np.exp(-(x/.062)**2-((y-.104)/.075)**2)*front
    brow=np.exp(-((y-.225)/.05)**2)*front
    if r=='human':
        x=x*(1+(-.12 if f else .09)*jaw+.045*cheek)
        z=z+nose*(.014 if f else .025)+brow*(.005 if f else .012)+.009*cheek
        y=y-jaw*(.006 if f else .021)
    elif r=='elf':
        ear=ramp(.279,.515,w)
        x=x*(1-(.19 if f else .135)*jaw+.043*cheek)+np.sign(x)*ear*(.044 if f else .03)
        y=y+ear*(.091 if f else .051)-jaw*.027
        z=z-ear*.068+.02*nose+.013*cheek
    elif r=='dwarf':
        beard=ramp(.018,-.255,y)*ramp(.03,.20,z)
        x=x*(1+(.078 if f else .126)*jaw+(.04 if f else .09)*beard)
        z=z+.018*cheek+.017*brow+(.026 if f else .041)*nose+beard*.047
        y=y-beard*(.012 if f else .046)
    elif r=='beastman':
        snout=ramp(.225,.432,z)
        tuft=ramp(.40,.605,y)
        z=z+snout*(.034 if f else .071)-.043*tuft
        x=x*(1+snout*(-.045 if f else .085)+tuft*(.046 if f else .13))
        y=y+tuft*(.068 if f else .038)-.013*snout
    elif r=='demonkin':
        horn=ramp(.30,.46,w)*ramp(.21,.56,y)
        x=x*(1-(.18 if f else .115)*jaw+.07*cheek)+np.sign(x)*horn*(-.038 if f else .048)
        y=y+.082*horn-.027*jaw
        z=z-(.062 if f else .102)*horn+.014*brow+.011*cheek
    elif r=='dragonkin':
        bill=ramp(.225,.55,z)
        crest=ramp(.34,.55,y)*ramp(.11,-.16,z)
        x=x*(1+bill*(-.067 if f else .092)+.069*cheek)
        y=y+(.073 if f else .044)*crest+bill*(.012 if f else -.018)
        z=z+bill*(.052 if f else .092)-.076*crest+.016*brow
    else:
        crown=ramp(.377,.54,y)
        x=x*(1+(.05 if f else .115)*jaw+.07*cheek)+np.sign(x)*ramp(.27,.44,w)*(.019 if f else .041)
        y=y-jaw*(.017 if f else .038)+crown*(.053 if f else .03)
        z=z+.023*brow+.021*jaw-.035*crown
    return np.stack((x,y,z),1)

def sculpt(file):
    with file.open('rb') as src:
        src.seek(12)
        length,kind=struct.unpack('<I4s',src.read(8))
        doc=json.loads(src.read(length))
        blob=bytearray(src.read())
    if doc['asset'].get('extras',{}).get('anatomy')=='0.43.2':return
    def array(i):
        a=doc['accessors'][i]
        b=doc['bufferViews'][a['bufferView']]
        assert 'byteStride' not in b and a['type']=='VEC3' and a['componentType']==5126
        return np.frombuffer(blob,'<f4',a['count']*3,offset=8+b.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
    done=set()
    changed=set()
    for node in doc['nodes']:
        part,_,name=node['name'].partition('_')
        if part not in ('face','helmed','base','tail') or name[:-1] not in BUILD:continue
        changed.add(node['name'])
        r,f=name[:-1],int(name[-1])
        for p in doc['meshes'][node['mesh']]['primitives']:
            a=p['attributes']
            if a['POSITION'] in done:continue
            done.add(a['POSITION'])
            v=array(a['POSITION']);n=array(a['NORMAL'])
            before=v.astype('float64')
            def warp(points):return field(points,part,r,f)
            # Map normals by inverse transpose. Test for foldovers before writing.
            u,b,c=[(warp(before+axis)-warp(before-axis))/.00002 for axis in np.eye(3)*.00001]
            bc=np.cross(b,c)
            assert np.min(np.sum(u*bc,axis=1))>.35,node['name']
            normals=bc*n[:,0,None]+np.cross(c,u)*n[:,1,None]+np.cross(u,b)*n[:,2,None]
            n[:]=normals/np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-12)
            v[:]=warp(before)
            assert np.isfinite(n).all() and np.isfinite(v).all()
            doc['accessors'][a['POSITION']].update(min=v.min(0).tolist(),max=v.max(0).tolist())
    assert len(changed)==38,changed
    doc['asset'].setdefault('extras',{})['anatomy']='0.43.2'
    data=json.dumps(doc,separators=(',',':')).encode()
    data+=b' '*(-len(data)%4)
    with NamedTemporaryFile(dir=file.parent,delete=False) as out:
        out.write(struct.pack('<4sIII4s',b'glTF',2,20+len(data)+len(blob),len(data),kind));out.write(data);out.write(blob)
    os.chmod(out.name,0o644)
    os.replace(out.name,file)
    print(file,len(changed),'parts',len(done),'surfaces')
if __name__=='__main__':
    from refine import bake
    bake()
