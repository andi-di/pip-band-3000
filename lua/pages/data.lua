local rankNames={"ROOKIE","WANDERER","EXPLORER","SURVIVOR","VETERAN","LEGEND"}
local function dailyRank(level)
  for i,threshold in ipairs({4,7,10,15,20}) do
    if level<threshold then return i end
  end
  return #rankNames
end

-- One reusable hit area. Never retain a writer to a recycled image slot.
local rankHoldMs=1500
local rankTouch,advanceRank,hold
local function cancelHold()
  local pending=hold
  hold=nil
  if pending and pending.timer then pending.timer:delete() end
end
local function leaveRanks()
  advanceRank=nil
  cancelHold()
  if rankTouch then rankTouch:add_flag(flags.HIDDEN) end
end
local function finishHold(pending)
  if not pending or pending~=hold then return end
  cancelHold()
  if current==3 and not displaySleeping and advanceRank then advanceRank() end
end
local function startHold()
  if current~=3 or displaySleeping or not advanceRank or hold then return end
  local pending={}
  hold=pending
  local ok,timer=pcall(function()
    return lv.Timer{period=rankHoldMs,cb=function() finishHold(pending) end}
  end)
  if ok and timer then pending.timer=timer
  elseif os and os.time then pending.start=os.time() end
end
local function checkHold()
  if hold and hold.start and (os.time()-hold.start)*1000>=rankHoldMs then finishHold(hold) end
end
local function bindRanks(nextRank)
  if not rankTouch then
    rankTouch=box(panel,0,theme.tabHeight,theme.width,229-theme.tabHeight,0)
    local e=lv.EVENT
    if not (rankTouch.onevent and e.PRESSED and e.RELEASED and e.PRESS_LOST) then return end
    rankTouch:onevent(e.PRESSED,startHold)
    rankTouch:onevent(e.PRESS_LOST,cancelHold)
    rankTouch:onevent(e.RELEASED,function() checkHold(); cancelHold() end)
    if e.PRESSING then rankTouch:onevent(e.PRESSING,checkHold) end
    rankTouch:add_flag(flags.CLICKABLE)
  end
  advanceRank=nextRank
  rankTouch:clear_flag(flags.HIDDEN)
end
pages[3]=function()
  local level,rank=text(20,111,196,34,0),text(20,152,196,18,0)
  local bar=meter(20,184,191,10,16,true)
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
  bindRanks(function()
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

  meter(20,229,296,1,1)(100)
  text(20,238,224,20,0)("DAILY QUESTS")
  local completed=text(246,238,70,20)
  local function quest(y,name)
    local mark=text(20,y,33,17,0)
    text(55,y,120,17,0)(name)
    local value=text(175,y,141,17)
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
