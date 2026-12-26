-- One reusable hit area. Never retain a writer to a recycled image slot.
local previewHoldMs <const> = 1000
local previewTouch,advancePreview,hold
local function cancelHold()
  local pending=hold
  hold=nil
  if pending and pending.timer then pending.timer:delete() end
end
local function leavePreview()
  advancePreview=nil
  cancelHold()
  if previewTouch then previewTouch:add_flag(flags.HIDDEN) end
end
local function finishHold(pending)
  if not pending or pending~=hold then return end
  cancelHold()
  if (current==3 or current==4) and not displaySleeping and advancePreview then advancePreview() end
end
local function startHold()
  if (current~=3 and current~=4) or displaySleeping or not advancePreview or hold then return end
  local pending={}
  hold=pending
  local ok,timer=pcall(function()
    return lv.Timer{period=previewHoldMs,cb=function() finishHold(pending) end}
  end)
  if ok and timer then pending.timer=timer
  elseif os and os.time then pending.start=os.time() end
end
local function checkHold()
  if hold and hold.start and (os.time()-hold.start)*1000>=previewHoldMs then finishHold(hold) end
end
local function bindPreview(nextPreview)
  if not previewTouch then
    previewTouch=box(panel,0,theme.tabHeight,theme.width,theme.previewEnd-theme.tabHeight,0)
    local e=lv.EVENT
    if not (previewTouch.onevent and e.PRESSED and e.RELEASED and e.PRESS_LOST) then return end
    previewTouch:onevent(e.PRESSED,startHold)
    previewTouch:onevent(e.PRESS_LOST,cancelHold)
    previewTouch:onevent(e.RELEASED,function() checkHold(); cancelHold() end)
    if e.PRESSING then previewTouch:onevent(e.PRESSING,checkHold) end
    previewTouch:add_flag(flags.CLICKABLE)
  end
  advancePreview=nextPreview
  previewTouch:clear_flag(flags.HIDDEN)
end
