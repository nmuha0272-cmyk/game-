"""Draws the pictures for the station gate (pine branches, rusted sign, dirt road) and the
red computer screens. Run from the project folder: python3 tools/make_gate_textures.py fonts-folder
(the folder needs Oswald-Bold.ttf and IBMPlexMono-400.ttf)"""
import numpy as np,sys
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from scipy.ndimage import gaussian_filter as g
S=sys.argv[1]; O="assets/textures/gate/"; r=np.random.default_rng(5)
F=lambda n,s: ImageFont.truetype(f"{S}/{n}",s)
# pine bough
W,H=512,1024; im=Image.new("RGBA",(W*2,H*2),(20,30,20,0)); d=ImageDraw.Draw(im)
def twig(x,y,an,l,lev):
    n=int(l/7); px,py=x,y
    for i in range(n):
        q=i/n; nx,ny=px+np.sin(an)*7,py-np.cos(an)*7; d.line([px,py,nx,ny],fill=(52,38,26,255),width=max(2,int((7 if lev==0 else 4)*(1-q)))); px,py=nx,ny; an+=r.normal()*.02
        if lev==0 and i>6 and i%7==0:
            for s in(-1,1): twig(px,py,an+s*r.uniform(.75,1.05),(1-q)**.75*430*r.uniform(.75,1.1)+40,1)
        for s in(-1,1):
            for _ in range(2):
                a=an+s*r.uniform(.45,1.05); L=r.uniform(26,46)*(1 if lev else .8); c=r.uniform(.6,1.25); d.line([px,py,px+np.sin(a)*L,py-np.cos(a)*L],fill=(int(38*c),int(62*c),int(40*c),255),width=3)
twig(W,H*2-6,0,H*2-120,0); im=im.resize((W,H),Image.LANCZOS); a=np.asarray(im).copy(); m=a[...,3]<20; a[m,:3]=(34,54,36); Image.fromarray(a).save(O+"pine.png")
# faded, rusted sign
W,H=1400,800; n=lambda s,sh=(H,W):(lambda q:(q-q.min())/np.ptp(q))(g(r.standard_normal(sh),s))
b=np.ones((H,W,3))*np.array([.62,.63,.56]); im=Image.fromarray((b*255).astype("uint8")); d=ImageDraw.Draw(im); import glob
fs=[f.split("/")[-1] for f in glob.glob(S+"/*.ttf")]; big=next((f for f in fs if "swald" in f),fs[0])
def ct(y,t,s,c): f=F(big,s); w=d.textlength(t,font=f); d.text(((W-w)/2,y),t,font=f,fill=c)
d.rectangle([28,28,W-28,H-28],outline=(28,44,60),width=10); ct(95,"BLACKWATER",228,(10,22,36)); ct(365,"WEATHER STATION",140,(10,22,36)); d.rectangle([28,590,W-28,H-28],fill=(116,34,26)); ct(618,"U.S. GOVERNMENT PROPERTY  -  KEEP OUT",66,(196,190,170))
b=np.asarray(im)/255.; fade=n(60)*.45+.2; b=b*(1-fade[...,None]*.5)+np.array([.55,.55,.5])*fade[...,None]*.5
edge=np.minimum.reduce([np.arange(W)[None]*np.ones((H,1)),np.arange(W)[::-1][None]*np.ones((H,1)),np.arange(H)[:,None]*np.ones((1,W)),np.arange(H)[::-1][:,None]*np.ones((1,W))])/90.
rust=np.clip((n(22)*.6+n(5)*.4-.70+.30*np.exp(-edge))*9,0,1); run=g(rust,(45,1.5))*1.6; b*=(1-.45*np.clip(run,0,1))[...,None]*np.array([1,.93,.85])
rc=np.array([.30,.13,.06])*(.5+1.0*n(3))[...,None]; b=b*(1-rust[...,None])+rc*rust[...,None]; b*=(.75+.35*n(9))[...,None]
Image.fromarray((np.clip(b,0,1)*255).astype("uint8")).save(O+"sign.png")
# dirt road strip with two wheel tracks and puddles
N=1024; gr=np.asarray(Image.open("assets/textures/ground_albedo.jpg").convert("RGB").resize((N,N)),np.float32)/255
x=np.linspace(-1,1,N)[None]; tr=np.exp(-((np.abs(x)-.42)/.13)**2)*(.75+.5*n(40,(N,N))); nn=n(2,(N,N))*.5+n(14,(N,N))*.5
c=np.array([.20,.155,.115])*(.55+.9*nn[...,None])*(.7+.6*gr.mean(-1,keepdims=True)/gr.mean()); c*=(1-.42*tr[...,None]); grass=np.clip((np.exp(-(x/.12)**2)*.9+np.clip(np.abs(x)-.8,0,1)*4)*(n(6,(N,N))*2-.75),0,1)[...,None]; c=c*(1-grass)+np.array([.10,.12,.06])*(.5+nn[...,None])*grass
Image.fromarray((np.clip(c,0,1)*255).astype("uint8")).save(O+"dirt.png"); wet=np.clip(tr*1.5*n(25,(N,N))*1.6-.45,0,1); Image.fromarray((np.clip(.95-.85*wet,0,1)*255).astype("uint8")).save(O+"dirt_r.png")
# red screens
L=["> SITE 12 ONLINE","> LAST LOGIN 11/02/1999","> HELLO ELI","> HELLO ELI","> SUBJECT 7: LOOSE","> DO NOT TURN AROUND","> I CAN SEE YOU","> ETHAN IS STILL HERE","> DOOR 4 LOCKED","> DOOR 5 LOCKED","> WHERE ARE YOU GOING","> STAY","> STAY","> STAY"]
A=Image.new("L",(2048,1024)); 
for k in range(8):
    s=Image.new("L",(512,512)); d=ImageDraw.Draw(s)
    if k==3:
        for i,t in enumerate(["HELLO","ELI"]): f=F(big,190); w=d.textlength(t,font=f); d.text(((512-w)/2,20+i*220),t,font=f,fill=255)
    elif k==6: f=F(big,300); w=d.textlength("STAY",font=f); f=F(big,int(300*460/w)); w=d.textlength("STAY",font=f); d.text(((512-w)/2,110),"STAY",font=f,fill=255)
    else:
        f=F("IBMPlexMono-400.ttf",34); off=r.integers(0,len(L))
        for i in range(11): t=L[(off+i)%len(L)] if r.random()<.62 else "".join(r.choice(list("0123456789ABCDEF#%/"),r.integers(8,22))); d.text((20,18+i*44),t,font=f,fill=255 if i%3 else 190)
    A.paste(s,(k%4*512,k//4*512))
A.save(O+"screens.png")
