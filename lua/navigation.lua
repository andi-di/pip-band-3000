local current,taps=1,0
local buttons={}
local boot,clearTerminal,resetSecret,suspendTerminal,resumeTerminal
local displaySleeping=false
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
  syncSources()
end
local function switch(n)
  if current==n then return end
  if n==1 then home(); return end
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
  syncSources()
  current=n
  panel:clear_flag(flags.HIDDEN)
end
local function route(i)
  if displaySleeping or current==6 then return end
  taps=i==5 and taps+1 or 0
  if taps==3 then
    current=6
    watchers={}
    syncSources()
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
end
