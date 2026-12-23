local function dailyRank(level)
  if level>=20 then return "LEGEND" end
  if level>=15 then return "VETERAN" end
  if level>=10 then return "SURVIVOR" end
  if level>=7 then return "EXPLORER" end
  if level>=4 then return "WANDERER" end
  return "ROOKIE"
end

pages[3]=function()
  local level,rank=text(20,119,164,32,0),text(184,127,132,19)
  local bar=meter(20,168,296,12,25,true)
  local xp,nextLevel=text(20,189,180,17,0),text(200,189,116,17)
  observe({"steps"},function()
    local n=val("steps",999999)
    if n then
      n=math.floor(n)
      local l=1+n//theme.levelSteps
      local earned=n%theme.levelSteps
      level(string.format("LVL %02d",l))
      rank(dailyRank(l))
      xp(string.format("%d / %d XP",earned,theme.levelSteps))
      nextLevel(string.format("LVL %02d",l+1))
      bar(earned*100/theme.levelSteps)
    else
      level("--"); rank("--"); xp("--"); nextLevel("--"); bar(nil)
    end
  end)

  meter(20,224,296,1,1)(100)
  text(20,238,224,20,0)("DAILY QUESTS")
  local completed=text(246,238,70,20)
  local function quest(y,name)
    local mark=text(20,y,33,17,0)
    text(55,y,120,17,0)(name)
    local value=text(175,y,141,16)
    local progress=meter(20,y+28,296,9,14,true)
    return function(p,description)
      mark(p==nil and "--" or (p>=100 and "[X]" or "[ ]"))
      value(description)
      progress(p)
    end
  end
  local stepQuest=quest(282,"STEP GOAL")
  local activeQuest=quest(348,"STAY ACTIVE")
  local exploreQuest=quest(414,"EXPLORE")

  observe({"goal"},function()
    local p=val("goal",5000)
    local display=p and num(math.floor(p),"%") or "--"
    stepQuest(p,display)
  end)
  observe({"active"},function()
    local n=val("active",1440)
    activeQuest(n and n*100/30,n and num(math.floor(n),"/30 MIN") or "--")
  end)
  observe({"dist"},function()
    local d=val("dist",500)
    -- Floor the quest display to avoid showing the target before reaching it.
    exploreQuest(d and d*100/3,d and string.format("%.1f/3 KM",math.floor(d*10)/10) or "--")
  end)
  observe({"goal","active","dist"},function()
    local p,a,d=val("goal",5000),val("active",1440),val("dist",500)
    if p==nil or a==nil or d==nil then completed("--"); return end
    completed(string.format("%d/3",(p>=100 and 1 or 0)+(a>=30 and 1 or 0)+(d>=3 and 1 or 0)))
  end)
end
