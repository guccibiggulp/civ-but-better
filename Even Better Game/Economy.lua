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
 local x={gross=max(0,g:GetGoldYield()),banks=0,stocks=0,met=0,id=id,p=p,t=t,c=c,gold=max(0,g:GetGoldBalance()),net=g:GetGoldYield()-g:GetTotalMaintenance(),
  out={},income={},short={},n=0,links=0,points={0,0},boost={0,0},
  rates={t.GetScienceYield and t:GetScienceYield() or 0,c.GetCultureYield and c:GetCultureYield() or 0},counts=completed(p,t,c)}
 for _,city in p:GetCities():Members() do
  local buildings=city:GetBuildings()
  if buildings:HasBuilding(GameInfo.Buildings.BUILDING_BANK.Index) then x.banks=x.banks+1 end
  if buildings:HasBuilding(GameInfo.Buildings.BUILDING_STOCK_EXCHANGE.Index) then x.stocks=x.stocks+1 end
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
 x.industrial=era>=GameInfo.Eras.ERA_INDUSTRIAL.ChronologyIndex
 -- Some gameplay contexts expose the resource queries only to the UI.
 if not r or not r.GetResourceStockpileCap then return end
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
 if not (r.GetResourceAccumulationPerTurn and r.GetResourceAmount and r.ChangeResourceAmount) then return end
 for row in GameInfo.Resources() do
  if row.ResourceClassType=="RESOURCECLASS_STRATEGIC" then
   local k=row.Index
   local rate=max(0,r:GetResourceAccumulationPerTurn(k))
   local due=(r.GetUnitResourceDemandPerTurn and r:GetUnitResourceDemandPerTurn(k) or 0)+(r.GetPowerResourceDemandPerTurn and r:GetPowerResourceDemandPerTurn(k) or 0)
   local key="EBGFrac"..k
   local add=rate*(factor-1)+(p:GetProperty(key) or 0)
   if add>0 then
    p:SetProperty(key,add-floor(add))
    local qty=min(floor(add),r:GetResourceStockpileCap(k)-r:GetResourceAmount(k))
    if qty>0 then r:ChangeResourceAmount(k,qty) end
   end
   local deficit=due-rate*factor
   if deficit>0 then local info={due=due,need=deficit,id=k} x.short[row.Hash]=info x.short[k]=info x.short[row.ResourceType]=info end
  end
 end
end
-- Value delivered by a to b. A bulk shipment covers quantity / current shortfall turns.
local function dependencies(a,b,turn)
 local g=b.income[a.id] or 0
 local key="EBG2Supply"..a.id.."_"
 local supplied=nil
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
     if life>0 then
      if item:GetEnactedTurn()+life>turn and item:GetAmount()*4>=need.due then supplied="Resource" end
     else
      local tag=key..need.id
      local expires=item:GetEnactedTurn()+floor(item:GetAmount()/max(need.need,need.due/4))-1
      if expires>=turn and expires>(b.p:GetProperty(tag) or -1) then b.p:SetProperty(tag,expires) end
     end
    end
   end
  end
 end
 for _,info in pairs(b.short) do
  if (b.p:GetProperty(key..info.id) or -1)>=turn then supplied="Resource" end
 end
 if b.gross>0 and g*5>=b.gross and b.net>=0 and b.net-g<0 then return "Gold" end
 return supplied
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
 local speed=GameInfo.GameSpeeds[GameConfiguration.GetGameSpeedType()].CostMultiplier
 local duration=max(1,floor(speed/10+0.5))
 local target=max(1,floor(speed/5+0.5))
 local list,total,income={},0,0
 for _,id in ipairs(ids) do
  local x=snapshot(id)
  total=total+x.gold
  income=income+x.gross
  table.insert(list,x)
 end
 Game.SetProperty("EBGTick",turn)
 for _,x in ipairs(list) do extraction(x) end
 local needed=math.ceil((#list-1)*0.6)
 local champion=nil
 for _,x in ipairs(list) do
  local source={}
  for _,y in ipairs(list) do
   local pair="EBGPair"..y.id
   if x~=y and x.p:GetDiplomacy():HasMet(y.id) then x.met=x.met+1 end
   if x~=y and (x.out[y.id] or y.out[x.id]) then
    x.links=x.links+1
    local reason=dependencies(x,y,turn)
    if reason then
     local previous=x.p:GetProperty(pair.."Turn")==turn-1 and x.p:GetProperty(pair) or 0
     local streak=previous+1
     x.p:SetProperty(pair,streak)
     x.p:SetProperty(pair.."Turn",turn)
     x.p:SetProperty(pair.."Type",reason)
     if streak>=duration then x.n=x.n+1 end
    end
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
  local share=income>0 and 100*x.gross/income or 0
  local ready=needed>0 and x.n>=needed and total>0 and x.gold*5>=total*2
   and income>0 and x.gross*10>=income*3 and x.industrial and x.met==#list-1
   and x.banks>=3 and x.stocks>=1
  local last=p:GetProperty("EBGChecked")
  local old=last==turn-1 and p:GetProperty("EBGHold") or 0
  -- Qualification starts the clock. A full target of further turns must pass.
  local continuing=last==turn-1 and p:GetProperty("EBGReady")==1
  local hold=ready and continuing and min(target,old+1) or 0
  p:SetProperty("EBGReady",ready and 1 or 0)
  p:SetProperty("EBGChecked",turn)
  p:SetProperty("EBGHold",hold)
  p:SetProperty("EBGTarget",target)
  p:SetProperty("EBGDuration",duration)
  p:SetProperty("EBGOutput",share)
  p:SetProperty("EBGMet",x.met)
  p:SetProperty("EBGBanks",x.banks)
  p:SetProperty("EBGStocks",x.stocks)
  p:SetProperty("EBGIndustry",x.industrial and 1 or 0)
  p:SetProperty("EBGLedger",string.format("Reserves %.1f%% / 40%%     Income %.1f%% / 30%%[NEWLINE]Dependent %d / %d     Contacts %d / %d     Industrial %s[NEWLINE]Banks %d / 3     Exchanges %d / 1     Dominance %d / %d[NEWLINE]Trade knowledge    +%d science    +%d culture",100*x.gold/max(1,total),share,x.n,needed,x.met,#list-1,x.industrial and "yes" or "no",x.banks,x.stocks,hold,target,x.boost[1],x.boost[2]))
  print("[EBG]",x.id,p:GetProperty("EBGLedger"))
  if ready and hold>=target and (not champion or x.gold>champion.gold) then champion=x end
 end
 if champion and not Game.GetProperty("EBG2Winner") and Game.GetWinningTeam()==nil then
  Game.SetWinningTeam(champion.p:GetTeam(),GameInfo.Victories.VICTORY_EBG_ECONOMIC.Hash)
  Game.SetProperty("EBG2Winner",champion.id)
  Game.SetProperty("EBG2WinTurn",turn)
 end
end
GameEvents.OnGameTurnStarted.Add(run)
print("[EBG] Economy loaded")
