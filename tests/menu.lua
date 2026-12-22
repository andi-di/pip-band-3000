local tabs,cb,active,objs={},{},{},{}
local writes=0
local function new(parent,o)
  local function check(t)
    if t.src then
      assert(t.src:sub(1,#SCRIPT_PATH+1)==SCRIPT_PATH..prefix)
      assert(io.open(t.src,"rb")):close()
    end
    if t.text_color then assert(t.text_color==expectedColor) end
  end
  check(o)
  o.parent=parent
  function o:clear_flag(f) if f==1 then self.hidden=false end end
  function o:add_flag(f) if f==1 then self.hidden=true end end
  function o:onClicked(fn) tabs[#tabs+1]=fn end
  function o:set(t)
    check(t)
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
assert(loadfile(SCRIPT_PATH..prefix..'out.lua'))()
assert(#tabs==5 and not next(cb))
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
  tabs[2]()
  assert(has('77/100'))
  assert(active.healthSleepScore)
end
for n=1,5 do tabs[n](); assert(panel.hidden==(n==1)); assert(objs[1].h==(n==1 and 82 or 480)) end
local count=#objs
for i=1,20 do
  for n=1,5 do tabs[n](); assert(panel.hidden==(n==1)); assert(objs[1].h==(n==1 and 82 or 480)) end
end
assert(#objs==count)
ScreenStateChangedCB('ON','OFF','test')
ScreenStateChangedCB('OFF','ON','test')
assert(panel.hidden and objs[1].h==82)
if mode=='full' then assert(not next(active)) end
print(mode,'OK',count,'objects after warmup and 100 additional taps')
