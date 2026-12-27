-- Aseprite source drawing tools for the night shift monsters.
-- Coordinates are native pixels, positive z points toward the viewer.
W,H,X,Y=176,144,88,126
pi,tau=math.pi,2*math.pi
sin,cos,abs,min,max,sqrt=math.sin,math.cos,math.abs,math.min,math.max,math.sqrt
function round(a) return math.floor(a+.5) end
function clamp(a) return min(1,max(0,a)) end
function smooth(a) a=clamp(a) return a*a*(3-2*a) end
function keys(t, ...)
  local p={...}
  for i=3,#p,2 do
    if t<=p[i] then return p[i-1]+(p[i+1]-p[i-1])*smooth((t-p[i-2])/(p[i]-p[i-2])) end
  end
  return p[#p]
end
function pt(x,y) return {x,y} end
function add(p,x,y) return pt(p[1]+x,p[2]+y) end
function mid(p,q,t) return pt(p[1]+(q[1]-p[1])*t,p[2]+(q[2]-p[2])*t) end
function colors(h)
  swatches={}
  for hex in h:gmatch("%x+") do
    assert(#hex==6,hex)
    swatches[#swatches+1]=app.pixelColor.rgba(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16),255)
  end
  return table.unpack(swatches)
end
function use(a) active=a end
function dot(c,x,y)
  x,y=round(x),round(y)
  assert(x>0 and x<W-1 and y>0 and y<H-1,"Clipped pixel at "..x..","..y)
  active[x+W*y]=c
end
function box(c,x,y,x1,y1)
  for v=round(y),round(y1) do for u=round(x),round(x1) do dot(c,u,v) end end
end
function oval(c,x,y,rx,ry)
  for v=math.ceil(-ry),math.floor(ry) do
    local w=math.floor(rx*sqrt(max(0,1-(v/(ry+.28))^2))+.25)
    box(c,x-w,y+v,x+w,y+v)
  end
end
function line(c,size,...)
  local p={...}
  for i=1,#p-2,2 do
    local x,y=round(p[i]),round(p[i+1])
    local dx,dy=round(p[i+2])-x,round(p[i+3])-y
    local steps=max(1,abs(dx),abs(dy))
    for j=0,steps do
      local u,v=round(x+dx*j/steps),round(y+dy*j/steps)
      if size==1 then dot(c,u,v)
      elseif size==2 then box(c,u,v,u+1,v+1)
      else oval(c,u,v,(size-1)/2,(size-1)/2) end
    end
  end
end
function poly(c,...)
  local p={...}
  for i,v in ipairs(p) do p[i]=round(v) end
  if #p==2 then dot(c,p[1],p[2]) return end
  if #p==4 then line(c,1,table.unpack(p)) return end
  p[#p+1]=p[1] p[#p+1]=p[2]
  local top,btm=H,0
  for i=2,#p,2 do top=min(top,p[i]) btm=max(btm,p[i]) end
  for row=top,btm-1 do
    local xs={}
    for i=1,#p-2,2 do
      local x,y,u,v=p[i],p[i+1],p[i+2],p[i+3]
      if (y<=row and v>row) or (v<=row and y>row) then xs[#xs+1]=x+(u-x)*(row-y)/(v-y) end
    end
    table.sort(xs)
    for j=1,#xs,2 do for x=math.ceil(xs[j]),math.floor(xs[j+1]) do dot(c,x,row) end end
  end
  line(c,1,table.unpack(p))
end
function plane(o,xx,xy,yx,yy)
  return function(c,...)
    local p={...}
    for j=1,#p,2 do
      local u,v=p[j],p[j+1]
      p[j],p[j+1]=o[1]+xx*u+yx*v,o[2]+xy*u+yy*v
    end
    poly(c,table.unpack(p))
  end
end
function localart(o,side,lean) return plane(o,side or 1,0,lean or 0,1) end
function limb(a,b)
  local u,v=b[1]-a[1],b[2]-a[2]
  local d=max(1,sqrt(u*u+v*v))
  return plane(a,v/d,-u/d,u,v)
end
function contour(src,out,col)
  for i in pairs(src) do
    if not src[i-1] then out[i-1]=col end
    if not src[i+1] then out[i+1]=col end
    if not src[i-W] then out[i-W]=col end
    if not src[i+W] then out[i+W]=col end
  end
end
function initPose(row,act,i,n)
  local t=i/((act=="idle" or act=="walk") and n or n-1)
  local s,f=sin(row*pi/4),cos(row*pi/4)
  if abs(s)<.001 then s=0 end
  if abs(f)<.001 then f=0 end
  local a=t*tau
  local fall=act=="fall" and smooth(t) or 0
  local hit=act=="hurt" and keys(t,0,.65,.16,1,.62,.22,1,0) or 0
  local prep=act=="windup" and smooth(t) or 0
  local pose=act=="strike" and keys(t,0,.89,.13,1,.36,.85,1,0) or 0
  return t,a,s,f,fall,hit,prep,pose,act=="walk",act=="idle"
end
function foot(t,sign,high)
  local p=(t+.20+(sign==1 and .5 or 0))%1
  if p<.4 then return (.2-p)*80.77,0 end
  local u=(p-.4)/.6
  return 16.15*(2*smooth(u)-1),high*sin(pi*u)^1.5*(1+.28*cos(pi*u))
end
function raster(layer)
  local im=Image(W,H,ColorMode.RGB)
  for i,c in pairs(layer) do im:drawPixel(i%W,i//W,c) end
  return im
end
