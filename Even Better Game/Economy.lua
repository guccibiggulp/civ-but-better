-- Even Better Game. All simulation writes run on the shared turn, never from UI.
local floor,max,min=math.floor,math.max,math.min
local function bonus(own,leader,gap)
 if gap<=0 then return 0 end
 return max(0,floor(min(leader*0.8-own,leader*0.30*gap/(gap+5))+0.000001))
end
local function completed(p,t,c)
 local stats=p.GetStats and p:GetStats()
 if stats and stats.GetNumTechsResearched and stats.GetNumCivicsCompleted then
  return {stats:GetNumTechsResearched(),stats:GetNumCivicsCompleted()}
 end
 local nt,nc=0,0
 for tech in GameInfo.Technologies() do if t:HasTech(tech.Index) then nt=nt+1 end end
 for civic in GameInfo.Civics() do if c:HasCivic(civic.Index) then nc=nc+1 end end
 return {nt,nc}
end
local function snapshot(id)
 local p=Players[id]
 local t,c,g=p:GetTechs(),p:GetCulture(),p:GetTreasury()
 local x={id=id,p=p,t=t,c=c,gold=max(0,g:GetGoldBalance()),net=g:GetGoldYield()-g:GetTotalMaintenance(),
  out={},income={},short={},n=0,links=0,points={0,0},boost={0,0},
  rates={t.GetScienceYield and t:GetScienceYield() or 0,c.GetCultureYield and c:GetCultureYield() or 0},counts=completed(p,t,c)}
 for _,city in p:GetCities():Members() do
  local trade=city.GetTrade and city:GetTrade()
  for _,r in ipairs(trade and trade.GetOutgoingRoutes and trade:GetOutgoingRoutes() or {}) do
   local j=r.DestinationCityPlayer
   if j and j~=id then
    x.out[j]=true
    for _,y in pairs(r.OriginYields or {}) do
     if y.YieldIndex==GameInfo.Yields.YIELD_GOLD.Index then x.income[j]=(x.income[j] or 0)+y.Amount end
    end
   end
  end
 end
 return x
end
local function extraction(x)
 local p=x.p
 local r=p:GetResources()
 local age=p.GetEras and p:GetEras() or p
 local era=GameInfo.Eras[age:GetEra()].ChronologyIndex
 local factor=1.25^(era-1)
 if era>1 and not p:GetProperty("EBGCap"..era) then
  local cap=r:GetResourceStockpileCap(GameInfo.Resources.RESOURCE_IRON.Index)
  if cap>0 then
   local prior=p:GetProperty("EBGAdded") or 0
   local delta=max(0,floor((cap-prior)*(factor-1)+0.5)-prior)
   for i=0,12 do
    local bit=2^i
    if floor(delta/bit)%2==1 then p:AttachModifierByID("EBG_STORE_"..era.."_"..floor(bit)) end
   end
   p:SetProperty("EBGAdded",prior+delta)
   p:SetProperty("EBGCap"..era,1)
  end
 end
 for row in GameInfo.Resources() do
  if row.ResourceClassType=="RESOURCECLASS_STRATEGIC" then
   local k=row.Index
   local rate=max(0,r:GetResourceAccumulationPerTurn(k))
   local due=r:GetUnitResourceDemandPerTurn(k)+r:GetPowerResourceDemandPerTurn(k)
   local key="EBGFrac"..k
   local add=rate*(factor-1)+(p:GetProperty(key) or 0)
   if add>0 then
    p:SetProperty(key,add-floor(add))
    local qty=min(floor(add),r:GetResourceStockpileCap(k)-r:GetResourceAmount(k))
    if qty>0 then r:ChangeResourceAmount(k,qty) end
   end
   local deficit=due-rate*factor
   if deficit>0 then local info={need=deficit,id=k} x.short[row.Hash]=info x.short[k]=info x.short[row.ResourceType]=info end
  end
 end
