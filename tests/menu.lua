local tabs,cb,active,objs={},{},{},{}
local writes=0
local inventory=dofile('build/detail_inventory.lua')
local function checkSrc(src)
  if src and src:find("^df") then assert(inventory[src],"Missing glyph: "..src) end
end
local originalPrint=print
print=function(...)
  local first=select(1,...)
  if type(first)=="string" and first:find("^Pip%-Band 3000:") then
    assert(mode=="unavailable" and first:find("dataman"),first)
  end
  originalPrint(...)
end
local simulatedTime=1000
os.time=function() return simulatedTime end
local function new(parent,o)
  o.parent=parent
  checkSrc(o.src)
  function o:clear_flag(f) if f==1 then self.hidden=false elseif f==2 then self.clickable=false end end
  function o:add_flag(f) if f==1 then self.hidden=true elseif f==2 then self.clickable=true end end
  if mode=="basic" then
    function o:onevent(event,fn) assert(event==5); tabs[#tabs+1]=fn; self.tap=fn end
  else
    function o:onClicked(fn) tabs[#tabs+1]=fn; self.tap=fn end
  end
  function o:set(t)
    checkSrc(t.src)
    writes=writes+1
    for k,v in pairs(t) do self[k]=v end
  end
  table.insert(objs,o)
  return o
end
package.loaded.lvgl={Object=new,FLAG={HIDDEN=1,CLICKABLE=2,SCROLLABLE=3,EVENT_BUBBLE=4},EVENT={SHORT_CLICKED=5},Image=new,Label=new,Font=function(_,s)return s end}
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
local function rows()
  local lines={}
  for _,o in ipairs(objs) do
    local entry=not o.hidden and o.src and inventory[o.src]
    if entry then
      assert(o.x>=0 and o.x+entry.w<=336 and o.y>=0 and o.y+entry.h<=480,"glyph bounds")
      lines[o.y]=lines[o.y] or {}
      table.insert(lines[o.y],{x=o.x,w=entry.w,s=entry.s})
    end
  end
  local result={}
  for y,line in pairs(lines) do
    table.sort(line,function(a,b)return a.x<b.x end)
    local current
    for _,part in ipairs(line) do
      if current and current.x+current.w==part.x then
        current.s=current.s..part.s;current.w=current.w+part.w
      else
        if current then assert(current.x+current.w<=part.x,"text overlap") end
        current={x=part.x,w=part.w,y=y,s=part.s}
        result[#result+1]=current
      end
    end
  end
  return result
end
local function has(s)
  for _,r in ipairs(rows()) do if r.s==s then return true end end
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
  assert(writes>before)
  cb.healthSleepScore(nil,2147483647)
  assert(not has('87/100'))
  tabs[3]()
  send('healthStepCount',6842)
  assert(has('LVL 07') and has('EXPLORER') and has('6842 XP'))
  local function at(x,y,s,w)
    for _,r in ipairs(rows()) do
      if r.y>=y-4 and r.y<=y+4 and r.x>=x and r.x+r.w<=x+(w or 180) and r.s==s then return true end
    end
  end
  local function checkQuests(count,step,exercise,explore)
    assert(at(246,232,count,70))
    assert(at(20,257,step,36) and at(20,299,exercise,36) and at(20,341,explore,36))
  end
  assert(has('DAILY QUESTS'))
  checkQuests('--','--','--','--')
  send('healthStepProgress',99.5)
  send('healthExerciseDuration',29.5)
  send('healthStepKiloMeter',2.99)
  checkQuests('0/3','[ ]','[ ]','[ ]')
  assert(has('99%') and has('29/30 MIN') and has('2.9/3 KM'))
  send('healthStepProgress',100)
  send('healthExerciseDuration',30)
  send('healthStepKiloMeter',3)
  checkQuests('3/3','[X]','[X]','[X]')
  send('healthStepProgress',150)
  assert(has('150%'))
  checkQuests('3/3','[X]','[X]','[X]')
  cb.healthExerciseDuration(nil,2147483647)
  checkQuests('--','[X]','--','[X]')
  send('healthStepProgress',0)
  send('healthExerciseDuration',0)
  send('healthStepKiloMeter',0)
  checkQuests('0/3','[ ]','[ ]','[ ]')
  send('healthCalorie',284)
  assert(has('284 kcal') and has('0.00 km') and has('0 min'))
  for _,case in ipairs({{0,1,'ROOKIE'},{2999,3,'ROOKIE'},{3000,4,'WANDERER'},
                       {6000,7,'EXPLORER'},{9000,10,'SURVIVOR'},
                       {14000,15,'VETERAN'},{19000,20,'LEGEND'}}) do
    send('healthStepCount',case[1])
    assert(has(string.format('LVL %02d',case[2])) and has(case[3]))
  end
  cb.healthStepCount(nil,2147483647)
  assert(at(20,141,'--') and at(202,121,'--',114) and at(188,152,'--',128) and at(166,204,'--'))
  send('healthStepCount',0)
  assert(has('LVL 01') and has('0 XP'))
  for _,key in ipairs({'healthStepCount','healthStepProgress','healthStepKiloMeter','healthCalorie','healthExerciseDuration'}) do
    assert(active[key])
  end
  -- DATA uses the same five fitness sources plus the shared clock.
  if mode=='full' then
    local expected={timeHour=true,timeMinute=true,healthStepCount=true,
      healthStepProgress=true,healthStepKiloMeter=true,healthCalorie=true,healthExerciseDuration=true}
    for key in pairs(active) do assert(expected[key],key) end
    for key in pairs(expected) do assert(active[key],key) end
  end
  assert(not cb.systemStatusBattery)
  -- Keep the new visible controls below the existing header and inside the screen.
  for _,obj in ipairs(objs) do
    if not obj.hidden and obj.parent==panel and obj.x and obj.y and obj.w and obj.y>=117 then
      assert(obj.x>=0 and obj.x+obj.w<=336)
      assert(obj.y+(obj.h or 0)<=480)
    end
  end
  send('healthStepCount',999999)
  assert(has('999999'))
  send('healthExerciseDuration',1440)
  send('healthStepKiloMeter',500)
  send('healthStepProgress',5000)
  send('healthCalorie',30000)
  assert(has('1440/30 MIN') and has('500.0/3 KM') and has('5000%') and has('30000 kcal'))
  if mode=='full' then assert(not active.healthSleepScore) end
  before=writes
  send('healthSleepScore',77)
  assert(writes==before)
  tabs[4]()
  send('weatherCurrentTemperature',-4)
  assert(has('-4°C'))
  send('weatherCurrentTemperature',-80)
  send('weatherTodayTemperatureMax',65)
  send('weatherTodayTemperatureMin',-80)
  send('weatherCurrentSunRiseHour',8); send('weatherCurrentSunRiseMinute',12)
  send('weatherCurrentSunSetHour',16); send('weatherCurrentSunSetMinute',33)
  assert(has('-80°C') and has('65° / -80°') and has('08:12') and has('16:33'))
  for _,r in ipairs(rows()) do
    if r.s=='65° / -80°' then assert(r.x+r.w==312 and r.y==323) end
    if r.s=='08:12' then assert(r.x+r.w==312 and r.y==373) end
    if r.s=='16:33' then assert(r.x+r.w==312 and r.y==423) end
  end
  tabs[5]()
  send('systemStatusBattery',78)
  assert(has('78%'))
  send('systemStatusBluetooth',1); send('AppAlarmHour',7); send('AppAlarmMinute',30)
  assert(has('ONLINE') and has('07:30'))
  for _,r in ipairs(rows()) do
    if r.s=='ONLINE' then assert(r.x+r.w==312 and r.y==253) end
    if r.s=='07:30' then assert(r.x+r.w==312 and r.y==308) end
  end
  local function checkLayer(expected)
    local fill=0
    for _,obj in ipairs(objs) do
      if obj.src then assert(obj.parent==(inventory[obj.src] and panel or objs[3])) end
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
  send('timeHour',20); send('timeMinute',47)
  for n=2,5 do
    tabs[n]()
    local found=false
    for _,r in ipairs(rows()) do
      if r.s=='20:47' then assert(r.x+r.w==314 and r.y==76); found=true end
    end
    assert(found,'header clock alignment')
  end
  tabs[2]()

end
for n=1,5 do tabs[n](); assert(objs[1].clickable==(n~=1)); assert(panel.hidden==(n==1)); assert(objs[1].h==(n==1 and 82 or 480)) end
for n=1,5 do tabs[n]() end
local count=#objs
for i=1,20 do
  for n=1,5 do tabs[n](); assert(objs[1].clickable==(n~=1)); assert(panel.hidden==(n==1)); assert(objs[1].h==(n==1 and 82 or 480)) end
end
assert(#objs==count)
-- Short sleep restores every regular tab, long sleep returns to STAT.
for n=2,5 do
  tabs[n]()
  ScreenStateChangedCB('ON','OFF','test')
  assert(panel.hidden and objs[1].h==82 and objs[4].hidden)
  if mode=='full' then assert(not next(active)) end
  simulatedTime=simulatedTime+4
  tabs[1]() -- A delayed tap cannot change the remembered page.
  ScreenStateChangedCB('OFF','ON','test')
  assert(not panel.hidden and objs[1].h==480 and not objs[4].hidden)
  if mode~='unavailable' then
    local expected=({'healthSleepScore','healthStepCount','weatherCurrentTemperature','systemStatusBattery'})[n-1]
    assert(active[expected])
  end
  ScreenStateChangedCB('ON','OFF','test')
  simulatedTime=simulatedTime+3
  ScreenStateChangedCB('OFF','AOD','test')
  simulatedTime=simulatedTime+2
  ScreenStateChangedCB('AOD','ON','test')
  assert(panel.hidden and not objs[4].hidden and objs[1].h==82)
end
ScreenStateChangedCB('ON','OFF','test')
simulatedTime=simulatedTime+5
ScreenStateChangedCB('OFF','ON','test')
assert(panel.hidden and objs[1].h==82)
if mode=='full' then assert(not next(active)) end
print(mode,'OK',count,'objects after warmup and 100 additional taps')

-- Terminal controls are allocated lazily after the five standard tabs.
local function press(n)
  assert(tabs[5+n])
  tabs[5+n]()
end
local function nap()
  ScreenStateChangedCB('ON','OFF','test')
  assert(panel.hidden and objs[1].h==82 and not objs[1].clickable)
  -- Repeated sleep callbacks and delayed touch events must be harmless.
  simulatedTime=simulatedTime+2
  ScreenStateChangedCB('OFF','OFF','test')
  simulatedTime=simulatedTime+2
  tabs[5](); press(1)
  ScreenStateChangedCB('OFF','ON','test')
  assert(not panel.hidden and objs[1].h==480 and objs[1].clickable)
  assert(objs[4].hidden)
end
local function enter()
  tabs[5](); tabs[5](); tabs[5]()
end
tabs[5](); tabs[5](); tabs[4](); tabs[5]()
assert(not objs[4].hidden)
tabs[1]()
enter()
assert(has('SECRET TERMINAL') and objs[4].hidden)
nap(); assert(has('SECRET TERMINAL'))
press(3); assert(has('ACCESS RESTRICTED')); press(1)
press(1)
press(3); press(2); press(2)
nap(); assert(has('92.1 MHz') and has('TRANSMISSION 03 / 20'))
press(1)
for station=1,5 do
  for n=1,20 do
    assert(has(string.format('TRANSMISSION %02d / 20',n)))
    press(2)
    rows()
  end
  press(3)
end
assert(has('88.4 MHz'))
press(4)
local oldRandom=math.random
math.random=function(a,b) return b and a or a end
for i=1,3 do
  press(2); nap(); assert(has('TERMINAL HACKING')); press(i)
  local count=4+2*i
  press(count+1); assert(has('[ MARK MODE ]'))
  press(1); nap(); assert(has('[ MARK MODE ]')); press(1); press(count+1)
  press(1); nap()
  assert(has(i==1 and 'EASY   /   4 TRIES' or (i==2 and 'NORMAL   /   3 TRIES' or 'HARD   /   3 TRIES')))
  press(count); assert(has('ACCESS GRANTED'))
  nap(); assert(has('ACCESS GRANTED'))
  press(1); assert(has('[03] READ FILE'))
end
press(2); press(3)
for i=1,4 do press(i) end
assert(has('TERMINAL LOCKED'))
press(1); press(4); press(4)
math.random=oldRandom
assert(not objs[4].hidden)
local anim
function panel:Anim(spec)
  assert(spec.time==1800 and spec.repeat_count==1)
  anim=spec
  function spec:start() self.exec_cb(panel,0) end
  function spec:stop() self.stopped=true end
  return spec
end
local function tapAt(x,y)
  for i=#objs,1,-1 do
    local o=objs[i]
    if o.tap and o.clickable and not o.hidden and o.x<=x and x<o.x+o.w
      and o.y<=y and y<o.y+o.h then
      o.tap()
      return
    end
  end
end
enter()
-- Extra SYS taps at the same coordinates cannot hit the boot skip control.
tapAt(300,41); tapAt(300,81); tabs[5]()
assert(has('PIP-BAND INDUSTRIES') and not has('SECRET TERMINAL'))
assert(not anim.stopped)
anim.exec_cb(panel,11)
assert(has('BYPASSING SECURITY...'))
ScreenStateChangedCB('ON','OFF','test')
assert(anim.stopped)
anim.exec_cb(panel,18)
assert(panel.hidden and objs[4].hidden)
ScreenStateChangedCB('OFF','ON','test')
assert(has('SECRET TERMINAL') and not panel.hidden)
press(4)
enter()
tapAt(168,240)
assert(has('SECRET TERMINAL') and anim.stopped)
press(4)
enter()
tapAt(300,41)
anim.exec_cb(panel,15); assert(has('WARRANTY VOIDED'))
anim.exec_cb(panel,18); assert(has('SECRET TERMINAL'))
press(3); assert(has('ACCESS RESTRICTED')); press(1)
-- A long sleep during a game ends the session.
press(2); press(1)
ScreenStateChangedCB('ON','OFF','test')
simulatedTime=simulatedTime+5
ScreenStateChangedCB('OFF','ON','test')
assert(panel.hidden and not objs[4].hidden)
-- A missing wall clock retains the session without polling.
enter(); anim.exec_cb(panel,18); press(1)
local savedTime=os.time
os.time=nil
nap(); assert(has('WASTELAND RADIO'))
os.time=savedTime
press(4); press(4)
ScreenStateChangedCB('ON','OFF','test')
simulatedTime=simulatedTime+5
ScreenStateChangedCB('OFF','ON','test')
assert(panel.hidden and not objs[4].hidden)
local limit=#objs
for i=1,10 do enter(); press(1); press(4) end
assert(#objs==limit)
tabs[1]()
print(mode,'terminal OK',limit)
