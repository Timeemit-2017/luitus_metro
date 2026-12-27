-- Run with Aseprite in batch mode from the project root. Never save the source sprites.
local fs = app.fs
local outfit = app.params.outfit or "driver"
assert(outfit == "driver" or outfit == "trench", "Unknown outfit "..outfit)
local src = app.params.src or ("art_src/aseprite/"..outfit)
local dst = app.params.out or ("metro/actors/sheets"..(outfit=="trench" and "/trench" or ""))
local W, H = 176, 144
local directions = {"正面", "右前", "右侧", "右后", "背面", "左后", "左侧", "左前"}
local clips = {{"idle",12}, {"walk",16}, {"run",16}, {"dash",8}, {"attack",21}, {"sit",8}, {"field",4}}
local outputs = {}
local steps = Image(W*16, H*16, ColorMode.RGB)
-- Same order as HEM_START in sprite_actor.gd. Each cell is the small area
-- below the belt, split into background / fabric / foreground. Retain both
-- the normal and legs-hidden versions of strike and gun poses.
local hemStart = {idle=0,walk=12,run=28,dash=44,attack=52,sit=73,field=81,upper=85,field_upper=106,brake=110}
local patch = Rectangle(44,72,88,44)
local hem = outfit=="trench" and Image(11*3*patch.width,11*8*patch.height,ColorMode.RGB)
if hem then clips[#clips+1]={"brake",10} end
local function fabric(sprite,name,n)
  if not hem then return end
  local upper
  for _,layer in ipairs(sprite.layers) do
    if layer.name=="上身" then upper=layer end
  end
  local layers,band={},0
  for _,layer in ipairs(sprite.layers) do
    local group=layer==upper and layer.layers or {layer}
    for _,part in ipairs(group) do
      local tail=part.name=="风衣下摆"
      if tail then band=1 end
      layers[#layers+1]={part,part.isVisible,band}
      if tail then band=2 end
    end
  end
  assert(band==2,"请保留上身组中的「风衣下摆」图层")
  local frame=Image(W,H,ColorMode.RGB)
  for plane=0,2 do
    for _,entry in ipairs(layers) do
      entry[1].isVisible=entry[2] and entry[3]==plane
    end
    for i=0,n*8-1 do
      local col=hemStart[name]+i%n
      frame:clear()
      frame:drawSprite(sprite,i+1)
      hem:drawImage(Image(frame,patch),Point((col%11*3+plane)*patch.width,(col//11*8+i//n)*patch.height))
    end
  end
  for _,entry in ipairs(layers) do entry[1].isVisible=entry[2] end
end

local function validate(sprite, name, n)
  assert(sprite.width == W and sprite.height == H and sprite.colorMode == ColorMode.RGB,
         name.." 需要 176 × 144 像素的 RGB 画布")
  assert(#sprite.frames == n*8, name.." 需要 8 个方向，每个方向 "..n.." 帧")
  local tags = {}
  for _,tag in ipairs(sprite.tags) do tags[tag.name] = tag end
  for i,dir in ipairs(directions) do
    local tag = tags[dir]
    assert(tag and tag.fromFrame.frameNumber == (i-1)*n+1 and tag.toFrame.frameNumber == i*n,
           name.." 的「"..dir.."」标签应覆盖第 "..((i-1)*n+1).." 至 "..(i*n).." 帧")
  end
  local groups = {}
  for _,layer in ipairs(sprite.layers) do
    if layer.isGroup then groups[layer.name] = layer end
  end
  for _,key in ipairs({"上身", "下身"}) do
    assert(groups[key] and groups[key].isVisible, name.." 请保留并显示「"..key.."」图层组")
  end
  return groups["下身"]
end

local function render(sprite, name, n, atlas, rowOffset)
  local margin = name == "upper" and 2 or 0
  for i=1,n*8 do
    local frame = Image(W, H, ColorMode.RGB)
    frame:drawSprite(sprite, i)
    local b = frame:shrinkBounds()
    assert(b.width > 0, name.." 第 "..i.." 帧是空的")
    assert(b.x > 0 and b.x+b.width < W and b.y > margin and b.y+b.height < H-margin,
           name.." 第 "..i.." 帧贴边，请留出人物活动的透明边距")
    atlas:drawImage(frame, Point(((i-1)%n)*W, ((i-1)//n + rowOffset)*H))
  end
  return atlas
end

local function loadClip(name, n)
  local path = fs.joinPath(src, outfit.."_"..name..".aseprite")
  assert(fs.isFile(path), "找不到 "..path)
  local sprite = assert(app.open(path), "无法打开 "..path)
  local legs = validate(sprite, name, n)
  outputs[name] = render(sprite, name, n, Image(W*n, H*8, ColorMode.RGB), 0)
  fabric(sprite,name,n)
  -- Derive the two moving-strike textures from the same art used for normal clips.
  if name == "field" then
    legs.isVisible = false
    fabric(sprite,"field_upper",n)
    outputs.field_upper = render(sprite, "upper", n, Image(W*n, H*8, ColorMode.RGB), 0)
  elseif name == "attack" then
    legs.isVisible = false
    fabric(sprite,"upper",n)
    outputs.upper = render(sprite, "upper", n, Image(W*n, H*8, ColorMode.RGB), 0)
  elseif name == "walk" or name == "run" then
    for _,layer in ipairs(sprite.layers) do
      if layer ~= legs then layer.isVisible = false end
    end
    render(sprite, name.."/steps", n, steps, name == "walk" and 0 or 8)
  end
  sprite:close()
end

assert(fs.isDirectory(dst), "找不到输出文件夹 "..dst)
for _,clip in ipairs(clips) do
  loadClip(clip[1],clip[2])
  collectgarbage()
end
outputs.steps = steps

-- Validate all clips before touching Godot's files. Preserve the original
-- transparent ink RGB in newly written PNGs and skip unchanged atlases.
local changed = 0
local names={"idle","walk","run","dash","attack","sit","upper","steps","field","field_upper"}
if hem then
  outputs.hem=hem
  names[#names+1]="brake"
  names[#names+1]="hem"
end
for _,name in ipairs(names) do
  local file = fs.joinPath(dst, outfit.."_"..name..".png")
  local atlas = outputs[name]
  local old = fs.isFile(file) and Image{fromFile=file}
  if not old or not atlas:isEqual(old) then
    atlas.bytes = atlas.bytes:gsub("....", {["\0\0\0\0"]="\11\14\24\0"})
    assert(atlas:saveAs(file), "保存失败 "..file)
    print("Saved  "..file)
    changed = changed + 1
  end
end
print("OK - checked "..#clips.." actions, updated "..changed.." of "..#names.." PNGs.")
