"""Bake the party's close-detail glTF from the Blender export. Python + NumPy."""
import json, struct, pathlib
import numpy as np
root=pathlib.Path(__file__).parent/'game'
# Per instance, in thousands. Hands, sleeves, shoes and paired blades occur twice.
limits=dict(base=12,bib=74,diadem=8,greave=31,grip=47,mantle=54,mill=54,
            pauldron=20,shoe=26,sleeve=34,trouser=10,vambrace=13,vent=66,
            boot=26,cape=54,coat=66,tail=96)
def target(key):
    kind=key.split('_')[0]
    if kind in ('face','helmed'):
        if 'olongr' in key:return 89
        return 164 if ('beastman' in key or 'dragonkin' in key) else 260
    if kind=='rock':
        return dict(chest=39,arm=26,knee=20,bracer=33)[key.split('_')[1].rstrip('01LR')]
    if kind=='item' and key[-1].isdigit():
        return 49 if key.startswith(('item_tank','item_paladin','item_guard','item_rogue','item_monk')) else 98
    return limits.get(kind,0)

def dot(a,b):return (a*b).sum(1)
def unit(x):return x/np.maximum(np.linalg.norm(x,axis=1,keepdims=True),1e-12)

def refine(v,t,budget,key):
    # Split each selected edge once on both adjacent faces. Never move a seam.
    for depth in range(5):
        if budget-len(t)<2:break
        edges=t[:,[0,1,1,2,2,0]].reshape(-1,2)
        edges.sort(axis=1)
        ids,inv,counts=np.unique(edges[:,0].astype('int64')*len(v)+edges[:,1],return_inverse=True,return_counts=True)
        a,b=divmod(ids,len(v))
        delta=v[b,:3]-v[a,:3]
        norm=v[:,3:6]
        na,nb=norm[a],norm[b]
        d2=dot(delta,delta)
        cosine=dot(na,nb)
        valid=(counts==2)&(d2>1e-15)&(cosine>-.95)
        rank=d2*(1+4*(1-cosine).clip(0,1))
        sel=np.flatnonzero(valid)
        n=min(len(sel),(budget-len(t))//2)
        if not n:break
        sel=sel[np.argpartition(rank[sel],-n)[-n:]]
        mid=(v[a[sel]]+v[b[sel]])*.5
        mn=unit(mid[:,3:6])
        mid[:,3:6]=mn
        # Hermite midpoint projected along the mean normal, limited by local
        # triangle altitude to protect creases, the grip and fine facial details.
        lengths=np.sqrt(d2[sel])
        tri=v[t,:3]
        area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
        amin=np.full(len(ids),np.inf)
        np.minimum.at(amin,inv.ravel(),np.repeat(area,3))
        cap=np.minimum(.002, np.minimum(.08*lengths,.16*amin[sel]/lengths))
        offset=dot(delta[sel],nb[sel]-na[sel])*.125
        offset*=np.clip((cosine[sel]-.25)*2,0,1)
        mid[:,:3]+=mn*np.clip(offset,-cap,cap)[:,None]
        index=np.full(len(ids),-1,dtype=np.int32)
        index[sel]=np.arange(n)+len(v)
        m=index[inv].reshape(-1,3)
        v=np.vstack((v,mid))
        mask=(m>=0)@np.array([1,2,4])
        parts=[t[mask==0]]
        def add(*vs):parts.append(np.stack(vs,axis=1))
        for i in range(3):
            one=mask==(1<<i)
            a0,b0,c0=np.roll(t[one],-i,1).T
            h=m[one,i]
            add(a0,h,c0);add(h,b0,c0)
            two=mask==(7^(1<<((i+2)%3)))
            a0,b0,c0=np.roll(t[two],-i,1).T
            h,j,_=np.roll(m[two],-i,1).T
            add(h,b0,j)
            alt=dot(v[h,:3]-v[c0,:3],v[h,:3]-v[c0,:3])>dot(v[a0,:3]-v[j,:3],v[a0,:3]-v[j,:3])
            add(a0,h,np.where(alt,j,c0));add(np.where(alt,a0,h),j,c0)
        h,j,k=m[mask==7].T
        a0,b0,c0=t[mask==7].T
        add(a0,h,k);add(b0,j,h);add(c0,k,j);add(h,j,k)
        old=len(t)
        t=np.vstack(parts)
        assert len(t)==old+2*n
    # Coordinate-continuous relief also crosses material seams and UV islands.
    stone='olongr' in key or key.startswith('rock_')
    cloth=key.startswith(('cape_','mantle_','vent_','coat_','sleeve_','trouser'))
    if stone or cloth:
        x,y,z=v[:,:3].T.copy()
        if stone:
            v[:,0]+=.0017*np.sin(y*64+z*28)*np.cos(z*47-x*23)
            v[:,2]+=.002*np.sin(x*52-y*31)*np.cos(z*33+y*63)
        else:
            v[:,2]+=.0025*np.sin(x*45+np.sin(9*y)+z*8)*np.cos(y*7)
        p=v[t,:3]
        cross=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
        summed=np.zeros_like(v[:,:3])
        for col in t.T:np.add.at(summed,col,cross)
        smooth=unit(summed)
        use=dot(smooth,v[:,3:6])>.91
        v[use,3:6]=unit(.65*v[use,3:6]+.35*smooth[use])
    # Isolate discontinuities at tight folds. A shared vertex normal can
    # point into an adjacent small face even with correct index winding.
    p=v[t,:3]
    face=np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0])
    assert np.all(dot(face,face)>0)
    repair=dot(face,v[t,3:6].sum(1))<=0
    if repair.any():
        local=v[t[repair]].copy()
        local[:,:,3:6]=unit(face[repair])[:,None,:]
        t[repair]=np.arange(len(local)*3).reshape(-1,3)+len(v)
        v=np.vstack((v,local.reshape(-1,v.shape[1])))
    assert np.isfinite(v).all()
    return v,t

