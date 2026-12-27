"""Night maintenance runner. Paint fresh 176x144 cels on the shared combat rig.
Run draw.py [idle walk ...] for the separate Aseprite input layers.
No input textures. The coat has its own gait, stop and hammer poses.
"""
from math import sin,cos,pi,tau,hypot,atan2
from pathlib import Path
import sys
from PIL import Image
HERE=Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(HERE.parent))
from sprites import (Cel,plus,mix,project,elbow_for,curve,pt,
                     W,H,X,Y,DIRECTIONS,PALETTE)

COUNTS=dict(idle=12,walk=16,run=16,dash=8,attack=21,sit=8,field=4,brake=10)
LOWER='leg_ink far_leg near_leg'.split()
UPPER='coat_ink far_weapon far_arm tails coat collar head near_weapon near_arm'.split()
LAYERS=LOWER+UPPER

# Charcoal waxed cotton, cold steel, oxblood, brass, skin and phosphor.
def ramp(values):
    start=len(PALETTE)
    PALETTE.extend(tuple(bytes.fromhex(c))+(255,) for c in values.split())
    return range(start,len(PALETTE))

K,A,B,C,D,E,F,G,HOT=ramp("101119 171820 20212a 2c2d34 3d4044 56595a 797c77 a7aba1 f5e3be")
P,Q,R,T,U,V,Z=ramp("211921 342226 59302a 87432a c4612c f69a45 ffd18a")
H0,H1,H2,H3,H4,H5=ramp("45272a 6d3931 97543d bf7851 e6a36a ffd191")
M,N,O,J=ramp("183139 286165 65b7af c5fff1")
INK=dict(zip("kabcde012345", [K,A,B,C,D,E,H0,H1,H2,H3,H4,H5]))

# Broken side part, locks behind the ear and a single plane of light on
# the nose and cheek. The shadow brow stays connected to the dark hair.
HAIR="""
.......b..c....
.....cdddcbba..
...deedccbbba..
..dcbbbabbbaab.
..baaaaaaabbba.
.aaakkkakkkaaaa
.akkakkakkakak.
"""
PORTRAITS=["""
.akkakkk12kkak.
.akkka012330kk.
.ka0kkk121kk0a.
.1k100012301k2.
..002112342201.
..k0121123230..
...k011212220..
....01100112...
.....012232....
......0111.....
""","""
.akakkkak123ka.
.kkakkk01334kk.
.akk20k000122k.
..ka10k0013k03.
..kk0011223324.
...kk011223344.
...ka00122222..
....kk0122113..
......0012233..
........0011...
""","""
.akakkkkka013k.
.aakkakkk0133..
.kkka120k0000..
..kkk010k1023..
.kkak000112334.
..kkak001122345
..kakk0011223..
...kka0012212..
....k00112223..
........0012...
""","""
.aaakkakakkaak.
.aakakkaka0kka.
.akkakkak120kk.
.kakkkkkk10kk2.
..kkakaakk01k1.
.akkkaakkka001.
..kkakkkkkkk0..
..akkkakkkk....
...kkakkka.....
....kaakk......
""","""
.aaakaakaakaak.
.akkkaakkkakka.
.akkakkkakkakk.
.kkakkakkkakk0.
..kkakkaakkkk1.
.akkkaakkkaakk.
..kkakkkakkkk..
..akkakkkkkk...
...kkakkkaak...
....kaakk......
"""]

def portrait(c,chin,s,f,frame,mode):
    side=1 if s>=0 else -1
    view=round(abs(atan2(s,f))*4/pi)
    x,y=pt(*chin)
    for j,line in enumerate((HAIR+PORTRAITS[view]).split()):
        assert len(line)==15,line
        for i,ch in enumerate(line):
            if ch!='.':
                c.block(INK[ch],x+(i-7)*side,y+j-16)
    d=c.local((x,y),side)
    if f>0:
        if not s:
            d(H3,-3,-6)
            d(H4,3,-6)
            d(H4,1,-5)
        else:
            d(H4,3,-6)
            d(H2,0,-6)
    elif f==0:
        d(H4,5,-6)
    else:
        d(B,-6,-11,-5,-7,-2,-10)
        d(C,-5,-12,-3,-11)
    if mode in ('run','dash','attack'):
        d(B,-4,-14,-8,-13)
        d(A,-4,-8,-8,-6)
    d(C,-6,-11,-7,-9)
    d(D,-5,-14,-6,-12)
    d(E,-3,-15,-2,-15)
    if f>=0:
        d(A,5,-12,7,-10,6,-8)
        d(B,4,-14,7,-12)


