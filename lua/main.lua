mount()
safe("host touch",releaseHost)
function ScreenStateChangedCB(pre,now,reason)
  if now~="ON" or pre~="ON" then home() end
end
