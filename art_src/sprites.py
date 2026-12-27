"""Paint the original sprite cels in pixel coordinates. No external assets or models.
Use --driver to regenerate the driver's sheets or --bake for every character."""
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from pathlib import Path
from math import sin,cos,pi,tau,sqrt,hypot
import sys

ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'metro/actors/sheets'
W,H,X,Y=176,144,88,126
DIRECTIONS=[(0,1),(.74,.72),(1,0),(.74,-.72),(0,-1),(-.74,-.72),(-1,0),(-.74,.72)]
# Ink, blue serge, waxed canvas, copper, brass, scarf, warm skin, work light.
K,A,B,C,D,E,F,G,Q,R,S,T,U,V,M,N,L,J,H1,H2,H3,H4,Z,WHITE=range(24)
COLORS='0b0e18 161624 212239 29334b 40506a 657485 899696 b1b7ae 41212d 773128 a74823 d86525 f78f33 ffb956 102632 155257 258080 6cd6bd 602e28 a85331 dd8752 f9c785 ffc455 fff1be'.split()
COLORS+=('491428 792133 c8332e f96139 ffc46c 384454 5a3437 bcd5c7 7294a6').split()
PALETTE=[tuple(bytes.fromhex(c))+(255,) for c in COLORS]
def pt(x,y):return (round(x),round(y))
def plus(p,q):return (p[0]+q[0],p[1]+q[1])
def mix(p,q,t):return (p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t)
def clamp(v):return min(1,max(0,v))
def curve(t,keys):
    for i in range(1,len(keys)):
        x,b=keys[i]
        if t<=x:
            u,a=keys[i-1]
            v=clamp((t-u)/(x-u))
            return a+(b-a)*v*v*(3-2*v)
    return keys[-1][1]


class Cel:
    def __init__(self):
        self.im=Image.new('RGBA',(W,H))
        self.pen=ImageDraw.Draw(self.im)

    def shape(self,col,*points):
        self.pen.polygon([pt(*p) for p in points],fill=PALETTE[col])

    def line(self,col,*points,w=1):
        self.pen.line([pt(*p) for p in points],fill=PALETTE[col],width=w)

    def block(self,col,x,y,w=1,h=1):
        a,b=pt(x,y)
        self.pen.rectangle((a,b,a+w-1,b+h-1),fill=PALETTE[col])

    def local(self,o,side=1,lean=0):
        def positioned(col,*coords,width=0):
            pts=[(o[0]+side*x+lean*y,o[1]+y) for x,y in zip(coords[::2],coords[1::2])]
            if len(pts)==1:self.block(col,*pts[0])
            elif len(pts)==2 or width:self.line(col,*pts,w=width or 1)
            else:self.shape(col,*pts)
        return positioned

    def region(self,a,b):
        dx,dy=b[0]-a[0],b[1]-a[1]
        length=max(hypot(dx,dy),.01)
        def conv(x,t):return (a[0]+x*dy/length+t*dx,a[1]-x*dx/length+t*dy)
        def brush(col,*coords):
            pts=[conv(x,t) for x,t in zip(coords[::2],coords[1::2])]
            if len(pts)==2:self.line(col,*pts)
            else:self.shape(col,*pts)
        return brush

    def framed(self):
        # One-pixel ink contour preserves the silhouette against moving lights.
        shadow=Image.new('RGBA',self.im.size,PALETTE[K])
        shadow.putalpha(self.im.getchannel('A').filter(ImageFilter.MaxFilter(3)))
        return Image.alpha_composite(shadow,self.im)


def foot(t,leg,period_pixels,support,height):
    # During ground contact the boot moves back by the distance travelled.
    # The return arc lifts the heel first, then swings the knee through.
    p=(t-.5+support*.5+(.5 if leg<0 else 0))%1
    extent=period_pixels*support*.5
    if p<support:
        return extent-period_pixels*p,0
    swing=(p-support)/(1-support)
    arc=sin(pi*swing)
    return extent*(2*swing*swing*(3-2*swing)-1),height*arc**1.5*(1+.28*cos(pi*swing))