def trouser(c,root,knee,ankle,s,f,far,roll):
    # Deep shadows on the inside of the knee. Narrow boots, angled toe.
    mid,lit,edge=(A,B,D) if far else (B,C,E)
    t=c.region(root,knee)
    t(K,-5,-.12,4,-.08,5,.29,4,.6,3,1.1,-3,1.12,-5,.46)
    t(mid,-4,-.05,4,0,4,.45,2,.83,-2,1,-4,.46)
    t(lit,-4,0,2,.16,-3,.59,-4,.37)
    t(A,-4,.55,3,.44,1,.52)
    t(lit,-3,.81,2,.72,-2,.94)
    t(lit,-3,.95,2,.87,3,1.03,-3,1.08)
    t(edge,-3,.98,-1,.94)
    t=c.region(knee,ankle)
    t(K,-3,0,3,-.05,4,.23,3,.49,2,.89,3,1.1,-3,1.08,-3,.74,-4,.27)
    t(mid,-3,.02,2,.12,3,.28,1,.72,-2,.72,-3,.31)
    t(lit,-3,.09,1,.17,-2,.39)
    t(lit,-3,.47,2,.32,1,.4)
    t(A,-4,.54,3,.46,2,.89,-3,.98)
    t(lit,-4,.55,1,.49,2,.54,-4,.61)
    t(edge,-3,.56,-2,.55)
    t(lit,-3,.65,-2,.84)
    # Roll about the ankle. Recover the toe's ground clearance at push-off.
    theta=roll*pi/180
    side=1 if s>=0 else -1
    def d(col,*xy):
        points=[]
        for x,y in zip(xy[::2],xy[1::2]):
            xrot=x*cos(theta)-y*sin(theta)
            yrot=x*sin(theta)+y*cos(theta)
            points.extend((x+(xrot-x)*abs(s),yrot+.22*f*(xrot-x)))
        c.local(ankle,side)(col,*points)
    tip=4+round(5*abs(s))
    toe=3+round(f*1.5)
    d(K,-3,-4,2,-5,3,-1,tip-1,0,tip,1,tip,toe,-3,4,-4,1)
    d(mid,-3,-2,2,-3,3,0,tip-1,1,tip-1,toe-1,-3,2)
    d(lit,-3,0,-1,-2,2,-2)
    d(lit,2,-1,tip-1,0,tip-2,1,4,1)
    d(edge,tip-3,0,tip-1,0)
    d(A,-3,3,-1,3)


def skirts(c,hip,s,f,a,wind,bend,sit):
    # Two independent vents. Plate the back of the thigh on a long stride,
    # leave room for the leading knee and draw the warm reverse of the cloth.
    side=1 if s>=0 else -1
    turn=abs(s)
    w=1-.24*turn
    # Baked stride ripple. Lining, outside edge and the two split tails
    # have different phases. Sustained draft is simulated during playback.
    fan=wind*(.91+.09*cos(2*a-.85))
    height=29-bend*.28-fan*.19-(14 if sit else 0)
    shift=-turn*(5+fan*.56)
    opening=(5 if f>0 else 2) + fan*.12
    pivot=(6 if f>0 else -5)*turn
    if f==0:pivot=0
    sides=(1,-1) if f<=0 else (-1,1)
    for i in sides:
        wave=(1+.21*wind)*sin(2*a-1.45+i*.60)
        length=height+wave+turn*(1.6*i-1)
        fly=shift+turn*(i*fan*.24)
        def panel(col,*coords):
            pts=[]
            for u,v in zip(coords[::2],coords[1::2]):
                q=max(0,v/29)
                center=pivot*(1-.64*q)
                x=(u+(opening-3)*q)*i
                # Pin the top edge to the waist, even for a turning pose.
                x=x*(1-turn*i*(.56 if f>0 else -.40 if f<0 else 0)*(1-q))+center
                ripple=wind*q*q*sin(a-2.6*q+i*.78)
                slide=fly*q**1.48+ripple*(.36+.12*turn)
                flare=.18*wind*q*q*sin(a-1.3*i-u*.14)
                pts.extend((x+slide,v if v<0 else q*length+flare))
            c.local(hip,side*w)(col,*pts)
        panel(K,-1,-5,10,-6,13,13,16,24,17,29,2,28,-1,3)
        panel(P,0,1,7,4,8,27,3,28)
        panel(R if f>0 else Q,1,9,7,25,3,27)
        panel(B,-1,-4,10,-5,12,13,15,25,17,29,6,27,1,9)
        panel(C if i<0 else B,6,-4,10,-4,12,12,15,28,10,26,8,10)
        panel(A,3,4,8,20,9,27,6,27)
        panel(C,1,0,6,1,7,19,4,13)
        panel(D if i<0 else C,10,1,12,14,14,23,11,17)
        panel(D,9,5,9,13)
        panel(A,6,0,11,-2,11,0,7,2)
        panel(D,7,1,10,0)
        if f>0:
            panel(T,4,21,5,27)
            panel(U,5,26)
        if i<0:
            panel(E,12,10,13,17)
            panel(D,14,26,17,29)


