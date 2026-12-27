-- Original pixel glyphs for the night-shift shop. 32 design units / 64px.
local pc=app.pixelColor
local master="art_src/aseprite/shop/shop.aseprite"
if app.fs.isFile(master) then print("Use ExportToGodot.cmd to export existing edits.") return end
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

-- The kit repeats the medical bag and power cell at their own smaller scale.
start("随身急救包")
line(k,3,10,10,10,6,11,5,19,5,20,6,20,10)
line(s,2,10,8,10,6,11,5,18,5,20,6,20,8)
box(l,11,4,18,5) box(w,11,4,15,4)
poly(r0,3,11,5,9,25,9,28,12,28,23,25,26,5,26,3,24)
poly(r1,3,11,5,9,24,9,25,11,25,22,23,24,4,24,3,23)
line(r2,2,3,15,3,11,5,9,23,9)
line(r3,1,4,11,6,9,13,9)
box(r0,4,16,24,17)
box(r1,10,14,19,19)
for _,x in ipairs{6,21} do
  box(k,x,10,x+2,24) box(m,x,10,x+1,23)
  box(n,x,17,x+1,22) box(s,x,10,x+1,11)
  box(ink,x,14,x+2,18) box(l,x,14,x+2,16)
  box(w,x,14,x+1,14) dot(m,x+1,16)
end
box(r0,13,14,15,22) box(r0,10,17,18,19)
box(w,13,13,15,21) box(w,10,16,18,18)
box(k,26,16,28,17) box(r2,26,11,26,14)
box(n,4,24,7,25) box(s,4,24,6,24) box(n,22,24,25,25) box(s,22,24,24,24)

start("强击电芯")
box(s,13,3,18,5) box(w,13,3,16,4) box(m,17,4,18,4)
poly(go,8,7,10,5,21,5,23,7,23,25,21,27,10,27,8,25)
box(br,9,9,22,23) box(au,10,9,12,23) box(y,10,10,10,13) box(y,10,19,10,21)
box(r1,21,10,22,22)
for _,t in ipairs{5,22} do
  poly(k,7,t+1,9,t,22,t,24,t+1,24,t+3,22,t+4,9,t+4,7,t+3)
  box(n,8,t+1,23,t+2) box(m,9,t+1,19,t+2)
  box(l,9,t,12,t+2) box(s,13,t,18,t) box(s,21,t+1,22,t+2)
  box(w,10,t,12,t) box(ink,15,t+1,18,t+2)
end
box(m,11,27,20,27) box(l,11,27,15,27)
poly(go,17,10,20,10,17,15,21,15,14,22,12,22,15,18,11,18)
poly(w,16,10,19,10,16,14,20,14,13,21,15,17,11,17)
line(go,1,11,18,13,18)
line(au,1,3,10,5,12) line(y,1,3,16,5,16) line(au,1,3,21,5,19)
line(au,1,28,10,26,12) line(y,1,26,16,28,16) line(au,1,26,19,28,21)

start("应急套装")
line(m,2,8,10,8,6,15,6,15,10) box(l,8,5,15,6)
poly(r0,3,11,5,9,20,9,22,11,22,20,19,23,4,23,3,22)
poly(r1,3,11,5,9,18,9,19,11,19,21,3,21)
line(r2,2,3,13,3,11,5,9,17,9)
line(r3,1,4,11,6,9,11,9)
box(n,5,10,6,21) box(l,5,14,6,16)
box(n,16,10,17,21) box(l,16,14,17,16)
box(w,10,12,12,18) box(w,8,14,14,16)
poly(ink,16,15,18,13,20,13,20,12,25,12,25,14,28,14,28,25,26,27,18,27,16,25)
box(l,21,12,24,13) box(br,18,16,27,25) box(au,19,16,20,24) box(r1,26,16,27,24)
for _,t in ipairs{14,24} do
  box(k,17,t,28,t+2) box(m,18,t,27,t+1)
  box(l,19,t,21,t) box(s,19,t+1,20,t+1) box(n,24,t,25,t+1)
end
poly(w,23,17,25,17,23,19,25,19,21,23,22,21,20,21)

start("检修靴")
poly(k,5,5,15,5,17,7,16,12,19,16,26,18,28,21,28,25,26,27,16,27,12,25,11,27,4,27,3,25,3,19,5,15)
poly(n,5,7,15,7,15,12,19,17,25,18,27,21,26,22,14,22,11,21,4,21,4,18,6,14)
poly(m,6,8,13,8,13,13,17,18,15,20,12,19,8,15,6,15)
line(s,1,6,10,6,14,10,16)
box(go,4,5,16,9) box(au,4,5,15,8) box(y,5,5,13,5)
box(br,12,7,15,8) box(k,4,3,6,7) box(s,4,3,5,6)
line(k,3,14,9,14,13,18,17)
for i=0,2 do
  line(l,1,12+i,10+i*3,16+i,10+i*3-1)
  dot(au,12+i,10+i*3)
end
poly(m,19,21,22,18,26,18,28,20,28,22,19,22)
line(l,1,20,20,22,18,25,18,27,19)
box(s,21,20,26,20)
line(au,1,4,22,11,22,14,23,27,23)
box(m,4,24,10,25) box(m,15,25,27,25)
for _,x in ipairs{4,9,16,21,25} do box(s,x,26,x+1,27) end
box(k,7,16,10,19) box(au,8,17,9,18)

