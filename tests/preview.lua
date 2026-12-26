-- Host-only LVGL adapter. Capture a fresh widget tree for one tab.
local tabs, root = {}
local function widget(parent, obj)
  obj.children = {}
  if parent then table.insert(parent.children, obj) else root = obj end
  function obj:set(props)
    for k,v in pairs(props) do self[k]=v end
  end
  function obj:clear_flag(f) if f==1 then self.hidden=false end end
  function obj:add_flag(f) if f==1 then self.hidden=true end end
  function obj:onClicked(fn) table.insert(tabs,fn) end
  return obj
end
package.loaded.lvgl = {
  Object=widget, Label=widget, Image=widget, Font=function(_,size) return size end,
  FLAG={HIDDEN=1,CLICKABLE=2,SCROLLABLE=3,EVENT_BUBBLE=4}, EVENT={}
}
package.loaded.dataman = {
  subscribe=function(key,_,receive)
    receive(nil,assert(sample[key], key)*256)
    return key
  end
}
SCRIPT_PATH = ""
assert(loadfile("build/out.lua"))()
assert(#tabs==5)
tabs[page]()
assert(not root.children[1].hidden, "Tab failed to open")
local file=assert(io.open("build/preview.tsv","w"))
local function draw(o,x,y)
  if o.hidden then return end
  x,y=x+(o.x or 0),y+(o.y or 0)
  if o.src then
    file:write("image\t",x,"\t",y,"\t",o.src,"\n")
  elseif o.text then
    file:write("text\t",x,"\t",y,"\t",o.w,"\t",o.text_font,"\t",
               o.text_align,"\t",o.text_color,"\t",o.text,"\n")
  elseif o.bg_opa and o.bg_opa>0 then
    file:write("box\t",x,"\t",y,"\t",o.w,"\t",o.h,"\t",
               o.bg_color,"\t",o.bg_opa,"\n")
  end
  for _,child in ipairs(o.children) do draw(child,x,y) end
end
draw(root,0,0)
file:close()
