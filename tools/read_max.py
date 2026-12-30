"""Reads shapes, places and picture coordinates out of a 3ds Max file (Editable Poly objects
named desk1, desk2...), without 3ds Max. Needs numpy and olefile.
    python3 tools/read_max.py old_desk.max out.json"""
import json
import numpy as np
import olefile,struct,zlib,gzip,sys
o=olefile.OleFileIO(sys.argv[1]); names=o.listdir()
def rd(n):
    b=o.openstream(n).read()
    return gzip.decompress(b) if b[:2]==b'\x1f\x8b' else b
def parse(b,s=0,e=None,depth=0):
    e=len(b) if e is None else e; out=[]
    while s+6<=e:
        t,l=struct.unpack_from('<HI',b,s); h=6
        if l==0: l=struct.unpack_from('<Q',b,s+6)[0]; h=14; cont=l>>63; l&=(1<<63)-1
        else: cont=l>>31; l&=0x7fffffff
        if l<h or s+l>e: return None
        out.append((t,parse(b,s+h,s+l,depth+1) if cont else b[s+h:s+l],cont)); s+=l
    return out
b=rd([n for n in names if n[0].startswith("Scene")][0]); R=parse(b)[0][1]
cl=parse(rd([n for n in names if n[0].startswith("ClassDirectory3")][0])); C=[next((x[1].decode('utf-16le') for x in k if x[0]==0x2042),'?') for t,k,c in cl]
N=lambda i:C[R[i][0]] if R[i][0]<len(C) else hex(R[i][0])
g=lambda ch,t:[x[1] for x in ch if x[0]==t]
def refs(i):
    for t in (0x2034,0x2035):
        r=g(R[i][1],t)
        if r: v=struct.unpack('<%di'%(len(r[0])//4),r[0]); return list(v) if t==0x2034 else [v[k+1] for k in range(1,len(v)-1,2)]
    return []
def val(i):
    for t,x,c in R[i][1]:
        if t==0x7127:
            for tt,y,cc in x:
                if tt==0x2501: return struct.unpack('<f',y)[0]
        if t==0x2501: return struct.unpack('<f',x[:4])[0]
    return 0.0
def tm(i):
    p=[r for r in refs(i) if 0<=r<len(R)]; M=np.eye(4); pos=[r for r in p if "Position" in N(r)][0]; rot=[r for r in p if "Euler" in N(r)][0]; sc=[r for r in p if "Scale" in N(r)][0]
    e=[val(r) for r in refs(rot)[:3]]; s=struct.unpack('<3f',g(R[sc][1],0x2505)[0][:12]) if g(R[sc][1],0x2505) else (1,1,1); t=[val(r) for r in refs(pos)[:3]]
    c,q=np.cos(e),np.sin(e); X=np.array([[1,0,0],[0,c[0],-q[0]],[0,q[0],c[0]]]); Y=np.array([[c[1],0,q[1]],[0,1,0],[-q[1],0,c[1]]]); Z=np.array([[c[2],-q[2],0],[q[2],c[2],0],[0,0,1]])
    M[:3,:3]=Z@Y@X@np.diag(s); M[:3,3]=t; return M,(t,np.degrees(e).round(1).tolist(),s)
def poly(i):
    ch=dict((x[0],x[1]) for x in reversed(g(R[i][1],0x8fe)[0]) if x[0] in(0x100,0x11a)); d=ch[0x100]; n,=struct.unpack_from('<I',d); o=4; V=[]
    for k in range(n):
        f,=struct.unpack_from('<I',d,o); o+=4
        if f&2: V.append(None); 
        else: V.append(struct.unpack_from('<3f',d,o)); o+=12
    assert o==len(d),(o,len(d),"verts")
    d=ch[0x11a]; n,=struct.unpack_from('<I',d); o=4; F=[]
    for k in range(n):
        q,=struct.unpack_from('<I',d,o); o+=4; v=struct.unpack_from('<%dI'%q,d,o); o+=4*q; f,=struct.unpack_from('<H',d,o); o+=2
        if f&1: o+=4
        if f&8: o+=2
        if f&0x10: o+=4
        if f&0x20: o+=8*max(0,q-3)
        F.append(v)
    assert o==len(d),(o,len(d),"faces",hex(f))
    chan=None; UV={}; cur=None
    for t,x,c in g(R[i][1],0x8fe)[0]:
        if t==0x124: cur=struct.unpack('<I',x)[0]
        if t==0x128 and not c: m,=struct.unpack_from('<I',x); UV[cur]=[np.frombuffer(x,np.float32,m*3,4).reshape(-1,3)[:,:2]]
        if t==0x12b and cur in UV:
            o=0; L=[]
            while o<len(x): q,=struct.unpack_from('<I',x,o); L.append(struct.unpack_from('<%dI'%q,x,o+4)); o+=4+4*q
            UV[cur].append(L)
    return V,F,UV
out=[]; par=None
for i,(t,ch,c) in enumerate(R):
    if N(i)=="Node":
        nm=g(ch,0x962)[0].decode('utf-16le'); rr=refs(i)
        ctl=[r for r in rr if 0<=r<len(R) and N(r)=="Position/Rotation/Scale"][0]; M,info=tm(ctl)
        if nm=="desk": par=M; print("parent",info)
        if nm.startswith("desk") and nm!="desk":
            ob=next(r for r in rr if 0<=r<len(R) and (N(r)=="Editable Poly" or N(r)=="0x2032")); base=ob
            mods=[N(r) for r in refs(ob) if 0<=r<len(R)] if N(ob)=="0x2032" else []
            while N(base)!="Editable Poly": base=next(r for r in refs(base) if 0<=r<len(R) and N(r) in("Editable Poly","0x2032"))
            V,F,UV=poly(base); u=UV[1] if 1 in UV else next(iter(UV.values())); W=(par@M)
            P=np.array([v if v else (0,0,0) for v in V]); P=(np.c_[P,np.ones(len(P))]@W.T)[:,:3]
            print(nm,len(V),len(F),len(u[1]),mods,info[0],info[1],P.min(0).round(1),P.max(0).round(1)); out.append(dict(name=nm,v=P.tolist(),f=[list(x) for x in F],uv=u[0].tolist(),uf=[list(x) for x in u[1]]))
json.dump(out,open(sys.argv[2],"w"))
