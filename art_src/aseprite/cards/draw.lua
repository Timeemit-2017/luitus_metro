-- Original pixel glyphs for the night-shift armory. 32 design units / 64px.
local pc=app.pixelColor
local master="art_src/aseprite/cards/cards.aseprite"
if app.fs.isFile(master) then print("Source exists. Use ExportToGodot.cmd to export edits.") return end
local function color(s) return pc.rgba(tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5),16),255) end
local palette={}
for hex in ("09131f 192838 304959 526f7c 88a5ae c8ddde fff7dc 894423 d77a2f ffb743 ffe294 "..
            "164b8c 2082d1 5acbff c5f7ff 185655 2e9d89 62e2b3 c1ffdf "..
            "49328e 8654d4 c189ff f5dfff 8d3036 e45444 ff8561 ffcc99"):gmatch("%x+") do
  palette[#palette+1]=color(hex)
end
local ink,k,n,m,s,l,w,go,br,au,y,b0,b1,b2,b3,g0,g1,g2,g3,v0,v1,v2,v3,r0,r1,r2,r3=table.unpack(palette)
local function round(x)return math.floor(x+.5)end
local icons={}
local img
local function start(name)
  img=Image(32,32,ColorMode.RGB)
  icons[#icons+1]={name=name,im=img}
end
local function dot(c,x,y)
  x,y=round(x),round(y)
  assert(x>=1 and y>=1 and x<=30 and y<=30,icons[#icons].name.." @ "..x..","..y)
  img:drawPixel(x,y,c)
end
local function box(c,x,y,u,v)
  for j=y,v do for i=x,u do dot(c,i,j) end end
end
local function line(c,t,...)
  local p={...}
  for i=1,#p-2,2 do
    local x,y=p[i],p[i+1]
    local dx,dy=p[i+2]-x,p[i+3]-y
    local count=math.max(1,math.abs(dx),math.abs(dy))
    for j=0,count do
      local u,v=round(x+dx*j/count),round(y+dy*j/count)
      if t==1 then dot(c,u,v)
      elseif t==2 then box(c,u,v,u+1,v+1)
      else
        local h=math.floor(t/2)
        for a=-h,h do for b=-h,h do if a*a+b*b<=(t*t/4) then dot(c,u+a,v+b) end end end
      end
    end
  end
end
local function poly(c,...)
  local p={...}
  local q={...}
  q[#q+1]=p[1] q[#q+1]=p[2]
  for row=1,30 do
    local xs={}
    for i=1,#p,2 do
      local x,y,u,v=q[i],q[i+1],q[i+2],q[i+3]
      if (y<=row and v>row) or (v<=row and y>row) then
        xs[#xs+1]=x+(u-x)*(row-y)/(v-y)
      end
    end
    table.sort(xs)
    for j=1,#xs,2 do for x=math.ceil(xs[j]),math.floor(xs[j+1]) do dot(c,x,row) end end
  end
  line(c,1,table.unpack(q))
end
local function disc(c,x,y,r)
  for j=-r,r do for i=-r,r do if i*i+j*j<=(r+.28)^2 then dot(c,x+i,y+j) end end end
end
local function diamond(c,x,y,r) poly(c,x,y-r,x+r,y,x,y+r,x-r,y) end
local function flash(c,x,y,r)
  line(c,1,x-r,y,x+r,y) line(c,1,x,y-r,x,y+r)
  if r>2 then diamond(c,x,y,2) end
  dot(w,x,y)
end
local function hammer(x,y)
  poly(n,x-7,y-3,x-3,y-7,x+7,y+3,x+3,y+7)
  poly(s,x-6,y-4,x-3,y-7,x+6,y+2,x+3,y+5)
  line(l,2,x-5,y-4,x-3,y-6,x+5,y+2)
  poly(au,x-8,y-3,x-3,y-8,x-1,y-6,x-6,y-1)
  line(w,1,x-8,y-3,x-3,y-8)
  poly(au,x+1,y+6,x+6,y+1,x+8,y+3,x+3,y+8)
  line(y,1,x+1,y+6,x+6,y+1)
  line(k,1,x-3,y+1,x+1,y-3)
  line(k,1,x-1,y+3,x+3,y-1)
  dot(w,x,y)
end
start("挥击")
poly(br,3,16,4,11,8,6,13,4,20,4,13,7,8,10)
line(y,1,3,16,5,10,9,6,14,4,19,4)
line(au,1,7,17,9,13,12,11)
line(k,5,6,25,19,12) line(br,3,6,25,19,12)
line(y,1,5,24,18,11) line(s,2,7,22,9,24)
hammer(20,12)
poly(au,27,18,28,22,26,26,20,28,24,24)
line(y,1,28,20,27,24,23,27)
start("重锤")
box(m,13,4,18,13) box(l,14,4,15,12)
box(au,12,3,19,5) box(y,12,3,18,3)
for _,x in ipairs{6,22} do poly(au,x,4,x+2,4,x+2,8,x+4,8,x+1,11,x-2,8,x,8) end
box(n,6,13,25,22) box(s,6,13,25,15) box(l,6,13,25,13)
box(m,8,16,23,19)
for _,x in ipairs{5,22} do
  box(k,x-1,12,x+5,22) box(br,x,12,x+4,22)
  box(au,x,12,x+3,20) box(y,x,12,x+3,13) box(w,x,12,x,15)
  box(go,x,18,x+4,18)
end
box(k,12,15,19,21) box(n,13,15,18,19) diamond(y,15,17,2)
line(au,2,3,26,9,24,13,25,15,24,19,26,22,24,27,26)
line(w,1,12,24,17,24) line(au,1,13,27,11,28,9,28)
start("谐振")
for i=0,1 do
 local x=3+4*i
 line(i==0 and b1 or b2,2,x+2,7+2*i,x,11+2*i,x,16-i,x+2,20-2*i)
 line(i==0 and b1 or b2,2,28-x,7+2*i,30-x,11+2*i,30-x,16-i,28-x,20-2*i)
end
line(b0,5,12,6,12,17,15,20,19,17,19,6)
line(b2,3,12,5,12,16,15,19,19,16,19,5)
line(b3,1,11,5,11,16,14,19) line(b3,1,18,5,18,16)
box(b2,14,19,17,25) box(b3,14,19,15,24)
line(b1,2,8,24,6,25,10,27,20,27,24,25,22,24)
line(b3,1,11,27,18,27) flash(w,15,11,2)
start("引导弹")
poly(b0,4,26,10,26,16,24,20,19,22,12,25,11,25,17,23,23,18,27,11,28)
line(b2,2,3,25,10,25,16,23,20,19,22,13)
line(b3,1,5,25,11,24,17,21,20,16)
line(b1,1,6,21,11,21,15,18)
disc(b1,21,10,7) disc(b2,21,10,6) disc(b0,21,10,4) disc(b3,21,10,3)
flash(w,21,10,4) line(b3,1,15,7,18,4,22,3)
flash(b2,9,11,3)
start("普通子弹")
poly(br,6,18,16,8,23,4,28,4,28,10,24,17,14,26)
poly(au,6,18,17,7,23,4,28,4,25,12,12,24)
line(y,2,7,17,18,6,24,4,27,4)
line(w,1,10,15,19,6,24,4)
line(go,2,15,9,22,16) line(y,1,16,8,23,15)
line(k,2,6,18,13,25) line(au,3,4,20,11,27)
line(w,1,3,20,5,18,8,21) line(br,1,4,21,10,27)
start("信息子弹")
line(b1,2,3,14,9,14,13,10)
line(b1,2,8,19,3,24) line(b1,2,15,27,19,23,19,18)
for _,p in ipairs{{4,14},{4,24},{15,27}} do
  box(b2,p[1]-1,p[2]-1,p[1]+1,p[2]+1) dot(w,p[1],p[2])
end
poly(b0,9,16,16,9,23,4,28,4,27,11,23,16,16,23)
poly(b2,9,15,17,7,24,4,28,4,24,12,15,21)
line(b3,1,9,15,18,6,25,4,28,4)
line(b1,2,12,13,17,18) line(b3,2,9,16,15,22)
line(k,2,15,10,21,16) line(b3,1,17,9,22,14)
diamond(b3,21,10,2)
start("真伤子弹")
poly(v1,3,28,9,17,14,12,28,3,20,18,15,23)
poly(v2,3,28,9,17,28,3,17,17)
line(w,2,5,25,26,4)
poly(v3,18,10,28,3,21,13)
line(v1,2,5,16,5,10,10,5,15,5)
line(v2,2,15,26,21,26,26,21,26,15)
line(v3,1,6,10,10,6,14,6)
flash(v3,13,18,4) flash(v2,25,23,3)
start("溅射")
poly(g1,5,12,12,13,15,7,18,13,26,9,22,16,27,21,19,20,17,27,13,21,5,23,10,17)
poly(g2,7,13,13,15,15,9,18,15,24,12,20,17,24,20,17,18,17,24,13,19,7,21,12,17)
diamond(g3,15,17,4) diamond(w,15,17,2)
for _,p in ipairs{{7,7},{21,5},{27,16},{24,26},{5,18},{8,27}} do
 diamond(g2,p[1],p[2],2) dot(g3,p[1],p[2]-1)
end
start("群攻")
line(g1,3,15,25,15,16) line(g2,2,15,20,15,7)
poly(g3,10,9,15,3,20,9,17,9,17,12,14,12,14,9)
for _,i in ipairs{-1,1} do
 local x=15+i*12
 line(g1,3,15,25,x-i*4,17)
 line(g2,2,15,24,x-i*4,16)
 poly(g2,x,12,x-i,20,x-i*8,13)
 line(g3,1,x,12,x-i*8,13)
 dot(w,x,12)
end
diamond(g3,15,26,3) diamond(w,15,26,1)
start("加压")
disc(g1,16,15,12) disc(g2,16,15,11) disc(k,16,15,9)
line(g3,2,8,15,9,11,12,8,15,7,18,8)
line(au,2,20,9,22,11) line(r1,2,23,13,23,16)
line(w,2,15,16,21,10) disc(g1,16,17,3) disc(g3,16,17,2)
box(n,11,23,21,28) box(g1,11,23,21,25) box(g3,11,23,21,23)
for x=12,20,4 do box(g2,x,26,x+1,28) end
start("长柄")
line(g0,5,5,26,21,10) line(g2,3,5,26,21,10) line(g3,1,4,25,20,9)
line(m,2,4,25,6,27) line(l,2,9,20,11,22)
hammer(20,11)
line(g2,2,15,26,24,18)
poly(g3,13,28,14,22,19,27) poly(g3,26,16,25,22,20,17)
local function cell(full)
  box(br,12,3,19,6) box(y,13,3,18,4)
  box(br,7,6,24,27) box(br,9,5,22,28)
  box(au,7,6,23,26) box(y,7,6,23,7) box(y,7,7,8,25)
  box(k,9,8,22,25)
  for j=0,2 do
    local y0=10+5*j
    local charged=full or j==2
    box(charged and au or n,11,y0,20,y0+3)
    box(charged and y or m,11,y0,20,y0)
    if charged then box(w,11,y0,12,y0+2) end
  end
  if full then
    flash(y,25,9,4) flash(au,6,21,3)
  else
    line(au,1,3,18,3,24,5,26) line(y,1,26,25,28,23,28,20)
  end
end
start("有余量") cell(false)
start("满载") cell(true)
local function heart(cx,cy,r,low)
  local function h(c,size)
    local t={}
    for i,v in ipairs({-12,-5,-9,-9,-4,-9,0,-5,4,-9,9,-9,12,-6,12,0,0,12,-12,0}) do
      t[i]=round((i%2==1 and cx or cy)+size*v/12)
    end
    poly(c,table.unpack(t))
  end
  h(r2,r) h(low and k or r1,r-2)
  if low then
    poly(r0,6,15,25,15,16,25)
    poly(r1,6,15,24,15,14,22)
    line(au,2,4,15,26,15)
    line(w,1,6,15,13,15)
    line(r3,1,5,10,8,7,11,7)
  else
    line(w,1,cx-7,cy-4,cx-5,cy-6,cx-3,cy-6)
  end
end
start("背水")
heart(16,15,12,true)
poly(y,20,4,14,11,17,11,13,17,21,9,18,9)
start("补射")
line(br,2,4,14,4,20,8,24,13,26,20,26,25,22)
line(y,1,4,19,8,23,13,25,20,25)
poly(au,20,20,28,19,27,27)
poly(br,10,10,16,4,21,4,21,9,15,15)
poly(y,10,10,16,4,21,4,14,13)
line(w,1,11,9,16,4,20,4)
line(k,2,11,9,15,13)
line(au,2,9,11,13,15)
line(s,1,5,11,11,5) line(s,1,10,19,13,16)
flash(y,23,13,4)
start("上次报错")
line(br,2,5,17,5,10,9,6,15,4,21,5,25,9)
line(y,1,5,13,6,9,10,5,15,4)
poly(au,3,14,10,14,6,20)
poly(r0,17,8,19,8,29,26,28,28,8,28,7,26)
poly(au,18,8,29,26,7,26)
poly(k,18,12,25,24,11,24)
poly(r2,18,14,15,20,18,20,16,24,22,18,19,18,20,14)
line(w,1,8,25,17,10)
start("伤后应答")
heart(13,12,10,false)
poly(k,14,4,10,12,14,12,12,17,17,10,13,10,16,4)
line(au,3,26,13,26,19,22,23,14,23)
line(y,1,27,14,27,19,22,24,14,24)
poly(y,15,18,8,23,15,28) line(w,1,9,23,14,19)
local function burst(j)
  -- Separate pulses along the same direction, unlike the spread fan.
  poly(v0,9,j-3,22,j-3,28,j,22,j+3,9,j+3)
  poly(v2,9,j-3,22,j-3,28,j,21,j+1,9,j+1)
  line(v3,1,9,j-3,21,j-3,26,j-1)
  box(v1,11,j-2,12,j+2)
  box(v3,8,j-2,9,j+2)
  line(v2,1,3,j-1,6,j-1) line(v1,1,5,j+1,6,j+1)
end
start("双发") burst(10) burst(21)
start("三发") burst(7) burst(16) burst(25)
start("条件循环")
line(v1,3,4,14,6,9,11,5,18,4,24,7)
line(v3,1,3,14,5,9,11,4,18,3,24,6)
poly(v2,26,4,27,12,19,11)
line(v1,3,27,17,25,22,20,26,13,27,7,24)
line(v3,1,28,17,26,22,20,27,13,28,7,25)
poly(v2,5,27,4,19,12,20)
diamond(au,16,16,6) diamond(k,16,16,3) diamond(y,16,16,1)
line(w,1,10,16,16,10)
local sprite=Sprite(64,64,ColorMode.RGB)
local outline=sprite.layers[1]
outline.name="Ink"
local shape=sprite:newLayer()
shape.name="Object"
local swatch=Palette(#palette+1)
swatch:setColor(0,Color{r=0,g=0,b=0,a=0})
for i,c in ipairs(palette) do swatch:setColor(i,Color(c)) end
sprite:setPalette(swatch)
for i,icon in ipairs(icons) do
  local src=icon.im
  local bounds=src:shrinkBounds()
  local ox=math.floor((32-bounds.width)/2)-bounds.x
  local oy=math.floor((32-bounds.height)/2)-bounds.y
  local body,shadow=Image(64,64,ColorMode.RGB),Image(64,64,ColorMode.RGB)
  for pix in src:pixels() do
    if pc.rgbaA(pix())>0 then
      local x,y=2*(pix.x+ox),2*(pix.y+oy)
      for dy=-1,2 do for dx=-1,2 do shadow:drawPixel(x+dx,y+dy,ink) end end
      for dy=0,1 do for dx=0,1 do body:drawPixel(x+dx,y+dy,pix()) end end
    end
  end
  if i>1 then sprite:newEmptyFrame() end
  sprite:newCel(outline,i,shadow,Point(0,0))
  sprite:newCel(shape,i,body,Point(0,0))
  sprite.frames[i].duration=1
end
assert(#icons==20)
for i,icon in ipairs(icons) do sprite:newTag(i,i).name=icon.name end
sprite:saveAs(master)
sprite:close()
print("Created "..master)