def jacket(c,hip,shoulder,s,f):
    # Dropped shoulders and an asymmetric, cross-body equipment strap.
    side=1 if s>=0 else -1
    turn=abs(s)
    def d(col,*coords,width=0):
        p=[]
        for h,v in zip(coords[::2],coords[1::2]):
            x,y=mix(hip,shoulder,-v/30)
            p.append((x+h*side*(1-.31*turn),y))
        if len(p)==1:c.block(col,*p[0])
        elif len(p)==2 or width:c.line(col,*p,w=width or 1)
        else:c.shape(col,*p)
    d(A,-10,3,-10,-9,-13,-22,-14,-26,-10,-30,-2,-32,5,-31,13,-28,14,-23,10,-11,10,2,-2,5)
    d(B,-10,0,-9,-10,-13,-24,-11,-29,-4,-32,4,-31,12,-28,13,-23,10,-13,8,-9,9,1)
    d(C,-13,-25,-10,-29,-3,-31,8,-30,12,-27,10,-21,7,-18,-2,-20,-9,-16)
    d(D,-12,-26,-11,-29,-4,-30,1,-27,-7,-27)
    d(A,-12,-23,-6,-14,-4,-9,-9,-13)
    d(C,-9,-13,-2,-11,-8,-10)
    d(C,3,-11,10,-15,7,-11)
    if f>0:
        t=7*turn
        d(K,t-7,-27,11,-27,t+2,-12,t+2,4,t-3,5,t-4,-13)
        d(A,t-3,-21,t+3,-21,t+1,-15,t-3,-14)
        d(C,t-1,-20,t+1,-19,t-1,-18)
        d(D,t+1,-14,t+1,-6)
        d(B,-12,-27,t-5,-27,t-3,-13,t-9,-19)
        d(D,-10,-28,t-5,-26,t-3,-15,t-7,-22)
        d(E,t-6,-24,t-4,-18)
        d(A,10,-26,t+4,-22,t+2,-13,10,-20)
        d(D,10,-27,11,-25,t+3,-18)
        d(C,t+4,-11,9,-14,9,-11)
        d(K,-9,-25,9,-12,9,-9,-10,-22)
        d(Q,-9,-24,9,-11,9,-10,-9,-22)
        d(D,-8,-24,-4,-21)
        d(F,-4,-21,-2,-20)
        d(R,-4,-20,-3,-19)
        d(A,-9,-17,-4,-17,-4,-14,-8,-13)
        d(E,-8,-17,-5,-17)
        d(U,-8,-16,-7,-16)
        d(Z,-8,-16)
    elif f<0:
        t=-turn*6
        d(A,-13,-24,-6,-28,11,-27,12,-19,t,-15,-12,-19)
        d(C,-13,-26,-9,-29,-2,-31,10,-28,12,-21,t,-17,-12,-20)
        d(D,-13,-27,-10,-29,-2,-30,7,-29,11,-26,t,-25,-7,-26)
        d(B,-10,-23,t,-19,9,-24,t,-20)
        d(D,-11,-20,t,-17,9,-20,width=1)
        d(K,9,-28,11,-26,-8,-9,-10,-10)
        d(Q,8,-27,10,-26,-8,-10)
        d(D,7,-26,2,-22)
        d(F,4,-21,2,-20)
        d(A,t-6,-25,t-1,-25,t-1,-22,t-6,-22)
        d(U,t-6,-24,t-3,-24)
        d(Z,t-6,-24,t-5,-24)
    else:
        d(A,8,-27,13,-26,13,-21,9,-12,8,0)
        d(D,10,-27,12,-23,9,-18)
        d(C,-12,-25,-4,-19,-1,-13,-11,-17)
        d(D,-13,-26,-12,-21)
    d(K,-10,-8,9,-7,10,-3,-10,-4)
    d(C,-9,-7,9,-6)
    d(Q,-9,-6,9,-5)
    if f>0:
        d(D,t-1,-7,t+2,-7,t+2,-4,t-1,-4)
        d(F,t-1,-7,t+1,-7)
        d(B,t,-6,t+2,-6)
    # Low-profile leather tool pouch on the left.
    k=(-7 if f>=0 else 6)*(1-turn)
    d(A,k-3,-8,k+3,-8,k+3,0,k-3,1)
    d(Q,k-3,-7,k+2,-7,k+2,-2,k-3,-1)
    d(D,k-3,-7,k+2,-7,k+2,-5,k-3,-4)
    d(E,k-3,-7,k,-7)
    d(P,k,-5)
    d(T,k,-4)


