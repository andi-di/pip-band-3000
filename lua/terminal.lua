local controls={}
local menu,radio,difficulty,game,archive,fontProbe
local station,message,secret=1,1,nil
local animation,epoch=nil,0
local finishBootOnWake=false
resetSecret=function() secret=nil; finishBootOnWake=false end
clearTerminal=function()
  epoch=epoch+1
  if animation then
    pcall(function() animation:stop() end)
    animation=nil
  end
  for _,slot in ipairs(controls) do
    slot.action=nil
    visible(slot,false)
  end
end
suspendTerminal=function()
  -- Cancel an interrupted boot instead of running an animation in sleep.
  -- All other pages keep their closures, including the current puzzle.
  finishBootOnWake=animation~=nil
  if finishBootOnWake then
    clearTerminal()
  else
    for _,slot in ipairs(controls) do visible(slot,false) end
  end
end
resumeTerminal=function()
  if finishBootOnWake then
    finishBootOnWake=false
    menu()
  else
    for _,slot in ipairs(controls) do visible(slot,slot.action~=nil) end
  end
end
local used
local function line(y,s,size)
  text(19,y,298,size or 18,0)(s)
end
local function begin(name)
  clearTerminal()
  resetUI()
  used=0
  line(21,name,21)
  meter(18,56,300,2,1)(100)