def head(c,neck,side,front):
    sign=-1 if side<0 else 1
    a=abs(side)
    d=c.local(neck,sign)
    d(K,-6,-12,4,-13,6,-7,3,0,-4,0,-6,-5)
    d(Q,-5,-10,2,-10,4,-2,-4,1)
    if front>-.1:
        d(H1,-4,-11,5,-10,5,-7,6+a*1.5,-5,5,-5,4,-1,1,0,-3,-3)
        d(H2,-3,-9,5,-9,5,-7,6+a,-5,3,-5,4,-3,1,-2,-2,-5)
        d(H3,2*a,-7,3+2*a,-8,5+a,-5,2+2*a,-5)
        d(H4,3+2*a,-7,5+a,-5)
        d(Q,-3,-5,0,-3,4,-2,3,0,0,0,-3,-2)
        d(H1,1+2*a,-4,4+a,-4)
        d(H3,2+a,-3,4+a,-3)
        d(K,0+2*a,-8,5,-9,4,-7,2+2*a,-7)
        d(WHITE,2+2*a,-7)
        if a<.85:
            d(K,-3+3*a,-9,0+3*a,-8,-1+3*a,-7,-3+3*a,-7)
            d(H4,-2+3*a,-7)
        d(A,-6,-11,-2+2*a,-10,-3+2*a,-4,-6,-2)
        d(H2,-4+2*a,-7,-3+2*a,-6,-4+2*a,-4)
    else:
        d(A,-5,-11,5,-12,6,-8,5,-5,4,-1,1,-2,-1,0,-5,-2)
        d(C,-4,-9,-2,-9,-3,-4)
        d(Q,2,-6,4,-9,4,-3)
        if a>.45:d(H2,5,-8,6,-8,6,-4,5,-3)
    # Ear radio, trailing wire and peaked cap.
    d(K,-6+3*a,-8,-5+3*a,-4,width=2)
    d(E,-6+3*a,-7,-6+3*a,-5)
    d(V,-5+3*a,-6)
    d(B,-5,-11,-7,-14,-5,-16,1,-17,6,-15,7,-13,5,-10)
    d(D,-7,-14,-5,-16,2,-17,5,-15,-3,-14)
    d(E,-6,-15,0,-17)
    d(F,-6,-15,-4,-16)
    d(K,-6,-12,5,-12,6,-9,-4,-9)
    d(R,-5,-12,5,-12)
    d(V,-5,-12,-3,-12)
    if front>=0:
        d(K,-4+6*a,-10,5,-11,6+4*a,-9,1,-9)
        d(Q,2*a,-9,6+4*a,-9)
        d(V,0+4*a,-14,2+4*a,-14,2+4*a,-12,1+4*a,-11)
        d(WHITE,4*a,-13)
    else:d(D,-3,-10,2,-10)


def leg(c,hip,knee,boot,s,f,far):
    d=c.region(hip,knee)
    d(A,-5,-.05,4,0,6,.2,4,.68,3,1,-4,1,-5,.75,-6,.33)
    d(B if far else C,-4,.05,2,.04,5,.32,3,.6,0,.95,-3,.88,-5,.29)
    d(C if far else D,-4,.07,0,.15,-2,.25,-2,.47,-5,.39)
    d(A,-3,.78,2,.62,4,.57,-1,.76,1,.8)
    d(K,-5,.91,1,.86,4,.95,-5,1)
    d(D,-4,.81,-1,.85)
    d=c.region(knee,boot)
    d(A,-4,-.04,3,-.06,5,.15,3,.76,3,1,-3,1,-4,.52,-5,.28)
    d(B if far else C,-3,.08,2,.02,4,.17,0,.71,-4,.5)
    d(D,-4,.16,-2,.07,2,.08,-1,.15)
    d(B,-3,.31,3,.24,1,.3,-3,.39)
    d(A,-5,.59,3,.54,3,1,-3,1)
    d(D,-3,.61,-1,.6,-2,.84)
    d(E,-4,.57,1,.54)
    d(Q,-3,.75,3,.68)
    d(T,-3,.73,-2,.73)
    dr=c.local(boot,-1 if s<0 else 1)
    toe=4+6*abs(s)
    dr(K,-3,-4,3,-3,toe-2,0,toe,1,toe,3,-4,3)
    dr(B,-2,-3,2,-3,toe-1,1,0,1)
    dr(E,-2,-3,1,-3)
    dr(D,2,-1,toe-2,0)
    dr(C,-2,3,toe,3)
    if not far:
        d=c.region(hip,knee)
        d(A,-5,.24,2,.25,1,.53,-5,.58)
        d(D,-5,.28,2,.27,-1,.35,-5,.35)
        d(E,-5,.27,-3,.26)
        d(S,-4,.35,-2,.36)


