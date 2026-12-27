-- The arc is the creature. There is no housing around the white plasma.
local K,A,B,C,D,E,F,G,H,J,M,N,O,P,Q,R,S,T=colors([[
091729 102849 103d71 1267a2 1898cc 26d3e1 5df6f0 aafff5 efffff
182336 2e4057 4f6877 809695 b7cebc e7efe0 823e2b c47032 ffbb60]])
local function paint(r,act,i,n)
  local t,a,s,f,fall,hit,charge,shot,walk,idle=initPose(r,act,i,n)
  local back,iron,plasma,sparks={},{},{},{}
  local impact=act=="strike" and keys(t,0,.35,.1,1,.36,0) or 0
  local roll=act=="windup" and t*2 or act=="strike" and t or (idle or walk) and t or 0
  local twist=tau*roll
  local drift=idle and sin(a)*3 or walk and 1.8*sin(a) or 0
  local shiver=sin(i*pi*.77)*2*hit
  local cx=X+s*(4-8*charge-11*shot-9*hit)+shiver
  local cy=Y-56+drift-6*charge+4*shot+fall*18
  local eye=pt(cx+s*(6+charge*16),cy+f*(5+charge*7))
  local function zap(layer,p,q,strength,idx,thick)
    use(layer)
    local b=mid(p,q,.31)
    local c=mid(p,q,.56)
    local e=mid(p,q,.73)
    local z=idx*9.2+i*.84
    local dx,dy=q[1]-p[1],q[2]-p[2]
    local l=max(1,sqrt(dx*dx+dy*dy))
    local u,v=-dy*strength/l,dx*strength/l
    local function zig(col,w)
      line(col,w,p[1],p[2],b[1]+u*(.63+.3*sin(z)),b[2]+v*(.63+.3*sin(z)),c[1]-u*.33,c[2]-v*.33,e[1]+u*.2,e[2]+v*.2,q[1],q[2])
    end
    if thick then zig(C,5) zig(E,3) zig(H,1)
    else zig(B,3) zig((idx+i)%3==0 and G or E,1) end
  end
  -- Three tumbling remnants with a copper busbar on one edge.
  local function scrap(o,theta,scale,lit)
    local u,v=cos(theta)*scale,sin(theta)*scale
    local d=plane(o,u,v,-v,u)
    d(K,-9,-4,-4,-6,8,-4,9,1,4,4,-7,4)
    d(M,-8,-3,-4,-5,7,-3,7,1,4,3,-7,3)
    d(N,-8,-3,-4,-5,6,-3,3,-1,-7,0)
    d(P,-8,-3,-4,-5,5,-3,-4,-4)
    d(J,-6,0,2,-1,5,1,-5,2)
    d(S,2,-4,5,-4,4,2,2,3)
    d(T,2,-4,4,-4)
    d(O,-5,-2,-3,-2)
    d(lit and G or D,-7,3,-1,3,3,2)
    d(E,-3,1,0,1)
  end
  for j=1,3 do
    local p=twist+tau*(j-1)/3+.27
    local radius=33+4*sin(p*2)-charge*14+hit*10+shot*7+fall*9
    local side=cos(p)*radius
    local ahead=sin(p)*.65*radius-4
    local u=cx+f*side+s*ahead
    local v=cy+radius*sin(p)*.74+cos(p)*7+fall*(22+j*4)+f*ahead*.23
    local o=pt(u,min(v,124))
    local far=(-s*side+f*ahead)<0
    use(far and back or iron)
    if fall<.92 then scrap(o,-p+.54+fall*2*j,({1.08,.78,.57})[j]*(1-.42*fall),not far) end
    if fall<.51 then zap(back,pt(cx,cy),o,(-1)^j*(4+hit*4),j,charge>.7) end
  end
  local grow=(1-fall)^1.7
  if walk or shot>.3 then
    use(back)
    for j=-1,1 do
      local o=add(eye,-s*(34+8*sin(j+a*2))+f*j*16,-9+j*8-f*10+4*sin(a+j))
      zap(back,o,eye,6,j+6,false)
      line(E,1,o[1],o[2],o[1]-s*4,o[2]-f*2)
    end
  end
  -- Two incomplete rings in different orbital planes cross at the core.
  if grow>.075 then
    for j=1,3 do
      local d=(j-2)*.92+s*.41+f*.30+.16*sin(a)
      local rx=(j==3 and 19 or 25)*(1-.27*charge+hit*.24)*grow
      local ry=(j==3 and 16 or (7+abs(f)*5))*grow
      local p0=(j==2 and -1 or 1)*twist+j*2.4
      local prev
      for z=0,39 do
        local angle=p0+z*.138
        local stretch=1+.12*sin(3*angle+a)+.044*sin(z*3.4+i)
        local dx,dy=cos(angle)*rx*stretch,sin(angle)*ry*stretch
        local o=add(eye,dx*cos(d)-dy*sin(d),dx*sin(d)+dy*cos(d))
        local near=sin(angle)>.45 and j~=3
        use(near and sparks or back)
        if prev and z~=12 and z~=13 then
          if z>6 then line(z>27 and D or B,3,prev[1],prev[2],o[1],o[2]) end
          line(z>34 and H or z>19 and F or D,1,prev[1],prev[2],o[1],o[2])
        end
        prev=o
      end
    end
    use(plasma)
    local volume=(10+sin(2*a)-3*hit+3*charge-3*shot)*grow
    for j=0,4 do
      local shape={}
      local radius=volume*({1.26,1,.83,.64,.47})[j+1]
      for q=0,25 do
        local phi=q*tau/26
        local m=radius*(1+.21*sin(3*phi+twist)+.14*cos(7*phi-twist)+.08*sin(13*phi))
        shape[#shape+1]=eye[1]+m*cos(phi)+s*j*.61
        shape[#shape+1]=eye[2]+m*sin(phi)*1.12+f*j*.24
      end
      poly(({B,D,E,G,H})[j+1],table.unpack(shape))
    end
    for j=1,5 do
      local ang=j*tau/5+a
      local dest=add(eye,(volume+6)*cos(ang),(volume+7)*sin(ang))
      zap(plasma,mid(eye,dest,.48),dest,3,j+10,false)
    end
    oval(H,eye[1]+s*2,eye[2],volume*.48,volume*.49)
    use(sparks)
    -- A taper facing the cast direction. The projectile itself belongs to gameplay.
    local front=add(eye,s*(15+charge*8+impact*30),f*(6+charge*3+impact*9))
    if impact>.1 or charge>.2 then zap(sparks,eye,front,5,7,true) end
    local d=plane(eye,s,f*.41,f*.75,-1)
    d(F,6,-4,13,-2,19+charge*6,0,10,2,5,4)
    d(H,1,-1,14,0,4,2)
    if charge>.32 or impact>.05 then
      local length=12+charge*10+impact*16
      line(F,1,eye[1]-length,eye[2],eye[1]+length,eye[2])
      line(H,1,eye[1]-6,eye[2],eye[1]+6,eye[2])
      line(H,1,eye[1],eye[2]-10,eye[1],eye[2]+10)
    end
  end
  use(sparks)
  for j=1,19 do
    local z=(j*.38197+roll)%1
    local theta=j*2.391+a
    local rad=(16+z*26)*(1-charge*.58)
    local x,y=cx+cos(theta)*rad,cy+sin(theta)*rad*.90+fall*15
    if fall<.9 or j%3==0 then
      line(j%3==0 and G or D,1,x,y,x-sin(theta)*2,y+cos(theta)*2)
      if j%6==0 and fall<.8 then
        line(E,1,x-2,y,x+2,y) line(G,1,x,y-2,x,y+2) dot(H,x,y)
      end
    end
  end
  return {back,iron,plasma,sparks}
end
return {frames={12,16,12,10,7,12},layers={"远弧与碎片","近侧金属","放电核心","前弧与电火花"},paint=paint}