def collar(c,base,chin,s,f):
    side=1 if s>=0 else -1
    b=c.local(base,side)
    t=abs(s)*5
    c.line(H0 if f>=0 else K,plus(chin,(-s,-4)),base,w=7)
    b(A,-10,-6,-3,-4,8,-4,10,-2,7,4,t,7,-9,3)
    if f>=0:
        b(P,-9,-5,t,0,8,-3,7,2,t,6,-8,2)
        b(R,-8,-3,t,1,8,-2,7,1,t,4,-5,1)
        b(T,t-4,0,t,1,7,-1,width=1)
        b(B,-11,-6,-5,-3,t-1,5,t,8,-9,3)
        b(C,-11,-6,-4,-2,t-1,5,-8,1)
        b(E,-10,-6,-6,-4)
        b(G,-10,-6,-9,-6)
        b(B,8,-3,10,-3,8,3,t,7)
        b(D,10,-3,8,2)
    else:
        b(C,-10,-6,-3,-5,5,-5,9,-4,8,1,-t,4,-8,1)
        b(D,-9,-5,-4,-4,7,-4,6,-2,-3,-1)
        b(E,-10,-6,-4,-5)
        b(B,-7,-3,-t,1,6,-3,-1,-2)
        b(D,-8,1,-t,4,5,2,width=1)
        b(B,-7,2,-t,6,5,3)
    b(A,-9,-1,-6,0,-7,3,-9,2)
    b(N,-9,0,-7,1)
    b(J,-9,0)

