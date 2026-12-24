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
-- Walk sibling subtrees outside our own Lua root. Never write to native objects.
local function treeTest()
  begin("BPM TREE")
  local function read(obj,name,arg)
    local ok,v=pcall(function()
      local fn=obj[name]
      if type(fn)~="function" then return nil end
      if arg~=nil then return fn(obj,arg) end
      return fn(obj)
    end)
    if ok then return v end
  end
  local function bounds(obj)
    local a,b,c,d=obj:get_coords()
    if type(a)=="table" then
      if a.x1 then a,b,c,d=a.x1,a.y1,a.x2,a.y2
      elseif a.x then return a.x,a.y,a.w or a.width,a.h or a.height
      else a,b,c,d=a[1],a[2],a[3],a[4] end
    end
    return a,b,c-a+1,d-b+1
  end
  local levels,nodes,geo,size,pos,hits,missing=0,0,0,0,0,0,0
  local seen,counts={[root]=true},{}
  local path,limited="--",false
  local budget=128
  local function visit(obj,at,depth)
    if seen[obj] then return end
    seen[obj]=true
    if depth>0 then
      nodes=nodes+1
      local ok,x,y,w,h=pcall(bounds,obj)
      if not ok then
        x,y=read(obj,"get_x"),read(obj,"get_y")
        w,h=read(obj,"get_width"),read(obj,"get_height")
      end
      if type(x)=="number" and type(y)=="number" and
         type(w)=="number" and type(h)=="number" then geo=geo+1 end
      local sameSize=w==73 and h==73
      local samePos=x==253 and y==155
      if sameSize then size=size+1 end
      if samePos then pos=pos+1 end
      if sameSize and samePos then
        hits=hits+1
        if hits==1 then path=at end
      end
    end
    local n=read(obj,"get_child_cnt") or read(obj,"get_child_count")
    if type(n)~="number" or n<0 then missing=missing+1; return end
    if depth==0 then counts[levels]=tostring(n) end
    if depth>=5 and n>0 then limited=true; return end
    for i=0,n-1 do
      if budget==0 then limited=true; return end
      budget=budget-1
      local child=read(obj,"get_child",i)
      if child then visit(child,at.."."..i,depth+1)
      else missing=missing+1 end
    end
  end
  local parent=read(root,"get_parent")
  while parent and not seen[parent] and levels<6 and budget>0 do
    levels=levels+1
    counts[levels]="?"
    visit(parent,"L"..levels,0)
    parent=read(parent,"get_parent")
  end
  if parent and not seen[parent] then limited=true end
  local screen=read(root,"get_screen")
  if screen and not seen[screen] and budget>0 then
    levels=levels+1
    counts[levels]="?"
    visit(screen,"S",0)
  end
  line(78,"LEVELS   "..levels.."    NODES   "..nodes)
  line(116,"KIDS   "..table.concat(counts,"/"),16)
  line(154,"GEO   "..geo.."    ERR   "..missing)
  line(192,"SIZE   "..size.."    POS   "..pos)
  line(230,"BPM MATCH   "..hits,21)
  line(275,"PATH   "..path,16)
  line(315,limited and "LIMIT REACHED" or
    ((levels==0 or missing>0 or geo<nodes) and "PARTIAL" or "SCAN DONE"))
  key(12,350,312,51,"[ SCAN AGAIN ]",treeTest)
  back(menu)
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
  key(12,327,312,68,"[04] BPM TREE",treeTest)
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