def arm(c,shoulder,elbow,hand,far):
    d=c.region(shoulder,elbow)
    d(Q,-4,0,-2,-.17,2,-.14,5,.06,4,.56,5,.73,3,1,-4,.99,-5,.45)
    d(R if far else S,-4,.05,1,-.13,4,.08,3,.67,0,.85,-4,.59)
    d(S if far else T,-4,.11,-1,-.13,3,.03,2,.23,-3,.5)
    d(V,-4,.11,-1,-.12,2,-.11)
    d(A,-3,.13,2,.12,2,.39,-2,.42)
    d(E,-2,.19,1,.17)
    d(V,-1,.28,1,.28)
    d(Z if not far else T,-4,.57,4,.51,4,.63,-4,.72)
    d(WHITE,-4,.56,-1,.54)
    d(Q,-3,.91,3,.74,1,.88,-1,.94)
    d=c.region(elbow,hand)
    d(Q,-4,-.08,3,-.11,4,.15,3,.91,-3,.9,-4,.42,-5,.22)
    d(R if far else T,-4,.02,2,-.1,1,.36,-2,.55,-4,.26)
    d(U,-4,.01,-1,-.08)
    d(S,-4,.2,2,.14,0,.24,-2,.25)
    d(A,-4,.49,4,.4,3,.91,-3,.92)
    d(C,-3,.55,3,.5,0,.69,-2,.83)
    d(E,-3,.57,1,.53)
    d(V,-2,.73,-1,.7)
    d=c.local(hand)
    d(K,-3,-2,1,-3,3,-1,2,3,-1,4,-3,2)
    d(B,-3,-1,0,-2,2,0,-2,2)
    d(D,-2,-1,0,-2)
    d(H1,2,0,2,2)


# Local rig coordinates in sprite pixels: +X to the driver's left, +Y down,
# +Z forward. Every view projects the *same* pose; only rasterization rounds.
def project(origin,point,s,f):
    x,y,z=point
    return plus(origin,(f*x+s*z,y+.34*(f*z-s*x)))

# 21 cels at 20 ms each. Relative to the shoulder, animate only the glove
# and wrist; the handle, striking face and claw form one rigid assembly.
# Columns: hand X/Y/Z, handle pitch/yaw, lean, crouch. Cel 9 = 180 ms.
SWING=[
    (-16,31, 7,  40,-21, 1,0),
    (-17,29,10,  28,-25, 0,1),
    (-19,24,14,   3,-32,-1,2),
    (-21,17,16, -31,-32,-3,3),
    (-22, 9,15, -68,-23,-4,3),
    (-22, 7,12,-102, -7,-5,2),
    (-21, 8,12,-111, -2,-4,1),
    (-19, 9,20, -82,-11, 0,0),
    (-16,10,28, -29,-14, 6,1),
    (-12,16,30,  14, -5,11,3),
    ( -9,23,26,  41,  4,13,5),
    ( -7,28,21,  58, 10,14,6),
    ( -6,31,17,  68, 14,14,6),
    ( -6,32,15,  72, 14,13,6),
    ( -7,33,13,  71, 11,12,5),
    ( -9,33,11,  68,  3,10,4),
    (-11,33,10,  63, -6, 7,3),
    (-13,32, 9,  57,-13, 5,2),
    (-15,32, 8,  49,-18, 3,1),
    (-16,31, 7,  43,-20, 2,0),
    (-16,31, 7,  40,-21, 1,0),
]

def elbow_for(grip):
    # Two 16.5 px bones; the elbow points out and back, bending down on lift.
    root=(-11,5,0)
    delta=[b-a for a,b in zip(root,grip)]
    distance=hypot(*delta)
    assert 1<distance<=33
    direction=[v/distance for v in delta]
    pole=(-.55,1,-.78)
    along=sum(v*w for v,w in zip(direction,pole))
    normal=[v-along*w for v,w in zip(pole,direction)]
    bend=sqrt(16.5**2-.25*distance**2)/hypot(*normal)
    return [a+.5*b+bend*c for a,b,c in zip(root,delta,normal)]

