local sleepStarted
local resumeWindow <const> = 5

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
    leavePreview()
    if current==1 then setShortcutsHidden(true) end
    sleepStarted=wallTime()
    taps=0
    if current==6 then suspendTerminal() end
    hideTabs()
    hidePanel()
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
  if current==1 or (elapsed and elapsed>=resumeWindow) then
    home()
  elseif current==6 then
    setShortcutsHidden(true)
    expandRoot()
    resumeTerminal()
    panel:clear_flag(flags.HIDDEN)
  else
    local page=current
    current=1
    showTabs()
    switch(page)
  end
end