start("重型锤头")
poly(k,3,9,8,5,26,5,28,7,28,20,23,24,4,24,3,23)
poly(s,4,9,9,5,26,5,22,9)
poly(m,23,10,28,6,28,20,23,24)
line(l,1,24,10,27,7,27,19)
box(n,4,10,22,22) box(m,4,10,22,16)
line(l,1,4,10,22,10)
for _,x in ipairs{3,18} do
  poly(au,x,9,x+5,5,x+9,5,x+4,9)
  box(go,x,10,x+4,22) box(br,x,10,x+3,21) box(au,x,11,x+3,17)
  box(y,x,9,x+3,10) box(w,x,9,x+1,9)
  box(s,x,22,x+4,23) box(l,x,22,x+2,22)
end
poly(k,11,8,13,6,18,6,16,8) line(w,1,13,6,18,6)
box(k,8,13,17,20)
for i=0,4 do
  for j=0,9 do if (i+j)%5<3 then dot(au,j+8,i+14) end end
end
box(s,9,11,15,11)
box(k,10,22,15,25) box(m,11,23,14,25) box(s,11,23,12,25)

start("绝缘外套")
poly(k,3,12,5,9,11,6,12,3,19,3,20,6,26,9,28,12,28,23,24,25,22,21,22,28,9,28,9,21,7,25,3,23)
poly(g0,3,12,5,9,11,6,13,5,18,5,25,9,28,12,28,22,24,23,22,14,21,25,10,25,9,14,7,23,3,22)
poly(g1,3,12,5,9,11,6,14,11,13,20,10,20,9,12,5,13,5,18,3,18)
poly(g1,17,11,20,7,25,9,28,12,24,12,22,11,21,17,17,17)
line(g2,1,3,12,5,9,11,6) line(g2,1,21,7,25,9,27,11)
box(n,11,3,20,7) box(s,11,3,20,3) box(ink,13,4,18,6)
line(au,2,11,5,15,9,19,5) dot(y,11,5) dot(y,19,5)
for _,x in ipairs{3,24} do
  box(au,x,14,x+4,15) box(y,x,14,x+2,14)
  box(n,x,20,x+3,22) box(m,x,23,x+3,24)
end
line(n,1,9,13,9,18,8,22) line(n,1,22,13,22,18,23,22)
box(k,15,10,16,26) box(l,15,10,15,25) box(w,15,10,16,12)
box(n,10,12,13,15) box(g3,10,12,13,12)
line(k,2,10,21,12,19) line(k,2,18,19,20,21)
box(m,9,26,22,27) box(l,15,26,15,27)

start("弹簧护膝")
for _,t in ipairs{6,20} do
  box(k,4,t,27,t+4) box(m,4,t,27,t+2)
  box(l,4,t,6,t+2) box(l,25,t,27,t+2) box(n,4,t+1,5,t+1) box(n,26,t+1,27,t+1)
end
poly(n,9,6,12,3,20,3,23,6,23,19,20,26,16,28,12,26,9,19)
poly(s,9,7,12,3,20,3,22,6,22,15,19,23,16,26,12,23,9,15)
poly(m,11,9,14,6,21,6,22,9,22,15,19,23,16,26,12,23,11,20)
poly(k,11,10,13,7,19,7,21,10,21,16,18,22,14,22,11,16)
line(w,1,9,7,12,3,19,3)
box(au,13,5,19,5)
box(g0,14,10,18,19)
for _,t in ipairs{10,14,18} do
  line(g1,2,12,t+1,18,t-1,19,t)
  line(g2,1,12,t+1,18,t-1,19,t-1)
  line(g3,1,13,t+1,15,t)
end
box(s,14,21,18,21) dot(w,16,24)

start("伸缩锤柄")
line(k,7,6,25,13,18)
line(m,5,6,25,13,18)
line(n,3,7,26,14,19)
line(s,1,4,24,11,17)
for i=0,2 do line(ink,1,5+i*2,23-i*2,9+i*2,27-i*2) end
line(au,2,3,25,6,28) line(y,1,3,25,4,26)
line(k,5,13,18,25,6)
line(s,3,13,18,25,6) line(w,1,13,17,24,6)
line(n,1,16,17,26,7)
line(m,3,13,19,19,13) line(l,1,12,18,18,12)
for _,t in ipairs{12,19,25} do
  line(k,3,t-2,29-t,t+2,33-t)
  line(au,2,t-2,29-t,t+1,32-t)
  line(y,1,t-2,29-t,t,31-t)
end
line(l,1,25,3,28,6) line(s,1,26,3,28,5)
for _,t in ipairs{0,4} do
  line(g2,2,5+t,9-t,9+t,9-t,9+t,13-t)
  dot(g3,9+t,9-t)
  line(g1,2,18+t,22-t,18+t,26-t,22+t,26-t)
end

start("储能电池")
for _,x in ipairs{8,20} do
  box(k,x,3,x+5,8) box(m,x,3,x+4,6)
  box(l,x,3,x+4,4) box(w,x,3,x+2,3)
end
poly(k,3,9,6,6,26,6,28,8,28,24,25,27,5,27,3,25)
poly(s,3,9,6,6,26,6,23,9)
poly(n,24,10,28,7,28,24,24,27)
box(g0,3,10,23,25) box(g1,3,10,5,24)
box(n,6,11,21,23) box(ink,7,12,20,22)
box(g2,3,9,23,10) box(g3,4,9,20,9)
line(g1,2,24,9,27,7)
for _,x in ipairs{8,13,18} do
  box(b1,x,14,x+1,20) box(b2,x,13,x+1,18)
  box(b3,x,13,x+1,14)
end
box(m,3,24,23,26) box(s,4,24,21,24)
box(l,4,24,8,24) box(g2,10,25,16,25)
for _,t in ipairs{12,16,20} do line(m,1,25,t+2,27,t) end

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
assert(#icons==9)
for i,icon in ipairs(icons) do sprite:newTag(i,i).name=icon.name end
sprite:saveAs(master)
sprite:close()
print("Created "..master)