def hammer(c,grip,pitch,yaw,s,f):
    pitch*=pi/180
    yaw*=pi/180
    def p(x,y,z):
        # Across, toward the striking face, along the shaft.
        length=z*cos(pitch)-y*sin(pitch)
        point=(x*cos(yaw)+length*sin(yaw),y*cos(pitch)+z*sin(pitch),length*cos(yaw)-x*sin(yaw))
        return project(grip,point,s,f)
    # Wooden handle and rubber grip. Paint the glove over the wrapping.
    c.line(K,p(0,0,-6),p(0,0,30),w=5)
    c.line(R,p(0,0,-6),p(0,0,30),w=3)
    c.line(U,p(0,0,-5),p(0,0,28))
    c.line(A,p(0,0,-5),p(0,0,8),w=4)
    c.line(D,p(0,0,3),p(0,0,7))
    c.line(Z,p(0,0,-6),p(0,0,-5),w=4)
    c.line(K,p(0,0,21),p(0,0,27),w=5)
    c.line(V,p(0,0,22),p(0,0,23),w=4)
    # Steel breaker. Bevels and the face turn with the shaft, even when
    # the grip is foreshortened toward the camera.
    edge=[(-11,35),(-4,27),(4,27),(6,26),(10,26),(10,34),(6,34),(4,33),(-3,33)]
    near=1 if -cos(yaw)*s-sin(yaw)*f>=0 else -1
    for side,ink in [(-near,K),(0,C),(near,E)]:
        c.shape(ink,*(p(3*side,y,z) for y,z in edge))
    def lip(y,z):return p(3*near,y,z)
    c.shape(D,lip(-9,33),lip(-2,30),lip(5,29),lip(5,33),lip(-4,33))
    c.line(G,lip(-10,35),lip(-3,32),lip(5,32),lip(6,34),lip(10,34))
    c.line(A,lip(-2,27),lip(-2,32),w=2)
    c.line(Z,lip(0,27),lip(0,32))
    c.line(WHITE,lip(0,31),lip(0,32))
    if (-sin(pitch))*(cos(yaw)*f-sin(yaw)*s)>0:
        c.shape(C,p(-3,10,26),p(3,10,26),p(3,10,34),p(-3,10,34))
    c.line(G,p(-3,10,34),p(3,10,34))
    c.line(WHITE,lip(10,34),lip(10,31))

def coat(c,waist,neck,s,f):
    q=-1 if s<0 else 1
    a=abs(s)
    # Fitted coat, hem and diagonal harness.
    w=1-.32*a
    d=c.local(waist,q*w,(neck[0]-waist[0])/-32)
    d(Q,-12,4,-9,-12,-14,-25,-9,-29,1,-32,11,-28,13,-22,10,-11,13,4,4,6,-4,4)
    d(R,-11,2,-8,-12,-13,-25,-9,-28,3,-31,11,-26,10,-12,12,2,1,4)
    d(T,-12,-24,-6,-28,5,-28,10,-23,7,-19,8,-10,-7,-9,-6,-14,-9,-18)
    d(S,-6,-21,5,-19,9,-23,10,-18,4,-13,-5,-10,-1,-16)
    d(U,-11,-23,-6,-28,3,-27,-6,-24,-8,-20)
    d(V,-11,-25,-8,-28,-2,-28)
    d(U,-6,-13,1,-15,-2,-12)
    d(Q,-8,-11,0,-12,-5,-9)
    d(V,-10,-19,10,-19,10,-17,-9,-16)
    d(WHITE,-10,-19,-3,-19)
    d(A,-11,-6,10,-6,10,-2,-11,-2)
    for i in [-8,-4,3,7]:
        d(E,i,-6,i+1,-6)
    if f>=0:
        shift=8*a
        d(Q,shift,-25,shift+1,1)
        d(A,-9+shift,-28,shift+8,-9,shift+5,-8,-11+shift,-24)
        d(D,-9+shift,-28,shift+7,-10)
        d(Z,shift-3,-22,shift,-20)
        d(B,shift-5,-16,shift-1,-16,shift-1,-12,shift-6,-12)
        d(Z,shift-5,-15,shift-3,-15)
        d(E,shift-6,-14,shift-3,-14)
        d(H1,shift+4,-14,shift+9,-16,shift+7,-13)
        d(U,shift+2,-10,shift+7,-12)
        d(Z,shift-1,-5,shift+2,-5,shift+2,-4,shift-1,-4)
    d(K,-11,-7,-5,-7,-5,0,-12,0)
    d(H1,-11,-6,-6,-6,-7,-3,-11,-3)
    d(Z,-9,-4)
    d(R,0,4,5,2,10,5)
    if f<=0: pack(c,neck,s)

