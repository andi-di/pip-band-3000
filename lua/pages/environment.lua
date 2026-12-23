pages[4]=function()
  local icon=image(25,120,"w4.bin")
  local big,desc=text(143,149,169,48),text(12,242,312,21,1)
  local range,rise,set=text(146,317,166,19),text(146,367,166,19),text(146,417,166,19)
  observe({"weather"},function()
    local c=val("weather",99)
    local i,name=4,"--"
    if c==0 then i,name=1,"CLEAR"
    elseif c==1 or c==2 then i,name=0,"CLOUDY"
    elseif c and c>=3 and c<=12 then i,name=2,"RAIN"
    elseif c and c>=13 and c<=17 then i,name=3,"SNOW"
    elseif c==18 or c==53 then name="HAZE" end
    icon("w"..i..".bin")
    desc(name)
  end)
  observe({"temp"},function() big(num(val("temp",65,-80),"°C")) end)
  observe({"hi","lo"},function() range(num(val("hi",65,-80),"°").." / "..num(val("lo",65,-80),"°")) end)
  observe({"rh","rm","sh","sm"},function()
    local sunrise,sunset=clock("rh","rm"),clock("sh","sm")
    if sunrise=="00:00" and sunset=="00:00" then
      sunrise,sunset="--:--","--:--"
    end
    rise(sunrise)
    set(sunset)
  end)
end
