local tabs,labels={},{}
local screen={children={}}
local function new(p,o)
  p=p or screen
  table.insert(p.children,o)
  o.children={}
  function o:get_screen() return screen end
  function o:get_parent() return p end
  function o:get_child_cnt() return #self.children end
  function o:get_child(i) return self.children[i+1] end
  function o:get_coords() return {x1=self.x,y1=self.y,x2=self.x+self.w-1,y2=self.y+self.h-1} end
  function o:add_flag(f) if f==1 then self.enabled=true end end
  function o:clear_flag(f) if f==1 then self.enabled=false end end
  function o:onClicked(fn) tabs[#tabs+1]=fn end
  function o:set(t) self.text=t.text end
  if o.text then labels[#labels+1]=o end
  return o
end
local parent=new(nil,{x=0,y=0,w=336,h=480})
screen.get_child_cnt=parent.get_child_cnt
screen.get_child=parent.get_child
package.loaded.lvgl={Object=new,Label=new,FLAG={CLICKABLE=1,SCROLLABLE=2}}
assert(loadfile("build/diag/out.lua"))()
local hits={}
for _,y in ipairs({130,254}) do
  for _,x in ipairs({0,242}) do
    hits[#hits+1]=new(parent,{x=x,y=y,w=94,h=y==130 and 123 or 120,enabled=true})
  end
end
hits[4].w=93
tabs[2]()
for _,o in ipairs(hits) do assert(o.enabled) end
hits[4].w=94
tabs[1]()
assert(labels[1].text:find("4 FOUND"))
tabs[2]()
for _,o in ipairs(hits) do assert(not o.enabled) end
tabs[3]()
for _,o in ipairs(hits) do assert(o.enabled) end
screen.get_child_cnt=nil
tabs[2]()
assert(labels[1].text=="NO GEOMETRY")
print("Diagnostic mock passed")
