local function dailyRank(level)
  if level>=20 then return "LEGEND" end
  if level>=15 then return "VETERAN" end
  if level>=10 then return "SURVIVOR" end
  if level>=7 then return "EXPLORER" end
  if level>=4 then return "WANDERER" end
  return "ROOKIE"
end

pages[3]=function()
  text(20,121,166,15,0)("STEPS")
  local big=text(20,141,180,38,0)
  local level,rank=text(202,121,114,20),text(188,152,128,15)
  local bar=meter(20,184,296,13,25)
  local goal,xp=text(20,204,138,15,0),text(166,204,150,15)
  observe({"steps"},function()
    local n=val("steps",999999)
    if n then
      n=math.floor(n)
      local l=1+n//theme.levelSteps
      big(num(n))
      level(string.format("LVL %02d",l))
      rank(dailyRank(l))
      xp(num(n," XP"))
    else
      big("--"); level("--"); rank("--"); xp("--")
    end
  end)

  meter(20,224,296,1,1)(100)
  text(20,232,224,20,0)("DAILY QUESTS")
  local completed=text(246,232,70,15)
  local function quest(y,name)
    local mark=text(20,y+3,33,15,0)
    text(55,y+3,146,15,0)(name)
    local value=text(202,y+3,114,15)
    local progress=meter(55,y+22,261,5,14)
    return function(p,description)
      mark(p==nil and "--" or (p>=100 and "[X]" or "[ ]"))
      value(description)
      progress(p)
    end
  end
  local stepQuest=quest(254,"STEP GOAL")
  local activeQuest=quest(296,"STAY ACTIVE")
  local exploreQuest=quest(338,"EXPLORE")
  local function metric(y,name)
    text(20,y+3,150,15,0)(name)
    return text(170,y+3,146,15)
  end
  meter(20,377,296,1,1)(100)
  local dist=metric(386,"DISTANCE")
  local cal=metric(414,"CALORIES")
  local active=metric(442,"ACTIVE TIME")

  observe({"goal"},function()
    local p=val("goal",5000)
    local display=p and num(math.floor(p),"%") or "--"
    bar(p)
    goal(p and "GOAL "..display or "--")
    stepQuest(p,display)
  end)
  observe({"active"},function()
    local n=val("active",1440)
    active(num(n," min"))
    activeQuest(n and n*100/30,n and num(math.floor(n),"/30 MIN") or "--")
  end)
  observe({"dist"},function()
    local d=val("dist",500)
    dist(km(d))
    -- Floor the quest display to avoid showing the target before reaching it.
    exploreQuest(d and d*100/3,d and string.format("%.1f/3 KM",math.floor(d*10)/10) or "--")
  end)
  observe({"cal"},function() cal(num(val("cal",30000)," kcal")) end)
  observe({"goal","active","dist"},function()
    local p,a,d=val("goal",5000),val("active",1440),val("dist",500)
    if p==nil or a==nil or d==nil then completed("--"); return end
    completed(string.format("%d/3",(p>=100 and 1 or 0)+(a>=30 and 1 or 0)+(d>=3 and 1 or 0)))
  end)
end
