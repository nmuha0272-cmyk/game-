"""Splits "Retro Horror - Puzzle Item Pack" (by josuecandela, CC-BY-4.0) into one
small .glb per item: centered, real size in meters, lying flat.
Needs: pip install usd-core trimesh pillow numpy
    python3 tools/convert_item_pack.py <unzipped .usdz folder>"""
import colorsys, os, sys
import numpy as np, trimesh
from PIL import Image
from pxr import Usd, UsdGeom, UsdShade
src=sys.argv[1]; out="assets/models/item_pack/"
# material -> (file name, its longest side in meters)
# (The pack mixes up some color names: its "GemRed" is blue. These names are what you SEE.)
NAMES={"Gear":("gear",.16),"BakedBatteryA":("battery",.09),"CardBlue":("keycard_blue",.09),"CardRed":("keycard_red",.09),"CardYellow":("keycard_yellow",.09),
 "CardSecurity":("keycard_security",.09),"Crank":("crank",.3),"FloppyRed":("floppy_disk",.094),"FloppyBlue":("floppy_red",.094),"FloppyYellow":("floppy_yellow",.094),
 "GemRed":("gem_blue",.1),"GemBlue":("gem_red",.1),"GemYellow":("gem_yellow",.1),"GemGreen":("gem_green",.1),"ZippoChrome":("lighter_chrome",.06),"ZippoBrass":("lighter_brass",.06),
 "ZippoFlowers":("lighter_flowers",.06),"SmallKey":("brass_key",.075),"USBKeyMetal":("usb_blue",.06),"USBKeyMetalBlue":("usb_red",.06),"USBKeyRed":("usb_yellow",.06),
 "USBKeyYellow":("usb_metal",.06),"Valve":("valve",.36)}
def hue(im,h):
    a=np.asarray(im.convert("HSV")).copy(); a[...,0]=np.where(a[...,1]>60,h,a[...,0]); return Image.fromarray(a,"HSV").convert("RGB")
def save(name,v,f,uv,im,size):
    glow=dict(emissiveTexture=im,emissiveFactor=(.5,.5,.5)) if name.startswith("gem") else {}
    c=v-v.mean(axis=0); _,_,ax=np.linalg.svd(c,full_matrices=False)          # its own directions: long, middle, thin
    if np.linalg.det(ax)<0: ax[2]*=-1
    p=c@ax.T; p=np.stack([p[:,1],p[:,2],p[:,0]],axis=1)                      # thin side up, long side along Z
    p-=(p.max(axis=0)+p.min(axis=0))/2; p*=size/np.ptp(p,axis=0).max()
    mat=trimesh.visual.material.PBRMaterial(baseColorTexture=im,metallicFactor=0.0,roughnessFactor=.55,doubleSided=True,name=name,**glow)
    m=trimesh.Trimesh(p,f,process=False,visual=trimesh.visual.TextureVisuals(uv=uv,material=mat))
    m.vertex_normals; m.export(out+name+".glb"); print(name,np.ptp(p,axis=0).round(3),len(f))
st=Usd.Stage.Open(src+"/scene.usdc"); cache=UsdGeom.XformCache()
for prim in st.Traverse():
    if not prim.IsA(UsdGeom.Mesh): continue
    kind=UsdShade.MaterialBindingAPI(prim).ComputeBoundMaterial()[0].GetPath().name
    tex=f"{src}/0/{kind}_baseColor.jpg"
    if kind not in NAMES or not os.path.exists(tex): print("skipped",kind); continue
    g=UsdGeom.Mesh(prim); M=np.array(cache.GetLocalToWorldTransform(prim)); pts=np.array(g.GetPointsAttr().Get(),dtype=float)
    pts=(np.c_[pts,np.ones(len(pts))]@M)[:,:3]
    st_=next(q for q in UsdGeom.PrimvarsAPI(prim).GetPrimvars() if "ex" in q.GetTypeName().type.typeName or q.GetName().split(":")[-1] in ("st","st0","UVMap")); uv=np.array(st_.ComputeFlattened(),dtype=float); idx=np.array(g.GetFaceVertexIndicesAttr().Get()); cnt=g.GetFaceVertexCountsAttr().Get()
    tris=[];c=0; pervert=len(uv)==len(pts)
    for n in cnt:
        for k in range(1,n-1): tris.append((c,c+k,c+k+1))
        c+=n
    tris=np.array(tris)
    if pervert: v,f,u=pts,idx[tris],uv
    else: v,f,u=pts[idx],tris,uv
    u=u.copy(); im=Image.open(tex).convert("RGB"); name,size=NAMES[kind]
    save(name,v,f,u,im,size)
    if name=="keycard_blue": save("keycard_green",v,f,u,hue(im,85),size)   # (the pack has no green one)
