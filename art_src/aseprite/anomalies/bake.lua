-- Run from repository root. An existing Aseprite document always wins.
local dir="art_src/aseprite/anomalies/"
local views={"正面","右前","右侧","右后","背面","左后","左侧","左前"}
local actions={"idle","walk","windup","strike","hurt","fall"}
local timings={1.19,.68,.60,.40,.23,.60}
dofile(dir.."pixels.lua")
local function bake(who)
  local src=dir..who.."/"
  local def=dofile(dir..who..".lua")
  local review=app.params.review
  local proof
  if review then
    proof=Image(6*W,6*H,ColorMode.RGB)
    proof:clear(app.pixelColor.rgba(18,25,36,255))
  end
  local function paint(action,r,i,n)
    local layers=def.paint(r,action,i,n)
    local result={}
    for j,data in ipairs(layers) do result[j]=raster(data) end
    return result
  end
  for k,act in ipairs(actions) do
    local n=def.frames[k]
    local name=who.."_"..act
    local file=src..name..".aseprite"
    if review then
      local rows={0,1,2,3,4,7}
      for j=1,6 do
        local i=({0,3,n-1,1,1,math.floor(n*.58)})[k]
        local r=rows[j]
        if k==6 then i=round((j-1)*(n-1)/5) end
        for _,layer in ipairs(paint(act,r,i,n)) do proof:drawImage(layer,Point((j-1)*W,(k-1)*H)) end
      end
      if app.params.check then
        for r=0,7 do for i=0,n-1 do def.paint(r,act,i,n) end end
      end
    else
      local sp
      if not app.fs.isFile(file) then
        assert(app.params.original,"Missing master document: "..file)
        app.fs.makeDirectory(src)
        sp=Sprite(W,H,ColorMode.RGB)
        local layers={}
        for j,label in ipairs(def.layers) do
          layers[j]=j==1 and sp.layers[1] or sp:newLayer()
          layers[j].name=label
        end
        local palette=Palette(#swatches+1)
        palette:setColor(0,Color{r=0,g=0,b=0,a=0})
        for j,c in ipairs(swatches) do palette:setColor(j,Color(c)) end
        sp:setPalette(palette)
        for r=0,7 do
          for i=0,n-1 do
            local index=r*n+i+1
            if index>1 then sp:newEmptyFrame() end
            sp.frames[index].duration=timings[k]/n
            for j,im in ipairs(paint(act,r,i,n)) do
              if not im:isEmpty() then sp:newCel(layers[j],index,im,Point(0,0)) end
            end
          end
        end
        for r=0,7 do sp:newTag(r*n+1,(r+1)*n).name=views[r+1] end
        sp:saveAs(file)
      else sp=assert(app.open(file)) end
      assert(sp.width==W and sp.height==H and #sp.frames==8*n and sp.colorMode==ColorMode.RGB,name)
      local sheet=Image(W*n,H*8,ColorMode.RGB)
      local tags={}
      for _,tag in ipairs(sp.tags) do tags[tag.name]=tag end
      for r=0,7 do
        local v=tags[views[r+1]]
        assert(v and v.fromFrame.frameNumber==r*n+1 and v.toFrame.frameNumber==(r+1)*n,name.." direction tags")
        for i=0,n-1 do
          local im=Image(W,H,ColorMode.RGB)
          im:drawSprite(sp,r*n+i+1)
          local b=im:shrinkBounds()
          assert(b.width>0 and b.x>0 and b.y>0 and b.x+b.width<W and b.y+b.height<H,name.." bounds "..r..","..i)
          sheet:drawImage(im,Point(i*W,r*H))
        end
      end
      sp:close()
      local out="metro/actors/sheets/"..name..".png"
      if not app.fs.isFile(out) or not sheet:isEqual(Image{fromFile=out}) then
        assert(sheet:saveAs(out))
      end
      print("OK "..name.." "..n.." x 8")
    end
  end
  if review then assert(proof:saveAs(review.."/"..who..".png")) end
end
if app.params.actor then bake(app.params.actor)
else for _,actor in ipairs{"echo","seed","rime"} do bake(actor) end end