def bake():
    from races import sculpt
    sculpt(root/"Atelier.glb")
    with (root/'Atelier.glb').open('rb') as f:
        f.seek(12)
        src=json.loads(f.read(struct.unpack('<II',f.read(8))[0]))
        f.read(8)
        buf=f.read()
    out={k:src[k] for k in ['asset','extensionsUsed','materials']}
    out.update(scene=0,scenes=[{'nodes':[]}],meshes=[],nodes=[],accessors=[],bufferViews=[])
    blob=bytearray()
    def read(i):
        acc=src['accessors'][i]
        view=src['bufferViews'][acc['bufferView']]
        assert 'byteStride' not in view
        return np.frombuffer(buf,dtype={5126:'<f4',5123:'<u2',5125:'<u4'}[acc['componentType']],offset=view.get('byteOffset',0)+acc.get('byteOffset',0),count=acc['count']*{'SCALAR':1,'VEC3':3,'VEC2':2}[acc['type']]).reshape(acc['count'],-1)
    def write(arr,role):
        idx=role=='indices'
        dtype=('<u2' if arr.max()<65535 else '<u4') if idx else '<f4'
        data=arr.astype(dtype).tobytes()
        i=len(out['accessors'])
        out['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=len(data),target=34963 if idx else 34962))
        blob.extend(data);blob.extend(bytes(-len(blob)%4))
        acc=dict(bufferView=i,componentType={'<u2':5123,'<u4':5125,'<f4':5126}[dtype],count=len(arr),type='SCALAR' if idx else 'VEC'+str(arr.shape[1]))
        if role=='POSITION':acc.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
        out['accessors'].append(acc)
        return i
    for node in src['nodes']:
        key=node['name']
        goal=target(key)*1000
        if not goal:continue
        mesh=src['meshes'][node['mesh']]
        ps=mesh['primitives']
        total=sum(src['accessors'][p['indices']]['count']//3 for p in ps)
        if total>=goal:continue
        pieces=[]
        for p in ps:
            attr=p['attributes']
            v=np.hstack([read(attr[k]) for k in ('POSITION','NORMAL','TEXCOORD_0') if k in attr])
            t=read(p['indices']).reshape(-1,3).astype('int32')
            v,t=refine(v,t,round(goal*len(t)/total),key)
            attrs={'POSITION':write(v[:,:3],'POSITION'),'NORMAL':write(v[:,3:6],'NORMAL')}
            if v.shape[1]==8:attrs['TEXCOORD_0']=write(v[:,6:],'TEXCOORD_0')
            pieces.append(dict(attributes=attrs,indices=write(t.ravel(),'indices'),material=p['material']))
        i=len(out['nodes'])
        out['nodes'].append(dict(name=key,mesh=i))
        out['scenes'][0]['nodes'].append(i)
        out['meshes'].append(dict(name=key,primitives=pieces))
        print(key,total,goal,sum(out['accessors'][p['indices']]['count']//3 for p in pieces),flush=True)
    out['buffers']=[dict(byteLength=len(blob))]
    header=json.dumps(out,separators=(',',':')).encode()
    header+=b' '*(-len(header)%4)
    with (root/'Champions.glb').open('wb') as f:
        f.write(struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(blob),len(header),b'JSON'))
        f.write(header);f.write(struct.pack('<I4s',len(blob),b'BIN\0'));f.write(blob)
if __name__=='__main__':bake()
