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
-- Keep new labels below the scanlines even when the pool grows in the terminal.
local ink
local tiles={}
local function scanlines(page)
  if not ink then ink=box(panel,0,0,theme.width,theme.height,0) end
  for i=0,15 do
    local x,y=(i%2)*168,(i//2)*60
    -- The static title and left-hand labels already include their own CRT effect.
    local show=page==6 or (x==168 and y>=60) or
      ((page==3 or page==4 or page==5) and y>=120)
    local slot=tiles[i]
    if show and not slot then
      local obj=lv.Image(panel,{x=x,y=y,src=(SCRIPT_PATH or "").."crt.bin"})
      obj:clear_flag(flags.CLICKABLE)
      slot={obj=obj,on=true}
      tiles[i]=slot
    end
    if slot then visible(slot,show) end
  end
end
local function resetUI()
  for _,group in ipairs(labels) do
    for _,slot in ipairs(group) do visible(slot,false) end
  end
  for _,pool in ipairs({images,cells}) do
    for _,slot in ipairs(pool) do visible(slot,false) end
  end
  ni,nl,nc=0,0,0
end
local function image(x,y,file,w,h)
  ni=ni+1
  local slot=images[ni]
  local src=(SCRIPT_PATH or "")..file
  -- A pooled image can retain its previous dimensions after a source change.
  local props={x=x,y=y,src=src,w=w,h=h}
  if not slot then
    slot={obj=lv.Image(artwork,props),on=true}
    images[ni]=slot
  else
    slot.obj:set(props)
  end
  slot.file=file
  visible(slot,true)
  return function(name)
    if slot.file~=name then
      slot.obj:set{src=(SCRIPT_PATH or "")..name}
      slot.file=name
    end
  end,slot
end
local function text(x,y,w,size,align)
  nl=nl+1
  if fonts[size]==nil then
    local ok,f=safe("font",function() return lv.Font(theme.font,size) end)
    fonts[size]=ok and f or false
  end
  -- Overstrike a 2 by 2 pixel square without increasing the font size.
  local group=labels[nl] or {}
  labels[nl]=group
  for i=1,4 do
    local props={x=x+(i-1)%2,y=y+(i-1)//2,w=w-1,text="--",text_color=phosphor.text,text_align=align or 2}
    if fonts[size] then props.text_font=fonts[size] end
    if not group[i] then
      local obj=lv.Label(ink,props)
      obj:clear_flag(flags.CLICKABLE)
      group[i]={obj=obj,on=true}
    else group[i].obj:set(props) end
    visible(group[i],true)
  end
  local last="--"
  return function(s)
    if s~=last then
      for _,slot in ipairs(group) do slot.obj:set{text=s} end
      last=s
    end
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
local function meter(x,y,w,h,n,track,goal)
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
    -- Round intermediate segments, but reserve the last one for completion.
    if goal and fill==n and pct<100 then fill=n-1 end
    for i=math.min(last,fill)+1,math.max(last,fill) do
      local slot=cells[first+i]
      if track then slot.obj:set{bg_opa=i<=fill and 255 or 45}
      else visible(slot,i<=fill) end
    end
    last=fill
  end
end