def arm(c,start,joint,hand,far,gauntlet):
    mid,lit,edge,glint=(B,C,D,E) if far else (C,D,E,G)
    s=c.region(start,joint)
    s(A,-4,.05,-3,-.18,1,-.24,4,-.10,5,.19,4,.5,5,.74,3,.99,-4,.93,-5,.48)
    s(mid,-5,.09,-3,-.18,1,-.21,4,-.09,4,.28,2,.46,3,.59,-3,.86,-5,.49)
    s(lit,-4,.02,-3,-.16,1,-.18,3,-.07,-2,.12,-4,.31)
    s(edge,-4,.08,-3,-.16,1,-.19)
    s(glint,-3,-.13,-2,-.17)
    s(B,-4,.31,2,.18,0,.32,-3,.5)
    s(lit,-4,.47,2,.35,-1,.48)
    s(A,-4,.67,3,.48,4,.63,-4,.78)
    s(lit,-4,.65,1,.56,-3,.74)
    s(mid,-4,.77,3,.67,4,.79,-4,.94)
    s(edge,-4,.8,0,.74)
    if gauntlet:
        s(A,-2,.14,2,.13,2,.37,-2,.42)
        s(T,-2,.2,1,.18,1,.31,-2,.34)
        s(V,-2,.18,0,.18)
        s(Z,-2,.18,-2,.18)
    # Rolled storm coat, one reinforced work glove and a wrapped wrist.
    t=c.region(joint,hand)
    t(P,-4,-.08,3,-.14,4,.26,2,.87,-2,.91,-4,.32)
    t(H0,-4,0,2,-.06,3,.25,1,.72,-2,.71,-3,.41)
    t(H1 if far else H2,-4,.02,1,-.02,-2,.45,-3,.42)
    t(H2 if far else H3,-4,.02,-2,.16,-3,.31)
    if gauntlet:
        t(A,-4,.25,3,.21,3,.83,-3,.9)
        t(mid,-4,.28,1,.26,-1,.68,-3,.75)
        t(edge,-4,.29,1,.24)
        t(lit,-3,.53,-1,.43,-2,.71)
        t(Q,-3,.62,3,.54,3,.69,-3,.78)
        t(T,-3,.65,0,.62)
        t(V,-3,.64,-3,.64)
    else:
        t(H2,-3,.42,1,.21,-2,.61)
        t(D,-3,.53,3,.39,3,.56,-3,.68)
        t(F,-3,.54,0,.47)
        t(Q,-3,.70,3,.63,3,.84,-3,.88)
        t(D,-3,.72,2,.65)
    d=c.local(hand)
    d(K,-3,-3,1,-3,3,-1,3,2,1,4,-2,3,-3,1)
    d(B,-3,-2,1,-3,2,0,1,2,-2,2)
    d(lit,-3,-2,0,-2,1,0,-1,-1,-2,1)
    d(edge,-3,-2,-2,-2)
    d(mid,-1,2,1,1)


def breaker(c,grip,pitch,yaw,s,f):
    # Salvaged rail hammer. The hand stays at shaft origin at every pitch.
    p,y=pitch*pi/180,yaw*pi/180
    def v(u,b,z):
        l=z*cos(p)-b*sin(p)
        return project(grip,(u*cos(y)+l*sin(y),b*cos(p)+z*sin(p),l*cos(y)-u*sin(y)),s,f)
    def shaft(col,a,b,w=1,u=0):
        c.line(col,v(u,0,a),v(u,0,b),w=w)
    shaft(K,-6,30,4)
    shaft(Q,4,29,3)
    shaft(T,6,26,1,-1)
    shaft(U,8,18,1,-1)
    shaft(E,-6,-5,3)
    shaft(B,21,29,4)
    shaft(V,22,23,3)
    face=1 if -cos(y)*s-sin(y)*f>=0 else -1
    def plate(i,col,*coords):
        c.shape(col,*(v(i*face,h,z) for h,z in zip(coords[::2],coords[1::2])))
    outline=[-12,35,-7,29,-4,27,3,27,6,26,10,26,10,34,6,34,4,33,-4,33]
    for layer in (-3,0,3):plate(layer,K if layer!=3 else C,*outline)
    plate(3,D,-12,35,-5,29,9,28,9,31,-4,32)
    plate(3,B,-4,27,-2,27,-2,33,-5,33)
    plate(3,F,6,26,9,26,9,34,7,34)
    c.line(G,v(3*face,-11,35),v(3*face,-4,33),v(3*face,3,33))
    c.line(HOT,v(3*face,10,34),v(3*face,8,34))
    c.line(V,v(3*face,0,28),v(3*face,0,31))
    if -sin(p)*(cos(y)*f-sin(y)*s)>0:
        c.shape(B,v(-3,10,26),v(3,10,26),v(3,10,34),v(-3,10,34))
        c.line(G,v(-3,10,34),v(3,10,34))


