-- Enamel ticket, alloy medal and dispatch case. No merchandise baked in.
local dir="art_src/aseprite/shop/"
local file=dir.."frames.aseprite"
if app.fs.isFile(file) then print("Use ExportFrames.cmd to export the edited master.") return end
local pc=app.pixelColor
local palette={}
for hex in ([[
060e18 102034 192f45 244767 3873a1 699fc1 91cae5 bde8f7 fff4d4
19182c 27233d 3d3658 5c507a 8976ae b29bd9 d6c3f1 f6eaff
0b2026 133338 1d5151 267368 429b86 74ccac a4f0ca e0ffdc
]]):gmatch("%x+") do
  palette[#palette+1]=pc.rgba(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16),255)
end
local K,A,B,C,D,E,F,G,H,a,b,c,d,e,f,g,h,U,V,W,X,Y,Z,M,N=table.unpack(palette)
local sp=Sprite(64,64,ColorMode.RGB)
local pal=Palette(#palette+1)
pal:setColor(0,Color{r=0,g=0,b=0,a=0})
for i,col in ipairs(palette) do pal:setColor(i,Color(col)) end
sp:setPalette(pal)
local layers={sp.layers[1],sp:newLayer(),sp:newLayer()}
local labels={"基底","金属嵌边","角标与零件"}
for i,name in ipairs(labels) do layers[i].name=name end
local im
local function layer(i,j)
  if j==1 and i>1 then sp:newEmptyFrame() end
  im=sp:newCel(layers[j],i,Image(64,64,ColorMode.RGB),Point(0,0)).image
end
local function rect(col,x,y,u,v)
  for j=y,v do for i=x,u do im:drawPixel(i,j,col) end end
end
local function oct(col,x,y,u,v,r)
  for j=y,v do
    local t=math.max(0,r-math.min(j-y,v-j))
    rect(col,x+t,j,u-t,j)
  end
end
local function bevel(hi,lo,x,y,u,v,r,width)
  for j=y,v do
    local gap=math.min(j-y,v-j)
    local t=math.max(0,r-gap)
    if gap<width then rect(j-y<width and hi or lo,x+t,j,u-t,j)
    else rect(hi,x+t,j,x+t+width-1,j) rect(lo,u-t-width+1,j,u-t,j) end
  end
end

layer(1,1)
oct(K,10,2,53,61,4)
oct(A,12,4,51,59,4)
oct(B,14,6,49,57,3)
oct(A,14,11,49,52,2)
layer(1,2)
bevel(G,D,11,3,52,60,4,2)
bevel(F,E,12,4,51,59,3,1)
bevel(D,C,14,6,49,57,3,1)
rect(H,14,3,31,3) rect(H,11,7,11,23)
rect(G,52,34,52,49) rect(G,33,60,47,60)
for _,i in ipairs{19,44} do rect(G,i,5,i,7) rect(G,i,56,i,58) end
layer(1,3)
-- Small interchange diamonds, station dots and a tear line.
for _,x in ipairs{15,48} do
  for _,y in ipairs{8,55} do
    oct(C,x-3,y-3,x+3,y+3,3)
    oct(H,x-2,y-2,x+2,y+2,2)
    rect(E,x,y,x,y)
  end
end
rect(E,19,9,44,9)
rect(D,23,7,36,7) rect(D,37,8,38,8)
for _,x in ipairs{21,31,41} do
  rect(B,x-2,8,x+2,10) rect(G,x-1,8,x+1,10) rect(C,x,9,x,9)
end
for x=18,45,4 do rect(E,x,50,x+1,50) end
for _,x in ipairs{20,22,25,26,29,32,33,34,36,40,41,43} do rect(F,x,54,x,56) end
rect(A,11,49,12,51) rect(A,51,49,52,51)
rect(H,13,50,15,50) rect(H,48,50,50,50)

layer(2,1)
local function radial(band)
  for y=2,61 do for x=2,61 do
    local u,v=x-31.5,y-31.5
    local r=math.sqrt(u*u+v*v)
    local col=band(r,u,v)
    if col then im:drawPixel(x,y,col) end
  end end
end
radial(function(r,u,v)
  if r<=30 then return r>28.9 and K or r>24 and c or (u+v<0 and b or a) end
end)
layer(2,2)
radial(function(r,u,v)
  local z=u+v
  if r>=27.8 and r<29 then return z<0 and g or d
  elseif r>=25 and r<27.8 then return (z< -28 or (z>7 and z<17)) and g or (z<0 and f or e)
  elseif r>=23.8 and r<25 then return z>0 and f or d
  elseif r>=22.7 and r<23.8 then return a
  elseif r>=21.7 and r<22.7 then return z<0 and d or c end
end)
layer(2,3)
for i=0,3 do
  local function mark(col,x,y,u,v)
    for j=1,i do x,y,u,v=63-v,x,63-y,u end
    rect(col,x,y,u,v)
  end
  mark(c,27,3,36,8) mark(b,28,2,35,9)
  mark(f,30,2,33,2) mark(g,29,3,34,6) mark(f,30,7,33,7)
  mark(d,31,8,32,8) mark(h,31,3,32,5)
  mark(h,10,12,13,13) mark(h,12,10,13,11)
  mark(c,14,12,15,14) mark(e,15,14,16,15)
end
layer(3,1)
oct(K,18,7,45,18,4) oct(X,19,8,44,18,3)
oct(M,20,8,43,12,2) rect(Z,20,10,43,11)
rect(K,23,12,40,17) rect(0,24,13,39,16)
oct(K,2,17,61,56,4)
oct(U,4,18,59,55,3)
oct(V,11,19,52,53,2)
rect(U,12,21,51,51)
layer(3,2)
bevel(Z,X,3,18,60,55,3,2)
bevel(W,Y,5,20,58,53,2,1)
rect(N,7,18,30,18) rect(N,3,23,3,30)
rect(Y,15,53,48,53)
for _,x in ipairs{6,53} do
  rect(W,x,20,x+4,52) rect(X,x,20,x+1,52)
  rect(K,x-2,30,x+5,32)
  rect(Z,x-2,33,x+5,33)
  rect(Y,x,36,x+1,50)
end
layer(3,3)
rect(M,22,8,41,8)
for _,x in ipairs{7,52} do
  oct(K,x-1,24,x+5,36,1) rect(Y,x,25,x+4,34)
  rect(M,x,25,x+4,27) rect(U,x+1,28,x+3,30)
  rect(N,x+1,25,x+2,25) rect(Z,x,33,x+4,33)
  rect(U,x,45,x+4,47) rect(M,x+1,45,x+3,46)
  rect(Y,x,18,x+4,21) rect(N,x,18,x+4,19)
end
for _,x in ipairs{15,44} do rect(M,x,19,x+4,19) rect(Y,x,52,x+4,52) end
for i,name in ipairs{"卡牌","藏品","补给"} do sp:newTag(i,i).name=name end
sp:saveAs(file)
sp:close()
