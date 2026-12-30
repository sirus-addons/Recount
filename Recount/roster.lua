-- A quick replacement for what RosterLib-2.1 used to do for us.

local revision = tonumber(string.sub("$Revision: 1123 $", 12, -3))
local Recount = _G.Recount
if Recount.Version < revision then Recount.Version = revision end

local GetNumGroupMembers = GetNumGroupMembers
local GetNumSubgroupMembers = GetNumSubgroupMembers
local IsInRaid = IsInRaid
local UnitAffectingCombat = UnitAffectingCombat
local UnitExists = UnitExists
local UnitName = UnitName
local UnitGUID = UnitGUID

function Recount:GetGroupUnits()
	if IsInRaid() then
		return "raid", "raidpet", GetNumGroupMembers()
	end
	return "party", "partypet", GetNumSubgroupMembers()
end

function Recount:CheckPartyCombatWithPets()
	local unit, pet, count = Recount:GetGroupUnits()
	for i = 1, count do
		if UnitAffectingCombat(unit..i) or UnitAffectingCombat(pet..i) then
			return true
		end
	end

	if UnitAffectingCombat("player") or UnitAffectingCombat("pet") then
		return true
	end

	return false
end

function Recount:GetUnitIDFromName(name)
	local shortName, realm = name:match("^([^-]+)%-(.+)$")
	if realm then
		return Recount:GetPetPrefixUnit(shortName, realm)
	end
	if UnitExists(name) then
		--Recount:Print(name)
		return name
	else
		--Recount:Print(name:lower():sub(1,3))
		local lname = name:lower()
		--Recount:Print(lname)
		if lname:sub(1,3)=="pet" or lname:sub(1,4)=="raid" or lname:sub(1,5)=="party" or lname:sub(1,6)=="player" or lname:sub(1,6)=="target" then
			return Recount:GetPetPrefixUnit(name, realm)
		end
		return nil
	end
end

-- This is a bandaid for Blizz' playername pet* bug for unitids.

function Recount:GetPetPrefixUnit(name, realm)

	if Recount.PlayerName==name and not realm then
		return "player"
	end

	local unit, _, count = Recount:GetGroupUnits()
	for i = 1, count do
		local unitname, unitrealm = UnitName(unit..i)
		if unitname == name and (unitrealm or "") == (realm or "") then
			return unit..i
		end
	end
	return nil
end

function Recount:FindTargetedUnit(name)
	--Let take the early out here (not everywhere that was using this function called the other function and it should be combined)
	if UnitExists(name) then
		return name
	end

	local unit, pet, count = Recount:GetGroupUnits()
	for i = 1, count do
		if name == UnitName(unit..i.."target") then
			return unit..i.."target"
		elseif name == UnitName(pet..i.."target") then
			return pet..i.."target"
		end
	end
	
	if name==UnitName("playertarget") then
		return "playertarget"
	elseif name==UnitName("focus") then
		return "focus"
	end
end

function Recount:FindOwnerPetFromGUID(petName,petGUID)
	if not petGUID or petGUID == "" then return end
	if petGUID == UnitGUID("pet") then
		return UnitName("player"), UnitGUID("player")
	end
	local unit, pet, count = Recount:GetGroupUnits()
	for i = 1, count do
		if petGUID == UnitGUID(pet..i) then
			local name, realm = UnitName(unit..i)
			if name and realm and realm ~= "" then
				name = name .. "-" .. realm
			end
			return name, UnitGUID(unit..i)
		end
	end
end
