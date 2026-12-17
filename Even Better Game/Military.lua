-- Bonus progress on the active build, once per city per global turn.
-- Use the city's yield before unit-specific bonuses. Leave normal production intact.
local function award(city,turn)
 if city:GetProperty("EBGTrainingTurn")==turn then return end
 local queue=city:GetBuildQueue()
 if not queue then return end
 local key,other=queue:CurrentlyBuilding()
 local unit=(key and GameInfo.Units[key]) or (other and GameInfo.Units[other])
 if not unit and queue.GetCurrentProductionTypeHash then
  local hash=queue:GetCurrentProductionTypeHash()
  if hash then unit=GameInfo.Units[hash] end
 end
 if not unit or unit.Cost<=0 or unit.CanTrain==false or unit.CanTrain==0 or
    string.sub(unit.UnitType,1,10)=="UNIT_HERO_" then return end
 if unit.Combat<=0 and unit.RangedCombat<=0 and unit.Bombard<=0 and
    unit.FormationClass~="FORMATION_CLASS_SUPPORT" then return end
 local production=math.max(0,city:GetYield(GameInfo.Yields.YIELD_PRODUCTION.Index))
 -- Carry fractions on the same unit type only, avoiding rounding up small cities.
 local carry="EBGTraining_"..unit.UnitType
 local amount=production*math.min(100,production)/100+(city:GetProperty(carry) or 0)
 local whole=math.floor(amount+0.0000001)
 city:SetProperty("EBGTrainingTurn",turn)
 city:SetProperty(carry,math.max(0,amount-whole))
 if whole>0 then queue:AddProgress(whole) end
end

GameEvents.OnGameTurnStarted.Add(function()
 local turn=Game.GetCurrentGameTurn()
 local ids=PlayerManager.GetAliveMajorIDs()
 table.sort(ids)
 for _,id in ipairs(ids) do
  for _,city in Players[id]:GetCities():Members() do award(city,turn) end
 end
end)
print("[EBG] Progressive military production loaded")
