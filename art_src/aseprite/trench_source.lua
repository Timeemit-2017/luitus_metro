-- Bootstrap the layered master files once. Normal artist edits only need
-- ExportToGodot.cmd in the trench folder. This never overwrites a master.
local fs = app.fs
local source = app.params.layers or "art_src/trench/layers"
local output = app.params.out or "art_src/aseprite/trench"
local W,H = 176,144
local directions = {"正面","右前","右侧","右后","背面","左后","左侧","左前"}
local clips = {{"idle",12},{"walk",16},{"run",16},{"dash",8},{"attack",21},{"field",4},{"sit",8},{"brake",10}}
local parts = {
  {"下身",{"leg_ink","裤装底色"},{"far_leg","后腿"},{"near_leg","前腿"}},
  {"上身",{"coat_ink","风衣底色"},{"far_weapon","远侧武器"},{"far_arm","远侧手臂"},
   {"tails","风衣下摆"},{"coat","风衣与内搭"},{"collar","衣领"},{"head","头发与面部"},
   {"near_weapon","近侧武器"},{"near_arm","近侧手臂"}}
}

local function make(name,n,dest)
  local dir = fs.joinPath(source,name)
  local times = {}
  if name=="brake" then
    for i=1,n do times[i]=0.028 end
  else
    local clock = assert(app.open("art_src/aseprite/driver/driver_"..name..".aseprite"))
    for i=1,n do times[i]=clock.frames[i].duration end
    clock:close()
  end
  local sprite = Sprite(W,H,ColorMode.RGB)
  local seen,colors = {},{}
  app.transaction("Build trench coat cels",function()
    for i=2,8*n do sprite:newEmptyFrame() end
    for i=1,8*n do sprite.frames[i].duration=times[(i-1)%n+1] end
    for i,tag in ipairs(directions) do
      sprite:newTag((i-1)*n+1,i*n).name=tag
    end
    local blank=sprite.layers[1]
    for _,section in ipairs(parts) do
      local group=sprite:newGroup()
      group.name=section[1]
      for i=2,#section do
        local key,label=table.unpack(section[i])
        local file=fs.joinPath(dir,key..".png")
        assert(fs.isFile(file),"Missing layer "..file)
        local sheet=Image{fromFile=file}
        assert(sheet.width==W*n and sheet.height==H*8 and sheet.colorMode==ColorMode.RGB,file)
        local layer=sprite:newLayer()
        layer.name=label
        layer.parent=group
        for t=1,n*8 do
          local frame=Image(sheet,Rectangle(((t-1)%n)*W,((t-1)//n)*H,W,H))
          local b=frame:shrinkBounds()
          if b.width>0 then
            local piece=Image(frame,b)
            local cel=sprite:newCel(layer,t,piece,Point(b.x,b.y))
            if name=="attack" and (t-1)%n==9 and key:find("weapon") then
              cel.color=Color(249,156,53)
            end
            for p in piece:pixels() do
              local v=p()
              if not seen[v] then
                local a=app.pixelColor.rgbaA(v)
                assert(a==0 or a==255,"Soft alpha in "..file.." cel "..t)
                if a>0 then colors[#colors+1]=v end
                seen[v]=true
              end
            end
          end
        end
        sheet=nil
        collectgarbage()
      end
    end
    sprite:deleteLayer(blank)
    local palette=Palette(#colors+1)
    palette:setColor(0,Color{r=0,g=0,b=0,a=0})
    for i,c in ipairs(colors) do palette:setColor(i,Color(c)) end
    sprite:setPalette(palette)
  end)
  sprite:saveAs(dest)
  assert(fs.isFile(dest),"Save failed "..dest)
  sprite:close()
  collectgarbage()
  print("Created "..dest.." - "..(8*n).." cels, "..#colors.." colors")
end

assert(fs.isDirectory(output),output)
for _,spec in ipairs(clips) do
  local name,n=table.unpack(spec)
  local dest=fs.joinPath(output,"trench_"..name..".aseprite")
  if (not app.params.only or name==app.params.only) and not fs.isFile(dest) then
    make(name,n,dest)
  end
end
