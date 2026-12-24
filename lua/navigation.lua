local current,taps=1,0
local buttons={}
local boot,clearTerminal,resetSecret,suspendTerminal,resumeTerminal
local displaySleeping=false
-- BPM uses a native action. Leave that region free of Lua targets.
local zones,marker,selected={}
local guard
-- Only touch the immediate container, never the screen. On write-only
-- bindings explicitly enable the container again when leaving STAT.
local dots,changedHost={}
local function clickable(host)
  if not host.has_flag then return nil end
  local value=host:has_flag(flags.CLICKABLE)
  if value==true or value==1 then return true end
  if value==false or value==0 then return false end
end
local function probeHost()
  local host=root:get_parent()
  if not host or host==root or not host:get_parent() then return 1 end
  if root.get_screen and host==root:get_screen() then return 1 end
  if clickable(host)==false then return 3 end
  if not host.add_flag or not host.clear_flag then return 1 end
  changedHost=host
  host:clear_flag(flags.CLICKABLE)
  local after=clickable(host)
  if after==nil then return 2 end
  if after then return 5 end
  return 4
end
local function hostStatus(on)
  local count=0
  if changedHost then
    local ok=pcall(function() changedHost:add_flag(flags.CLICKABLE) end)
    if ok then changedHost=nil end
  end
  if on then
    local ok,result=pcall(probeHost)
    count=ok and result or 1
  end
  for i,dot in ipairs(dots) do
    if i<=count then dot:clear_flag(flags.HIDDEN)
    else dot:add_flag(flags.HIDDEN) end
  end
end
local function showZones(on,detail)
  hostStatus(on)
  if detail then
    guard:clear_flag(flags.HIDDEN)
    guard:add_flag(flags.CLICKABLE)
  else
    guard:clear_flag(flags.CLICKABLE)
    guard:add_flag(flags.HIDDEN)
  end
  selected=nil
  marker:add_flag(flags.HIDDEN)
  for _,target in ipairs(zones) do
    if on then
      target:clear_flag(flags.HIDDEN)
      target:add_flag(flags.CLICKABLE)
    else
      target:clear_flag(flags.CLICKABLE)
      target:add_flag(flags.HIDDEN)
    end
  end
end
local function mountZones()
  -- Keep STAT controls separate so no full-screen Lua object covers BPM.
  marker=box(nil,0,0,56,4,255,theme.color)
  local function zone(x,y,w,h)
    local target=box(nil,x,y,w,h,0)
    zones[#zones+1]=target
    local function tap()
      if displaySleeping or current~=1 then return end
      if selected==target then
        selected=nil
        marker:add_flag(flags.HIDDEN)
      else
        selected=target
        marker:set{x=x+(w-56)//2,y=y+h-5}
        marker:clear_flag(flags.HIDDEN)
      end
    end
    if target.onClicked then target:onClicked(tap)
    else target:onevent(lv.EVENT.SHORT_CLICKED,tap) end
  end
  zone(0,142,94,115)    -- Calories
  zone(0,266,94,115)    -- Sleep
  zone(242,266,94,115)  -- Stress
  zone(94,375,148,48)   -- Steps
  -- Check whether the firmware dispatches the same tap to both layers.
  guard=box(root,242,147,94,94,0)
  local function confirm()
    if displaySleeping or current<2 or current>5 then return end
    if selected==guard then
      selected=nil
      marker:add_flag(flags.HIDDEN)
    else
      selected=guard
      marker:set{x=261,y=237}
      marker:clear_flag(flags.HIDDEN)
    end
  end
  if guard.onClicked then guard:onClicked(confirm)
  else guard:onevent(lv.EVENT.SHORT_CLICKED,confirm) end
  for i=1,5 do dots[i]=box(nil,261+(i-1)*12,134,7,7,255,theme.color) end
  showZones(true)
end
local function leaveTerminal()
  taps=0
  if current==6 then
    clearTerminal()
    resetSecret()
  end
  for _,button in ipairs(buttons) do button:clear_flag(flags.HIDDEN) end
end
local function home()
  leaveTerminal()
  panel:add_flag(flags.HIDDEN)
  watchers={}
  current=1
  root:clear_flag(flags.CLICKABLE)
  root:set{h=theme.tabHeight}
  showZones(true)
end
local function switch(n)
  if current==n then return end
  if n==1 then home(); return end
  showZones(false,true)
  panel:add_flag(flags.HIDDEN)
  root:set{h=theme.height}
  root:add_flag(flags.CLICKABLE)
  watchers={}
  resetUI()
  for _,piece in ipairs(backgrounds[n]) do image(piece[2],piece[3],piece[1],piece[4],piece[5]) end
  scanlines(n)
  local time=text(222,71,90,20)
  observe({"hour","minute"},function() time(detailTime()) end)
  pages[n]()
  current=n
  panel:clear_flag(flags.HIDDEN)
end
local function route(i)
  if displaySleeping or current==6 then return end
  taps=i==5 and taps+1 or 0
  if taps==3 then
    showZones(false)
    current=6
    watchers={}
    for _,button in ipairs(buttons) do button:add_flag(flags.HIDDEN) end
    scanlines(6)
    boot()
  else switch(i) end
end
local function mount()
  for i=1,5 do
    local x=theme.tabs[i]
    local button=box(root,x,0,theme.tabs[i+1]-x,theme.tabHeight,0)
    buttons[i]=button
    button:add_flag(flags.CLICKABLE)
    local function tap()
      if not safe("tab "..i,route,i) then home() end
    end
    if button.onClicked then button:onClicked(tap)
    else button:onevent(lv.EVENT.SHORT_CLICKED,tap) end
  end
  mountZones()
end
