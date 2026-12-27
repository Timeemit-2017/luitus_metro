-- Last train commuter. Briefcase in the left hand, right hand reaching.
local K,A,B,C,D,E,F,G,H,J,M,N,Q=colors([[
18152d 29234e 443876 65539d 8a73c3 ad96e5 cbb2ff e1d0ff fbf0ff
7e49b7 e780f0 ffcceb 9ccff5]])
local function paint(r,act,i,n)
  local t,a,s,f,fall,hit,prep,lunge,walk,idle=initPose(r,act,i,n)
  local dir=s<0 and -1 or 1
  local ink,body,ghost,glint={},{},{},{}
  use(body)
  local cycle=walk and sin(a) or 0
  local lift=idle and 1.6*sin(a) or 0
  local rise=3*abs(cycle)+11*prep+6*lunge+lift+hit*2+fall*23
  local root=pt(X+s*(-6*prep+5*lunge-5*hit),Y-48+rise)
  local sway=(walk and 7 or 3)+12*lunge-9*prep-15*hit
  local neck=add(root,s*sway+f*(cycle*2-5*hit),-34+4*prep+7*lunge+7*fall)
  local near=s>0 and -1 or 1
  local function leg(side)
    local far=side~=near
    local z,up=-side*8,0
    if walk then z,up=foot(t,side,14) end
    z=z-side*(5*prep+8*lunge)
    local hip=add(root,side*f*5,0)
    local heel=pt(X+side*f*8+z*s,Y-4+f*z*.17-s*side*1.3-up-(side>0 and 17 or 2)*lunge)
    local knee=add(mid(hip,heel,.5),s*(5+up*.6+prep*8+lunge*5)+side*f*2,-up*.28)
    local p=limb(hip,knee)
    p(A,-5,-.08,5,-.12,4,.89,3,1.12,-4,1.05)
    p(far and B or C,-5,0,1,.09,3,.48,-1,.93,-4,1)
    p(far and C or E,-5,.08,-4,.75,-2,.37)
    p(D,0,.70,-3,.94,2,.83)
    p=limb(knee,heel)
    p(A,-4,-.06,3,-.08,4,.28,2,1,-3,1,-4,.45)
    p(far and B or C,-4,.01,2,.12,-2,.8,-3,.86)
    p(E,-4,.23,-3,.74)
    p(D,-3,.9,1,.78)
    p=localart(heel,dir)
    p(A,-3,-2,2,-2,5,1,8,2,8,4,-3,4)
    p(D,-3,0,1,-1,6,2,-1,1)
    p(F,4,1,7,2)
    p(C,-3,4,5,4)
  end
  leg(-near) leg(near)
  local function arm(side,far)
    local bag=side==1
    local sh=add(neck,side*f*11-s*1,4-side*s*1.5)
    local swing=side*cycle*(bag and -6 or -14)
    local reach=bag and -15*lunge or 30*lunge
    local elbow=add(sh,s*(swing*.64-7-8*prep+reach*.79)+f*side*(5+prep*4),17-5*cycle*side-5*prep-(bag and 6 or 15)*lunge)
    local hand=add(elbow,s*((bag and 9 or 13)+reach*.53+swing*.53-6*prep)+f*side*(1+prep*2+3*lunge+(bag and 1 or 0)),
      (bag and 16 or 12)-abs(swing)*.56-(bag and 9 or 16)*lunge+f*reach*.24-6*prep)
    local p=limb(sh,elbow)
    p(A,-4,0,0,-.25,4,-.04,4,1.03,-4,1.09)
    p(far and C or D,-4,-.03,0,-.21,3,.15,-2,.73,-4,.56)
    p(F,-4,-.04,0,-.24,3,-.04,-1,-.11)
    p(B,-2,.3,3,.43,1,.8,-4,.97)
    p(D,-4,.93,2,.69)
    p=limb(elbow,hand)
    p(A,-4,-.09,3,-.04,3,.89,-2,1,-3,.6)
    p(far and B or C,-4,0,2,.18,-2,.81)
    p(E,-4,0,-3,.58)
    p(G,-2,.87,2,.82,2,.97,-2,1.04)
    if bag then
      local w=6+5*abs(s)
      p=plane(hand,1,-.12*cycle+.22*lunge,-s*(cycle*.2+.42*lunge),1)
      p(B,-3,4,-3,1,3,1,3,4) p(F,-2,2,2,2)
      p(A,-w,4,w,4,w,17,-w,17)
      p(C,-w,4,w-1,4,w-2,9,-w,10)
      p(E,-w,4,w,4) p(E,-w,5,-w,15)
      p(D,-w+2,11,w-2,10)
      p(G,0,9,2,9,2,11,0,11)
      p(M,w-3,4,w-2,4,w-2,10,w-3,10)
      p(B,-w+1,16,w-3,16)
      p(E,-2,0,2,-1,2,2,-2,2)
    else
      p=plane(hand,dir,0,dir*.66*lunge,1-.66*lunge)
      p(E,-2,0,2,-1,3,3,1,6,-2,4)
      p(H,2,0,4,3,6,4)
      p(G,1,3,3,9,2,8) p(F,-1,3,0,9) p(D,-2,3,-2,7)
    end
  end
  arm(-near,true)
  local d=limb(neck,root)
  local w=11-3*abs(s)
  d(A,-w,0,0,-.08,w,.02,w-2,.62,w,1.33,1,1.22,-w-1,1.32,-w+1,.58)
  d(C,-w,0,0,-.1,w,.03,w-2,.49,3,.92,-w+3,.76)
  d(D,-w,.06,-2,-.08,2,.22,-w+4,.5)
  d(E,-w,0,-2,-.1,3,-.04,-5,.06)
  d(B,-w+1,.32,1,.75,-3,1.18,-w,1.26)
  d(D,-w,.66,-w+1,.93,-w,1.28,-w-1,1.05)
  d(C,w-2,.68,w,1.26,4,1.18)
  d(E,-w+1,.85,-3,.89)
  if f>=0 then
    local x=s*6
    d(F,x-5,0,x+4,0,x,.49)
    d(A,x-7,.08,x-3,.03,x,.47,x+4,.07,x+6,.19,x,.68)
    d(E,x-6,.05,x,.57,x-7,.25,x-4,.19)
    d(G,x+4,0,x,.46,x+6,.1)
    d(J,x-1,.09,x+1,.09,x+1,.33,x,.46,x-1,.3)
    d(N,x-1,.09,x+1,.11)
    d(E,x+2,.18,x+5,.48,x+7,.18)
    d(Q,x+3,.41,x+6,.41,x+6,.55,x+3,.55)
    d(H,x+4,.45,x+6,.45)
    d(G,x,.72) d(D,x,.86)
  else
    d(B,0,.12,1,.92,0,1.21) d(E,-6,.15,4,.29)
    d(F,-w,.03,0,-.08,w,.03)
  end
  local h=add(neck,s*3,-1)
  d=localart(h,dir,dir*.07)
  d(B,-4,-7,3,-7,3,0,0,3,-3,0)
  d(A,-6,-12,-2,-16,5,-15,7,-11,6,-3,3,0,-4,-3)
  d(C,-6,-10,-1,-15,6,-13,6,-10,3,-9,0,-6,-4,-4)
  if f>=0 then
    d(D,2,-8,6,-10,7,-6,6,-5,5,-2,2,-1)
    d(A,-4,-8,5,-10,6,-8,5,-5,-3,-4)
    d(G,3,-4,6,-5,4,-2)
    d(H,math.floor(abs(s)*6)-4,-7,4,-8)
    d(N,3,-7,5,-7)
  else d(B,-6,-7,5,-10,5,-4,0,-1,-5,-3) end
  d(C,-10,-12,-5,-14,-3,-17,3,-16,6,-14,8,-11,3,-12,0,-9,-1,-11,-5,-6)
  d(E,-11,-13,-3,-17,3,-16,6,-14,-1,-14,-5,-11,-4,-14)
  d(F,-6,-16,0,-18,5,-16,7,-14,2,-16,-3,-15)
  d(G,-10,-12,-5,-14)
  d(D,-8,-10,-4,-11,-6,-6,-6,-8,-10,-7)
  d(F,-6,-5,-3,-2)
  arm(near,false)
  -- Phase tears are tied to anatomy, including the fabric wound around the elbow.
  local torn={}
  local bands={{h[2]-11,1,3},{neck[2]+13,2,-5},{root[2]-6,1,4},{root[2]+12,2,-3},{root[2]+28,1,5}}
  for j,band in ipairs(bands) do
    local y=round(band[1]+sin(a+j*2)*1.5)
    for v=0,band[2] do torn[y+v]=(v==0 and 0 or band[3]*dir) end
  end
  local orig=body
  body={}
  for pos,c in pairs(orig) do
    local x,y=pos%W,pos//W
    local dissolve=act=="fall" and smooth((t-.20)/.8) or 0
    local offset=torn[y]
    local split=round(dissolve*24*sin(y//3*2.13))
    local u=x+(offset or 0)+split
    if offset~=0 and (dissolve==0 or (y+((x//4*5+y//3*7)%19)*.9<148-dissolve*119)) then
      body[y*W+u]=offset and (c==A and C or F) or c
      if not orig[pos-dir] and (y%5<2 or (lunge>.4 and y%4==0)) then
        local length=round(2+abs(s)*4+10*lunge+prep*6+dissolve*9)
        for j=1,length do ghost[y*W+u-dir*j]=(j<length*.48 and C or A) end
      end
      if not orig[pos-1] and y%11<7 then glint[y*W+u]=E end
    end
  end
  contour(body,ink,K)
  use(glint)
  for j=1,13 do
    local u=(j*.618-t*(idle and .12 or .32))%1
    local x=X+sin(j*6.95)*17-dir*(7+12*u+15*lunge)
    local y=Y-5-u*90
    if not body[round(y)*W+round(x)] then line(j%3==1 and F or C,1,x,y,x-dir*(j%5),y) end
  end
  if prep>.2 or lunge>.1 then
    local p=localart(h,dir)
    p(M,-10-12*prep,-8,9,-8) p(H,0,-8,6,-8)
  end
  return {ghost,ink,body,glint}
end
return {frames={12,16,12,10,7,12},layers={"迟滞残影","轮廓","通勤者","裂光"},paint=paint}
