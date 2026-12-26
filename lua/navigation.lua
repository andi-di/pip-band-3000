local buttons={}
local boot,endTerminalSession,suspendTerminal,resumeTerminal
-- RC 9 found the native anchors three levels above our Lua root. Resolve
-- them again on transitions so no native handles survive sleep or redraw.
local function nativeCall(obj,name,arg)
  local ok,value=pcall(function()
    if arg~=nil then return obj[name](obj,arg) end
    return obj[name](obj)
  end)
  if ok then return value end
end
local function childCount(obj)
  return nativeCall(obj,"get_child_cnt") or nativeCall(obj,"get_child_count")
end
local function nativeBounds(obj)
  local a,b,c,d=obj:get_coords()
  if type(a)=="table" then
    if a.x1 then a,b,c,d=a.x1,a.y1,a.x2,a.y2
    elseif a.x then return a.x,a.y,a.w or a.width,a.h or a.height
    else a,b,c,d=a[1],a[2],a[3],a[4] end
  end
  return a,b,c-a+1,d-b+1
end
local function shortcutIndex(obj)
  local ok,x,y,w,h=pcall(nativeBounds,obj)
  if not ok then
    x,y=nativeCall(obj,"get_x"),nativeCall(obj,"get_y")
    w,h=nativeCall(obj,"get_width"),nativeCall(obj,"get_height")
  end
  if w~=shortcutSide or h~=shortcutSide then return end
  for i,origin in ipairs(shortcutOrigins) do
    if x==origin[1] and y==origin[2] then return i end
  end
end
local function setShortcutsHidden(hidden)
  local layer=root
  for i=1,3 do
    layer=nativeCall(layer,"get_parent")
    if not layer then return end
  end
  local count=childCount(layer)
  if count~=19+#shortcutOrigins then return end
  -- Only direct anchors are eligible. Their image children inherit visibility.
  local targets={}
  for i=0,count-1 do
    local obj=nativeCall(layer,"get_child",i)
    if obj then
      local index=shortcutIndex(obj)
      if index then
        if targets[index]==nil then targets[index]=obj else targets[index]=false end
      end
    end
  end
  for _,obj in pairs(targets) do
    if obj then nativeCall(obj,hidden and "add_flag" or "clear_flag",flags.HIDDEN) end
  end
end
local function hideTabs()
  for _,button in ipairs(buttons) do button:add_flag(flags.HIDDEN) end
end
local function showTabs()
  for _,button in ipairs(buttons) do button:clear_flag(flags.HIDDEN) end
end
local function hidePanel()
  panel:add_flag(flags.HIDDEN)
  root:clear_flag(flags.CLICKABLE)
  root:set{h=theme.tabHeight}
  watchers={}
end
local function expandRoot()
  root:set{h=theme.height}
  root:add_flag(flags.CLICKABLE)
end
local function leaveTerminal()
  taps=0
  if current==6 then
    endTerminalSession()
  end
  showTabs()
end
local function home()
  leavePreview()
  leaveTerminal()
  hidePanel()
  current=1
  setShortcutsHidden(displaySleeping)
end
local function switch(n)
  if current==n then return end
  if n==1 then home(); return end
  if current==3 or current==4 then leavePreview() end
  setShortcutsHidden(true)
  panel:add_flag(flags.HIDDEN)
  expandRoot()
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
  if retryPending then syncSources(true) end
  taps=i==5 and taps+1 or 0
  if taps==3 then
    setShortcutsHidden(true)
    current=6
    watchers={}
    hideTabs()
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
end