def accelerator(c,hand,s,f):
    # Keep the emitter centre at the calibrated barrel index (0, -7, 24).
    def v(x,y,z):return project(hand,(x,y,z),s,f)
    def housing(a,b,w,h,base,lit,cap):
        z0,z1=(a,b) if f>0 else (b,a)
        x=w if s<=0 else -w
        top=-7-h
        low=-7+h
        c.shape(base,v(x,top,z0),v(x,top,z1),v(x,low,z1),v(x,low,z0))
        c.shape(cap,v(-x,low,z1),v(-x,top,z1),v(x,top,z1),v(x,low,z1))
        c.shape(lit,v(-x,top,z0),v(-x,top,z1),v(x,top,z1),v(x,top,z0))
        c.line(F,v(x,top,z0),v(x,top,z1))
    def receiver():
        housing(-6,7,4,4,B,E,A)
        housing(1,6,4,5,C,D,B)
        c.line(B,v(0,-11,-3),v(0,-13,-2),w=3)
        c.block(O,*v(0,-13,-2))
        side=4 if s<=0 else -4
        c.line(U,v(side,-8,2),v(side,-8,5))
        c.block(Z,*v(side,-8,2))
    def coil():
        housing(7,22,3,3,M,C,B)
        side=3 if s<=0 else -3
        c.line(O,v(side,-7,8),v(side,-7,20),w=2)
        c.line(J,v(side,-8,8),v(side,-8,20))
        c.line(O,v(0,-10,8),v(0,-10,20))
        for z in ([10,15,21] if f>0 else [21,15,10]):
            housing(z,z+(3 if z==21 else 1),4,4,A,D,K)
        if f>0:
            c.line(N,v(-1,-7,24),v(1,-7,24),w=4)
        if f>=0:
            c.line(J,v(-1,-7,24),v(1,-7,24),w=2)
    c.line(K,v(0,4,0),v(0,-7,2),w=5)
    for part in ([receiver,coil] if f>0 else [coil,receiver]):part()

# One 16-cel cycle, indexed from each boot's landing. In stance the boot
# travels 8 or 10.25 source px/cel, cancelling movement at 0.025 m/px.
# (fore/aft, heel lift, pitch in degrees). Positive pitch raises the heel.
WALK_FOOT = (
    (29, 0,-15),(21,0,-6),(13,0,0),(5,0,0),(-3,0,0),(-11,0,0),
    (-19,1,8),(-27,4,24),(-33,7,42),(-31,10,51),(-22,11,45),
    (-10,9,28),(4,7,9),(17,6,-8),(27,5,-19),(32,3,-21))
RUN_FOOT = (
    (22,0,-6),(11.75,0,0),(1.5,0,0),(-8.75,0,3),(-19,3,18),
    (-29,7,42),(-36,14,62),(-38,23,79),(-33,30,84),(-23,32,71),
    (-10,29,55),(5,24,34),(19,19,15),(29,14,-8),(33,9,-16),(30,4,-14))
WALK_DROP = (2,3,2,0,-1,-1,0,1)
RUN_DROP = (1,4,5,3,0,-3,-5,-4)

# Hand in shoulder space / pitch and bearing / hip drive / torso / compression.
# Anticipation, shoulder-led acceleration, contact (9), carry and recovery.
# Bearing blends out from the relaxed, view-dependent carry position.
STROKE = (
    (-17,36, 3, 46,-21, 0, 0,0),
    (-18,34, 3, 40,-29,-1,-1,1),
    (-20,29, 6, 16,-41,-2,-2,3),
    (-21,18,12,-29,-43,-3,-3,4),
    (-22, 9,15,-76,-29,-4,-4,4),
    (-21, 6, 5,-121,-17,-4,-4,3),
    (-21, 5, 2,-137,-10,-3,-3,2),
    (-19, 6,11,-106, -8,-1, 0,1),
    (-16,12,26,-48, -9, 2, 5,1),
    (-12,16,30, 14, -5, 4, 7,3),
    ( -9,24,25, 43,  8, 6, 8,6),
    ( -6,28,20, 62, 17, 7, 8,8),
    ( -5,30,18, 71, 24, 7, 7,8),
    ( -5,31,17, 74, 24, 6, 6,7),
    ( -7,32,15, 73, 19, 5, 5,6),
    ( -9,32,14, 68, 11, 4, 4,5),
    (-11,33,13, 61,  1, 3, 2,3),
    (-13,34,11, 55,-10, 2, 1,2),
    (-15,35, 8, 50,-17, 1, 0,1),
    (-16,36, 5, 47,-20, 0, 0,0),
    (-17,36, 3, 46,-21, 0, 0,0))

