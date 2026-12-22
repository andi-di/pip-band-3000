mount()
function ScreenStateChangedCB(pre,now,reason)
  if now~="ON" or pre~="ON" then home() end
end
