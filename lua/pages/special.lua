pages[2]=function()
  local function row(i,source,format,scoreKey,score)
    local y=136+49*(i-1)
    local label,bar=text(153,y+7,159,15),meter(163,y-12,150,10,10)
    observe({source},function() label(format()) end)
    observe({scoreKey},function() bar(score()) end)
  end
  row(1,"cal",function() return num(val("cal",30000)," kcal") end,
    "calpct",function() return val("calpct",5000) end)
  row(2,"oxy",function() return num(val("oxy",100,1),"%") end,
    "oxy",function() return val("oxy",100,1) end)
  row(3,"dist",function() return km(val("dist",500)) end,
    "dist",function() return (val("dist",500) or 0)*100/theme.distanceMax end)
  row(4,"sleep",function() return num(val("sleep",100,1),"/100") end,
    "sleep",function() return val("sleep",100,1) end)
  row(5,"stress",function() return num(val("stress",100,1),"/100") end,
    "stress",function() return 100-(val("stress",100,1) or 100) end)
  row(6,"active",function() return num(val("active",1440)," min") end,
    "actpct",function() return val("actpct",5000) end)
  row(7,"goal",function() return num(val("goal",5000),"%") end,
    "goal",function() return val("goal",5000) end)
end
