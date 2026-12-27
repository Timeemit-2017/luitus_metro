-- Frost cabinet: hospital chiller on torn-out caster frames.
-- The left door hangs from the compressor lines and serves as a pile driver.
local K,A,B,C,D,E,F,G,H,J,U,V,L,M,N,O,P,Q,R,S,T=colors([[
0b1220 121e2e 1b3343 295368 42758a 73a6ae a4c7c9 d3e8de f1fff5
413039 703a30 a45335 db7840 f9b95c ffdf99 123c62 1f6792 369ac1 70d9eb b4f4ff ebffff]])
local function frost(d,x,y,len,height)
  d(F,x,y,x+len,y-1,x+len-1,y+2,x+len*.75,y+1,x+len*.47,y+3,x+2,y+2)
  d(G,x,y,x+2,y-2,x+len*.45,y-1,x+len*.57,y-2,x+len,y-1,x+len-1,y+1,x+len*.45,y,x+1,y+1)
  d(H,x+1,y-1,x+len*.45,y-1)
  d(S,x+len*.6,y-1,x+len*.84,y-1)
  for j=1,3 do
    local i=x+len*({.13,.32,.76})[j]
    local h=y+height*({1,.61,.79})[j]
    d(E,i-1,y+1,i+2,y+1,i,h)
    d(S,i-1,y+1,i,h-1)
    d(T,i,y+1,i,y+3)
  end
end
local function pipe(p,q,bend,y,steel)
  local u,v=p[1],p[2]
  local m=mid(p,q,.44)
  local dx,dy=m[1]+bend,m[2]+y
  local x1,y1=u*.44+dx*.56,v*.18+dy*.82
  local x2,y2=q[1]*.42+dx*.58,q[2]*.17+dy*.83
  local function draw(c,w,shift)
    line(c,w,u,v+shift,x1,y1+shift,dx,dy+shift,x2,y2+shift,q[1],q[2]+shift)
  end
  draw(K,5,0) draw(steel and C or U,3,0)
  draw(steel and E or L,1,-1)
  line(steel and G or M,1,dx-1,dy-1,dx+1,dy-1)
end
local function wheel(o,r,flash)
  local x,y=o[1],o[2]
  oval(K,x,y,r+1,r+1) oval(D,x,y,r,r)
  oval(A,x,y+1,r-1,r-1) oval(flash and Q or C,x,y,r-3,r-3)
  oval(flash and T or G,x-1,y-1,1,1)
  line(F,1,x-2,y-r,x+1,y-r)
