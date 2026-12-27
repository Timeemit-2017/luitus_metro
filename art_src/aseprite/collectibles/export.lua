-- Flatten visible layers from the editable Aseprite files. Keep the originals intact.
local fs = app.fs
local src = "art_src/aseprite/collectibles"
local dst = "metro/ui/collectibles"
local files = {
  "a1_pliers", "a2_splitter", "a3_crowbar", "a4_coil", "a5_whistle",
  "b1_armband", "b2_canteen", "b3_carabiner", "b4_strap", "b5_buckle",
  "c1_work_order", "c2_cell_case", "c3_transfer_ticket", "c4_logbook", "c5_chip_order",
  "i1_pocket_watch", "i2_monitor", "i3_headset", "i4_waybill", "i5_flashlight",
  "x1_transfer_tag", "x2_medical_seal", "x3_newspaper", "x4_ice_vial", "x5_keys",
}

local size = 32
local atlas = Image(size*5, size*5, ColorMode.RGB)
local sprites = {}
for i, name in ipairs(files) do
  local path = fs.joinPath(src, name..".aseprite")
  local sprite = assert(app.open(path), "Cannot open "..path)
  assert(sprite.width == size and sprite.height == size and #sprite.frames == 1,
    name.." must have one 32x32 frame")
  local image = Image(size, size, ColorMode.RGB)
  image:drawSprite(sprite, 1)
  sprite:close()
  assert(not image:isEmpty(), name.." has no visible pixels")
  for pixel in image:pixels() do
    local a = app.pixelColor.rgbaA(pixel())
    assert(a == 0 or a == 255, name.." has partial opacity at "..pixel.x..","..pixel.y)
  end
  sprites[i] = image
  atlas:drawImage(image, Point((i-1)%5*size, math.floor((i-1)/5)*size))
end

-- Only write changed textures, and only after all the sources pass validation.
if not fs.isDirectory(dst) then fs.makeAllDirectories(dst) end
local changed = 0
local function save(path, image)
  if fs.isFile(path) and image:isEqual(Image{fromFile=path}) then return end
  assert(image:saveAs(path), "Cannot save "..path)
  print("Saved "..path)
  changed = changed + 1
end
for i, name in ipairs(files) do
  save(fs.joinPath(dst, name..".png"), sprites[i])
end
save(fs.joinPath(src, "atlas.png"), atlas)
print("Validated "..#files.." icons. Updated "..changed.." PNG files.")