def stride_leg(hip,i,s,f,index,run):
    z,lift,roll=(RUN_FOOT if run else WALK_FOOT)[(index+(8 if i>0 else 0))%16]
    # Solve the bend in the travel plane before projecting it. A knee leads
    # the boot until the shin opens into the next contact.
    ankle_y=Y-4-lift
    vertical=ankle_y-hip[1]
    length=hypot(z,vertical)
    bend=max(3.0,(max(0,26.5**2-(length/2)**2))**.5)
    depth=z*.5+vertical*bend/length
    knee_y=hip[1]+vertical*.5-z*bend/length
    knee=(hip[0]+i*f*6+s*depth,knee_y+f*depth*.29-i*s*1.5)
    ankle=(X+i*f*(5 if run else 6)+s*z,ankle_y+f*z*.29-i*s*1.4)
    return knee,ankle,roll

def carriage(i,phase,run):
    # The elbow leads. Delay the heavier hand and let the tool swing past it.
    drive=i*cos(phase-.36)
    if i<0:
        grip=(-16,21-6*drive-2*drive**2,9+15*drive) if run else (-16,33-4*drive**2-2*drive,5+13*drive)
    else:
        grip=(15,20-8*drive-3*drive**2,4+21*drive) if run else (15,33-5*drive**2-3*drive,4+17*drive)
    return grip