end
local function paint(r,act,i,n)
  local t,a,s,f,fall,hit,charge,crush,walk,idle=initPose(r,act,i,n)
  local strike=act=="strike"
  local up=act=="windup" and keys(t,0,0,.18,.09,.74,1,.90,1,1,.72) or 0
  local slam=strike and keys(t,0,.88,.11,1,.45,.93,1,0) or 0
  local bounce=strike and keys(t,0,.3,.11,0,.30,1,.49,0) or 0
  local step=walk and sin(a) or 0
  local near=s>0 and -1 or 1
  local wobble=walk and cos(2*a)*2.5 or idle and sin(a)*1.5 or 0
  local behind,outline,body,shine={},{},{},{}
  use(body)
  local origin=pt(X+f*step*4+s*(5*slam-5*hit-3*up),Y-65+wobble+13*slam-8*up+3*hit+fall*37)
  local lean=-s*(.095+.18*slam-.27*hit-.13*up)+.06*f*step+fall*.33
  local height=1-.43*fall
  local function xyz(x,y,z)
    return add(origin,x*f+z*s+y*lean,y*height+.26*(-x*s+z*f))
  end
  local function leg(side)
    local z,lift=side*9,0
    if walk then z,lift=foot(t,side,9) end
    local knee=xyz(side*(15+fall*7),37,z*.45)
    local heel=pt(X+side*f*(16+fall*12)+s*(z-3),Y-lift-9+f*z*.17-s*side*2)
    local top=xyz(side*10,17,-5)
    pipe(add(top,-4,1),add(heel,-4,-3),-side*4,1,false)
    local b=limb(top,knee)
    b(A,-8,0,8,0,7,1,-8,1)
    b(C,-7,0,3,0,4,.9,-6,.86)
    b(E,-6,.05,-5,.9,-4,.04)
    b=limb(knee,heel)
    b(K,-8,0,8,-.1,5,.9,-7,1)
    b(D,-4,.1,2,.1,1,.86,-4,.95)
    b(F,-4,.14,-4,.72)
    b(U,4,.2,6,.06,4,.8,3,.83)
    wheel(knee,6,false)
    local h=localart(heel,s<0 and -1 or 1)
    h(A,-10,0,-6,-6,4,-5,13,0,15,7,11,9,-10,9)
    h(C,-9,0,-6,-5,4,-4,11,0,8,5,-8,5)
    h(E,-8,0,-5,-4,5,-3,10,1,3,3,-3,1)
    h(G,-7,-2,2,-4,5,-3,-2,-2)
    h(B,-7,3,-2,3,-1,7,-7,7)
    h(D,1,5,11,3,13,6,3,7)
    h(F,6,4,12,3)
    h(L,-8,1,-6,1,-6,4,-8,4)
  end
  leg(-near) leg(near)
  local function arm(side)
    local heavy=side==-1
    local sh=xyz(side*20,-15,0)
    local elbow=xyz(side*(29+6*up),-1-17*up+step*side*5, -8+side*step*6)
    local pivot
    if heavy then
      pivot=pt(X-side*(-f)*(36-12*slam+4*up+fall*12)+s*(14+30*slam+5*up-4*step),
        Y-35+step*5-56*up+8*slam-5*bounce+f*(4+slam*6)+fall*9)
      elbow=add(elbow,s*(19*slam-6*up),-13*up-9*slam)
    else
      pivot=xyz(35+5*up,30+5*step-10*up-10*slam,12-9*step-13*slam)
    end
    pipe(sh,elbow,side*f*7-s*4,-9,true)
    pipe(add(sh,1,3),add(elbow,3,4),side*f*9-s*4,5,false)
    local b=limb(sh,elbow)
    b(A,-8,0,7,0,5,1,-6,1)
    b(C,-6,0,2,0,0,1,-5,.96)
    b(E,-6,.1,-3,.09,-5,.75)
    b(J,4,.2,6,.2,5,.81,3,.81)
    b(L,4,.3,4,.66)
    pipe(add(elbow,-3,0),add(pivot,-3,0),-5,9,false)
    pipe(add(elbow,2,0),add(pivot,2,0),3,1,true)
    pipe(add(elbow,5,-3),add(pivot,6,0),6,-4,false)
    wheel(elbow,7,up>.55)
    wheel(sh,8,up>.52)
    local p=localart(sh,side*(f<0 and -1 or 1))
    p(B,-6,-2,-4,-11,3,-14,12,-9,12,2,5,5,4,-2)
    p(D,-4,-7,0,-13,9,-10,12,-5,3,-3)
    p(E,-3,-8,0,-13,9,-10,4,-9)
    p(G,-1,-12,7,-10)
    p(L,7,-3,10,-4,10,0,7,1)
    frost(p,-3,-12,12,7)
    if heavy then
      -- Deep enamel door. The lifting edge travels first, the hoses follow.
      local k=.12+up*.55-.11*slam+step*.09-.2*hit+.46*fall
      local u,v=cos(k),sin(k)*(s<0 and -1 or 1)
      local width=.74+.26*abs(f)
      local d=plane(pivot,u*width,-v*width,v,u)
      d(K,-14,-23,8,-23,13,-18,13,22,10,24,-14,24)
      d(C,8,-22,12,-18,12,22,8,23)
      d(E,9,-20,11,-17,11,18,9,22)
      d(D,-13,-22,8,-22,8,22,-13,22)
      d(F,-12,-22,7,-22,7,-19,-11,-18,-11,19,-13,22)
      d(A,-10,-17,6,-18,6,19,-10,20)
      d(C,-9,-16,5,-17,5,16,-9,18)
      d(D,-8,-15,4,-16,4,4,-7,12)
      d(E,-7,-14,2,-14,-8,-4)
      d(F,-7,-13,-1,-13,-6,-9)
      d(B,-8,14,2,6,-1,16,-8,17)
      d(B,-7,-4,-4,-1,-6,4,-4,7,-8,12)
      d(K,0,-10,4,-10,4,8,0,9)
      d(E,1,-9,4,-9,4,-6,3,-6,3,5,4,5,4,7,1,7)
      d(H,1,-9,1,4)
      d(J,-12,11,-9,11,-9,16,-12,16)
      d(L,-12,12,-9,12,-9,14,-12,14)
      d(O,-8,-8,-3,-8,-3,-5,-8,-5)
      d(up>.45 and T or R,-7,-7,-4,-7)
      d(A,-12,20,8,19,7,23,-12,23)
      d(E,-10,20,6,19)
      frost(d,-13,-22,21,10)
      frost(d,-9,16,14,6)
      if strike and t<.52 then
        use(shine)
        local btm=pt(pivot[1]+v*21,min(pivot[2]+u*23,132))
        for j=1,12 do
          local dx=sin(j*3.83)*(10+t*41)
          local dy=-(abs(cos(j*4.58))*(4+25*sin(t*5)))
          local x,y=btm[1]+dx,btm[2]+dy
          line(j%2==1 and S or Q,1,x,y,x+dx*.23,y+dy*.35)
          if j%3==1 then poly(F,x,y,x+3,y-3,x+1,y+2) end
        end
        use(body)
      end
    else
      local d=localart(pivot,s<0 and -1 or 1)
      d(A,-11,-12,-6,-17,5,-17,10,-11,10,6,-8,6)
      d(C,-9,-10,-6,-15,5,-15,8,-11,8,3,-8,4)
      d(E,-9,-10,-6,-15,3,-14,4,-9,-4,-6)
      for j=-7,5,4 do
        d(K,j,-6,j+2,-6,j+3,9,j+1,12,j,7)
        d(D,j,-5,j+1,-5,j+2,7,j,8)
        d(S,j+1,6,j+1,10)
      end
      d(J,-8,-9,9,-9,9,-5,-8,-5)
      d(L,-7,-8,7,-8,8,-7,-7,-7)
      frost(d,-8,-14,14,7)
    end
  end
  arm(-near)
  -- Cabinet walls and top, projected independently for each octant.
  local function wall(x,z,xx,zz)
    return plane(xyz(x,0,z),xx*f+zz*s,.26*(-xx*s+zz*f),lean,height)
  end
  local top=plane(xyz(0,-29,0),f,-s*.26,s,.26*f)
  top(B,-20,-12,20,-12,20,12,-20,12)
  top(E,-19,-12,19,-12,19,11,-19,11)
  top(F,-17,-11,18,-11,13,4,-16,9)
  top(G,-17,-8,-2,-9,7,-6,-12,-4)
  top(C,-9,-5,4,-6,8,4,-7,5)
  top(B,-8,-4,4,-3,4,2,-6,3)
  for z=-9,9,5 do top(H,8,z,16,z) end
  if abs(s)>.1 then
    local p=wall(near*20,0,0,1)
    p(A,-12,-29,12,-29,12,24,-12,24)
    p(C,-11,-28,11,-28,11,19,-11,19)
    p(E,-11,-28,10,-28,10,-26,-10,-24)
    p(B,-11,-21,8,-25,9,15,-9,18)
    for z=-8,9,4 do
      p(D,z,-23,z+2,-23,z+2,9,z,13)
      p(E,z,-20,z,0)
    end
    p(A,-10,-8,10,-8,10,15,-10,15)
    for y=-6,13,4 do
      p(D,-9,y,7,y,7,y+2,-9,y+2)
      p(F,-8,y,4,y)
    end
    frost(p,-11,-28,22,12)
    p(J,-8,18,10,18,10,21,-8,21)
    p(V,-7,18,10,18)
  end
  if abs(f)>.1 then
    local d=wall(0,f>0 and 12 or -12,1,0)
    d(K,-20,-29,20,-29,20,23,-20,23)
    d(D,-19,-28,19,-28,19,18,-19,18)
    d(B,-18,-24,17,-24,17,16,-18,16)
    if f>0 then
      -- The empty upper compartment has just a narrow red defrost lamp.
      d(A,-17,-23,17,-23,17,3,-17,3)
      d(K,-15,-22,15,-22,15,1,-15,1)
      d(C,-15,-22,15,-22,13,-18,-12,-17,-12,1,-15,1)
      d(D,-10,-19,13,-21,14,-17,-9,-16)
      d(O,-10,-15,11,-15,13,-6,8,-7,2,-3,-9,-4)
      d(B,-11,-15,13,-15,8,-12,-8,-11)
      d(J,-12,-9,13,-11,12,-7,-10,-5)
      d(V,-10,-9,11,-10,10,-8,-9,-7)
      d(L,-7,-9,8,-10,7,-8,-6,-7)
      d(N,-5,-9,6,-9)
      d(H,-2,-9,4,-9)
      d(C,-15,0,15,-2,16,3,-14,3)
      d(F,-14,0,8,-2,13,0,-1,1)
      d(E,-17,4,15,4,15,14,-17,14)
      d(D,-14,7,14,6,13,13,-14,14)
      d(C,-13,14,-5,8,4,12,12,6,16,14)
      d(A,-11,8,7,8,7,11,-11,11)
      d(G,-10,8,6,8)
      d(E,-9,9,4,9)
      d(E,15,-22,17,-22,17,3,15,3)
      d(G,16,-21,16,-5)
      frost(d,-16,1,24,9)
      d(Q,9,-3,11,5,13,8,11,14,10,5)
      if up>.3 then
        d(M,-13,-9,13,-10)
        d(H,-7,-9,8,-10)
        d(R,-9,-2,9,-3)
      end
    else
      -- Service side with compressor, bent fins and copper return.
      d(K,-15,-23,15,-23,15,17,-15,17)
      for x=-13,12,4 do d(C,x,-22,x+1,-22,x+1,14,x,14) end
      for y=-21,9,4 do
        d(U,-12,y,12,y,12,y+2,-12,y+2)
        d(V,-11,y,11,y)
        d(L,-10,y,0,y)
      end
      d(B,-13,4,-8,0,5,0,12,7,11,15,-13,15)
      d(D,-12,5,-7,0,4,1,8,5)
      d(F,-9,3,4,2)
      d(J,-14,-21,-12,-21,-12,10,-14,10)
      d(L,-14,-20,-14,9)
      d(E,11,-18,13,-18,13,9,11,9)
      d(A,-7,8,6,8,6,13,-7,13)
      d(L,-5,10,2,10)
    end
    d(A,-18,16,18,16,18,24,-18,24)
    for x=-15,15,4 do
      d(C,x,17,x+1,17,x+1,21,x,21)
      d(E,x,17,x,19)
    end
    frost(d,-20,-28,23,11)
    frost(d,1,-28,18,7)
    frost(d,2,16,16,8)
  end
  local side=near
  for j=1,2 do
    local p=xyz(side*(1+j*5),-27,-7)
    pipe(p,xyz(side*(13+j*4),-6,-8),side*f*4-s*4,-18-j*3,j==2)
  end
  arm(near)
  contour(body,outline,K)
  use(behind)
  for j=1,11 do
    local u=(t+j*.217)%1
    local x=X+sin(j*7.49)*28+cos(a+j)*3
    local y=Y-88+u*80
    if j%3==1 then line(E,1,x,y,x-1,y+3)
    else dot(j%2==0 and S or D,x,y) end
  end
  return {behind,outline,body,shine}
end
return {frames={12,16,12,10,7,12},layers={"落霜","轮廓","柜体与门板","崩冰"},paint=paint}