def pack(c,neck,s):
    q=1 if s>=0 else -1
    d=c.local(plus(neck,(-s*10,2)),q*(1-abs(s)*.41))
    d(K,-8,2,-4,0,7,1,10,4,9,20,7,23,-8,23,-11,17,-10,5)
    d(B,-9,5,-6,2,7,3,8,18,3,21,-8,19)
    d(C,-7,5,-3,2,5,3,4,16,-6,16)
    d(Q,-10,3,-7,0,8,0,9,5,6,8,-8,8)
    d(H1,-8,2,-4,1,8,2,5,6,-8,6)
    d(U,-7,2,-2,1,5,2)
    d(V,-5,5,3,5)
    d(A,-6,12,3,12,3,19,-7,19)
    d(E,-5,12,2,12)
    d(D,-5,14,2,14)
    d(K,-8,3,-8,17)
    d(K,5,4,5,20)
    d(V,5,11,6,11)
    d(A,-12,10,-9,10,-9,17,-12,17)
    d(Z,-11,11,-10,15,width=2)
    d(WHITE,-11,12,-11,14)
    d(B,-7,4,-9,-9)
    d(U,-9,-9)

def driver(direction,mode='idle',frame=0,count=1,layer="full"):
    c=Cel()
    s,f=DIRECTIONS[direction]
    length=hypot(s,f)
    s,f=s/length,f/length
    t=frame/count
    a=t*tau
    moving=mode in ['walk','run']
    run=mode=='run'
    sit=mode=='sit'
    dash=mode=='dash'
    attack=mode=='attack'
    step=sin(a)
    breath=round(sin(a)*1.25) if mode in ['idle','sit'] else 0
    low=curve(t,[(0,3),(.23,13),(.74,12),(1,0)]) if dash else 0
    grip_x,grip_y,grip_z,angle,bearing,lean,down=SWING[frame if attack else 0]
    if moving:lean=10 if run else 4
    lean+=low*1.4
    pelvis=(X,Y-51+low+down+(22 if sit else 0)+(4-6*abs(step) if run else 3*abs(step) if moving else 0))
    shoulder=plus(pelvis,(s*lean,-32+breath+low*.57+(3 if run else 0)))
    head_at=plus(shoulder,(s*(2+(3 if moving else 0)+low*.27),1))
    # Back arm and leg cross behind the torso for the side views.
    def depth(i):return -i*s
    for i in sorted([-1,1],key=depth):
        if moving:
            z,lift=foot(t,i,164 if run else 128,.32 if run else .415,21 if run else 10)
        else:
            z,lift=-i*((8 if abs(s)>.95 else -3*s*f)+low*.94),0
        hip=plus(pelvis,(i*f*6,i*s*2))
        if sit:
            knee=plus(hip,(s*19+i*f*3,3+f*7))
            ankle=plus(knee,(s*3,20))
        else:
            ankle=(X+i*f*(8+low*.27)+s*z,Y-4+f*z*.31-i*s*1.55-lift)
            knee=mix(hip,ankle,.50)
            k=4+lift*.75+low*.8+down*.41+(4 if run or moving else 0)
            knee=plus(knee,(s*k+i*f*2.2,-lift*.17+f*k*.16))
        if layer!="upper":leg(c,hip,knee,ankle,s,f,depth(i)<0)
    if layer=="legs":return c.framed()
    waving=(4 if moving else 1.4)*sin(a*2)
    tail=plus(shoulder,(-s*(24+low*.7+int(run)*13)+f*14,11+f*(-4)+waving-11*int(moving)-low*.54))
    mid=plus(shoulder,(-s*(15+int(run)*5)+f*6,2+sin(a*2+1.4)*2))
    c.shape(N,plus(shoulder,(-4,1)),plus(mid,(-2,-2)),tail,plus(tail,(-4,4)),plus(mid,(1,4)),plus(shoulder,(3,1)))
    c.line(L,plus(mid,(0,-1)),tail)
    if f>0 and abs(s)>.3:pack(c,shoulder,s)
    def limb(i,far):
        start=project(shoulder,(11*i,5,0),s,f)
        drive=-step*i*(12+run*3) if moving else 0
        if i==-1:
            if moving:
                grip=(-16,29-abs(drive)*.49,7+drive)
                pitch,yaw=38+drive*.84,-24
            elif sit:
                grip=(-11,23,15)
                pitch,yaw=12,-67
            elif dash:
                grip=(-16,22,-18)
                pitch,yaw=9,-164
            else:
                grip=(grip_x,grip_y,grip_z)
                pitch,yaw=angle,bearing
            hand=project(shoulder,grip,s,f)
            elbow=project(shoulder,elbow_for(grip),s,f)
            hammer(c,hand,pitch,yaw,s,f)
        else:
            armz=drive+1
            elbow=plus(start,(f*3+s*(drive*.7-4),15+drive*.14))
            hand=plus(start,(f*4+s*armz,27-abs(drive)*.58+f*armz*.38))
            if sit:
                elbow=plus(start,(f*3,13))
                hand=plus(start,(-f*6+s*16,21+f*7))
            elif dash:
                hand=plus(start,(s*24+f*7,-2+f*6))
                elbow=plus(mix(start,hand,.53),(-s*5,6))
            elif attack:
                # Free arm counterbalances the forward blow.
                reach=curve(t,[(0,1),(.22,15),(.53,-20),(.66,-17),(1,1)])
                hand=plus(start,(s*reach+f*(4+.3*abs(reach)),27-.61*abs(reach)+f*reach*.32))
                elbow=plus(mix(start,hand,.55),(f*4-s*6,3))
        arm(c,start,elbow,hand,far)
    near=-1 if s>=0 else 1
    hide=abs(s)>.3 or f<0
    if hide:limb(-near,True)
    coat(c,pelvis,shoulder,s,f)
    d=c.local(shoulder,-1 if s<0 else 1)
    d(M,-10,-1,5,-3,10,0,5,8,-7,5)
    d(N,-10,0,3,-2,9,1,2,5,-6,4)
    d(L,-10,0,2,2,8,0,width=1)
    d(J,-9,0,-6,1)
    head(c,head_at,s,f)
    if not hide:limb(-near,False)
    limb(near,False)
    return c.framed()


