mount()
function ScreenStateChangedCB(pre,now,reason)
  if current==6 then
    -- Keep the terminal session alive while the display is off. Leave the
    -- native screen unobstructed and restore only the active touch targets.
    if now~="ON" and not terminalSleeping then
      terminalSleeping=true
      suspendTerminal()
      panel:add_flag(flags.HIDDEN)
      root:clear_flag(flags.CLICKABLE)
      root:set{h=theme.tabHeight}
    elseif now=="ON" and terminalSleeping then
      terminalSleeping=false
      root:set{h=theme.height}
      root:add_flag(flags.CLICKABLE)
      resumeTerminal()
      panel:clear_flag(flags.HIDDEN)
    end
  elseif now~="ON" or pre~="ON" then home() end
end
