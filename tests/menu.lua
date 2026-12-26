-- Firmware mocks shared across the full navigation session.
local tabs,cb,active,objs={},{},{},{}
local writes=0
local simulatedTime=1000
local localClock="09:07"
os.date=function(format) assert(format=="%H:%M"); return localClock end
os.time=function() return simulatedTime end
local timer
local function new(parent,o)
  o.parent=parent
  function o:clear_flag(f) if f==1 then self.hidden=false elseif f==2 then self.clickable=false end end
  function o:add_flag(f) if f==1 then self.hidden=true elseif f==2 then self.clickable=true end end
  if mode~="basic" then
    function o:onClicked(fn) tabs[#tabs+1]=fn; self.tap=fn end
  end
  if mode~="unavailable" then
    function o:onevent(event,fn)
      if event==5 then tabs[#tabs+1]=fn; self.tap=fn; return end
      self.events=self.events or {}
      self.events[event]=fn
    end
  end
  function o:set(t)
    writes=writes+1
    for k,v in pairs(t) do self[k]=v end
  end
  table.insert(objs,o)
  return o
end
package.loaded.lvgl={Object=new,FLAG={HIDDEN=1,CLICKABLE=2,SCROLLABLE=3,EVENT_BUBBLE=4},EVENT={SHORT_CLICKED=5,PRESSED=6,RELEASED=7,PRESS_LOST=8,PRESSING=9},Image=new,Label=new,Font=function(_,s)return s end}
if mode=="full" then
  package.loaded.lvgl.Timer=function(t)
    timer=t
    function t:delete() self.deleted=true end
    return t
  end
end
local dm={}
local rejectOnce=mode=="full" and "weatherCurrentSunRiseHour"
local failResume
function dm.subscribe(k,o,f)
  assert(not cb[k],'duplicate key '..k)
  if not next(cb) then assert(k=='healthStepCount') end
  if k==rejectOnce then rejectOnce=nil; return false end
  cb[k]=f;active[k]=true
  return k
end
if mode=='full' then
  function dm.pause(k) active[k]=nil end
  function dm.resume(k)
    if k==failResume then failResume=nil; return false end
    assert(not active[k])
    active[k]=true
  end
end
if mode~='unavailable' then package.loaded.dataman=dm
else package.preload.dataman=function() error('mock unavailable') end end
local function has(s)
  for _,o in ipairs(objs) do if not o.hidden and o.text==s then return true end end
end
local function send(k,v) cb[k](nil,v*256) end
assert(loadfile('build/out.lua'))()
assert(#tabs==5)
local function checkAwake()
  if mode=='unavailable' then assert(not next(cb)); return end
  local count=0
  for k in pairs(cb) do assert(active[k],k); count=count+1 end
  assert(count==23,count)
end
if mode=="full" then
  assert(not cb.weatherCurrentSunRiseHour)
  tabs[1]()
  assert(cb.weatherCurrentSunRiseHour)
end
checkAwake()
if mode~='unavailable' then
  local before=writes
  send('healthStepCount',3480)
  send('healthSleepDuration',6)
  send('weatherCurrentTemperature',9)
  send('systemStatusBattery',85)
  assert(writes==before)
end
-- Tab layout, typography and SPEC readings.
local right=0
for i=1,5 do
  local target=objs[3+i]
  assert(target.x==right and target.y==0 and target.h==107)
  assert(target.w==(i==3 and 68 or 67))
  right=right+target.w
end
assert(right==336)
local panel=objs[2]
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
assert(panel.hidden and objs[1].h==107)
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
  assert(segments==(row==3 and 8 or 10) and labels==2)
end
if mode~='unavailable' then assert(has('75 / 100 (8h)')) end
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
  local function segments(y)
    local n=0
    for _,o in ipairs(objs) do
      if o.y==y and not o.hidden and o.bg_opa==255 and (o.h==9 or o.h==10) then n=n+1 end
    end
    return n
  end
  for _,case in ipairs({{"healthCalorieProgress",124,100},{"healthStepKiloMeter",222,8},
                        {"healthExerciseProgress",369,100},{"healthStepProgress",418,100}}) do
    local key,y,target=table.unpack(case)
    send(key,target-1/256)
    assert(segments(y)==9)
    send(key,target)
    assert(segments(y)==10)
    cb[key](nil,2147483647)
    assert(segments(y)==0)
  end
  send("healthStepKiloMeter",4)
  assert(segments(222)==5)
  cb.healthStepKiloMeter(nil,2147483647)
  send("healthOxygenSpO2",98)
  assert(segments(173)==10)
  for _,case in ipairs({{1,10},{20,10},{21,9},{60,5},{100,0}}) do
    send("healthPressureIndex",case[1])
    assert(segments(320)==case[2] and has(case[1].."/100"))
  end
  cb.healthPressureIndex(nil,2147483647)
  assert(segments(320)==0)
  send('healthSleepDuration',7)
  assert(has('88 / 100 (8h)'))
  local before=writes
  send('healthSleepDuration',7)
  assert(writes==before)
  send('healthSleepDuration',8)
  assert(writes>before and has('100 / 100 (8h)'))
  assert(not cb.healthSleepScore and not cb.healthSleepQuality)
  for i,expected in ipairs({0,13,25,38,50,63,75,88,100,100,100}) do
    send('healthSleepDuration',i-1)
    assert(has(expected..' / 100 (8h)'))
    local filled=0
    for _,obj in ipairs(objs) do
      if obj.y==271 and obj.h==10 and not obj.hidden then filled=filled+1 end
    end
    assert(filled==math.min(i-1,8))
  end
  cb.healthSleepDuration(nil,2147483647)
  assert(not has('100 / 100 (8h)'))
  -- DATA quests, ranks and preview cancellation.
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
    assert(at(20,238,count=="3/3" and "QUEST COMPLETE" or "DAILY QUESTS"))
    assert(at(246,238,count))
    assert(at(20,282,step) and at(20,348,exercise) and at(20,414,explore))
  end
  assert(has('DAILY QUESTS'))
  checkQuests('--','--','--','--')
  send('healthStepProgress',99.5)
  send('healthExerciseDuration',29.5)
  send('healthStepKiloMeter',2.99)
  checkQuests('0/3','[ ]','[ ]','[ ]')
  assert(segments(310)==13 and segments(376)==13 and segments(442)==13)
  assert(has('99%') and has('29/30 MIN') and has('2.9/3 KM'))
  send('healthStepProgress',100)
  send('healthExerciseDuration',30)
  send('healthStepKiloMeter',3)
  checkQuests('3/3','[X]','[X]','[X]')
  assert(segments(310)==14 and segments(376)==14 and segments(442)==14)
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
    assert(filled()==(case[1]==2999 and 15 or 0))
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
  local touch,lock
  for _,o in ipairs(objs) do
    if o.events then touch=o end
    if o.src=="locked.bin" then lock=o end
  end
  assert(touch.clickable and not touch.hidden and lock.hidden)
  -- Full width between the tab strip and the quest divider.
  assert(touch.x==0 and touch.w==336 and touch.y==107 and touch.y+touch.h==229)
  local e=touch.events
  e[6](); e[7]()
  if timer then assert(timer.deleted); timer.cb() end
  assert(has("ROOKIE"))
  for _,name in ipairs({"WANDERER","EXPLORER","SURVIVOR","VETERAN","LEGEND","ROOKIE"}) do
    e[6]()
    if mode=="full" then
      assert(timer.period==1000 and not timer.deleted)
      timer.cb(); assert(timer.deleted)
    else
      simulatedTime=simulatedTime+1
      e[9]()
    end
    e[9](); e[7]()
    assert(has(name) and has("LVL 01") and has("0 / 1000 XP"))
    assert(lock.hidden==(name=="ROOKIE"))
  end
  e[6](); e[8]()
  local stale=timer
  if stale then assert(stale.deleted) end
  e[6]()
  if stale then
    stale.cb()
    assert(has("ROOKIE") and not timer.deleted)
  end
  if timer then timer.cb() else simulatedTime=simulatedTime+2 end
  e[7]()
  assert(has("WANDERER"))
  send("healthStepCount",100)
  assert(has("WANDERER") and has("100 / 1000 XP"))
  e[6](); tabs[2](); assert(touch.hidden)
  tabs[3]()
  if timer then timer.cb() end
  assert(has("ROOKIE") and lock.hidden)
  e[6]()
  ScreenStateChangedCB("ON","OFF","test")
  assert(touch.hidden)
  if timer then assert(timer.deleted); timer.cb() end
  ScreenStateChangedCB("OFF","ON","test")
  e[7]()
  assert(has("ROOKIE") and not touch.hidden and lock.hidden)
  send('healthStepCount',999999)
  assert(has('LVL 1000') and not has('LVL 1001'))
  checkAwake()
  before=writes
  send('healthSleepDuration',5)
  assert(writes==before)
  -- ENV subscription recovery, solar tracking and portraits.
  tabs[4]()
  checkTypography(13)
  if mode=="full" then
    ScreenStateChangedCB("ON","OFF","test")
    failResume="weatherCurrentSunSetMinute"
    ScreenStateChangedCB("OFF","ON","test")
    assert(not active.weatherCurrentSunSetMinute)
    tabs[4]()
    checkAwake()
    assert(at(20,423,"--:--") and at(186,423,"--:--"))
  end
  assert(has('9°C'))
  local function solar(rh,rm,sh,sm,scale)
    cb.weatherCurrentSunRiseHour(nil,rh*scale)
    cb.weatherCurrentSunRiseMinute(nil,rm*scale)
    cb.weatherCurrentSunSetHour(nil,sh*scale)
    cb.weatherCurrentSunSetMinute(nil,sm*scale)
  end
  solar(0,0,0,0,256)
  assert(at(20,423,'--:--') and at(186,423,'--:--'))
  solar(8,9,16,27,256)
  assert(at(20,423,'08:09') and at(186,423,'16:27'))
  solar(7,58,17,3,1)
  assert(at(20,423,'07:58') and at(186,423,'17:03'))
  solar(0,0,18,0,256)
  assert(at(20,423,'00:00') and at(186,423,'18:00'))
  local function art(name)
    for _,obj in ipairs(objs) do
      if not obj.hidden and obj.src==name then return obj end
    end
  end
  send("timeHour",9); send("timeMinute",0)
  assert(art("w9.bin").x==156)
  assert(art("w9.bin").y==307 and not art("w10.bin"))
  assert(has("SOLAR TRACKING") and has("DAWN") and has("DUSK"))
  for _,case in ipairs({{1,1},{2,2},{3,3},{4,4},{5,3},{6,5},{17,5},{18,6},{53,6},{99,8},{0,0}}) do
    send("weatherCurrentWeather",case[1])
    assert(art("w"..case[2]..".bin"))
  end
  for _,case in ipairs({{0,"CLEAR SKIES"},{4,"RADSTORM"},{5,"HAIL"},{6,"SLEET"},{13,"NUCLEAR WINTER"},{18,"TOXIC FOG"},{99,"SIGNAL LOST"},{0,"CLEAR SKIES"}}) do
    send("weatherCurrentWeather",case[1])
    assert(has(case[2]))
  end
  send("timeHour",18)
  assert(has("QUIET NIGHT") and art("w7.bin") and art("w10.bin"))
  assert(not art("w11.bin"))
  assert(touch.clickable and not touch.hidden and touch.y==107 and touch.h==122)
  for i=8,16 do
    e[6]()
    if mode=="full" then assert(timer.period==1000); timer.cb() else simulatedTime=simulatedTime+1 end
    e[7]()
    assert(art("w"..(i%9)..".bin") and has("QUIET NIGHT") and has("9°C"))
    assert((art("w11.bin")~=nil)==(i~=16))
  end
  send("weatherCurrentWeather",1)
  e[6]()
  if mode=="full" then timer.cb() else simulatedTime=simulatedTime+1 end
  e[7]()
  assert(art("w11.bin") and art("w2.bin") and has("SCATTERED CLOUDS"))
  send("weatherCurrentWeather",2)
  assert(not art("w11.bin") and art("w2.bin") and has("OVERCAST"))
  send("weatherCurrentWeather",3)
  assert(not art("w11.bin") and art("w3.bin") and has("ACID RAIN"))
  cb.timeHour(nil,2147483647); cb.timeMinute(nil,2147483647)
  solar(24,0,17,60,256)
  assert(not art("w9.bin") and not art("w10.bin"))
  assert(at(20,423,'--:--') and at(186,423,'--:--'))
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
  assert(has('63 / 100 (8h)'))
  assert(active.healthSleepDuration)
end
local function visitAllTabs()
  for n=1,5 do
    tabs[n]()
    assert(objs[1].clickable==(n~=1) and panel.hidden==(n==1))
    assert(objs[1].h==(n==1 and 107 or 480))
  end
end
visitAllTabs()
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
  checkIcon(3,mode=="unavailable" and "rank1.bin" or "rank6.bin",233,119,76,96)
end
local count=#objs
for i=1,20 do
  visitAllTabs()
end
assert(#objs==count)
-- Model the direct native anchors separately from their same-size children.
local anchors,icons={},{}
local function icon(x,y)
  local o={hidden=false}
  function o:get_coords() return {x1=x,y1=y,x2=x+72,y2=y+72} end
  function o:add_flag(f) assert(f==1); self.hidden=true end
  function o:clear_flag(f) assert(f==1); self.hidden=false end
  return o
end
for n=1,19 do anchors[n]=icon(0,0) end
for i,pos in ipairs({{11,155},{253,155},{11,279},{253,279}}) do
  icons[i]=icon(pos[1],pos[2])
  anchors[19+i]=icons[i]
end
local layer={}
function layer:get_child_cnt() return #anchors end
function layer:get_child(i) return anchors[i+1] end
local host={get_parent=function() return layer end}
local container={get_parent=function() return host end}
if mode~="unavailable" then
  objs[1].get_parent=function() return container end
end
local function checkIcons(hidden)
  for _,o in ipairs(icons) do assert(o.hidden==(hidden and mode~="unavailable")) end
  assert(not anchors[1].hidden)
end
tabs[1]()
checkIcons(false)
if mode~="unavailable" then
  anchors[1]=icon(11,155)
  tabs[2](); assert(not icons[1].hidden and not anchors[1].hidden and icons[2].hidden)
  tabs[1](); anchors[1]=icon(0,0)
  anchors[2],anchors[22]=anchors[22],anchors[2]
end
-- Short sleep restores every regular tab, long sleep returns to STAT.
for n=2,5 do
  tabs[n](); checkIcons(true)
  ScreenStateChangedCB('ON','OFF','test')
  assert(panel.hidden and objs[1].h==107 and objs[4].hidden)
  if mode=='full' then assert(not next(active)) end
  localClock="09:0"..n
  simulatedTime=simulatedTime+4
  tabs[1]() -- A delayed tap cannot change the remembered page.
  ScreenStateChangedCB('OFF','ON','test'); checkIcons(true)
  assert(not panel.hidden and objs[1].h==480 and not objs[4].hidden)
  checkAwake()
  assert(has(localClock))
  if mode~='unavailable' then
    local expected=({'healthSleepDuration','healthStepCount','weatherCurrentTemperature','systemStatusBattery'})[n-1]
    assert(active[expected])
  end
  ScreenStateChangedCB('ON','OFF','test')
  simulatedTime=simulatedTime+3
  ScreenStateChangedCB('OFF','AOD','test')
  simulatedTime=simulatedTime+2
  ScreenStateChangedCB('AOD','ON','test'); checkIcons(false)
  assert(panel.hidden and not objs[4].hidden and objs[1].h==107)
end
ScreenStateChangedCB('ON','OFF','test'); checkIcons(true)
simulatedTime=simulatedTime+5
ScreenStateChangedCB('OFF','ON','test')
assert(panel.hidden and objs[1].h==107)
checkAwake()
print(mode,'OK',count,'objects after warmup and 100 additional taps')

-- Terminal controls are allocated lazily after the five standard tabs.
local function press(n)
  assert(tabs[5+n])
  tabs[5+n]()
end
local function nap()
  ScreenStateChangedCB('ON','OFF','test')
  assert(panel.hidden and objs[1].h==107 and not objs[1].clickable)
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
  tabs[5](); tabs[5](); tabs[5](); checkIcons(true)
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
local function contains(o,x,y)
  return o.x<=x and x<o.x+o.w and o.y<=y and y<o.y+o.h
end
local function tapAt(x,y)
  for i=#objs,1,-1 do
    local o=objs[i]
    if o.tap and o.clickable and not o.hidden and contains(o,x,y) then
      o.tap()
      return o
    end
  end
end
-- Check both edges of every tab without triggering the triple SYS shortcut.
for i,edges in ipairs({{0,66},{67,133},{134,201},{202,268},{269,335}}) do
  for _,x in ipairs(edges) do
    assert(tapAt(x,106)==objs[3+i])
    assert(not tapAt(x,107))
    checkIcons(i~=1)
  end
  if (i==3 or i==4) and mode~="unavailable" then
    local target
    for _,o in ipairs(objs) do
      if o.events and o.clickable and not o.hidden then
        assert(not target)
        target=o
      end
    end
    for _,x in ipairs({0,335}) do
      assert(not contains(target,x,106) and contains(target,x,107))
      assert(contains(target,x,228) and not contains(target,x,229))
    end
  end
end
tapAt(34,106)
for _,x in ipairs({11,83,253,325}) do
  assert(not tapAt(x,155))
end
checkIcons(false)
for i=1,3 do tapAt(300,106) end
-- Extra SYS taps at the same coordinates cannot hit the boot skip control.
tapAt(300,41); tapAt(300,81); tapAt(300,106); tabs[5]()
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
tapAt(168,107)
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