def talon(c,root,elbow,fist,reach,far):
    shadow=Q if far else 30
    d=c.region(root,elbow)
    d(K,-8,-.1,4,-.14,8,.18,3,.73,5,1,-4,1,-6,.33)
    d(B,-7,.06,0,-.22,7,.19,1,.55,1,.95,-4,.84)
    d(shadow,-6,.14,-1,-.08,5,.16,2,.36,-1,.52,-4,.49)
    d(25,-4,.44,3,.31,2,.43,-1,.59)
    d(27,-4,.45,0,.39)
    d(D,-4,.51,-1,.56,-3,.98)
    d(E,-6,.14,-3,0)
    d(K,-6,.17,-8,-.49,-2,.04)
    d(D,-7,-.42,-6,.14)
    d=c.region(elbow,fist)
    d(K,-3,-.07,5,-.08,7,.28,3,.88,4,1,-3,1,-6,.38)
    d(C,-2,-.06,4,.12,2,.7,0,1,-3,.47)
    d(24,-6,.17,0,.12,2,.3,-3,.6)
    d(26,-4,.18,-2,.24,-3,.5)
    d(32 if not far else D,2,.11,4,.18,3,.54)
    d(B,-4,.47,-10,.66,-4,.09)
    d(E,-10,.66,-4,.13)
    d(A,-4,.79,4,.68,3,.96,-4,1.05)
    d(25,-4,.82,4,.78)
    d=c.local(fist,reach)
    for i in range(3):
        x=3*i-4
        end=11+i*2
        d(K,x,-2,x+3,1,x+4,7,x,end,x+1,7)
        d(D if far else F,x,0,x+2,6,x,end-1,width=1)
        d(26,x+1,4)
    d(Q,-4,-2,2,-3,5,0,1,3,-4,1)
    d(26,-2,-1,1,-2)

