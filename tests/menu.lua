local tabs,cb,active,objs={},{},{},{}
local writes=0
local simulatedTime=1000
local localClock="09:07"
os.date=function(format) assert(format=="%H:%M"); return localClock end
os.time=function() return simulatedTime end
local host={clickable=true}
function host:get_parent() return {} end
function host:add_flag(f) assert(f==2); self.clickable=true end
function host:clear_flag(f) assert(f==2); self.clickable=false end
if mode=="full" then function host:has_flag(f) assert(f==2); return self.clickable end end
local function new(parent,o)
  o.parent=parent
  if mode~="unavailable" then function o:get_parent() return parent or host end end
  function o:clear_flag(f) if f==1 then self.hidden=false elseif f==2 then self.clickable=false end end
  function o:add_flag(f) if f==1 then self.hidden=true elseif f==2 then self.clickable=true end end
  if mode=="basic" then
    function o:onevent(event,fn) assert(event==5); tabs[#tabs+1]=fn; self.tap=fn end
  else
    function o:onClicked(fn) tabs[#tabs+1]=fn; self.tap=fn end
  end
  function o:set(t)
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
  if not next(cb) then assert(k=='healthStepCount') end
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
assert(#tabs==10)
local function checkAwake()
  if mode=='unavailable' then assert(not next(cb)); return end
  local count=0
  for k in pairs(cb) do assert(active[k],k); count=count+1 end
  assert(count==23,count)
end
checkAwake()
if mode~='unavailable' then
  local before=writes
  send('healthStepCount',3480)
  send('healthSleepScore',82)
  send('weatherCurrentTemperature',9)
  send('systemStatusBattery',85)
  assert(writes==before)
end
local right=0
for i=1,5 do
  local target=objs[3+i]
  assert(target.x==right and target.y==0 and target.h==82)
  right=right+target.w
end
assert(right==336)
local panel=objs[2]
local indicator=objs[9]
local function checkGuard(active)
  local guard=objs[14]
  assert(guard.x==242 and guard.y==147 and guard.w==94 and guard.h==94)
  assert(guard.clickable==active and guard.hidden~=active)
  assert(indicator.hidden)
  guard.tap()
  assert(indicator.hidden~=active)
  guard.tap()
  assert(indicator.hidden)
end
local function checkZones(on)
  local count=on and ({full=4,basic=2,unavailable=1})[mode] or 0
  for i=1,5 do assert(objs[14+i].hidden==(i>count)) end
  assert(host.clickable==(not on or mode=="unavailable"))
  if on then
    for _,obj in ipairs(objs) do
      if not obj.parent and not obj.hidden then
        assert(obj.y+obj.h<=147 or obj.y>=241 or obj.x+obj.w<=242)
      end
    end
  end
  assert(indicator.hidden)
  for n=1,4 do
    local zone=objs[9+n]
    assert(not zone.parent and not indicator.parent)
    assert(zone.x+zone.w<=242 or zone.y>=241)
    assert(zone.clickable==on and (not zone.hidden)==on)
    zone.tap()
    if on then
      assert(not indicator.hidden and indicator.x==zone.x+(zone.w-56)//2)
      assert(indicator.y==zone.y+zone.h-5)
      zone.tap()
    end
    assert(indicator.hidden)
  end
end
checkZones(true)
if mode=="full" then
  tabs[2]()
  local clear,read=host.clear_flag,host.has_flag
  host.clear_flag=function() end
  tabs[1](); assert(not objs[19].hidden and host.clickable)
  tabs[2](); host.clear_flag=clear
  host.has_flag=function(self) return self.clickable and 1 or 0 end
  tabs[1](); checkZones(true)
  tabs[2](); host.has_flag=read; host.clickable=false; tabs[1]()
  assert(not objs[17].hidden and objs[18].hidden)
  tabs[2](); assert(not host.clickable); host.clickable=true; tabs[1]()
end
tabs[6]()
assert(not indicator.hidden)
local function checkTypography(expected)
  local tiles,labels=0,0
  local first
  for _,o in ipairs(objs) do
    if not o.hidden then
      if o.src=='crt.bin' then
        assert(o.parent==panel and o.clickable==false)
        assert(o.x%168==0 and o.y%60==0 and o.x<=168 and o.y<=420)
        tiles=tiles+1
      elseif o.text then
        assert(o.parent.parent==panel and o.clickable==false)
        assert(o.text_color==0x68e668)
        assert(o.x>=0 and o.x+o.w<=336 and o.y>=0 and o.y+o.text_font*1.35<=480)
        local offset=labels%4
        if offset>0 then
          assert(first.x+offset%2==o.x and first.y+offset//2==o.y and first.w==o.w)
          assert(first.text==o.text and first.text_font==o.text_font)
          if offset==3 then first=nil end
        else first=o end
        labels=labels+1
      end
    end
  end
  assert(tiles==expected and not first and labels>0)
end
assert(panel.hidden and objs[1].h==82)
tabs[2]()
checkTypography(7)
for row=0,6 do
  local segments,labels=0,0
  for _,o in ipairs(objs) do
    if o.y==124+49*row and o.h==10 then
      assert(o.x>=181 and o.x+o.w<=316)
      segments=segments+1
    elseif o.text and o.y==139+49*row and not o.hidden then
      assert(o.x>=181 and o.x+o.w<=316)
      labels=labels+1
    end
  end
  assert(segments==10 and labels==2)
end
if mode~='unavailable' then assert(has('82/100')) end
assert(has('09:07'))
if mode~='unavailable' then
  cb.timeHour(nil,21)
  assert(has('09:07'))
  cb.timeMinute(nil,52)
  assert(has('21:52'))
  send('timeHour',23)
  send('timeMinute',59)
  assert(has('23:59'))
  send('timeHour',0)
  send('timeMinute',0)
  assert(has('00:00'))
  cb.timeHour(nil,2147483647)
  assert(has('09:07'))
end
local date=os.date
os.date=nil
tabs[3]()
if mode~='unavailable' then
  assert(has('LVL 04') and has('WANDERER') and has('480 / 1000 XP'))
end
assert(has('--:--'))
os.date=date
tabs[2]()
assert(has('09:07'))
assert(not panel.hidden and objs[1].h==480)
if mode~='unavailable' then
  checkAwake()
  send('healthSleepScore',86)
  assert(has('86/100'))
  local before=writes
  send('healthSleepScore',86)
  assert(writes==before)
  send('healthSleepScore',87)
  assert(writes==before+4)
  cb.healthSleepScore(nil,2147483647)
  assert(not has('87/100'))
  tabs[3]()
  checkTypography(13)
  send('healthStepCount',6842)
  assert(has('LVL 07') and has('EXPLORER') and has('842 / 1000 XP') and not has('LVL 08'))
  local function at(x,y,s)
    for _,obj in ipairs(objs) do
      if not obj.hidden and obj.x==x and obj.y==y and obj.text==s then return true end
    end
  end
  local function checkQuests(count,step,exercise,explore)
    assert(at(246,238,count))
    assert(at(20,282,step) and at(20,348,exercise) and at(20,414,explore))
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
  assert(not has('CALORIES') and not has('DISTANCE') and not has('ACTIVE TIME') and not has('STEPS'))
  local function filled()
    local count=0
    for _,obj in ipairs(objs) do
      if obj.y==184 and obj.h==10 and not obj.hidden and obj.bg_opa==255 then count=count+1 end
    end
    return count
  end
  for _,case in ipairs({{0,1,'ROOKIE'},{2999,3,'ROOKIE'},{3000,4,'WANDERER'},
                       {6000,7,'EXPLORER'},{9000,10,'SURVIVOR'},
                       {14000,15,'VETERAN'},{19000,20,'LEGEND'}}) do
    send('healthStepCount',case[1])
    assert(at(20,111,string.format('LVL %02d',case[2])) and has(case[3]))
    assert(not has(string.format('LVL %02d',case[2]+1)))
    assert(has(string.format('%d / 1000 XP',case[1]%1000)))
    assert(filled()==(case[1]==2999 and 16 or 0))
  end
  cb.healthStepCount(nil,2147483647)
  assert(at(20,111,'--') and at(20,152,'--') and at(20,197,'--'))
  assert(filled()==0)
  send('healthStepCount',0)
  assert(has('LVL 01') and has('0 / 1000 XP'))
  for _,key in ipairs({'healthStepCount','healthStepProgress','healthStepKiloMeter','healthExerciseDuration'}) do
    assert(active[key])
  end
  -- Keep the new visible controls below the existing header and inside the screen.
  for _,obj in ipairs(objs) do
    if not obj.hidden and (obj.text or (obj.parent==panel and not obj.src)) and obj.x and obj.y and obj.w and obj.y>=117 then
      assert(obj.x>=0 and obj.x+obj.w<=336)
      assert(obj.y+(obj.h or obj.text_font*1.35)<=480)
    end
  end
  send('healthStepCount',999999)
  assert(has('LVL 1000') and not has('LVL 1001'))
  checkAwake()
  before=writes
  send('healthSleepScore',77)
  assert(writes==before)
  tabs[4]()
  checkTypography(8)
  assert(has('9°C'))
  local function solar(rh,rm,sh,sm,scale)
    cb.weatherCurrentSunRiseHour(nil,rh*scale)
    cb.weatherCurrentSunRiseMinute(nil,rm*scale)
    cb.weatherCurrentSunSetHour(nil,sh*scale)
    cb.weatherCurrentSunSetMinute(nil,sm*scale)
  end
  solar(0,0,0,0,256)
  assert(at(146,367,'--:--') and at(146,417,'--:--'))
  solar(8,9,16,27,256)
  assert(at(146,367,'08:09') and at(146,417,'16:27'))
  solar(7,58,17,3,1)
  assert(at(146,367,'07:58') and at(146,417,'17:03'))
  solar(0,0,18,0,256)
  assert(at(146,367,'00:00') and at(146,417,'18:00'))
  solar(24,0,17,60,256)
  assert(at(146,367,'--:--') and at(146,417,'--:--'))
  send('weatherCurrentTemperature',-4)
  assert(has('-4°C'))
  tabs[5]()
  checkTypography(13)
  assert(has('85%'))
  assert(not cb.appAlarmHour and not cb.appAlarmMinute and not cb.systemStatusCharge)
  assert(has('PIP-BAND OS') and has(expectedVersion))
  assert(not has('NEXT ALARM') and not has('CHARGING'))
  send('systemStatusBluetooth',1)
  send('systemStatusDisturb',0)
  assert(has('ONLINE') and has('OFF'))
  send('systemStatusBluetooth',0)
  send('systemStatusDisturb',1)
  assert(has('OFFLINE') and has('ON'))
  send('systemStatusBattery',78)
  assert(has('78%'))
  local function checkLayer(expected)
    local fill=0
    for _,obj in ipairs(objs) do
      if obj.src=='crt.bin' then
        assert(obj.parent==panel and obj.clickable==false)
      elseif obj.src then assert(obj.parent==objs[3]) end
      if obj.text then assert(obj.parent.parent==panel) end
      if obj.y==249 and obj.h==13 and obj.bg_opa==255 and not obj.hidden then
        assert(obj.parent==panel)
        fill=fill+1
      end
    end
    assert(fill==expected)
  end
  checkLayer(16)
  send('systemStatusBattery',0)
  checkLayer(0)
  send('systemStatusBattery',100)
  checkLayer(21)
  tabs[2]()
  assert(has('77/100'))
  assert(active.healthSleepScore)
end
for n=1,5 do tabs[n](); checkZones(n==1); checkGuard(n~=1); assert(objs[1].clickable==(n~=1)); assert(panel.hidden==(n==1)); assert(objs[1].h==(n==1 and 82 or 480)) end
local function checkIcon(page,src,x,y,w,h)
  tabs[page]()
  for _,o in ipairs(objs) do
    if not o.hidden and o.src==src then
      assert(o.x==x and o.y==y and o.w==w and o.h==h)
      return
    end
  end
  error("missing icon: "..src)
end
for _,previous in ipairs({3,4}) do
  tabs[previous]()
  checkIcon(5,"coretop.bin",33,115,70,87)
  checkIcon(5,"corebase.bin",33,202,70,87)
  checkIcon(3,"p3_1.bin",233,119,76,96)
end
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
  checkZones(false)
  checkGuard(false)
  if mode=='full' then assert(not next(active)) end
  localClock="09:0"..n
  simulatedTime=simulatedTime+4
  tabs[1]() -- A delayed tap cannot change the remembered page.
  ScreenStateChangedCB('OFF','ON','test')
  assert(not panel.hidden and objs[1].h==480 and not objs[4].hidden)
  checkAwake()
  checkGuard(true)
  assert(has(localClock))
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
checkAwake()
print(mode,'OK',count,'objects after warmup and 100 additional taps')

-- Terminal controls are allocated lazily after the five standard tabs.
local function press(n)
  assert(tabs[10+n])
  tabs[10+n]()
end
local function nap()
  checkZones(false)
  checkGuard(false)
  ScreenStateChangedCB('ON','OFF','test')
  assert(panel.hidden and objs[1].h==82 and not objs[1].clickable)
  if mode=='full' then assert(not next(active)) end
  -- Repeated sleep callbacks and delayed touch events must be harmless.
  simulatedTime=simulatedTime+2
  ScreenStateChangedCB('OFF','OFF','test')
  simulatedTime=simulatedTime+2
  tabs[5](); press(1)
  ScreenStateChangedCB('OFF','ON','test')
  assert(not panel.hidden and objs[1].h==480 and objs[1].clickable)
  checkAwake()
  assert(objs[4].hidden)
end
local function enter()
  tabs[5](); tabs[5](); tabs[5]()
end
tabs[5](); tabs[5](); tabs[4](); tabs[5]()
assert(not objs[4].hidden)
tabs[1]()
enter()
assert(has('SECRET TERMINAL') and objs[4].hidden and has(expectedVersion))
checkTypography(16)
local centered=0
for _,o in ipairs(objs) do
  if o.text and not o.hidden and o.y>=75 then
    assert(o.text_align==2 and o.w==311 and (o.x==12 or o.x==13))
    centered=centered+1
  end
end
assert(centered==5*4)
nap(); assert(has('SECRET TERMINAL'))
press(3); assert(has('ACCESS RESTRICTED')); press(1)
press(1)
press(3); press(2); press(2)
nap(); assert(has('92.1 MHz') and has('TRANSMISSION 03 / 20'))
press(1)
for station=1,5 do
  for n=1,20 do
    checkTypography(16)
    assert(has(string.format('TRANSMISSION %02d / 20',n)))
    press(2)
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
