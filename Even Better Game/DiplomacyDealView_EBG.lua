-- Loaded by the stock DiplomacyDealView_ wildcard.
local function outgoing(a,b)
 for _,city in a:GetCities():Members() do
  for _,r in ipairs(city:GetTrade():GetOutgoingRoutes() or {}) do
   if r.DestinationCityPlayer==b:GetID() then return true end
  end
 end
 return false
end
local function allowed()
 local a,b=g_LocalPlayer,g_OtherPlayer
 return a and b and (outgoing(a,b) or outgoing(b,a))
end
local gold,resources,send=PopulateAvailableGold,PopulateAvailableResources,OnProposeOrAcceptDeal
function PopulateAvailableGold(...)
 if not allowed() then return 0 end
 return gold(...)
end
function PopulateAvailableResources(...)
 if not allowed() then return 0 end
 return resources(...)
end
function OnProposeOrAcceptDeal(...)
 if not allowed() and g_LocalPlayer and g_OtherPlayer then
  local a,b=g_LocalPlayer:GetID(),g_OtherPlayer:GetID()
  for _,dir in ipairs({DealDirection.OUTGOING,DealDirection.INCOMING}) do
   local d=DealManager.GetWorkingDeal(dir,a,b)
   if d then
    for _,id in ipairs({a,b}) do
     for _,kind in ipairs({DealItemTypes.GOLD,DealItemTypes.RESOURCES}) do
      if #(d:FindItemsByType(kind,DealItemSubTypes.NONE,id) or {})>0 then
       SetLeaderDialog("An active trade route is required for gold or resources.","")
       return
      end
     end
    end
   end
  end
 end
 return send(...)
end
