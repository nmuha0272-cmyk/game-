"""Paints color onto the Creep's skin: pink flesh, purple veins and bruises,
bloody hands, feet and mouth. Needs numpy and pillow.
    python3 tools/color_creep.py <albedo> <thickness> <ao> <out.png>"""
import sys
import numpy as np
from PIL import Image, ImageFilter
N=2048
load=lambda p,m: np.asarray(Image.open(p).convert(m).resize((N,N),Image.LANCZOS),dtype=np.float32)/255
albedo,thin,ao=load(sys.argv[1],"RGB"),load(sys.argv[2],"L"),load(sys.argv[3],"L")
rng=np.random.default_rng(7)
def noise(cells):
    a=Image.fromarray((rng.random((cells,cells))*255).astype(np.uint8)).resize((N,N),Image.BICUBIC)
    return np.asarray(a,dtype=np.float32)/255
def step(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
mix=lambda a,b,t: a*(1-t[...,None])+b*t[...,None]
rgb=lambda *c: np.array(c,dtype=np.float32)
light=albedo.mean(axis=2)
clouds=noise(9)*.6+noise(24)*.4
fine=noise(70)*.5+noise(180)*.5
grey=light[...,None]
out=albedo*rgb(1.02,.90,.80)                                         # dead, waxy skin
out=mix(out,grey*rgb(1.10,.72,.62),step(.45,.98,thin)*.55)           # thin skin: raw meat shows through
out=mix(out,grey*rgb(.70,.56,.72),step(.52,.72,clouds)*.65)          # big old bruises
out=mix(out,grey*rgb(.86,.86,.46),step(.60,.80,noise(12))*.45)       # rot
out=mix(out,grey*rgb(.62,.20,.22),step(.70,.30,ao)*.75)              # dark red in every fold
ridge=1-np.abs(noise(16)*.65+noise(38)*.35-.5)*2                     # veins: thin winding lines
veins=step(.955,.992,ridge)*step(.35,.7,noise(6))
out=mix(out,grey*rgb(.34,.24,.42),veins*.8)
pores=noise(420); out*=(.86+.28*pores)[...,None]                     # rough, not smooth plastic
tips=step(.90,.955,thin)                                             # hands, feet and mouth
blood=tips*step(.34,.60,fine*.55+clouds*.45)
blood=np.maximum(blood,step(.70,.76,fine)*step(.55,.7,clouds)*.8)    # splashes everywhere else
out*=.78
out=mix(out,rgb(.24,.008,.008)*(.55+light[...,None]),blood*.88)
Image.fromarray((np.clip(out,0,1)*255).astype(np.uint8)).save(sys.argv[4])
# How wet each part is: blood and folds shine, dry skin doesn't (white = rough).
rough=np.clip(.66-.20*step(.6,.3,ao)-.42*blood-.12*step(.6,.95,thin)+.16*(pores-.5),.12,1)
Image.fromarray((rough*255).astype(np.uint8)).save(sys.argv[4].replace(".png","_wet.png"))
Image.fromarray((blood*255).astype(np.uint8)).save(sys.argv[4].replace(".png","_blood.png"))
