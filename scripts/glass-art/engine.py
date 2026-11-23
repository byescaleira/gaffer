import math
import random

K = 928 / 1600
OX, OY = 48, 164
TOPUP = 300
PANE_LEAD = "#14141A"


def T(p):
    return (OX + K * p[0], OY + K * (p[1] + TOPUP))


def srgb(h):
    h=h.lstrip('#');return 'srgb:%.5f,%.5f,%.5f,1.00000'%tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def poly(pts): return 'M'+' L'.join('%.2f %.2f'%p for p in pts)+' Z'
def circle(cx,cy,r,n=96): return [(cx+r*math.cos(2*math.pi*i/n),cy+r*math.sin(2*math.pi*i/n)) for i in range(n)]
def rrect(x,y,w,h,r,n=10):
    p=[]
    for cx,cy,a0 in ((x+w-r,y+r,-90),(x+w-r,y+h-r,0),(x+r,y+h-r,90),(x+r,y+r,180)):
        for i in range(n+1):
            a=math.radians(a0+90*i/n);p.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    return p
def stamp(w,h,nx,ny,cx=512,cy=512):
    x0,y0=cx-w/2,cy-h/2;px,py=w/nx,h/ny;r=min(px,py)*.30;p=[];N=14
    def bite(cx_,cy_,start):
        for i in range(N+1):
            a=math.radians(start-180*i/N);p.append((cx_+r*math.cos(a),cy_+r*math.sin(a)))
    for i in range(nx): bite(x0+px*(i+.5),y0,180)
    for i in range(ny): bite(x0+w,y0+py*(i+.5),90)
    for i in range(nx): bite(x0+w-px*(i+.5),y0+h,0)
    for i in range(ny): bite(x0,y0+h-py*(i+.5),-90)
    return p
def ridge(x0,x1,base,y,amp,f,ph,n=80):
    t=[(x0+(x1-x0)*i/n) for i in range(n+1)]
    return [(x,y+amp*math.sin(f*(x-x0)/(x1-x0)*2*math.pi+ph)+amp*.45*math.sin(2.3*f*(x-x0)/(x1-x0)*2*math.pi+ph*2)) for x in t]+[(x1,base),(x0,base)]
def clip(sub,clipper):
    def inside(p,a,b): return (b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0])>=0
    def inter(p,q,a,b):
        d=(p[0]-q[0])*(a[1]-b[1])-(p[1]-q[1])*(a[0]-b[0])
        c1=p[0]*q[1]-p[1]*q[0];c2=a[0]*b[1]-a[1]*b[0]
        return ((c1*(a[0]-b[0])-(p[0]-q[0])*c2)/d,(c1*(a[1]-b[1])-(p[1]-q[1])*c2)/d)
    out=sub
    for i in range(len(clipper)):
        a,b=clipper[i],clipper[(i+1)%len(clipper)];inp=out;out=[]
        if not inp:break
        s=inp[-1]
        for e in inp:
            if inside(e,a,b):
                if not inside(s,a,b):out.append(inter(s,e,a,b))
                out.append(e)
            elif inside(s,a,b):out.append(inter(s,e,a,b))
            s=e
    return out
def thick(pts,w):
    l=[];rr=[]
    for i,p in enumerate(pts):
        a=pts[max(i-1,0)];b=pts[min(i+1,len(pts)-1)];dx,dy=b[0]-a[0],b[1]-a[1];n=math.hypot(dx,dy) or 1
        nx,ny=-dy/n*w/2,dx/n*w/2;l.append((p[0]+nx,p[1]+ny));rr.append((p[0]-nx,p[1]-ny))
    return l+rr[::-1]

FAM={'cobalt':['#163F96','#1E4FA8','#2A5FBE','#1A478F'],'deep':['#102C6E','#14367F','#0E2660'],'sky':['#3E8FD0','#5AA6DE','#2F7DBE','#6DB5E6'],'ice':['#BFDDF0','#D6E8F4','#A9CFE8'],'ruby':['#B3202C','#C92D38','#991A25'],'plum':['#6A2C86','#7D3A9C','#572271'],'gold':['#F7CF55','#F4C542','#FBDD7A'],'amber':['#E48A1E','#F09C2E','#CF7914'],'emer':['#0F6B4F','#157F5E','#0B573F'],'teal':['#1F8A7E','#2AA093','#187268'],'paper':['#F7F0DF','#FFF8EA','#EDE3CC'],'iron':['#2B2F45','#343A56','#23263A'],'white':['#EEF6FB','#FFFFFF','#DCEBF5'],'slate':['#4A5A7C','#56688C','#3F4E6E']}
def area(p): return sum(p[i][0]*p[(i+1)%len(p)][1]-p[(i+1)%len(p)][0]*p[i][1] for i in range(len(p)))/2
def pos(p): return p if area(p)>0 else p[::-1]
def smooth(pts,n=10,closed=False):
    out=[];P=pts if closed else [pts[0]]+pts+[pts[-1]]
    L=len(P);rng=range(L) if closed else range(1,L-2)
    for i in rng:
        p0,p1,p2,p3=P[(i-1)%L],P[i%L],P[(i+1)%L],P[(i+2)%L]
        for k in range(n):
            t=k/n;t2=t*t;t3=t2*t
            out.append(tuple(.5*(2*p1[j]+(-p0[j]+p2[j])*t+(2*p0[j]-5*p1[j]+4*p2[j]-p3[j])*t2+(-p0[j]+3*p1[j]-3*p2[j]+p3[j])*t3) for j in (0,1)))
    if not closed: out.append(pts[-1])
    return out
class A:
    def __init__(s,seed): s.r=random.Random(seed);s.items=[]
    def pane(s,fam,pts,lead=9,glass=False):
        if len(pts)<3:return
        q=[T(p) for p in pts];s.items.append(dict(c=s.r.choice(FAM[fam]),d=poly(pos(q)),pts=pos(q),w=lead*K if lead else 0,xlead=[],lead=[],glass=glass))
        if lead:
            w=lead*K
            for i in range(len(q)):
                a,b=q[i],q[(i+1)%len(q)]
                if math.hypot(b[0]-a[0],b[1]-a[1])>.3: s.items[-1]['lead'].append(poly(pos(thick([a,b],w))))
    def line(s,a,b,w=7):
        q=pos(thick([T(a),T(b)],w*K));s.items[-1]['lead'].append(poly(q));s.items[-1]['xlead'].append(q)
    def curve(s,pts,w=7):
        q=pos(thick([T(p) for p in pts],w*K));s.items[-1]['lead'].append(poly(q));s.items[-1]['xlead'].append(q)
BOX=[(-60,-400),(1660,-400),(1660,960),(-60,960)]
def clipb(p): return clip(pos(p),pos(BOX))
def fan(a,cx,cy,n,seq,lead=7,r=2400):
    for i in range(n):
        t0,t1=2*math.pi*i/n,2*math.pi*(i+1)/n
        a.pane(seq[i%len(seq)],clipb([(cx,cy),(cx+r*math.cos(t0),cy+r*math.sin(t0)),(cx+r*math.cos(t1),cy+r*math.sin(t1))]),lead)
def ringp(cx,cy,r0,r1,a0,a1,n=8):
    A0=[math.radians(a0+(a1-a0)*i/n) for i in range(n+1)]
    return [(cx+r1*math.cos(t),cy+r1*math.sin(t)) for t in A0]+[(cx+r0*math.cos(t),cy+r0*math.sin(t)) for t in A0[::-1]]


poly_lead = PANE_LEAD