def monster(direction,mode='idle',frame=0,count=1):
    c=Cel()
    s,f=DIRECTIONS[direction]
    face=-1 if s<0 else 1
    t=frame/count
    a=t*tau
    march=mode=='walk'
    shove=sin(a) if march else 0
    prep=mode=='windup'
    attack=mode=='strike'
    recoil=mode=='hurt'
    gone=mode=='fall'
    braced=t if prep else (max(0,1-t*6) if attack else 0)
    lash=curve(t,[(0,.91),(.12,1),(.38,.82),(1,0)]) if attack else 0
    stagger=curve(t,[(0,.69),(.18,1),(.65,.38),(1,0)]) if recoil else 0
    fall=t*t*(3-2*t) if gone else 0
    depth=lambda i:-i*s
    rise=3*abs(shove)+3*braced+lash*9+40*fall
    pelvis=(X,Y-45+rise)
    tilt=12+lash*12-21*stagger-braced*12
    lift=2*sin(a) if mode=='idle' else 0
    trunk=plus(pelvis,(tilt*s-6*f*stagger,-29+lift+fall*20+stagger*2-braced*8))
    headpos=plus(trunk,(s*13+f*2,3+f*4+lash*5+stagger*-8+fall*6))
    for i in sorted([-1,1],key=depth):
        hip=plus(pelvis,(i*f*6,-1))
        if march:
            sweep,up=foot(t,i,2.1/.026,.40,13)
        else:
            sweep,up=i*(10 if abs(s)>.95 else -s*f*6),0
        heel=(X+i*f*(15+braced*3)+s*sweep,Y-5-2*i*s+f*sweep*.18-up)
        knee=plus(mix(hip,heel,.45),(i*f*5+s*(10+up*.7),-up*.25-9*fall))
        d=c.region(hip,knee)
        d(A,-7,0,5,-.18,7,.36,3,1.14,-3,.99)
        d(30,-5,.09,4,0,0,.61,-4,.29)
        d(C,-5,.21,1,.23,-1,.78,-4,.5)
        d(26,-5,.26,-1,.37)
        d=c.region(knee,heel)
        d(K,-4,0,5,-.16,3,.4,6,.62,1,1,-3,1,-4,.64)
        d(C,-4,.04,1,.04,-1,.6,-2,.95)
        d(E,-4,.03,-3,.48)
        d(25,1,.8,3,.22)
        d=c.local(heel,face)
        d(A,-5,-3,1,-3,6,2,10,3,8,4,-4,4)
        d(C,-3,-1,3,0,6,2,-3,1)
        d(E,4,2,9,3)
    def upper(i,far):
        start=plus(trunk,(i*f*17-s*4,3-i*s*4))
        elbow=plus(start,(i*f*(8+braced*7)-s*(12+10*braced)+s*(-shove*i*9+lash*18),20-braced*23+5*shove*i-lash*14-fall*12))
        fist=plus(elbow,(s*(15+22*lash-shove*i*8)+f*i*(3+braced*4-lash*14),21-26*braced-13*lash-6*stagger+4*i*shove-34*fall))
        talon(c,start,elbow,fist,face if abs(s)>.5 else i,far)
    near=-1 if s>0 else 1
    upper(-near,True)
    # Bent metal, exposed fibre bundles and the three bars of the signal.
    for i in [-1,1]:
        d=c.local(trunk,i)
        d(K,4,0,11,-16,10,-6,18,-24,17,-6,12,4)
        d(D,13,-5,18,-23,15,-6)
        d(32,16,-17,18,-23)
        d(25,8,-7,6,-15,14,-1)
        d(A,12,2,21,-12,18,3)
        d(E,16,-2,21,-12)
        for j in range(2):
            d(A,3,-3,12,-10+j*2,19,-4+j*3,20,14,16,22,12,16,width=1)
    d=c.region(trunk,pelvis)
    d(A,-17,-.13,-6,-.29,14,-.2,20,.05,11,.56,9,1.08,-10,1,-8,.58)
    d(C,-11,-.16,-5,-.36,9,-.19,13,.1,1,.57,-16,.16)
    d(24,-12,.09,14,.09,7,.69,4,.87,-6,.94)
    for i in [-1,1]:
        for j in range(3):
            y=.25+j*.17
            d(K,i*2,y+.13,i*(16-2*j),y-.11,i*10,y+.08)
            d(25,i,y+.1,i*(13-j),y-.08,i*8,y+.11)
            d(27 if f>-.5 or prep else 26,i*2,y+.09,i*(13-j),y-.04)
            d(28 if prep else 26,i*2,y+.1,i*5,y+.07)
    d(26,0,.16,0,.79)
    d(28,0,.29,0,.63)
    d=c.local(headpos,face)
    d(K,-12,1,-10,-11,-2,-17,8,-14,11,-10,9,-2,6,5,-3,8)
    d(30,-11,-4,-8,-12,1,-15,8,-11,8,-5,-6,1)
    d(D,-9,-10,-3,-16,6,-13,3,-11,-4,-11)
    d(32,-7,-13,-1,-16)
    d(A,-4,-9,7,-12,11,-10,10,-2,5,2,-4,1)
    if f>-.6:
        x=round(abs(s)*6)
        d(25,x-7,-6,x,-10,x+6,-7,x+5,-1,x,1,x-6,0)
        d(26,x-6,-5,x,-8,x+6,-6,x+4,-2,x-4,-2)
        d(27,x-4,-5,x+4,-6,x+3,-3,x-4,-3)
        d(WHITE,x-2,-5,x+2,-5,width=2)
        d(27,x+2,0,x,5)
        if prep:d(28,x-8,-5,x+10,-6)
    else:
        for y in [-9,-6,-3]:
            d(K,-6,y,6,y,width=2)
            d(25,-3,y,3,y)
        d(27,6,-8,8,-4)
    upper(near,False)
    image=c.framed()
    if (recoil or gone) and frame<2:
        flash=Image.new('RGBA',image.size,'#fff2b1')
        flash.putalpha(image.getchannel('A'))
        image=Image.blend(image,flash,.97 if frame==0 else .49)
    if gone:
        image.putalpha(image.getchannel('A').point(lambda x:round(x*(1-fall))))
    return image


