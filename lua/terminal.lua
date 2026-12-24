local controls={}
local menu,radio,difficulty,game,archive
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
local center,right=2,3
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
  text(x,y+(h-21)//2,w,17,center)(label)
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
-- Read public names only. Do not load modules, invoke exports or display values.
local function runtimeInfo()
  local groups={{"HINTS"},{"MODULES"},{"API"}}
  local function collect()
    local seen={}
    local function add(index,name)
      local rows=groups[index]
      local id=index..":"..name
      if seen[id] then return end
      if #rows>=161 then rows[161]="[ LIMIT REACHED ]"; return end
      seen[id]=true
      rows[#rows+1]=name
    end
    local function inspect(name,mod)
      local function record(label,kind)
        local lower=string.lower(label)
        for _,word in ipairs({"launch","open","jump","heart","app","activity","navigator","start","route","intent","shortcut"}) do
          if string.find(lower,word,1,true) then add(1,label); break end
        end
        add(kind,label)
      end
      if name~="" then record(name,2) end
      if type(mod)~="table" or (mod==_G and name~="") then return end
      for k,v in next,mod do
        if type(k)=="string" and type(v)=="function" then
          record(name=="" and k or name.."."..k,3)
        end
      end
    end
    inspect("",_G or _ENV)
    inspect("lvgl",lv)
    if available then inspect("dataman",dm) end
    local pkg=package or {}
    for name in next,pkg.preload or {} do
      if type(name)=="string" then inspect(name,nil) end
    end
    for name,mod in next,pkg.loaded or {} do
      if type(name)=="string" then inspect(name,mod) end
    end
    for name,mod in next,_G or _ENV do
      if type(name)=="string" and type(mod)=="table" and name~="_G" then
        inspect(name,mod)
      end
    end
  end
  local ok=pcall(collect)
  local section,page=1,1
  local function draw()
    local rows=groups[section]
    local pages=math.max(1,math.ceil((#rows-1)/8))
    begin(string.format("%s %d/%d%s",rows[1],page,pages,ok and "" or " PARTIAL"))
    if #rows==1 then line(80,"[ NO VISIBLE NAMES ]",16) end
    for i=1,8 do
      local name=rows[1+(page-1)*8+i]
      if name then
        if #name>28 then name=name:sub(1,11)..".."..name:sub(-15) end
        line(72+(i-1)*32,name,15)
      end
    end
    key(9,340,104,61,"[ PREV ]",function() page=(page-2)%pages+1; draw() end)
    key(116,340,104,61,"[ NEXT ]",function() page=page%pages+1; draw() end)
    key(223,340,104,61,"[ LIST ]",function() section=section%3+1; page=1; draw() end)
    back(menu)
  end
  draw()
end
menu=function()
  begin("PIP-BAND OS")
  text(228,21,89,21,right)(osVersion)
  text(12,75,312,18,center)("SECRET TERMINAL")
  key(12,108,312,68,"[01] WASTELAND RADIO",radio)
  key(12,181,312,68,"[02] TERMINAL HACKING",difficulty)
  key(12,254,312,68,secret and "[03] READ FILE" or "[03] CLASSIFIED",archive)
  key(12,407,312,62,"[ EXIT ]",function()
    leaveTerminal()
    switch(5)
  end)
  key(12,327,312,68,"[04] LUA INFO",runtimeInfo)
end
radio=function()
  begin("WASTELAND RADIO")
  local s=stations[station]
  text(12,70,312,32,center)(s[1].." MHz")
  text(12,117,312,18,center)(s[2])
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
