-- Reuse LVGL objects across all pages. Reset only the layout on navigation.
local fonts,images,labels,cells={},{},{},{}
-- Keep all pooled images behind labels and meters, regardless of tab order.
local artwork=box(panel,0,0,theme.width,theme.height,0)
local ni,nl,nc=0,0,0
local function visible(slot,on)
  if slot.on==on then return end
  if on then slot.obj:clear_flag(flags.HIDDEN) else slot.obj:add_flag(flags.HIDDEN) end
  slot.on=on
end
local function resetUI()
  for _,pool in ipairs({images,labels,cells}) do
    for _,slot in ipairs(pool) do visible(slot,false) end
  end
  ni,nl,nc=0,0,0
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
local function text(x,y,w,size,align)
  nl=nl+1
  if fonts[size]==nil then
    local ok,f=safe("font",function() return lv.Font(theme.font,size) end)
    fonts[size]=ok and f or false
  end
  local props={x=x,y=y,w=w,text="--",text_color=theme.color,text_align=align or 2}
  if fonts[size] then props.text_font=fonts[size] end
  local slot=labels[nl]
  if not slot then
    slot={obj=lv.Label(panel,props),on=true}
    labels[nl]=slot
  else slot.obj:set(props) end
  visible(slot,true)
  local last="--"
  return function(s)
    if s~=last then slot.obj:set{text=s}; last=s end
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
local function meter(x,y,w,h,n,track)
  local first=nc
  for i=1,n do
    nc=nc+1
    local left=x+((i-1)*w)//n
    local width=w//n-2
    local opacity=track and 45 or 255
    if not cells[nc] then
      cells[nc]={obj=box(panel,left,y,width,h,opacity,gradient(i,n)),on=true}
    else cells[nc].obj:set{x=left,y=y,w=width,h=h,bg_opa=opacity,bg_color=gradient(i,n)} end
    visible(cells[nc],track or false)
  end
  local last=0
  return function(pct)
    local fill=math.max(0,math.min(n,math.floor((pct or 0)*n/100+0.5)))
    for i=math.min(last,fill)+1,math.max(last,fill) do
      local slot=cells[first+i]
      if track then slot.obj:set{bg_opa=i<=fill and 255 or 45}
      else visible(slot,i<=fill) end
    end
    last=fill
  end
end
