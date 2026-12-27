local dir="art_src/aseprite/shop/"
local sp=assert(app.open(dir.."frames.aseprite"))
assert(sp.width==64 and sp.height==64 and #sp.frames==3 and sp.colorMode==ColorMode.RGB)
local frames=Image(192,64)
local function save(im,path)
  if app.fs.isFile(path) and im:isEqual(Image{fromFile=path}) then return end
  assert(im:saveAs(path))
end
local bounds={{44,60},{60,60},{60,50}}
local names={"卡牌","藏品","补给"}
local tags={}
for _,tag in ipairs(sp.tags) do
  assert(tag.fromFrame==tag.toFrame)
  tags[tag.fromFrame.frameNumber]=tag.name
end
for i,b in ipairs(bounds) do
  assert(tags[i]==names[i])
  local im=Image(64,64)
  im:drawSprite(sp,i)
  local rect=im:shrinkBounds()
  assert(rect.width==b[1] and rect.height==b[2] and rect.x*2+b[1]==64 and rect.y*2+b[2]==64)
  for px in im:pixels() do local a=app.pixelColor.rgbaA(px()) assert(a==0 or a==255) end
  frames:drawImage(im,Point((i-1)*64,0))
end
sp:close()
save(frames,"metro/ui/shop/frames.png")
print("OK shop/frames.png 192 x 64, 44x60 / 60x60 / 60x50")

-- Non-destructive proof. Apply the same scale and anchor as the HUD.
local cards=Image{fromFile="metro/ui/cards/atlas.png"}
local gear=Image{fromFile="metro/ui/shop/atlas.png"}
local collectibles={"a2_splitter","b2_canteen","c1_work_order"}
local sample=Image(240,240)
sample:clear(app.pixelColor.rgba(13,23,33,255))
local function tile(sheet,columns,i)
  return Image(sheet,Rectangle(i%columns*64,i//columns*64,64,64))
end
for r=0,2 do
  local items={tile(cards,5,({0,6,12})[r+1]),
    Image{fromFile="metro/ui/collectibles/"..collectibles[r+1]..".png"},
    tile(gear,3,r)}
  for i,src in ipairs(items) do
    local size=({38,42,38})[i]
    local x,y=(i-1)*80+8,r*80+8
    sample:drawImage(tile(frames,3,i-1),Point(x,y))
    local icon=Image(size,size)
    for v=0,size-1 do for u=0,size-1 do
      icon:drawPixel(u,v,src:getPixel(math.floor((u+.5)*src.width/size), math.floor((v+.5)*src.height/size)))
    end end
    sample:drawImage(icon,Point(x+32-size//2,y+(i==3 and 37 or 32)-size//2))
  end
end
save(sample,dir.."frames_proof.png")
