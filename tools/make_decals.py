"""Draws the see-through stains (blood, rust, grime, cracks) used as Decals.
Run from the project folder:  python3 tools/make_decals.py   (needs no extras)"""
import math, random, struct, zlib
N=256
def save(name,px):
    raw=b"".join(b"\0"+bytes(px[y*N*4:(y+1)*N*4]) for y in range(N))
    ch=lambda t,d: struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d))
    open(f"assets/textures/decals/{name}.png","wb").write(b"\x89PNG\r\n\x1a\n"+ch(b"IHDR",struct.pack(">IIBBBBB",N,N,8,6,0,0,0))+ch(b"IDAT",zlib.compress(raw,9))+ch(b"IEND",b""))
def lattice(seed):
    r=random.Random(seed); return [[r.random() for _ in range(65)] for _ in range(65)]
def noise(L,x,y):
    v=0;a=.5
    for o in (4,8,16,32):
        fx,fy=x*o,y*o; i,j=int(fx),int(fy); u,w=fx-i,fy-j; u=u*u*(3-2*u); w=w*w*(3-2*w)
        v+=a*((L[j][i]*(1-u)+L[j][i+1]*u)*(1-w)+(L[j+1][i]*(1-u)+L[j+1][i+1]*u)*w); a/=2
    return v/.9375
def sm(a,b,x):
    t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
def draw(name,f):
    px=bytearray(N*N*4)
    for j in range(N):
        for i in range(N):
            r,g,b,a=f(i/N,j/N); k=(j*N+i)*4
            edge=min(i,j,N-1-i,N-1-j)/10
            px[k:k+4]=bytes(int(255*max(0,min(1,c))) for c in (r,g,b,a*min(1,edge)))
    save(name,px)
def field(blobs,x,y):
    return sum(r*r/((x-a)**2+(y-b)**2+1e-5) for a,b,r in blobs)
def blood(name,seed,blobs,lines=()):
    L=lattice(seed)
    def f(x,y):
        n=noise(L,x,y); wx,wy=x+(n-.5)*.09,y+(n-.5)*.09
        v=field(blobs,wx,wy)
        for lx,y0,y1,w in lines:
            if y0<y<y1: v=max(v,1.6*sm(w,w*.4,abs(x+(n-.5)*.02-lx)))
        a=sm(.75,1.15,v); d=.35+.45*sm(1.1,3,v)*n+.2*n
        return .42*(1.15-d),.008,.008,a*.96
    draw(name,f)
r=random.Random(5)
def splash(cx,cy,R,n):
    out=[(cx,cy,R)]
    for _ in range(n):
        a=r.uniform(0,math.tau); d=R+abs(r.gauss(0,.16))+.03
        out.append((cx+math.cos(a)*d,cy+math.sin(a)*d,r.uniform(.006,.028)))
    return out
blood("blood_splat_a",1,splash(.5,.5,.17,46)); blood("blood_splat_b",2,splash(.42,.55,.11,60)+[(.62,.42,.09)])
blood("blood_drip",3,splash(.5,.24,.13,26),[(.5+r.uniform(-.16,.16),.24,r.uniform(.5,.92),r.uniform(.008,.016)) for _ in range(8)])
fingers=[]
for dx,dy,ln in((-.13,-.13,.2),(-.045,-.17,.25),(.045,-.16,.24),(.125,-.1,.19)):
    fingers+=[(.5+dx*(1+t*.35),.45+dy-t*ln,.0155) for t in [k/7 for k in range(8)]]
hand=[(.5,.45,.06),(.45,.42,.05),(.55,.42,.05),(.5,.38,.05)]+fingers+[(.62+t*.1,.47-t*.08,.022) for t in(0,.4,.8,1.2)]
blood("blood_hand",4,hand,[(.45,.5,.88,.022),(.52,.5,.95,.018),(.57,.5,.8,.014)])
L=lattice(9)
def smear(x,y):
    s=noise(L,x,y*.12); w=.27+.05*math.sin(y*9); a=sm(w,w*.55,abs(x-.5))*sm(.30,.56,s)*(.55+.45*noise(L,x,y))
    return .30*(.6+.5*s),.006,.006,a*.95
draw("blood_drag",smear)
L2=lattice(11)
def rust(x,y):
    s=noise(L2,x,y*.08); n=noise(L2,x,y); a=sm(.44,.68,s)*(1-y)**.7*(.5+n*.6)
    return .20+.12*n,.085+.045*n,.03,a*.85
draw("rust_streak",rust)
L5=lattice(15)
def stripe(x,y):  # an old painted band along a wall (its color is set per room)
    n=noise(L5,x,y); w=sm(.0,.10,y)*sm(1,.90,y)
    return .85+.15*n,.85+.15*n,.85+.15*n,w*sm(.30,.46,n)*.9
draw("paint_stripe",stripe)
L3=lattice(12)
def grime(x,y):
    n=noise(L3,x,y); d=math.hypot(x-.5,y-.5); a=sm(.38,.66,n+(.32-d)*.9)
    return .035+.02*n,.035+.02*n,.022,a*.78
draw("grime",grime)
L4=lattice(13)
def crack(x,y):
    v=abs(noise(L4,x*.6,y*.6)-.5); v2=abs(noise(L4,.4+x*.55,.4+y*.55)-.5); f=sm(.5,.2,math.hypot(x-.5,y-.5))
    return .01,.01,.01,max(sm(.014,.003,v),.8*sm(.009,.002,v2))*f*.95
draw("cracks",crack)
