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
LEVEL={"keycard_green":("FACILITIES","1",(36,120,52)),"keycard_yellow":("SECURITY","2",(196,146,24)),"keycard_red":("ELEVATOR","3",(140,18,22)),"keycard_blue":("LEVEL B","4",(28,66,140))}
def card_picture(name):
    """Our own printed design for the card: front on the left half, back on the right."""
    from PIL import ImageDraw, ImageFont, ImageFilter
    font=lambda s: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",s)
    title,num,c=LEVEL[name]; W,H=1000,600; im=Image.new("RGB",(2*W,H),c); k=ImageDraw.Draw(im); white=(236,232,220); dark=(14,14,17); soft=tuple(int(x*.72) for x in c)
    k.polygon([(560,0),(W,0),(W,H),(300,H)],fill=soft); k.rectangle((0,0,W,112),fill=dark); k.text((44,30),"BLACKWATER STATION 7",font=font(48),fill=white)
    k.text((W-48,H-36),num,font=font(250),fill=tuple(int(x*.5+118) for x in c),anchor="rs")
    k.rounded_rectangle((60,190,260,345),20,fill=(212,178,88),outline=dark,width=5); [k.line((60,y,260,y),fill=dark,width=5) for y in(241,294)]; k.line((160,190,160,345),fill=dark,width=5)
    k.text((310,180),title,font=font(92),fill=white); k.text((314,292),"ACCESS CARD",font=font(44),fill=white); k.text((60,440),"PROPERTY OF U.S. GOVERNMENT",font=font(28),fill=white)
    for x in range(60,600,11): k.rectangle((x,490,x+(6 if (x*7)%4 else 2),555),fill=dark)
    k.rectangle((W,70,2*W,190),fill=(20,20,22)); k.rectangle((W+60,250,2*W-60,330),fill=(226,222,208)); k.text((W+80,268),"A. Calloway",font=font(40),fill=(40,44,90)); k.text((W+60,380),"IF FOUND, DO NOT RETURN TO SITE.",font=font(34),fill=white)
    rng=np.random.default_rng(ord(num)); a=np.asarray(im).astype(float)
    for _ in range(140):                       # scratches and grime
        x,y=rng.integers(0,2*W),rng.integers(0,H); d=ImageDraw.Draw(im); L=rng.integers(20,190); t=rng.uniform(-.5,.5); d.line((x,y,x+L,y+L*t),fill=tuple(int(v*.6+70) for v in c),width=1)
    return im.filter(ImageFilter.GaussianBlur(.6))
def card_mesh(name,p,f):
    """The same card, but each big face gets its half of our picture."""
    P=p[f].reshape(-1,3); F=np.arange(len(P)).reshape(-1,3); n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); lo,hi=P.min(0),P.max(0)
    a=(P[:,2]-lo[2])/(hi[2]-lo[2]); v=(P[:,0]-lo[0])/(hi[0]-lo[0]); top=np.repeat(n[:,1]>=0,3)
    return P,F,np.stack([np.where(top,.5*a,1-.5*a),v],axis=1),card_picture(name)
def save(name,v,f,uv,im,size):
    glow=dict(emissiveTexture=im,emissiveFactor=(.5,.5,.5)) if name.startswith("gem") else {}
    c=v-v.mean(axis=0); _,_,ax=np.linalg.svd(c,full_matrices=False)          # its own directions: long, middle, thin
    if np.linalg.det(ax)<0: ax[2]*=-1
    p=c@ax.T; p=np.stack([p[:,1],p[:,2],p[:,0]],axis=1)                      # thin side up, long side along Z
    p-=(p.max(axis=0)+p.min(axis=0))/2; p*=size/np.ptp(p,axis=0).max()
    if name in LEVEL: p,f,uv,im=card_mesh(name,p,f)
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
