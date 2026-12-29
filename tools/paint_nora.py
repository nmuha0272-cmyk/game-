"""Paints Megane's colours from her helper pictures. args: images-folder tool-results-folder out"""
import sys,glob
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, zoom
I,T,O=sys.argv[1:4]; N=1024; rng=np.random.default_rng(8)
def t(h,m="RGB"): return np.asarray(Image.open(glob.glob(f"{T}/image-{h}*")[0]).convert(m).resize((N,N),Image.LANCZOS),np.float32)/255
def i(n,m="RGB"): return np.asarray(Image.open(glob.glob(f"{I}/{n}.*")[0]).convert(m).resize((N,N),Image.LANCZOS),np.float32)/255
def cloud(s): a=blur(rng.standard_normal((N,N)),s); return (a-a.min())/np.ptp(a)
def save(n,a,q=92): Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).save(f"{O}/{n}",quality=q)
ss=lambda a,b,x:(lambda k:k*k*(3-2*k))(np.clip((x-a)/(b-a),0,1))
SKIN=np.array([.80,.60,.50])
def skin(detail,ao):
    v=(detail-np.median(detail)); c=SKIN*(1+.10*(cloud(40)[...,None]-.5)+.07*(cloud(3)[...,None]-.5)-.35*v[...,None])
    c[...,1:]*=(1-.06*cloud(18))[...,None]; return c*(1-.75*(1-ao))[...,None]
bcb=t("5167"); mask=t("7fb3","L"); spec=t("c751","L"); ao=t("e539","L"); hd=t("ba15","L"); nm=t("9ac6")
c=skin(blur(hd,1),ao)
inside=bcb.min(-1)<.98; b=np.where(inside[...,None],bcb,.5)
ov=np.where(c<.5,2*c*b,1-2*(1-c)*(1-b)); c=c*.62+ov*.38                       # nostrils, eyelids, tiny veins
yy,xx=np.mgrid[0:N,0:N]/N
lips=ss(.70,.50,blur(mask,1.2))*((yy>.482)&(yy<.548)&(xx>.43)&(xx<.57)); lips=blur(lips,1.5)
crease=np.clip((b[...,0]-b[...,1])*3,0,1)*lips
c=c*(1-lips[...,None]*.8)+np.array([.62,.31,.29])*(.85+.3*cloud(2)[...,None])*lips[...,None]*.8; c*=(1-.65*crease)[...,None]
brow=((yy>.30)&(yy<.348)&(xx>.355)&(xx<.645)&(abs(xx-.5)>.017)); brow=blur(ss(.64,.52,blur(mask,1))*brow,2)
hair=ss(.42,.60,blur(rng.standard_normal((N,N)),(2.6,.7))*1.6+.5)
bm=np.clip(brow*(.5+.4*blur(hair,.8)),0,1)*.62; c=c*(1-bm[...,None])+np.array([.13,.08,.055])*bm[...,None]
blush=np.exp(-(((abs(xx-.5)-.105)/.05)**2+((yy-.43)/.04)**2)); c*=1-blush[...,None]*np.array([0,.045,.04])
import json,os
if os.path.exists(O+"/../cap.json"):
    from scipy.interpolate import griddata
    q=np.array(json.load(open(O+"/../cap.json"))); d=griddata(q[:,:2],q[:,2],(xx,1-yy),method="linear",fill_value=.05).astype(np.float32)
    h=blur(rng.standard_normal((N,N)),(7,.8)); h/=h.std(); k=ss(.013,.001,blur(d,7)+.0013*h)[...,None]*.93
    c=c*(1-k)+np.array([.10,.062,.045])*(1+.12*h.clip(-2,2)[...,None])*k
