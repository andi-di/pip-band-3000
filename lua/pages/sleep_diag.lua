-- Temporary device probe. Keep raw values in memory only.
local probes={
  {"sleep","SCORE"}, {"quality","QUALITY","healthSleepQuality"},
  {"duration","DURATION","healthSleepDuration"},
  {"target","TARGET","healthSleepTarget"},
  {"progress","GOAL %","healthSleepTargetProgress"},
  {"hrv","HRV","healthSleepHRV"}
}
local probeView
local function updateProbe(key,raw)
  local value=type(raw)=="number" and raw~=2147483647 and raw or "N/A"
  if probeRaw[key]==value then return end
  probeRaw[key]=value
  if probeView then probeView(key) end
end
sleepSample=function(raw) updateProbe("sleep",raw) end
local function closeProbes()
  probeView=nil
  for _,row in ipairs(probes) do
    if row.token and dm.pause and dm.resume and not row.paused then
      local ok,r=pcall(dm.pause,row.token)
      row.paused=ok and r~=false
    end
  end
end
local function startProbe(row)
  if not available then return "NO API" end
  if not row[3] then
    if not subscriptions.sleep then return "ERROR" end
    if subscriptions.sleep.paused then return "PAUSED" end
  elseif not row.bound then
    local ok,token=pcall(dm.subscribe,row[3],root,function(_,v) updateProbe(row[1],v) end)
    if not ok or token==false then return "ERROR" end
    row.bound,row.token=true,token
  elseif row.paused then
    local ok,r=pcall(dm.resume,row.token)
    row.paused=not ok or r==false
    if row.paused then return "PAUSED" end
  end
end
backgrounds[7]={}
pages[7]=function()
  for i,name in ipairs({"STAT","SPECIAL","DATA","ENV","SYS"}) do
    text(theme.tabs[i],28,theme.tabs[i+1]-theme.tabs[i],15,1)(name)
  end
  meter(16,54,304,1,1)(100)
  text(19,69,199,21,0)("SLEEP DIAG")
  text(16,116,100,16,0)("FIELD")
  text(118,116,90,16)("RAW")
  text(212,116,106,16)("/ 256")
  local writers={}
  for i,row in ipairs(probes) do
    local key,y=row[1],150+(i-1)*44
    text(16,y,110,17,0)(row[2])
    local raw,scaled=text(126,y,82,17),text(211,y,107,17)
    local status=startProbe(row)
    writers[key]=function()
      local v=status or probeRaw[key] or "WAIT"
      if type(v)=="number" then
        raw(string.format("%.7g",v))
        scaled(string.format("%.3f",v/256))
      else raw(v); scaled("--") end
    end
    writers[key]()
  end
  text(16,426,304,15,1)("SPECIAL  /  BACK")
  probeView=function(key) writers[key]() end
end
