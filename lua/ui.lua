-- Reuse LVGL objects across all pages. Reset only the layout on navigation.
local images,glyphs,cells={},{},{}
-- Keep all pooled images behind labels and meters, regardless of tab order.
local artwork=box(panel,0,0,theme.width,theme.height,0)
local ni,ng,nc=0,0,0
local function visible(slot,on)
  if not slot.obj or slot.on==on then return end
  if on then slot.obj:clear_flag(flags.HIDDEN) else slot.obj:add_flag(flags.HIDDEN) end
  slot.on=on
end
local function resetUI()
  for _,pool in ipairs({images,glyphs,cells}) do
    for _,slot in ipairs(pool) do visible(slot,false) end
  end
  ni,ng,nc=0,0,0
end
local function image(x,y,file)
  ni=ni+1
  local slot=images[ni]
  local src=(SCRIPT_PATH or "")..file
  if not slot then
    slot={obj=lv.Image(artwork,{x=x,y=y,src=src}),on=true}
    images[ni]=slot
  else
    slot.obj:set{x=x,y=y,src=src}
  end
  slot.file=file
  visible(slot,true)
  return function(name)
    if slot.file~=name then
      slot.obj:set{src=(SCRIPT_PATH or "")..name}
      slot.file=name
    end
  end
end
-- Proportional image text. All rasterization is done before installation.
-- The same pool is reused across pages; a stable value causes no writes.
local function glyphSlot()
  ng=ng+1
  if not glyphs[ng] then glyphs[ng]={} end
  return glyphs[ng]
end
local function paint(slot,x,y,file)
  local src=(SCRIPT_PATH or "")..file
  if not slot.obj then
    slot.obj=lv.Image(panel,{x=x,y=y,src=src})
    slot.obj:clear_flag(flags.CLICKABLE)
    slot.obj:clear_flag(flags.SCROLLABLE)
    slot.on=true
  else
    local props={}
    if slot.file~=file then props.src=src end
    if slot.x~=x then props.x=x end
    if slot.y~=y then props.y=y end
    if next(props) then slot.obj:set(props) end
  end
  slot.x,slot.y,slot.file=x,y,file
  visible(slot,true)
end
local function codes(s)
  local chars={}
  local j=1
  while j<=#s do
    local c=s:byte(j)
    if c==194 and s:byte(j+1)==176 then c=176; j=j+1 end
    chars[#chars+1]=c
    j=j+1
  end
  return chars
end
local function measure(chars,size)
  local face=detailFaces[size]
  local w=0
  for _,c in ipairs(chars) do
    if not face.w[c] then return math.huge end
    w=w+face.w[c]
  end
  return w
end
local function text(x,y,w,size,align)
  local slots={}
  local last
  return function(s)
    if s==last then return end
    local chars=codes(s)
    local actual=size
    local width=measure(chars,actual)
    if width>w then actual=15; width=measure(chars,actual) end
    assert(width<=w,"Detail text overflow: "..s)
    local face=detailFaces[actual]
    local left=x+(align==0 and 0 or align==1 and (w-width)//2 or w-width)
    local top=y-face.offset
    local whole=face.static[s]
    local n=whole and 1 or #chars
    -- Every glyph uses the same cap-height reference, independent of digits.
    assert(top>=0 and top+face.h<=theme.height,"Detail text outside screen")
    for i=1,n do
      if not slots[i] then slots[i]=glyphSlot() end
      paint(slots[i],left,top,whole or string.format("df%d_%02x.bin",actual,chars[i]))
      if not whole then left=left+face.w[chars[i]] end
    end
    for i=n+1,#slots do visible(slots[i],false) end
    last=s
  end
end
local function gradient(i,n)
  local t=(i-1)/math.max(1,n-1)
  local color=0
  for _,shift in ipairs({16,8,0}) do
    local a=(theme.secondary>>shift)&255
    local b=(theme.color>>shift)&255
    color=color|(math.floor(a+(b-a)*t+0.5)<<shift)
  end
  return color
end
local function meter(x,y,w,h,n)
  local first=nc
  for i=1,n do
    nc=nc+1
    local left=x+((i-1)*w)//n
    local width=w//n-2
    if not cells[nc] then
      cells[nc]={obj=box(panel,left,y,width,h,255,gradient(i,n)),on=true}
    else cells[nc].obj:set{x=left,y=y,w=width,h=h,bg_color=gradient(i,n)} end
    visible(cells[nc],false)
  end
  local last=0
  return function(pct)
    local fill=math.max(0,math.min(n,math.floor((pct or 0)*n/100+0.5)))
    for i=math.min(last,fill)+1,math.max(last,fill) do
      visible(cells[first+i],i<=fill)
    end
    last=fill
  end
end
