local current=1
-- Create the shield only after the native STAT buttons have been mounted.
-- A separate top-level object avoids clipping by the header or artwork.
local shield
local function guardDetails()
  if not shield then
    shield=box(nil,0,130,theme.width,244,0)
    shield:clear_flag(flags.EVENT_BUBBLE)
    shield:add_flag(flags.CLICKABLE)
    local function consume() end
    if shield.onClicked then shield:onClicked(consume)
    else shield:onevent(lv.EVENT.SHORT_CLICKED,consume) end
  end
  shield:clear_flag(flags.HIDDEN)
  pcall(function() if shield.move_foreground then shield:move_foreground() end end)
end
local function home()
  if shield then shield:add_flag(flags.HIDDEN) end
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
  for _,piece in ipairs(backgrounds[n]) do image(piece[2],piece[3],piece[1]) end
  local time=text(222,69,90,20)
  observe({"hour","minute"},function() time(clock("hour","minute")) end)
  pages[n]()
  syncSources()
  current=n
  panel:clear_flag(flags.HIDDEN)
  guardDetails()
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