def render(direction,mode,frame,count):
    cells={name:Cel() for name in LAYERS}
    s,f=DIRECTIONS[direction]
    s,f=s/hypot(s,f),f/hypot(s,f)
    near=-1 if s>0 or (s==0 and f>=0) else 1
    t=frame/count
    a=t*tau
    walk,run,sit,dash,attack,gun=[mode==m for m in ('walk','run','sit','dash','attack','field')]
    brake=mode=='brake'
    k=frame%5
    leading=-1 if frame<5 else 1
    rest=curve(frame,[(0,1),(4,0),(15,0),(20,1)]) if attack else 1
    dx,dy,dz,pitch,yaw,shift,lean,down=STROKE[frame if attack else 0]
    low=curve(frame,[(0,2),(2,9),(5,8),(7,0)]) if dash else 0
    if walk:lean=2.6+.7*sin(2*a-.5)
    if run:lean=10.5+1.8*sin(2*a-.5)
    if dash:lean=low*1.65
    if gun:lean=(2,1,-1,1)[frame]
    if sit:lean=3
    if brake:
        lean=(7,4,1,-1,-.5)[k]
        shift=(1,3,3,2,1)[k]
        down=(3,5,4,2,1)[k]
    # Same vertical gait as sprite_actor.gd so the legs fit a firing torso.
    bounce=(RUN_DROP if run else WALK_DROP)[frame%8] if walk or run else 0
    breath=round(.88*sin(a)) if mode in ('idle','sit') else 0
    sway=-1.45*sin(a+.42) if walk else -.84*sin(a+.42) if run else 0
    hip=(X+s*shift+f*sway,Y-54+low+down+(24 if sit else 0)+bounce)
    spine=29+rest-breath-low*.3
    if walk or run:spine+=bounce*.32-(2 if run else 0)
    if attack:spine-=max(0,down-3)*.32
    shoulder=plus(hip,(s*lean-f*sway*.4,-spine))
    chin=plus(shoulder,(s*(2+low*.18),-5+low*.2))
    wind=10 if run else 4 if walk else low*1.1 if dash else 0
    if brake:wind=(8,6,4,2,1)[k]
    if attack:
        wind=curve(frame,[(0,0),(5,-3),(8,1),(11,11),(14,8),(18,-2),(20,0)])
        a=frame*.31
    # Shoulders rotate opposite to the pelvis. The head looks downrange.
    twist=cos(a-.09)*(3.9 if run else 2.6) if walk or run else 0
    if attack:twist=curve(frame,[(0,0),(5,4),(10,-4),(13,-3),(20,0)])
    if brake:twist=-leading*(3,2.5,1.5,.75,0)[k]
    # Interior shadow between the two trouser legs.
    cells['leg_ink'].local(hip)(K,-7,-6,7,-6,6,4,0,8,-6,4)
    cells['coat_ink'].line(A,hip,shoulder,w=14)
    for i in (-near,near):
        far=i!=near
        pre='far_' if far else 'near_'
        joint=plus(hip,(i*f*5-i*s*twist*.55,i*s*1.5*(-1 if walk or run else 1)))
        roll=0
        if sit:
            knee=plus(joint,(s*21+i*f*4,4+f*7))
            ankle=plus(knee,(s*3,22))
        elif walk or run:
            knee,ankle,roll=stride_leg(hip,i,s,f,frame,run)
        else:
            stance=11 if f==0 else 2 if s==0 else -6*s*f
            z=-i*(stance+low*1.5)
            lift=0
            if brake:
                # Plant the lead boot then recover the free leg to the idle pose.
                depth=(18,16,14,12,11)[k] if i==leading else (-21,-16,-12,-11,-11)[k]
                z=depth+(z-depth)*(.02,.15,.48,.78,.96)[k]
                if i!=leading:
                    lift=(9,6,3,1,0)[k]
                    roll=(48,35,19,6,0)[k]
            ankle=(X+i*f*(10+low*.22)+s*z,Y-4+f*z*.26-i*s*1.4-lift)
            flex=2+low*.83+down*.61
            knee=plus(mix(joint,ankle,.49),(s*flex+i*f*1.3,f*flex*.2))
        trouser(cells[pre+'leg'],joint,knee,ankle,s,f,far,roll)
        upper=project(shoulder,(11*i,5,i*twist),s,f)
        if i<0:
            if gun:
                grip=(-16,10,28)
            elif sit:
                grip=(-10,24,15)
                pitch,yaw=11,-69
            elif dash:
                grip=(-17,20,-23)
                pitch,yaw=8,-166
            elif run or walk:
                grip=carriage(i,a,run)
                lag=cos(a-.88)
                pitch=(22 if run else 40)+(10 if run else 12)*lag
                yaw=(-36 if f==0 else -67)-lag*8
            else:
                grip=(dx,dy,dz)
                yaw-=(17 if f==0 else 78 if s*f>0 else 42)*rest
        elif run or walk:
            grip=carriage(i,a,run)
        elif sit:grip=(10,25,16)
        elif dash:grip=(17,7,26)
        elif attack:
            reach=curve(frame,[(0,3),(5,17),(11,-22),(14,-20),(20,3)])
            grip=(16+.17*abs(reach-3),36-.56*abs(reach-3),reach)
        elif gun:grip=(15,31,-6)
        else:grip=(16,36,3)
        if brake:
            carry=carriage(i,0 if leading<0 else pi,True)
            alpha=(.72,.52,.29,.12,.04)[k]
            grip=tuple(u+(v-u)*alpha for u,v in zip(grip,carry))
            if i<0:pitch+=(24-pitch)*alpha
        hand=project(shoulder,grip,s,f)
        # Right-handed two-bone solver, with the free arm reflected in body space.
        ex,ey,ez=elbow_for((-i*grip[0],grip[1],grip[2]))
        elbow=project(shoulder,(-i*ex,ey,ez+i*twist*.5),s,f)
        if i<0:
            if gun:accelerator(cells[pre+'weapon'],hand,s,f)
            else:breaker(cells[pre+'weapon'],hand,pitch,yaw,s,f)
        arm(cells[pre+'arm'],upper,elbow,hand,far,i<0)
    skirts(cells['tails'],hip,s,f,a,wind,down+low,sit)
    jacket(cells['coat'],hip,shoulder,s,f)
    collar(cells['collar'],shoulder,chin,s,f)
    portrait(cells['head'],chin,s,f,frame,mode)
    canvas=Image.new('RGBA',(W,H))
    for name in LAYERS:canvas.alpha_composite(cells[name].im)
    return canvas,cells


def bake(action):
    count=COUNTS[action]
    dest=HERE/'layers'/action
    dest.mkdir(exist_ok=True,parents=True)
    (HERE/'sheets').mkdir(exist_ok=True)
    atlas={name:Image.new('RGBA',(W*count,H*8)) for name in LAYERS+['final']}
    for row in range(8):
        for j in range(count):
            im,parts=render(row,action,j,count)
            x0,y0,x1,y1=im.getbbox()
            assert min(x0,y0,W-x1,H-y1)>0,(action,row,j,im.getbbox())
            pos=(W*j,H*row)
            atlas['final'].paste(im,pos)
            for name in LAYERS:
                atlas[name].paste(parts[name].im,pos)
    atlas['final'].save(HERE/'sheets'/('driver_'+action+'.png'))
    for name in LAYERS:atlas[name].save(dest/(name+'.png'))
    print(action,flush=True)


if __name__=='__main__':
    for mode in sys.argv[1:] or COUNTS:bake(mode)

