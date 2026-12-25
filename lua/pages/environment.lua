local weatherNames={"CLEAR","PARTLY CLOUDY","CLOUDY","RAIN","THUNDERSTORM","SNOW","HAZE","CLEAR NIGHT","--"}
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
pages[4]=function()
  local big,desc=text(20,124,193,48,0),text(20,190,190,19,0)
  local portrait=image(212,118,"w8.bin",106,106)
  local _,badge=image(212,118,"w11.bin",106,106)
  local low,high=text(16,235,65,20,0),text(255,235,65,20)
  local range=meter(84,244,168,10,16,true)
  meter(20,276,296,1,1)(100)
  text(18,286,300,19,1)("SOLAR CYCLE")
  local marker,slot=image(156,343,"w9.bin",24,24)
  text(20,401,130,16,0)("SUNRISE")
  text(186,401,130,16)("SUNSET")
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
  observe({"rh","rm","sh","sm","hour","minute","weather"},function()
    local a,b=clock("rh","rm"),clock("sh","sm")
    if a=="00:00" and b=="00:00" then a,b="--:--","--:--" end
    rise(a); set(b)
    local start,stop,now=minutes(a),minutes(b),minutes(detailTime())
    local valid=start and stop and now and stop>start
    visible(slot,valid or false)
    local night=valid and (now<start or now>=stop)
    if valid then
      local x,y=156,343
      if not night then
        local angle=math.pi*(now-start)/(stop-start)
        x=math.floor(156.5-110*math.cos(angle))
        y=math.floor(372.5-54*math.sin(angle))
      end
      marker(night and "w10.bin" or "w9.bin")
      slot.obj:set{x=x,y=y}
    end
    local code=val("weather",99)
    actual=condition(code,night)
    caption=code==5 and "HAIL" or code==6 and "SLEET" or weatherNames[actual]
    render()
  end)
end
