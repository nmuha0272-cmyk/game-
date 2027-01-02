"""Sculpts the furniture and mess for Chapter 1's rooms (assets/models/set/*.obj):
beds, blankets, bodies under sheets, folders, lab glass, papers, rubble.
Sizes are in meters. Needs numpy.  python3 tools/make_set_dressing.py"""
import numpy as np, math
OUT="assets/models/set/"; rng=np.random.default_rng(12)
class M:
    def __init__(s): s.v=[];s.f=[]
    def add(s,v,f):
        o=len(s.v); s.v+=[tuple(x) for x in v]; s.f+=[tuple(i+o for i in t) for t in f]; return s
    def box(s,c,size,yaw=0,pitch=0,roll=0,bevel=0):
        x,y,z=[a/2 for a in size]; b=min(bevel,x*.9,y*.9,z*.9)
        if b<=0: P=np.array([(i*x,j*y,k*z) for i in(-1,1) for j in(-1,1) for k in(-1,1)],float); F=[(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)]
        else:
            P=[];n=3   # rounded box: a sphere pulled apart
            U=[]; 
            for a in range(2*n+2):
                th=math.pi*(min(a,n) if a<=n else a-1)/(2*n)
                for q in range(4*n+4):
                    ph=2*math.pi*((q-q//(n+1))/(4*n)); sy=1 if a<=n else -1
                    d=np.array([math.sin(th)*math.cos(ph),math.cos(th),math.sin(th)*math.sin(ph)]); qd=q//(n+1); sx=1 if qd in(0,3) else -1; sz=1 if qd in(0,1) else -1
                    P.append(d*b+np.array([sx*(x-b),sy*(y-b),sz*(z-b)]))
            P=np.array(P);w=4*n+4;F=[]
            for a in range(2*n+1):
                for q in range(w): i=a*w+q;j=a*w+(q+1)%w; F+=[(i,j,j+w),(i,j+w,i+w)]
        cy,sy_,cp,sp,cr,sr=[g(math.radians(t)) for t in(yaw,pitch,roll) for g in(math.cos,math.sin)]
        R=np.array([[cy,0,sy_],[0,1,0],[-sy_,0,cy]])@np.array([[1,0,0],[0,cp,-sp],[0,sp,cp]])@np.array([[cr,-sr,0],[sr,cr,0],[0,0,1]])
        return s.add(P@R.T+np.array(c),F)
    def lathe(s,prof,c=(0,0,0),n=16):
        P=[(r*math.cos(2*math.pi*k/n)+c[0],y+c[1],r*math.sin(2*math.pi*k/n)+c[2]) for r,y in prof for k in range(n)]
        return s.add(P,[t for a in range(len(prof)-1) for k in range(n) for t in((a*n+k,(a+1)*n+k,(a+1)*n+(k+1)%n),(a*n+k,(a+1)*n+(k+1)%n,a*n+(k+1)%n))])
    def tube(s,a,b,r=.02,n=8):
        a,b=np.array(a,float),np.array(b,float); d=b-a; L=np.linalg.norm(d); d/=L; u=np.cross(d,[0,1,0] if abs(d[1])<.9 else [1,0,0]); u/=np.linalg.norm(u); w=np.cross(d,u)
        ring=lambda p: [p+r*(math.cos(2*math.pi*k/n)*u+math.sin(2*math.pi*k/n)*w) for k in range(n)]
        P=ring(a)+ring(b)+[a,b]; F=[t for k in range(n) for t in((k,(k+1)%n,n+(k+1)%n),(k,n+(k+1)%n,n+k),(2*n,(k+1)%n,k),(2*n+1,n+k,n+(k+1)%n))]
        return s.add(P,F)
    def cloth(s,h,x0,x1,z0,z1,nx,nz):
        xs=np.linspace(x0,x1,nx);zs=np.linspace(z0,z1,nz)
        P=[(x,h(x,z),z) for x in xs for z in zs]; return s.add(P,[t for i in range(nx-1) for j in range(nz-1) for t in((i*nz+j,i*nz+j+1,(i+1)*nz+j+1),(i*nz+j,(i+1)*nz+j+1,(i+1)*nz+j))])
    def save(s,name,smooth=True,uv=2.0):
        v=np.array(s.v);f=np.array(s.f); n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
        if smooth:
            q=np.round(v,4); _,inv=np.unique(q,axis=0,return_inverse=True); inv=inv.ravel(); acc=np.zeros((inv.max()+1,3)); [np.add.at(acc,inv[f[:,k]],n) for k in range(3)]
            vn=acc[inv]; vn/=np.linalg.norm(vn,axis=1,keepdims=True)+1e-12; fn=f
        else: vn=n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12); fn=np.repeat(np.arange(len(f))[:,None],3,axis=1)
        with open(OUT+name+".obj","w") as o:
            o.write(f"# made by tools/make_set_dressing.py\no {name}\n")
            for p in v: o.write("v %.4f %.4f %.4f\n"%tuple(p))
            for p in v: o.write("vt %.4f %.4f\n"%(p[0]*uv,p[2]*uv+p[1]*uv))
            for p in vn: o.write("vn %.3f %.3f %.3f\n"%tuple(p))
            for a,b in zip(f,fn): o.write("f "+" ".join(f"{i+1}/{i+1}/{j+1}" for i,j in zip(a,b))+"\n")
        print(name,len(f),np.ptp(v,axis=0).round(2))
g=lambda x,c,w: math.exp(-((x-c)/w)**2)
wr=[(rng.uniform(4,19),rng.uniform(4,19),rng.uniform(0,6),rng.uniform(.2,1)) for _ in range(9)]
wrinkle=lambda x,z: sum(a*math.sin(p*x+q*z+o) for p,q,o,a in wr)/5
# ---- beds (lying along Z, 0.85 x 1.95, mattress top at 0.55)
b=M()
for x in(-.42,.42):
    for z in(-.98,.98): b.tube((x,0,z),(x,.95 if z<0 else .72,z),.022)
    b.tube((x,.36,-.98),(x,.36,.98),.02)
for z,h in((-.98,.95),(.98,.72)):
    b.tube((-.42,h,z),(.42,h,z),.022); b.tube((-.42,.36,z),(.42,.36,z),.02)
    for x in(-.21,0,.21): b.tube((x,.36,z),(x,h,z),.011)
for z in np.linspace(-.8,.8,7): b.box((0,.375,z),(.82,.012,.05))
b.save("bed_frame",uv=1)
M().box((0,.465,0),(.82,.16,1.9),bevel=.05).save("mattress")
M().cloth(lambda x,z:.585+.06*max(0,1-(abs(x)/.27)**4)*max(0,1-(abs(z)/.17)**4)+.006*wrinkle(x*2,z*2),-.28,.28,-.18,.18,18,14).save("pillow")
def blanket(x,z):
    e=max(0,abs(x)-.38); top=.56+.022*wrinkle(x*1.5,z*1.5)+.05*g(z,-.42,.09)*(1+.5*math.sin(9*x)); return top-min(.34,e*3.2)+.02*math.sin(14*z+3*x)*min(1,e*8)
M().cloth(blanket,-.5,.5,-.5,.96,34,48).save("blanket")
# ---- a body under a sheet (lying along Z, head at -Z), resting on y=0
def body(x,z):
    h=0
    h=max(h,.21*g(x,0,.10)*g(z,-.80,.13))                                  # head
    h=max(h,.225*math.exp(-(abs(x)/.22)**3)*math.exp(-(abs(z+.36)/.33)**4))   # chest
    h=max(h,.17*math.exp(-(abs(x)/.2)**3)*math.exp(-(abs(z-.05)/.25)**4))     # belly
    for c in(-.1,.1): h=max(h,.145*g(x,c,.085)*math.exp(-(abs(z-.45)/.48)**6)); h=max(h,.235*g(x,c*1.05,.06)*g(z,.90,.07))   # legs, feet up
    for c in(-.27,.27): h=max(h,.10*g(x,c,.06)*math.exp(-(abs(z+.05)/.42)**4)) # arms
    e=max(0,abs(x)-.40)
    return .012+h+.010*wrinkle(x*2,z*1.5)*(1-h*2)-min(.42,e*4.0)+.025*math.sin(11*z+2*x)*min(1,e*7)
M().cloth(body,-.53,.53,-1.0,1.06,52,96).save("body_sheet")
# ---- Ethan's sleeping bag: padded in rows, half open, slept in (lying along Z, its head at -Z)
def bag(x,z):
    w=.37-.06*max(0,z-.2)**1.5; e=max(0,1-(abs(x)/w)**6); ends=max(0,1-(abs(z)/.97)**14)
    row=abs(math.sin(math.pi*(z+.97)/.155+.35*wrinkle(x*1.3,z)))**.55; open_=g(z,-.72,.30)*max(0,1-(abs(x-.05)/.26)**4)
    return .004+e*ends*(.085+.055*row+.03*wrinkle(x*1.6,z*1.2)+.05*g(x,-.1,.16)*g(z,.15,.5)-.075*open_)
M().cloth(bag,-.42,.42,-1.0,1.0,44,120).save("sleeping_bag")
def flap(x,z): return .035+.125*math.exp(-((z+.33)/.10)**2)*max(0,1-(abs(x)/.33)**8)+.012*wrinkle(x*2,z*2)
M().cloth(flap,-.325,.325,-.47,-.19,26,18).save("bag_flap")
arm=M(); arm.tube((0,0,0),(0,-.27,.02),.034,10); arm.box((0,-.33,.02),(.07,.1,.03),bevel=.014)
for k in range(4): arm.tube((-.024+k*.016,-.37,.02),(-.026+k*.017,-.45,.035),.0075,6)
arm.save("hanging_arm")
t=M(); t.box((0,.86,0),(.82,.05,2.05),bevel=.02); [t.box((x,.90,0),(.02,.05,2.05)) for x in(-.4,.4)]
for z in(-.8,.8):
    for x in(-.32,.32): t.tube((x,.05,z),(x,.85,z),.022); t.lathe([(0,.0),(.05,.0),(.05,.05),(0,.05)],(x,0,z),10)
    t.tube((-.32,.25,z),(.32,.25,z),.015)
t.box((0,.27,0),(.6,.02,1.6)); t.save("steel_table",uv=1)
# ---- archive: a metre of old folders (three kinds) and cardboard boxes
for kind in range(3):
    f=M(); x=-.49
    while x<.47:
        w=rng.uniform(.018,.06); h=rng.uniform(.2,.275); lean=rng.choice([0,0,0,rng.uniform(-9,9)]); d=rng.uniform(.2,.24)
        if rng.random()>.1: f.box((x+w/2,h/2,rng.uniform(-.015,.015)),(w*.93,h,d),roll=lean)
        x+=w
    f.save(f"folders_{kind}",smooth=False)
c=M(); c.box((0,.13,0),(.36,.26,.3)); c.box((0,.265,0),(.38,.05,.32)); c.save("box_file",smooth=False)
# ---- lab glass on a tray
fl=M()
fl.lathe([(0,0),(.055,0),(.058,.01),(.02,.1),(.018,.15),(.024,.155)],(-.2,0,.02)); fl.lathe([(0,0),(.04,0),(.04,.12),(.044,.125)],(-.05,0,-.05)); fl.lathe([(0,0),(.03,.005),(.05,.05),(.03,.095),(.014,.11),(.014,.18),(.02,.185)],(.1,0,.03)); 
for k in range(5): fl.lathe([(0,.02),(.009,.03),(.009,.14)],(.24+k*.03,0,0),8)
fl.save("lab_glass"); r=M(); r.box((.30,.045,0),(.18,.01,.06)); r.box((.30,.1,0),(.18,.01,.06)); [r.box((x,.05,0),(.008,.1,.06)) for x in(.212,.388)]; r.save("test_rack",smooth=False)
# ---- mess: scattered papers and rubble (about 1.6 m across), a fallen chair's worth of planks
p=M()
for k in range(16):
    a,d=rng.uniform(0,6.28),abs(rng.normal(0,.45)); cx,cz,yw=d*math.cos(a),d*math.sin(a),rng.uniform(0,6.28); cu=rng.uniform(0,.03); y0=.004+k*.0012
    P=[]
    for i in range(4):
        for j in range(3):
            u,v=(i/3-.5)*.297,(j/2-.5)*.21; P.append((cx+u*math.cos(yw)-v*math.sin(yw),y0+cu*(2*u/.297)**2*rng.uniform(.6,1),cz+u*math.sin(yw)+v*math.cos(yw)))
    p.add(P,[q for i in range(3) for j in range(2) for q in((i*3+j,i*3+j+1,(i+1)*3+j+1),(i*3+j,(i+1)*3+j+1,(i+1)*3+j))])
p.save("papers")
u=M()
for k in range(34):
    a,d=rng.uniform(0,6.28),abs(rng.normal(0,.4)); s=rng.uniform(.02,.13)*(1.2-min(d,1)*.7); u.box((d*math.cos(a),s*.32,d*math.sin(a)),(s,s*rng.uniform(.4,.9),s*rng.uniform(.6,1.2)),rng.uniform(0,360),rng.uniform(-25,25),rng.uniform(-25,25))
u.save("rubble",smooth=False)
w=M()
for k in range(5): w.box((rng.uniform(-.3,.3),.02+k*.028,rng.uniform(-.2,.2)),(rng.uniform(.9,1.5),.025,.11),rng.uniform(-50,50),0,rng.uniform(-2,2))
w.save("planks",smooth=False)
# ---- wall things: an air duct piece (2 m), a radiator, a cable bundle hanging down
q=M(); q.box((0,0,0),(2.0,.36,.42)); [q.box((x,0,0),(.05,.41,.47)) for x in(-.98,0,.98)]; q.save("duct",smooth=False,uv=1)
rd=M(); [rd.box((-.45+k*.1,.38,0),(.075,.6,.11),bevel=.03) for k in range(10)]; rd.tube((-.5,.12,0),(.5,.12,0),.025); rd.save("radiator")
h=M()
for k in range(5):
    x=rng.uniform(-.12,.12);z=rng.uniform(-.1,.1);L=rng.uniform(.4,1.1);pts=[(x+.05*math.sin(t*3+k),-t*L,z+.05*math.cos(t*2.3+k*2)) for t in np.linspace(0,1,7)]
    for a1,b1 in zip(pts,pts[1:]): h.tube(a1,b1,.011,5)
h.save("cables")
# ---- a puddle: a flat, wobbly pool about 1 x 1 m
d=M(); n=40; P=[(0,0,0)]; ph=rng.uniform(0,6.28,4)
for k in range(n):
    a=2*math.pi*k/n; rr=.40*(1+.16*math.sin(2*a+ph[0])+.13*math.sin(3*a+ph[1])+.08*math.sin(5*a+ph[2])+.05*math.sin(9*a+ph[3])); P.append((rr*math.cos(a),0,rr*math.sin(a)))
d.add(P,[(0,1+(k+1)%n,1+k) for k in range(n)]); d.save("puddle")
