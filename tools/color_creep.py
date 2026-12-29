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
out=albedo*rgb(1.22,.93,.86)                                         # warmer skin
out=mix(out,light[...,None]*rgb(1.28,.70,.62),step(.35,.95,thin)*.55)      # thin skin is pinker
out=mix(out,light[...,None]*rgb(.98,.66,1.10),step(.56,.74,clouds)*.55)    # purple bruises
out=mix(out,light[...,None]*rgb(1.12,1.02,.52),step(.60,.80,noise(12))*.35) # sickly yellow
out=mix(out,light[...,None]*rgb(1.05,.35,.42),step(.62,.30,ao)*.6)         # red in the folds
tips=step(.90,.955,thin)                                             # hands, feet and mouth
blood=tips*step(.34,.60,fine*.55+clouds*.45)
blood=np.maximum(blood,step(.70,.76,fine)*step(.55,.7,clouds)*.8)    # splashes everywhere else
out*=.84
out=mix(out,rgb(.34,.012,.012)*(.55+light[...,None]),blood*.88)
Image.fromarray((np.clip(out,0,1)*255).astype(np.uint8)).save(sys.argv[4])
Image.fromarray((blood*255).astype(np.uint8)).save(sys.argv[4].replace(".png","_blood.png"))
