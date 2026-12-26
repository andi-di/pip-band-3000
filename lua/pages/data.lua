local rankNames={"ROOKIE","WANDERER","EXPLORER","SURVIVOR","VETERAN","LEGEND"}
local rankThresholds={4,7,10,15,20}
local activeMinutes <const> = 30
local exploreKm <const> = 3
local activeSuffix="/"..activeMinutes.." MIN"
local function dailyRank(level)
  for i,threshold in ipairs(rankThresholds) do
    if level<threshold then return i end
  end
  return #rankNames
end

pages[3]=function()
  local level,rank=text(20,111,196,34,0),text(20,152,196,18,0)
  local bar=meter(20,184,191,10,16,true,true)
  local xp=text(20,197,191,16,0)
  local portrait=image(233,119,"rank1.bin",76,96)
  local _,lock=image(233,119,"locked.bin",76,96)
  local actual,preview
  local function render()
    local shown=preview or actual
    rank(rankNames[shown] or "--")
    portrait("rank"..(shown or 1)..".bin")
    visible(lock,shown~=nil and shown>actual)
  end
  bindPreview(function()
    if not actual then return end
    preview=(preview or actual)%#rankNames+1
    if preview==actual then preview=nil end
    render()
  end)
  observe({"steps"},function()
    local n=val("steps",999999)
    if n then
      n=math.floor(n)
      local l=1+n//theme.levelSteps
      local earned=n%theme.levelSteps
      level(string.format("LVL %02d",l))
      actual=dailyRank(l)
      xp(string.format("%d / %d XP",earned,theme.levelSteps))
      bar(earned*100/theme.levelSteps)
    else
      actual,preview=nil,nil
      level("--"); xp("--"); bar(nil)
    end
    render()
  end)

  meter(RULE_DATA)(100)
  local heading=text(20,238,224,20,0)
  local completed=text(246,238,70,20)
  local function quest(y,name)
    local mark=text(20,y,33,17,0)
    text(55,y,120,17,0)(name)
    local value=text(175,y,141,17)
    local progress=meter(20,y+28,296,9,14,true,true)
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
    activeQuest(n and n*100/activeMinutes,n and num(math.floor(n),activeSuffix) or "--")
  end)
  observe({"dist"},function()
    local d=val("dist",500)
    -- Floor the quest display to avoid showing the target before reaching it.
    exploreQuest(d and d*100/exploreKm,d and string.format("%.1f/%d KM",math.floor(d*10)/10,exploreKm) or "--")
  end)
  observe({"goal","active","dist"},function()
    local p,a,d=val("goal",5000),val("active",1440),val("dist",500)
    if p==nil or a==nil or d==nil then
      heading("DAILY QUESTS")
      completed("--")
      return
    end
    local count=(p>=100 and 1 or 0)+(a>=activeMinutes and 1 or 0)+(d>=exploreKm and 1 or 0)
    heading(count==3 and "QUEST COMPLETE" or "DAILY QUESTS")
    completed(string.format("%d/3",count))
  end)
end
