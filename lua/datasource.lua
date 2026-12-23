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
local function receive(key,raw)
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
local function subscribe(key)
  local ok,token=safe("subscribe "..key,dm.subscribe,keys[key],root,
    function(_,v) receive(key,v) end)
  if ok then subscriptions[key]={token=token} end
end
local function syncSources()
  if not available then return end
  for key,sub in pairs(subscriptions) do
    if sub.token~=nil and sub.token~=false and dm.pause and dm.resume then
      if not watchers[key] and not sub.paused then
        local ok,r=safe("pause "..key,dm.pause,sub.token)
        sub.paused=ok and r~=false
      elseif watchers[key] and sub.paused then
        local ok,r=safe("resume "..key,dm.resume,sub.token)
        sub.paused=not ok or r==false
      end
    end
  end
  for key in pairs(watchers) do
    if not subscriptions[key] then subscribe(key) end
  end
end
