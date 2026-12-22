-- Leave the enclosing host transparent to taps outside Lua controls.
local function releaseHost()
  local host=root:get_parent()
  if not host or host==root then return end
  if root.get_screen and host==root:get_screen() then return end
  host:clear_flag(flags.CLICKABLE)
end
local current=1
local function home()
  panel:add_flag(flags.HIDDEN)
  watchers={}
  current=1
  root:clear_flag(flags.CLICKABLE)
  root:set{h=theme.tabHeight}
  safe("host touch",releaseHost)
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
  for _,piece in ipairs(backgrounds[n]) do image(piece[2],piece[3],piece[1]) end
  local time=text(222,69,90,20)
  observe({"hour","minute"},function() time(clock("hour","minute")) end)
  pages[n]()
  syncSources()
  current=n
  panel:clear_flag(flags.HIDDEN)
end
local buttons={}
local function mount()
  for i=1,5 do
    local x=theme.tabs[i]
    local button=box(root,x,0,theme.tabs[i+1]-x,theme.tabHeight,0)
    buttons[i]=button
    button:add_flag(flags.CLICKABLE)
    local function tap()
      if not safe("tab "..i,switch,i) then home() end
    end
    if button.onClicked then button:onClicked(tap)
    else button:onevent(lv.EVENT.SHORT_CLICKED,tap) end
  end
end
