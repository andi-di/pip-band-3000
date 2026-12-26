local theme = {
  color=phosphor.primary, secondary=phosphor.secondary, background=phosphor.background, font="MiSans-Regular",
  width=336, height=480, tabs={0,67,134,202,269,336}, tabHeight=107, previewEnd=229,
  levelSteps=1000, distanceMax=10
}
local lv = require("lvgl")
local flags = lv.FLAG
local function report(where, err)
  if print then print("Pip-Band 3000: "..where.." "..tostring(err)) end
end
local function safe(where, fn, ...)
  local ok, value = pcall(fn,...)
  if not ok then report(where,value) end
  return ok,value
end
local function box(parent,x,y,w,h,opacity,color)
  local obj=lv.Object(parent,{x=x,y=y,w=w,h=h,bg_color=color or theme.background,
    bg_opa=opacity,border_width=0,pad_all=0,radius=0})
  obj:clear_flag(flags.SCROLLABLE)
  obj:clear_flag(flags.CLICKABLE)
  return obj
end
local root=box(nil,0,0,theme.width,theme.tabHeight,0)
-- The transparent header must not claim touches in the native STAT area.
root:clear_flag(flags.EVENT_BUBBLE)
local panel=box(root,0,0,theme.width,theme.height,255)
panel:add_flag(flags.CLICKABLE)
panel:add_flag(flags.HIDDEN)
local pages={}

local current,taps=1,0
local displaySleeping=false
