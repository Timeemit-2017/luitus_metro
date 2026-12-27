-- Run from the project root in Aseprite batch mode.
local dir="art_src/aseprite/shop/"
local dst="metro/ui/shop/atlas.png"
local pc=app.pixelColor
local names={"随身急救包","强击电芯","应急套装",
             "检修靴","重型锤头","绝缘外套",
             "弹簧护膝","伸缩锤柄","储能电池"}
local src=assert(app.open(dir.."shop.aseprite"))
assert(src.width==64 and src.height==64 and src.colorMode==ColorMode.RGB and #src.frames==9,
       "源文件需要 9 帧，每帧为 64 × 64 RGBA")
local tags={}
for _,tag in ipairs(src.tags) do
  assert(tag.fromFrame.frameNumber==tag.toFrame.frameNumber,"请保留单帧标签")
  tags[tag.fromFrame.frameNumber]=tag.name
end
local atlas=Image(192,192,ColorMode.RGB)
local proof=Image(360,180,ColorMode.RGB)
proof:clear(pc.rgba(14,27,39,255))
for i,name in ipairs(names) do
  assert(tags[i]==name,"请检查第 "..i.." 帧的顺序和标签「"..name.."」")
  local pic=Image(64,64,ColorMode.RGB)
  pic:drawSprite(src,i)
  local b=pic:shrinkBounds()
  assert(b.x>=3 and b.y>=3 and b.x+b.width<=61 and b.y+b.height<=61,name.." 超出了安全边距")
  local longest=math.max(b.width,b.height)
  assert(longest>=50 and longest<=56,name.." 图案长边应为 50 至 56 像素")
  for pixel in pic:pixels() do
    local a=pc.rgbaA(pixel())
    assert(a==0 or a==255,name.." 包含半透明像素")
  end
  local c,r=(i-1)%3,(i-1)//3
  atlas:drawImage(pic,Point(c*64,r*64))
  for _,size in ipairs{40,52} do
    local base=(size==40 and 0 or 180)
    for y=0,size-1 do for x=0,size-1 do
      local col=pic:getPixel(math.floor((x+.5)*64/size),math.floor((y+.5)*64/size))
      if pc.rgbaA(col)>0 then proof:drawPixel(base+c*60+(60-size)//2+x,r*60+(60-size)//2+y,col) end
    end end
  end
end
src:close()
local function saveIfChanged(im,path)
  if app.fs.isFile(path) and im:isEqual(Image{fromFile=path}) then return end
  assert(im:saveAs(path))
  print("Saved "..path)
end
saveIfChanged(atlas,dst)
saveIfChanged(proof,dir.."proof.png")
print("PASS 9 named cels, hard alpha, 50-56px, 3 x 3. "..dst)
