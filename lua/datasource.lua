local keys={
 hour="timeHour",minute="timeMinute",steps="healthStepCount",goal="healthStepProgress",
 dist="healthStepKiloMeter",cal="healthCalorie",calpct="healthCalorieProgress",
 oxy="healthOxygenSpO2",stress="healthPressureIndex",sleep="healthSleepScore",
 active="healthExerciseDuration",actpct="healthExerciseProgress",
 temp="weatherCurrentTemperature",weather="weatherCurrentWeather",
 hi="weatherTodayTemperatureMax",lo="weatherTodayTemperatureMin",
 rh="weatherCurrentSunRiseHour",rm="weatherCurrentSunRiseMinute",
 sh="weatherCurrentSunSetHour",sm="weatherCurrentSunSetMinute",
 bt="systemStatusBluetooth",bat="systemStatusBattery",
 dnd="systemStatusDisturb"
}
local available,dm=safe("dataman",require,"dataman")
local values,subscriptions,watchers={},{},{}
local function val(k,max,min)
  local v=values[k]
  if v and v>=(min or 0) and v<=max then return v end
end
local function num(v,s)
  if not v then return "--" end
  return tostring(math.floor(v+0.5))..(s or "")
end
local function clock(h,m)
  local a,b=val(h,23),val(m,59)
  if a and b then return string.format("%02d:%02d",math.floor(a),math.floor(b)) end
  return "--:--"
end
-- Some firmware versions delay the first clock event after resume.
local function detailTime()
  local value=clock("hour","minute")
  if value~="--:--" or not os or type(os.date)~="function" then return value end
  local ok,s=pcall(os.date,"%H:%M")
  if ok and type(s)=="string" and s:match("^%d%d:%d%d$") and
     tonumber(s:sub(1,2))<24 and tonumber(s:sub(4,5))<60 then return s end
  return value
end
local function km(v)
  return v and string.format("%.2f km",v) or "--"
end
local function observe(list,fn)
  for _,key in ipairs(list) do
    assert(keys[key],key)
    watchers[key]=watchers[key] or {}
    table.insert(watchers[key],fn)
  end
  fn()
end
-- Only these discrete clock components may arrive as plain integers.
local timeLimit={rh=23,rm=59,sh=23,sm=59,hour=23,minute=59}
local probeRaw,sleepSample={},nil
local function receive(key,raw)
  if key=="sleep" and sleepSample then sleepSample(raw) end
  local v
  if type(raw)=="number" and raw~=2147483647 then
    v=raw/256
    local limit=timeLimit[key]
    if limit then
      if raw>=0 and raw<=limit then v=raw end
      if v%1~=0 or v<0 or v>limit then v=nil end
    end
  end
  if values[key]==v then return end
  values[key]=v
  if watchers[key] then
    for _,refresh in ipairs(watchers[key]) do safe(key,refresh) end
  end
end
local retryPending=false
local function subscribe(key)
  local ok,token=safe("subscribe "..key,dm.subscribe,keys[key],root,
    function(_,v) receive(key,v) end)
  -- Some firmware registers callbacks without returning a token.
  if ok and token~=false then subscriptions[key]={token=token}
  else retryPending=true end
end
-- Subscribe once per session. Only visible pages install rendering callbacks.
local function syncSource(key,awake)
  local sub=subscriptions[key]
  if not sub then
    if awake then subscribe(key) end
    return
  end
  if sub.token==nil or sub.token==false or not dm.pause or not dm.resume then return end
  if awake and sub.paused then
    local ok,r=safe("resume "..key,dm.resume,sub.token)
    sub.paused=not ok or r==false
    if sub.paused then retryPending=true end
  elseif not awake and not sub.paused then
    local ok,r=safe("pause "..key,dm.pause,sub.token)
    sub.paused=ok and r~=false
  end
end
local function syncSources(awake)
  if not available then return end
  if awake then retryPending=false end
  -- Level, rank and XP all depend on the first step count.
  syncSource("steps",awake)
  for key in pairs(keys) do
    if key~="steps" then syncSource(key,awake) end
  end
end