end
local function key(x,y,w,h,label,fn)
  used=used+1
  local slot=controls[used]
  if not slot then
    slot={obj=box(root,x,y,w,h,0),on=true}
    controls[used]=slot
    local function press()
      if not displaySleeping and slot.action and not safe("terminal",slot.action) then home() end
    end
    if slot.obj.onClicked then slot.obj:onClicked(press)
    else slot.obj:onevent(lv.EVENT.SHORT_CLICKED,press) end
    slot.obj:add_flag(flags.CLICKABLE)
  end
  slot.obj:set{x=x,y=y,w=w,h=h}
  slot.action=fn
  visible(slot,true)
  text(x,y+(h-24)//2,w,17,1)(label)
end
local function back(fn)
  key(12,407,312,62,"[ BACK ]",fn)
end
local function paragraph(y,s)
  local row=""
  for word in s:gmatch("%S+") do
    if #row+#word>23 then line(y,row,17); y=y+25; row="" end
    row=row=="" and word or row.." "..word
  end
  line(y,row,17)
end
menu=function()
  begin("PIP-BAND OS         4.4.0")
  line(75,"SECRET TERMINAL")
  key(12,112,312,82,"[01] WASTELAND RADIO",radio)
  key(12,200,312,82,"[02] TERMINAL HACKING",difficulty)
  key(12,288,312,75,secret and "[03] READ FILE" or "[03] CLASSIFIED",archive)
  key(12,407,312,62,"[ EXIT ]",function()
    leaveTerminal()
    switch(5)
  end)
  key(12,366,312,39,"[04] FONT TEST",fontProbe)
end
-- Temporary diagnostic: no new font assets, timers or subscriptions.
-- A returned handle may still name a firmware fallback; compare visually.
local probeFonts={}
fontProbe=function()
  begin("FIRMWARE FONT TEST")
  local candidates={
    {"MiSans Regular 16",function() return lv.Font("MiSans-Regular",16) end},
    {"MiSans Medium 16",function() return lv.Font("MiSans-Medium",16) end},
    {"MiSans Bold 16",function() return lv.Font("MiSans-Bold",16) end},
    {"unscii family 16",function() return lv.Font("unscii",16) end},
    {"unscii family 24",function() return lv.Font("unscii",24) end},
    {"UNSCII builtin 16",function() return lv.BUILTIN_FONT.UNSCII_16 end},
    {"UNSCII builtin 8",function() return lv.BUILTIN_FONT.UNSCII_8 end}
  }
  for i,candidate in ipairs(candidates) do
    local y=64+(i-1)*48
    line(y,candidate[1],14)
    local sample=text(19,y+18,298,16,0)
    local obj=labels[nl].obj
    if probeFonts[i]==nil then
      local ok,font=pcall(candidate[2])
      probeFonts[i]=ok and font and font~=0 and font or false
    end
    local font=probeFonts[i]
    if not font then
      sample("-- NOT AVAILABLE --")
    else
      local applied=pcall(function() obj:set{text_font=font} end)
      if applied then
        sample("AaZz 0123456789 []:°")
      else
        if fonts[16] then pcall(function() obj:set{text_font=fonts[16]} end) end
        sample("-- STYLE ERROR --")
      end
    end
  end
  back(menu)
end
radio=function()
  begin("WASTELAND RADIO")
  local s=stations[station]
  text(12,70,312,32,1)(s[1].." MHz")
  text(12,117,312,18,1)(s[2])
  meter(19,153,298,9,25)(station*20)
  line(177,string.format("TRANSMISSION %02d / 20",message),16)
  paragraph(205,s[message+2])
  local function tune(delta)
    station=(station-1+delta)%#stations+1
    message=1
    radio()
  end
  key(9,343,104,61,"[ PREV ]",function() tune(-1) end)
  key(116,343,104,61,"[ TUNE ]",function() message=message%20+1; radio() end)
  key(223,343,104,61,"[ NEXT ]",function() tune(1) end)
  back(menu)
end
local files={
  "PROJECT DAWN. The sun in Sector Six is a lamp. The man who changes the bulb is our last astronomer.",
  "VAULT RECORD 17. The bunker was built to protect the cheese. Residents were added for humidity.",
  "ORBITAL REPORT. The distress beacon is a doorbell. Something up there keeps pressing it.",
  "PROJECT ECHO. Every radio host is the same man. He has just requested his first day off."
}
archive=function()
  begin("CLASSIFIED")
  line(93,secret and "ACCESS GRANTED" or "ACCESS RESTRICTED")
  paragraph(151,secret or "Solve a terminal puzzle to unlock a file for this session.")
  back(menu)
end
difficulty=function()
  begin("TERMINAL HACKING")
  line(76,"Match letters in position.",17)
  line(103,"Mark mode crosses out words.",16)
  for i,d in ipairs(puzzles) do
    key(12,142+(i-1)*83,312,75,d[1].."  /  "..d[2].." TRIES",function() game(i) end)
  end
  back(menu)
end
game=function(i)
  local d=puzzles[i]
  local words,history,marked,excluded={},{},{},{}
  for w in d[math.random(3,#d)]:gmatch("%S+") do words[#words+1]=w end
  for j=#words,2,-1 do
    local k=math.random(j)
    words[j],words[k]=words[k],words[j]
  end
  local answer=words[math.random(#words)]
  local tries,mark=d[2],false
  local function draw()
    begin(d[1].."   /   "..tries.." TRIES")
    local function choose(w)
      if history[w] or excluded[w] then return end
      if mark then marked[w]=not marked[w]; draw(); return end
      if marked[w] then return end
      if w==answer then
        secret=files[math.random(#files)]
        archive()
        return
      end
      tries=tries-1
      history[w]=matches(w,answer)
      if tries==0 then
        begin("TERMINAL LOCKED")
        line(132,"CODE: "..answer)
        back(difficulty)
        return
      end
      if i==1 then
        for _,v in ipairs(words) do
          if matches(w,v)~=history[w] then excluded[v]=true end
        end
      end
      draw()
    end
    for j,w in ipairs(words) do
      local label=history[w] and w.." "..history[w].."/"..#w or ((marked[w] or excluded[w]) and "X "..w or w)
      key(8+161*((j-1)%2),65+54*((j-1)//2),159,52,label,function() choose(w) end)
    end
    key(12,341,312,62,mark and "[ MARK MODE ]" or "[ GUESS MODE ]",function() mark=not mark; draw() end)
    back(difficulty)
  end
  draw()
end
boot=function()
  begin("PIP-BAND INDUSTRIES")
  line(68,"PERSONAL COMPUTING SYSTEM",16)
  local cursor=text(19,109,298,17,0)
  local bar=meter(19,313,298,11,20)
  local id,last=epoch,-1
  local events={{5,148,"MEMORY CHECK....... OK"},{6,179,"RADIO MODULE....... OK"},
    {7,210,"SECURITY MODULE.... OK"},{9,250,"UNAUTHORIZED ACCESS"},
    {10,279,"BYPASSING SECURITY..."},{15,344,"SECURITY BYPASSED"},
    {15,375,"WARRANTY VOIDED"},{15,406,"ACCESS GRANTED_"}}
  local function frame(_,v)
    if id~=epoch then return end
    local tick=math.floor(v)
    if tick<=last then return end
    if tick>=18 then animation=nil; menu(); return end
    cursor("INITIALIZING SYSTEM"..(tick%2==0 and "_" or ""))
    for _,e in ipairs(events) do
      if last<e[1] and tick>=e[1] then line(e[2],e[3],17) end
    end
    if tick>=10 then bar((tick-9)*20) end
    last=tick
  end
  frame(nil,0)
  -- Ignore extra taps in the original tab strip after triple SYS entry.
  -- A deliberate tap in the content area can still skip the animation.
  key(0,theme.tabHeight,theme.width,theme.height-theme.tabHeight,"",menu)
  local ok=pcall(function()
    animation=panel:Anim{run=false,start_value=0,end_value=18,time=1800,
      repeat_count=1,path="linear",exec_cb=frame}
    animation:start()
  end)
  if not ok and id==epoch then menu() end
end
