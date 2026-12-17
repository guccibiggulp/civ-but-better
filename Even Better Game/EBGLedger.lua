local function refresh()
 local id=Game.GetLocalPlayer()
 local p=Players[id]
 if not p then Controls.Panel:SetHide(true) return end
 local winner=Game.GetProperty("EBG2Winner")
 local title="Economic Victory"
 if winner~=nil then
  title=winner==id and "Economic Victory  •  You prevail" or "Economic Victory  •  Player "..winner
 end
 Controls.Title:SetText(title)
 Controls.Summary:SetText(p:GetProperty("EBGLedger") or "The ledger updates at the start of each turn.")
end
Controls.Open:RegisterCallback(Mouse.eLClick,function()
 Controls.Panel:SetHide(not Controls.Panel:IsHidden())
 refresh()
end)
Controls.Close:RegisterCallback(Mouse.eLClick,function() Controls.Panel:SetHide(true) end)
Events.LocalPlayerTurnBegin.Add(function()
 refresh()
 local notices={}
 for _,id in ipairs(PlayerManager.GetAliveMajorIDs()) do
  local p=Players[id]
  if p:GetProperty("EBGReady")==1 and p:GetProperty("EBGHold")==0 then
   local viewer=Players[Game.GetLocalPlayer()]
   local known=id==Game.GetLocalPlayer() or (viewer and viewer:GetDiplomacy():HasMet(id))
   local name=known and Locale.Lookup(PlayerConfigurations[id]:GetCivilizationDescription()) or "An unmet civilization"
   table.insert(notices,name.." can win in "..p:GetProperty("EBGTarget").." turns.")
  end
 end
 if #notices>0 then
  Controls.Title:SetText("Economic victory imminent")
  Controls.Summary:SetText(table.concat(notices,"[NEWLINE]").."[NEWLINE]Break a requirement to reset the countdown.")
  Controls.Panel:SetHide(false)
 end
 if Game.GetProperty("EBG2WinTurn")==Game.GetCurrentGameTurn() then Controls.Panel:SetHide(false) end
end)
local function record(label,id)
 print("[EBG Network]",Game.GetCurrentGameTurn(),label,id)
end
Events.MultiplayerPostPlayerDisconnected.Add(function(id) record("disconnected",id) end)
Events.MultiplayerPlayerConnected.Add(function(id) record("connected",id) end)
Events.LocalPlayerTurnBegin.Add(function()
 if GameConfiguration.IsAnyMultiplayer() and Network.IsPlayerResyncing then
  for _,id in ipairs(PlayerManager.GetAliveMajorIDs()) do
   if Network.IsPlayerResyncing(id) then record("resync",id) end
  end
 end
end)
print("[EBG] Ledger loaded")
local auto,missing,last=false,nil,-100
local function client()
 return GameConfiguration.IsAnyMultiplayer() and Network.IsInSession() and Network.RequestSnapshot
  and Network.GetGameHostPlayerID()~=Network.GetLocalPlayerID()
end
local function request()
 if not client() then return end
 local turn=Game.GetCurrentGameTurn()
 local host=Network.GetGameHostPlayerID()
 if not Network.IsPlayerConnected(host) or Network.IsPlayerResyncing(Network.GetLocalPlayerID()) then
  Controls.SyncText:SetText("Waiting for connection")
 elseif turn==last then Controls.SyncText:SetText("Already requested")
 else
  last=turn
  record("request snapshot",host)
  Network.RequestSnapshot()
  Controls.SyncText:SetText("Snapshot requested")
 end
end
Controls.Snapshot:RegisterCallback(Mouse.eLClick,request)
Controls.Auto:RegisterCallback(Mouse.eLClick,function()
 auto=not auto
 missing=nil
 Controls.AutoText:SetText(auto and "Auto recovery ON" or "Auto recovery OFF")
end)
Events.LocalPlayerTurnBegin.Add(function()
 Controls.Snapshot:SetHide(not client())
 Controls.Auto:SetHide(not client())
 Controls.SyncText:SetText("Request host snapshot")
 if client() and Network.GetPingTime then record("host ping",Network.GetPingTime(Network.GetGameHostPlayerID())) end
end)
Events.MultiplayerPrePlayerDisconnected.Add(function(id)
 if auto and client() and id==Network.GetGameHostPlayerID() then missing=id end
end)
Events.MultiplayerPlayerConnected.Add(function(id)
 if auto and missing and missing==id then
  missing=nil
  if client() and id==Network.GetGameHostPlayerID() then request() end
 end
end)
