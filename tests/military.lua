local tick,turn,total=nil,0,0
GameEvents={OnGameTurnStarted={Add=function(f)tick=f end}}
Game={GetCurrentGameTurn=function()return turn end}
local city={}
function city:GetProperty(k)return self[k] end
function city:SetProperty(k,v)self[k]=v end
function city:GetBuildQueue()return self end
function city:CurrentlyBuilding()return self.active end
function city:GetYield()return self.production end
function city:AddProgress(n)total=total+n end
function city:GetCities()return self end
function city:Members()return ipairs({self})end
Players={[1]=city}
PlayerManager={GetAliveMajorIDs=function()return {1}end}
local function unit(name,combat,form)
 return {UnitType=name,Combat=combat,RangedCombat=0,Bombard=0,FormationClass=form,Cost=80,CanTrain=true}
end
GameInfo={Yields={YIELD_PRODUCTION={Index=1}},Units={
 UNIT_WARRIOR=unit("UNIT_WARRIOR",20),UNIT_MEDIC=unit("UNIT_MEDIC",0,"FORMATION_CLASS_SUPPORT"),
 UNIT_SETTLER=unit("UNIT_SETTLER",0),UNIT_HERO_TEST=unit("UNIT_HERO_TEST",50)}}
dofile("Even Better Game/Military.lua")
local function check(name,prod,n,extra)
 city.active=name
 city.production=prod
 total=0
 for i=1,n do turn=turn+1 tick() tick() end
 assert(total==extra,tostring(name).." at "..prod.." awarded "..total)
end
for _,v in ipairs({{5,1},{10,4},{20,16},{30,36},{50,100},{100,400},{150,600}}) do
 check("UNIT_WARRIOR",v[1],4,v[2])
end
check("UNIT_MEDIC",50,1,25)
check("UNIT_SETTLER",120,1,0)
check("UNIT_HERO_TEST",120,1,0)
check("BUILDING_BANK",100,1,0)
check(nil,100,1,0)
print("PASS: progressive production, cap, fractions, duplicate ticks and build eligibility")
