-- Elsia: For delete on instance entry
-- Deletes data whenever a new, not the same instance is entered. This should safe-guard against corpse-run-reenters and the like.
local revision = tonumber(string.sub("$Revision: 1115 $", 12, -3))
local Recount = _G.Recount
if Recount.Version < revision then Recount.Version = revision end

local UnitIsGhost = UnitIsGhost
local function GetGroupState()
	local raid = IsInRaid() and not IsInScenarioGroup() or false
	return raid, not raid and IsInGroup() or false
end

function Recount:DetectInstanceChange() -- Elsia: With thanks to Loggerhead

--	local zone = GetRealZoneText()
 	local zone = GetInstanceInfo() -- Elsia; GetInstanceInfo() is robust at PEW!

	if zone == nil or zone == "" then
		-- zone hasn't been loaded yet, try again in 5 secs.
		self:ScheduleTimer("DetectInstanceChange",5)
		return
	end

	if UnitIsGhost("player") then
		return
	end
	Recount:UpdateZoneGroupFilter()

	if not Recount.db.profile.AutoDeleteNewInstance then return end
	
	local ct = 0; for k,v in pairs(Recount.db2.combatants) do ct = ct + 1; break; end
	if ct==0 then -- Elsia: Already deleted
		return
	end

	local inInstance, instanceType = IsInInstance()
	
	if inInstance and (not Recount.db.profile.DeleteNewInstanceOnly or Recount.db.profile.LastInstanceName ~= zone) and Recount.CurrentDataCollect then
		if Recount.db.profile.ConfirmDeleteInstance == true then
--			Recount:DPrint("Instance based deletion: Old: "..Recount.db.profile.LastInstanceName.." New: "..zone)
			Recount:ShowReset() -- Elsia: Confirm & Delete!
		else
			Recount:ResetData()		-- Elsia: Delete!
		end
		Recount.db.profile.LastInstanceName = zone -- Elsia: We'll set the instance even if the user opted to not delete...
	end
end

-- Elsia: For delete on join raid/group

function Recount:PartyMembersChanged()

	local hasData = next(Recount.db2.combatants) ~= nil
	local raid, party = GetGroupState()
	local joinedRaid = raid and not Recount.inRaid
	local joinedParty = party and not Recount.inGroup
	local changed = raid ~= Recount.inRaid or party ~= Recount.inGroup
	Recount.inRaid, Recount.inGroup = raid, party
	if changed then
		Recount:UpdateZoneGroupFilter()
	end

	if hasData and Recount.db.profile.DeleteJoinRaid and joinedRaid and Recount.CurrentDataCollect then
		if Recount.db.profile.ConfirmDeleteRaid then
--			Recount:DPrint("Raid based deletion")
			Recount:ShowReset() -- Elsia: Confirm & Delete!
		else
			Recount:ResetData()		-- Elsia: Delete!
		end
	end

	if hasData and Recount.db.profile.DeleteJoinGroup and joinedParty and Recount.CurrentDataCollect then
		if Recount.db.profile.ConfirmDeleteGroup then
--			Recount:DPrint("Group based deletion")
			Recount:ShowReset() -- Elsia: Confirm & Delete!
		else
			Recount:ResetData()		-- Elsia: Delete!
		end
	end

	if (joinedRaid or joinedParty) and Recount.db.profile.EnableSync then
		Recount:RequestVersion()
	end
	
	if Recount.GroupCheck then Recount:GroupCheck() end -- Elsia: Reevaluate group flagging on group changes.
end

function Recount:InitPartyBasedDeletion()
	Recount.inRaid, Recount.inGroup = GetGroupState()
	Recount:RegisterEvent("GROUP_ROSTER_UPDATE","PartyMembersChanged")
	Recount:UpdateZoneGroupFilter()
end

function Recount:ReleasePartyBasedDeletion()
	Recount:UpdateZoneGroupFilter()
end
