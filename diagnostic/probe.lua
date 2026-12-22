local lv=require("lvgl")
local F=lv.FLAG
local function box(x,y,w,h,c)
  local o=lv.Object(nil,{x=x,y=y,w=w,h=h,bg_color=c,bg_opa=255,border_width=0,radius=0,pad_all=0})
  o:clear_flag(F.SCROLLABLE)
  return o
end
local fontOK,font=pcall(function() return lv.Font("MiSans-Regular",18) end)
local function caption(parent,w,y,s)
  local t={x=0,y=y,w=w,text=s,text_align=1,text_color=0x75ff75}
  if fontOK and font then t.text_font=font end
  local o=lv.Label(parent,t)
  o:clear_flag(F.CLICKABLE)
  return o
end
local header=box(0,0,336,59,0x050c05)
local status=caption(header,336,19,"D1   /   TAP SCAN")
local footer=box(0,375,336,105,0x050c05)
local info=caption(footer,336,60,"TEST KCAL FIRST")
local buttons={}
local targets={["0:130:94:123"]=1,["242:130:94:123"]=2,
               ["0:254:94:120"]=3,["242:254:94:120"]=4}
local function coords(o)
  local a,b,c,d=o:get_coords()
  if type(a)=="table" then
    if a.x1 then a,b,c,d=a.x1,a.y1,a.x2,a.y2
    elseif a.x and (a.w or a.width) then
      return a.x,a.y,a.w or a.width,a.h or a.height
    else a,b,c,d=a[1],a[2],a[3],a[4] end
  end
  return a,b,c-a+1,d-b+1
end
local function identify(o)
  local x,y,w,h=coords(o)
  return targets[string.format("%d:%d:%d:%d",x,y,w,h)]
end
local function scan()
  local seen,found={},{}
  local total,readable,count=0,0,0
  local function walk(o,depth)
    if not o or seen[o] or o==header or o==footer or total>=128 then return end
    seen[o]=true
    total=total+1
    local ok,i=pcall(identify,o)
    if ok then readable=readable+1 end
    if ok and i then
      if found[i] then error("duplicate") end
      found[i]=o
      count=count+1
      return
    end
    if depth==0 then return end
    local valid,n=pcall(function() return o:get_child_cnt() end)
    if not valid or type(n)~="number" then return end
    for j=0,math.min(64,n)-1 do
      local got,child=pcall(function() return o:get_child(j) end)
      if got then walk(child,depth-1) end
    end
  end
  local ok,screen=pcall(function() return header:get_screen() end)
  local parentOK,parent=pcall(function() return header:get_parent() end)
  if parentOK and parent then walk(parent,3) end
  if count<4 and ok and screen then walk(screen,4) end
  return found,count,total,readable
end
local function run(mode)
  local objects,n,total,readable=scan()
  info:set{text=string.format("N %d   GEO %d   HIT %d/4",total,readable,n)}
  if n~=4 then
    status:set{text=total==0 and "NO TREE" or (readable==0 and "NO GEOMETRY" or "NO EXACT SET")}
    return
  end
  if mode=="SCAN" then status:set{text="4 FOUND   /   TAP OFF"}; return end
  local changed=0
  for i=1,4 do
    local o=objects[i]
    local ok,r=pcall(function()
      if mode=="OFF" then return o:clear_flag(F.CLICKABLE) end
      return o:add_flag(F.CLICKABLE)
    end)
    if ok and r~=false then changed=changed+1 end
  end
  status:set{text=mode.."   "..changed.."/4   TEST KCAL"}
end
for i,mode in ipairs({"SCAN","OFF","ON"}) do
  local button=box(12+(i-1)*105,379,102,53,0x123512)
  buttons[i]={button,caption(button,102,13,mode)}
  button:add_flag(F.CLICKABLE)
  local function tap()
    local ok=pcall(run,mode)
    if not ok then status:set{text="SCAN ERROR"}; info:set{text="RELOAD D1"} end
  end
  if button.onClicked then button:onClicked(tap)
  else button:onevent(lv.EVENT.SHORT_CLICKED,tap) end
end
