-- The stock diplomacy screen sums each category before it renders agreements.
local origin,restricted=nil,false
local function player(id)
 local p={}
 function p:GetID() return id end
 function p:GetCities() return self end
 function p:Members() return ipairs({self}) end
 function p:GetTrade() return self end
 function p:GetOutgoingRoutes()
  if origin==id then return {{DestinationCityPlayer=1-id}} end
  return {}
 end
 return p
end
g_LocalPlayer=player(0)
g_OtherPlayer=player(1)
DealItemTypes={GOLD=1,RESOURCES=2}
DealItemSubTypes={NONE=0}
DealDirection={OUTGOING=1,INCOMING=2}
DealManager={GetWorkingDeal=function()return {FindItemsByType=function() if restricted then return {1} end end} end}
function SetLeaderDialog()end
function PopulateAvailableGold() return 2 end
function PopulateAvailableResources(_,_,category) return category=="luxury" and 3 or 4 end
function OnProposeOrAcceptDeal() return true end
dofile("Even Better Game/DiplomacyDealView_EBG.lua")
local function count(p)
 local total=0+PopulateAvailableGold(p,{})
 total=total+PopulateAvailableResources(p,{},"luxury")
 total=total+PopulateAvailableResources(p,{},"strategic")
 return total+1 -- one unrelated agreement
end
for _,p in ipairs({g_LocalPlayer,g_OtherPlayer}) do
 origin=nil restricted=false
 assert(count(p)==1 and OnProposeOrAcceptDeal())
 restricted=true
 assert(not OnProposeOrAcceptDeal())
 for id=0,1 do
  origin=id
  assert(count(p)==10 and OnProposeOrAcceptDeal())
 end
 origin=nil
 assert(count(p)==1)
end
print("PASS: both sides, route absent, active either way, expired, and deal submission")
