local sleepStarted
local resumeWindow=5

local function wallTime()
  -- Query the clock only on display transitions. CPU time does not measure
  -- sleep duration. Some firmware builds may omit the Lua OS library.
  local ok,value=pcall(function() return os.time() end)
  if ok and type(value)=="number" and value>=0 and value<math.huge then
    return value
  end
end

mount()
syncSources(true)
function ScreenStateChangedCB(pre,now,reason)
  if now~="ON" then
    if displaySleeping then return end
    displaySleeping=true
    if current==7 then closeProbes() end
    leavePreview()
    if current==1 then setShortcutsHidden(true) end
    sleepStarted=wallTime()
    taps=0
    if current==6 then suspendTerminal() end
    for _,button in ipairs(buttons) do button:add_flag(flags.HIDDEN) end
    panel:add_flag(flags.HIDDEN)
    root:clear_flag(flags.CLICKABLE)
    root:set{h=theme.tabHeight}
    watchers={}
    syncSources(false)
    return
  end
  if not displaySleeping then return end
  displaySleeping=false
  syncSources(true)
  local nowTime=wallTime()
  local elapsed=sleepStarted and nowTime and nowTime-sleepStarted
  sleepStarted=nil
  -- When no reliable wall time is provided, retain the previous page rather
  -- than discard an in-progress game on every display timeout.
  if elapsed and elapsed>=resumeWindow then
    home()
  elseif current==6 then
    setShortcutsHidden(true)
    root:set{h=theme.height}
    root:add_flag(flags.CLICKABLE)
    resumeTerminal()
    panel:clear_flag(flags.HIDDEN)
  else
    local page=current
    if page==1 then home()
    else
      current=1
      for _,button in ipairs(buttons) do button:clear_flag(flags.HIDDEN) end
      switch(page)
    end
  end
end
