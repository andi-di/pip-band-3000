local tabs,cb,active,objs={},{},{},{}
local writes=0
local host={clickable=true}
function host:clear_flag(f) if f==2 then self.clickable=false end end
local screen={}

local function new(parent,o)
  o.parent=parent
  function o:get_parent() return self.parent or host end
  function o:get_screen() return screen end
  function o:clear_flag(f) if f==1 then self.hidden=false elseif f==2 then self.clickable=false end end
  function o:add_flag(f) if f==1 then self.hidden=true elseif f==2 then self.clickable=true end end
  function o:onClicked(fn) tabs[#tabs+1]=fn end
  function o:set(t)
    writes=writes+1
    for k,v in pairs(t) do self[k]=v end
  end
  table.insert(objs,o)
  return o
end
package.loaded.lvgl={Object=new,FLAG={HIDDEN=1,CLICKABLE=2},Image=new,Label=new,Font=function(_,s)return s end}
local dm={}
function dm.subscribe(k,o,f)
  assert(not cb[k],'duplicate key '..k)
  cb[k]=f;active[k]=true
  return k
end
if mode=='full' then
  function dm.pause(k) active[k]=nil end
  function dm.resume(k) active[k]=true end
end
if mode~='unavailable' then package.loaded.dataman=dm
else package.preload.dataman=function() error('mock unavailable') end end
local function has(s)
  for _,o in ipairs(objs) do if not o.hidden and o.text==s then return true end end
end
local function send(k,v) cb[k](nil,v*256) end
assert(loadfile('build/out.lua'))()
assert(#tabs==5 and not next(cb))
local right=0
for i=1,5 do
  local target=objs[3+i]
  assert(target.x==right and target.y==0 and target.h==82)
  right=right+target.w
end
assert(right==336)
local panel=objs[2]
assert(panel.hidden and objs[1].h==82)
tabs[2]()
assert(not panel.hidden and objs[1].h==480)
if mode~='unavailable' then
  assert(not cb.systemStatusBattery)
  send('healthSleepScore',86)
  assert(has('86/100'))
  local before=writes
  send('healthSleepScore',86)
  assert(writes==before)
  send('healthSleepScore',87)
  assert(writes==before+1)
  cb.healthSleepScore(nil,2147483647)
  assert(not has('87/100'))
  tabs[3]()
  send('healthStepCount',6842)
  assert(has('LVL 7'))
  send('healthStepCount',999999)
  assert(has('999999'))
  if mode=='full' then assert(not active.healthSleepScore) end
  before=writes
  send('healthSleepScore',77)
  assert(writes==before)
  tabs[4]()
  send('weatherCurrentTemperature',-4)
  assert(has('-4°C'))
  tabs[5]()
  send('systemStatusBattery',78)
  assert(has('78%'))
  local function checkLayer(expected)
    local fill=0
    for _,obj in ipairs(objs) do
      if obj.src then assert(obj.parent==objs[3]) end
      if obj.text then assert(obj.parent==panel) end
      if obj.y==177 and obj.h==27 and not obj.hidden then
        assert(obj.parent==panel)
        fill=fill+1
      end
    end
    assert(fill==expected)
  end
  checkLayer(14)
  send('systemStatusBattery',0)
  checkLayer(0)
  send('systemStatusBattery',100)
  checkLayer(18)
  tabs[2]()
  assert(has('77/100'))
  assert(active.healthSleepScore)
end
for n=1,5 do tabs[n](); assert(objs[1].clickable==(n~=1)); assert(panel.hidden==(n==1)); assert(objs[1].h==(n==1 and 82 or 480)) end
-- Model the firmware host above the four native action rectangles.
local function target(x,y)
  if not panel.hidden and panel.clickable then return "detail" end
  if objs[1].clickable and y<objs[1].h or host.clickable then return "host" end
  if (x<94 or x>=242) and y>=130 and y<374 then return "native" end
  return "none"
end
for _,n in ipairs({1,2,1,3,1,4,1,5,1}) do
  tabs[n]()
  for _,x in ipairs({47,289}) do
    for _,y in ipairs({191,315}) do
      assert(target(x,y)==(n==1 and "native" or "detail"))
    end
  end
  assert(target(180,392)==(n==1 and "none" or "detail"))
end
local count=#objs
for i=1,20 do
  for n=1,5 do tabs[n](); assert(objs[1].clickable==(n~=1)); assert(panel.hidden==(n==1)); assert(objs[1].h==(n==1 and 82 or 480)) end
end
assert(#objs==count)
ScreenStateChangedCB('ON','OFF','test')
ScreenStateChangedCB('OFF','ON','test')
assert(panel.hidden and objs[1].h==82)
assert(not host.clickable)
if mode=='full' then assert(not next(active)) end
print(mode,'OK',count,'objects after warmup and 100 additional taps')
