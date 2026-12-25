local weatherNames={"CLEAR SKIES","SCATTERED CLOUDS","OVERCAST","ACID RAIN","RADSTORM","NUCLEAR WINTER","TOXIC FOG","QUIET NIGHT","SIGNAL LOST"}
local function condition(c,night)
  if not c or c%1~=0 then return 9 end
  if c==0 then return night and 8 or 1 end
  if c<=2 then return math.floor(c)+1 end
  if c==4 then return 5 end
  if c==6 then return 6 end
  if c<=12 or c==19 or c==20 then return 4 end
  if c<=17 then return 6 end
  if c==18 or c==53 then return 7 end
  return 9
end
local function minutes(s)
  if s~="--:--" then return tonumber(s:sub(1,2))*60+tonumber(s:sub(4)) end
end
local function solarMinutes(key)
  local hours=val(key,24)
  if hours then
    local total=math.floor(hours*60+0.5)
    if total<1440 then return total end
  end
end
local function solarText(total)
  if not total then return "--:--" end
  return string.format("%02d:%02d",total//60,total%60)
end
pages[4]=function()
  local big,desc=text(20,124,193,48,0),text(20,190,190,16,0)
  local portrait=image(212,118,"w8.bin",106,106)
  local _,badge=image(212,118,"w11.bin",106,106)
  local low,high=text(16,235,65,20,0),text(255,235,65,20)
  local range=meter(84,244,168,10,16,true)
  meter(20,276,296,1,1)(100)
  text(18,286,300,19,1)("SOLAR TRACKING")
  local _,sun=image(156,307,"w9.bin",24,24)
  local _,moon=image(100,330,"w10.bin",160,50)
  text(20,401,130,16,0)("DAWN")
  text(186,401,130,16)("DUSK")
  local rise,set=text(20,423,130,24,0),text(186,423,130,24)
  local actual,preview,caption
  local function render()
    if preview==actual then preview=nil end
    visible(badge,preview~=nil)
    local shown=preview or actual
    portrait("w"..(shown-1)..".bin")
    desc(caption)
  end
  bindPreview(function()
    preview=(preview or actual)%#weatherNames+1
    render()
  end)
  observe({"temp","hi","lo"},function()
    local t,l,h=val("temp",65,-80),val("lo",65,-80),val("hi",65,-80)
    big(num(t,"°C"))
    low(num(l,"°")); high(num(h,"°"))
    range(t and l and h and h>l and 100*(t-l)/(h-l) or nil)
  end)
  observe({"sunrise","sunset","hour","minute","weather"},function()
    local start,stop=solarMinutes("sunrise"),solarMinutes("sunset")
    if start==0 and stop==0 then start,stop=nil,nil end
    rise(solarText(start)); set(solarText(stop))
    local now=minutes(detailTime())
    local valid=start and stop and now and stop>start
    local night=valid and (now<start or now>=stop)
    visible(moon,night or false)
    visible(sun,valid and not night or false)
    if valid and not night then
      -- Match the panel ellipse centered at (168,372), minus the 12 px sun radius.
      local angle=math.pi*(now-start)/(stop-start)
      local x=math.floor(156.5-135*math.cos(angle))
      local y=math.floor(360.5-53*math.sin(angle))
      sun.obj:set{x=x,y=y}
    end
    local code=val("weather",99)
    actual=condition(code,night)
    caption=code==5 and "HAIL" or code==6 and "SLEET" or weatherNames[actual]
    render()
  end)
end