save("head.jpg",c); save("head_n.png",np.where((nm.min(-1)>.95)[...,None],[.5,.5,1],nm))
r=np.clip(.62-.25*lips+.12*(hd-.45),.2,.9); save("head_r.jpg",np.dstack([ao,r,0*r]))
save("arm.jpg",skin(blur(t("8aa9","L"),1),t("2385","L"))); save("body.jpg",skin(np.full((N,N),.5),np.ones((N,N))))
nail=i(104,"L"); save("nails.jpg",np.array([.78,.55,.49])*(.55+.45*nail)[...,None])
# clothes: ribbed dark green-gray top, dark jeans
ao=i(77,"L"); top=yy<.288; right=(xx>.69)&(yy<.216)|(yy<.288)&(xx<.68); cl=np.where(right[...,None],[.20,.235,.205],[.115,.13,.165])
cl=cl*(.35+.75*ao[...,None])*(1+.35*(cloud(30)[...,None]-.5)+.12*(cloud(1)[...,None]-.5)); mud=ss(.80,1.0,yy+.12*(cloud(14)-.5))*(yy>.3)
cl=cl*(1-.55*mud[...,None])+np.array([.13,.10,.07])*mud[...,None]*.55; save("cloth.jpg",cl); save("cloth_r.jpg",np.dstack([ao,.72+.2*ao,0*ao]))
sh=i(71,"L"); save("shoes.jpg",np.array([.10,.075,.06])*(.6+.9*sh)[...,None]*(1+.3*(cloud(9)[...,None]-.5))); 
# eyes: the real white of the eye + a brown iris
w=t("c148"); rr=np.hypot(xx-.5,yy-.5); an=np.arctan2(yy-.5,xx-.5); R=.122
st=np.interp((an+np.pi)/(2*np.pi)*720,np.arange(721),blur(rng.random(721),1.2,mode="wrap")); st=(st-st.min())/np.ptp(st)
iris=np.array([.30,.17,.08])*(.55+.9*st)[...,None]*(1.25-.8*ss(.75,1,rr/R)[...,None]); iris*=(1-ss(.055,.045,rr))[...,None]
w=w*np.array([1.0,1.02,1.03])*.5+np.array([.84,.80,.76])*.5; k=ss(R*1.05,R*.93,rr)[...,None]; save("eye.jpg",w*(1-k)+iris*k)
gm=i(89); tooth=ss(.25,.45,gm[...,1]) ; save("teeth.jpg",np.array([.72,.67,.58])*np.ones((N,N,1)))
# hair: dark at the roots, lighter tips; gaps between the strands near the ends
for name,flow,idm,root in (("hair_long",67,68,69),("hair_bangs",60,61,62)):
    fl,ids,ro=i(flow),i(idm,"L"),i(root,"L"); on=(fl.min(-1)<.93).astype(np.float32); d=blur(on,3)
    s1=blur(rng.standard_normal((N,N)),(60,.8)); s1=(s1-s1.mean())/s1.std(); tip=ss(.05,1,ro)
    a=ss(.45,.8,d)*ss(-1.7,-.9,s1-1.1*tip*(1.2-d)-2.2*(1-ss(.5,.98,d))); down=blur(on[::-1].cumsum(0)[::-1],2)/N; a*=ss(-1.2,.2,s1+22*down-1.2)
    col=(np.array([.105,.062,.042])*(1-tip[...,None])+np.array([.24,.145,.09])*tip[...,None])*(.7+.55*ids[...,None])*(1+.22*s1.clip(-2,2)[...,None])
    save(name+".png",np.dstack([col,a]))
W=Image.new("RGB",(N*2,N)); 
for k,n in enumerate(["head.jpg","cloth.jpg","eye.jpg","hair_long.png","hair_bangs.png","arm.jpg","shoes.jpg","nails.jpg"]):
    im=Image.open(f"{O}/{n}").resize((512,512)); g=Image.new("RGB",(512,512),(120,130,140)); g.paste(im,(0,0),im if im.mode=="RGBA" else None); W.paste(g,(k%4*512,k//4*512))
W.save(O+"/../tex.jpg")
