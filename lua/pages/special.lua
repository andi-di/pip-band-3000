-- Keep the native STAT thresholds and the SPEC segment count in sync.
local restHours <const> = 8
local fullIntelligenceStress <const> = 20
local restSuffix=" / 100 ("..restHours.."h)"
pages[2]=function()
  local function row(i,source,format,scoreKey,score)
    local y=SPEC_VALUE_Y+SPEC_PITCH*(i-1)
    local label,bar=text(181,y,135,16),meter(181,y-15,135,10,source=="sleep" and restHours or 10,false,source~="oxy")
    observe({source},function() label(format()) end)
    observe({scoreKey},function() bar(score()) end)
  end
  row(1,"cal",function() return num(val("cal",30000)," kcal") end,
    "calpct",function() return val("calpct",5000) end)
  row(2,"oxy",function() return num(val("oxy",100,1),"%") end,
    "oxy",function() return val("oxy",100,1) end)
  row(3,"dist",function() return km(val("dist",500)) end,
    "dist",function() return (val("dist",500) or 0)*100/theme.distanceMax end)
  -- Match the native hour thresholds and half-up rounding on STAT.
  local function rest()
    local hours=val("sleep",24)
    if hours then return math.min(100,(math.floor(hours)*100+restHours//2)//restHours) end
  end
  row(4,"sleep",function() return num(rest(),restSuffix) end,"sleep",rest)
  row(5,"stress",function() return num(val("stress",100,1),"/100") end,
    "stress",function()
      local stress=val("stress",100,1)
      return stress and math.min(100,(100-stress)*100/(100-fullIntelligenceStress))
    end)
  row(6,"active",function() return num(val("active",1440)," min") end,
    "actpct",function() return val("actpct",5000) end)
  row(7,"goal",function() return num(val("goal",5000),"%") end,
    "goal",function() return val("goal",5000) end)
end