end
-- Value delivered by a to b. A bulk shipment covers quantity / current shortfall turns.
local function dependencies(a,b,turn)
 local g=b.income[a.id] or 0
 local key="EBGSupply"..a.id.."_"
 local supplied=false
 if DealManager and DealManager.GetPlayerDeals then
  for _,deal in ipairs(DealManager.GetPlayerDeals(a.id,b.id) or {}) do
   for _,item in ipairs(deal:FindItemsByType(DealItemTypes.GOLD,DealItemSubTypes.NONE,a.id) or {}) do
    local d=item:GetDuration()
    if d>0 and item:GetEnactedTurn()+d>turn then g=g+item:GetAmount() end
   end
   for _,item in ipairs(deal:FindItemsByType(DealItemTypes.RESOURCES,DealItemSubTypes.NONE,a.id) or {}) do
    local need=b.short[item:GetValueType()]
    if need then
     local life=item:GetDuration()
     if life<=0 then life=math.ceil(item:GetAmount()/need.need) end
     local tag=key..need.id
     local expires=item:GetEnactedTurn()+life-1
     if expires>=turn and expires>(b.p:GetProperty(tag) or -1) then b.p:SetProperty(tag,expires) end
    end
   end
  end
 end
 for _,info in pairs(b.short) do
  if (b.p:GetProperty(key..info.id) or -1)>=turn then supplied=true end
 end
 return (g>0 and b.net>=0 and b.net-g<0) or supplied
end
local function progress(x,k,amount)
 if amount<=0 then return end
 if k==1 then x.t:ChangeCurrentResearchProgress(amount)
 else x.c:ChangeCurrentCulturalProgress(amount) end
end
local function run()
 local turn=Game.GetCurrentGameTurn()
 if Game.GetProperty("EBGTick")==turn then return end
 local ids=PlayerManager.GetAliveMajorIDs()
 table.sort(ids)
 local list,total={},0
 for _,id in ipairs(ids) do
  local x=snapshot(id)
  total=total+x.gold
  table.insert(list,x)
 end
 Game.SetProperty("EBGTick",turn)
 for _,x in ipairs(list) do extraction(x) end
 local needed=math.ceil((#list-1)*0.6)
 for _,x in ipairs(list) do
  local source={}
  for _,y in ipairs(list) do
   if x~=y and (x.out[y.id] or y.out[x.id]) then
    x.links=x.links+1
    if dependencies(x,y,turn) then x.n=x.n+1 end
    for k=1,2 do
     local v=bonus(x.rates[k],y.rates[k],y.counts[k]-x.counts[k])
     if v>x.boost[k] then x.boost[k]=v source[k]=y end
    end
   end
  end
  for k=1,2 do
   local y=source[k]
   if y then
    local tag="EBG_LEAD_"..k.."_"..x.id
    if not y.p:GetProperty(tag) then
     y.p:AttachModifierByID(tag)
     y.p:SetProperty(tag,1)
     y.points[k]=y.points[k]+1
    end
   end
  end
 end
 for _,x in ipairs(list) do
  local p=x.p
  for k=1,2 do
   local key="EBGLead"..k
   p:SetProperty(key,(p:GetProperty(key) or 0)+x.points[k])
   progress(x,k,x.boost[k])
  end
  p:SetProperty("EBGDependent",x.n)
  p:SetProperty("EBGPartners",x.links)
  p:SetProperty("EBGGoldShare",100*x.gold/max(1,total))
  p:SetProperty("EBGReportTurn",turn)
  p:SetProperty("EBGLedger",string.format("Turn %d     |     %d partners     |     %.1f%% of world gold[NEWLINE]Dependent partners    %d / %d required[NEWLINE]Trade knowledge    +%d science    +%d culture[NEWLINE]Leadership points    %d science    %d culture",turn,x.links,100*x.gold/max(1,total),x.n,needed,x.boost[1],x.boost[2],p:GetProperty("EBGLead1"),p:GetProperty("EBGLead2")))
  print("[EBG]",x.id,p:GetProperty("EBGLedger"))
  if needed>0 and x.n>=needed and x.gold*2>total and not Game.GetProperty("EBGWinner") and Game.GetWinningTeam()==nil then
   Game.SetProperty("EBGWinner",x.id)
   Game.SetProperty("EBGWinTurn",turn)
  end
 end
 local win=Game.GetProperty("EBGWinner")
 if win and turn>Game.GetProperty("EBGWinTurn") and Game.GetWinningTeam()==nil then
  Game.SetWinningTeam(Players[win]:GetTeam(),GameInfo.Victories.VICTORY_EBG_ECONOMIC.Hash)
 end
end
GameEvents.OnGameTurnStarted.Add(run)
print("[EBG] Economy loaded")



