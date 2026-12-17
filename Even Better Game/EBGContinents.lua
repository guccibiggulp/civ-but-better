include "Continents"
local baseMap=GenerateMap
local jungle=GameInfo.Features.FEATURE_JUNGLE.Index
local desert=GameInfo.Terrains.TERRAIN_DESERT.Index
local oil=GameInfo.Resources.RESOURCE_OIL.Index
local function basin(p)
 if p:GetTerrainType()==desert then return true end
 if p:GetFeatureType()~=jungle then return false end
 local n=0
 for d=0,5 do
  local q=Map.GetAdjacentPlot(p:GetX(),p:GetY(),d)
  if q and q:GetFeatureType()==jungle then n=n+1 end
 end
 return n>=2
end
function GenerateMap()
 baseMap()
 local w,h=Map.GetGridSize()
 local bad,choices={},{}
 for i=0,w*h-1 do
  local p=Map.GetPlotByIndex(i)
  if p:GetResourceType()==oil then
   if not basin(p) then table.insert(bad,p) end
  elseif p:GetResourceType()==-1 and basin(p) and ResourceBuilder.CanHaveResource(p,oil) then
   table.insert(choices,p)
  end
 end
 for _,p in ipairs(bad) do
  ResourceBuilder.SetResourceType(p,-1)
  if #choices>0 then
   local n=TerrainBuilder.GetRandomNumber(#choices,"EBG oil basin")+1
   ResourceBuilder.SetResourceType(table.remove(choices,n),oil,1)
  end
 end
 print("[EBG] Oil deposits outside basins",#bad)
end