def save_driver(sheet,action):
    # Hard edges and a margin for in-shader bobbing above and below every cel.
    alpha=sheet.getchannel('A')
    if any(alpha.histogram()[1:255]):
        raise ValueError(f"Non-binary alpha in {action}")
    margin=2 if action=='upper' else 0
    for x in range(0,sheet.width,W):
        for y in range(0,sheet.height,H):
            a,b,c,d=alpha.crop((x,y,x+W,y+H)).getbbox()
            if a<=0 or b<=margin or c>=W or d>=H-margin:
                raise ValueError(f"Clipped {action} at {x//W}, {y//H}")
    sheet.save(DEST/f'driver_{action}.png')


def bake_attack_layers():
    # 16 gait cels per row. Walking occupies rows 0..7, sprinting 8..15.
    # The upper sheet matches the stationary strike exactly. Both sheets are
    # hard-edged RGBA, with an integer number of texels from belt to pivot.
    layers = Image.new("RGBA", (16*W,16*H))
    upper = Image.new("RGBA", (len(SWING)*W,8*H))
    for d in range(8):
        for i in range(len(SWING)):
            cel=driver(d,"attack",i,len(SWING),"upper")
            upper.paste(cel,(i*W,d*H))
        for row,mode in enumerate(("walk","run")):
            for i in range(16):
                cel=driver(d,mode,i,16,"legs")
                layers.paste(cel,(i*W,(d+8*row)*H))
    save_driver(layers,'steps')
    save_driver(upper,'upper')

def bake(only_driver=False):
    DEST.mkdir(exist_ok=True,parents=True)
    clips=[
        ("driver",driver,dict(idle=12,walk=16,run=16,attack=len(SWING),dash=8,sit=8)),
        ("signal",monster,dict(idle=12,walk=16,windup=12,strike=9,hurt=7,fall=10))
    ]
    bake_attack_layers()
    for name,paint,actions in clips:
        if only_driver and name!="driver":continue
        for action,n in actions.items():
            sheet=Image.new("RGBA",(W*n,H*8))
            edges=[]
            for d in range(8):
                for i in range(n):
                    cel=paint(d,action,i,n)
                    box=cel.getbbox()
                    if box and (0 in box or box[2]==W or box[3]==H):
                        edges.append((d,i,box))
                    sheet.paste(cel,(i*W,d*H))
            print(name,action,len(edges),'edge contacts',edges[:2])
            if edges:
                raise ValueError(f"Clipped sheet: {name} {action}")
            if name=="driver":save_driver(sheet,action)
            else:sheet.save(DEST/f'{name}_{action}.png')


def board(name,actor,action="idle"):
    img=Image.new('RGB',(8*116,156),'#1a2430')
    draw=ImageDraw.Draw(img)
    for i in range(8):
        x=i*116
        for y in range(156):
            draw.line([(x,y),(x+115,y)],fill=(17+y//9,23+y//8,33+y//10))
        draw.line([(x+6,133),(x+109,133)],fill='#485763')
        draw.line([(x+56,135),(x+60,135)],fill='#91bfb5')
        spr=actor(i,action)
        img.paste(spr,(x+58-X,8),spr)
        label=['S','SE','E','NE','N','NW','W','SW'][i]
        draw.text((x+58,144),label,fill='#9ec5bc',anchor='mm',font=ImageFont.load_default(size=9))
    img.resize((img.width*2,img.height*2),Image.Resampling.NEAREST).save(ROOT/'build'/(name+'.png'))

if __name__=='__main__':
    (ROOT/'build').mkdir(exist_ok=True)
    if "--bake" in sys.argv or "--driver" in sys.argv:
        bake("--driver" in sys.argv)
    else:
        board('directions',driver)
        board('creature',monster)
