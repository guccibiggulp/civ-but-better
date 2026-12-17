local root="./Even Better Game/"
for _,f in ipairs({"EBGLedger","DiplomacyDealView_EBG","EBGContinents","Economy"}) do assert(loadfile(root..f..".lua")) end
local tick,turn,win=nil,1,nil
local props={}
GameEvents={OnGameTurnStarted={Add=function(f)tick=f end}}
Game={GetCurrentGameTurn=function() return turn end,GetProperty=function(k)return props[k]end,SetProperty=function(k,v)props[k]=v end,GetWinningTeam=function()return win end,SetWinningTeam=function(id,v) assert(v==456) win=id end}
local oil={ResourceType="RESOURCE_OIL",ResourceClassType="RESOURCECLASS_STRATEGIC",Index=2,Hash=22}
GameInfo={Resources=setmetatable({RESOURCE_IRON={Index=1}},{__call=function()return ipairsHelper()end}),Eras={[0]={ChronologyIndex=1},[1]={ChronologyIndex=2}},Yields={YIELD_GOLD={Index=1}},Victories={VICTORY_EBG_ECONOMIC={Hash=456}}}
function ipairsHelper() local done=false return function() if not done then done=true return oil end end end
PlayerManager={GetAliveMajorIDs=function()return {3,2,1,0}end}
Players={}
local function val(x) return function()return x end end
for i=0,3 do
 local p={mods={},research=0,culture=0,stock=0,balance=i==0 and 150 or 50,rate=i==0 and 100 or 74}
 Players[i]=p
 for _,key in ipairs({"GetTechs","GetCulture","GetTreasury","GetCities","GetTrade","GetStats","GetResources"}) do p[key]=val(p) end
 p.GetGoldBalance=function()return p.balance end
 p.GetGoldYield=val(10) p.GetTotalMaintenance=val(i==1 and 9 or 1)
 p.GetScienceYield=function()return p.rate end p.GetCultureYield=val(i==0 and 100 or 80)
 p.GetNumTechsResearched=val(i==0 and 12 or 2) p.GetNumCivicsCompleted=p.GetNumTechsResearched
 p.Members=function()return ipairs({p})end
 p.GetOutgoingRoutes=val(i==0 and {} or {{DestinationCityPlayer=0,OriginYields={{Amount=3,YieldIndex=1}}}})
 p.GetEra=val(i==0 and 1 or 0) p.GetResourceStockpileCap=val(100) p.GetResourceAmount=val(0)
 p.GetResourceAccumulationPerTurn=val(i==0 and 4 or 0) p.GetPowerResourceDemandPerTurn=val(i==2 and 2 or 0) p.GetUnitResourceDemandPerTurn=val(0)
 p.GetProperty=function(_,k)return p[k]end p.SetProperty=function(_,k,v)p[k]=v end
 p.AttachModifierByID=function(_,k)assert(not p.mods[k]) p.mods[k]=true end
 p.ChangeResourceAmount=function(_,k,n)p.stock=p.stock+n end
 p.ChangeCurrentResearchProgress=function(_,n)p.research=p.research+n end
 p.ChangeCurrentCulturalProgress=function(_,n)p.culture=p.culture+n end p.GetTeam=val(i)
end
DealItemTypes={GOLD=1,RESOURCES=2} DealItemSubTypes={NONE=0}
local item={GetValueType=val(22),GetDuration=val(0),GetAmount=val(8),GetEnactedTurn=val(1)}
DealManager={GetPlayerDeals=function(a,b) if a==0 and b==2 then return {{FindItemsByType=function(_,kind)if kind==2 then return {item} end end}} end end}
GameInfo.Buildings={BUILDING_BANK={Index=7},BUILDING_STOCK_EXCHANGE={Index=8}}
GameInfo.Eras.ERA_INDUSTRIAL={ChronologyIndex=5}
GameInfo.Eras[4]=GameInfo.Eras.ERA_INDUSTRIAL
GameInfo.GameSpeeds={{CostMultiplier=100}}
GameConfiguration={GetGameSpeedType=val(1)}
local a,b,c=Players[0],Players[1],Players[2]
local met=true
for id,p in pairs(Players) do
 p.GetDiplomacy=val(p)
 p.HasMet=function()return met end
 p.GetBuildings=val(p)
 p.HasBuilding=val(true)
 p.IsHuman=val(id==0)
 p.GetResourceAccumulationPerTurn=nil
end
local banks=3
a.Members=function()return ipairs(banks==3 and {a,a,a} or {a,a}) end
a.GetGoldYield=val(30)
local route=c.GetOutgoingRoutes
c.GetOutgoingRoutes=val({})
Players[3].GetOutgoingRoutes=val({})
local out=print
print=function()end
dofile(root.."Economy.lua")
local function advance(n)
 for i=1,n do tick() tick() turn=turn+1 end
end
advance(40)
assert(not win and a.EBGDependent==1 and a.EBGReady==0)
-- A duel with one route cannot win before Industrial.
local all=PlayerManager.GetAliveMajorIDs
PlayerManager.GetAliveMajorIDs=function()return {0,1} end
advance(40) assert(not win and a.EBGReady==0)
PlayerManager.GetAliveMajorIDs=all
a.GetEra=val(4)
advance(25) assert(not win and a.EBGDependent==1)
c.GetOutgoingRoutes=route
c.GetTotalMaintenance=val(9)
advance(9) assert(a.EBGDependent==1)
advance(1) assert(a.EBGReady==1 and a.EBGHold==0)
advance(19) assert(not win and a.EBGHold==19)
c.GetOutgoingRoutes=val({})
advance(1) assert(not win and a.EBGHold==0 and a.EBGReady==0)
c.GetOutgoingRoutes=route
advance(10) assert(a.EBGReady==1)
banks=2 advance(1) assert(a.EBGReady==0)
banks=3 met=false advance(1) assert(a.EBGReady==0)
met=true a.balance=99 advance(1) assert(a.EBGReady==0)
a.balance=100 a.GetGoldYield=val(12) advance(1) assert(a.EBGReady==0)
a.GetGoldYield=val(30)
for _,v in ipairs({{50,5,10},{67,7,13},{150,15,30},{300,30,60},{100,10,20}}) do
 GameInfo.GameSpeeds[1].CostMultiplier=v[1]
 advance(1)
 assert(a.EBGDuration==v[2] and a.EBGTarget==v[3])
end
met=false advance(1) met=true
advance(20) assert(not win and a.EBGHold==19)
advance(1) assert(win==0 and a.EBGHold==20)
out("PASS: mixed AI, duel, missing resource APIs, era, contacts, banks, shares, streak loss, speeds, duplicate ticks and final win")

