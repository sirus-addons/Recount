
if false then

function Recount:DPrint(str)
end

--Recount.DPrint = function() end

else

Recount.Debug = true

function Recount:GetDebugFrame()
	for i=1,NUM_CHAT_WINDOWS do
		local windowName = GetChatWindowInfo(i);
		if windowName == "Debug" then
			return getglobal("ChatFrame" .. i)
		end
	end
end

function Recount:DPrint(str)
	local debugframe = Recount:GetDebugFrame()

	if debugframe then
		Recount:Print(debugframe, str)
	end
end

function Recount.TestCLLoad(load)
   local timestamp, eventtype, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags
   
   timestamp = GetTime()
   eventtype = "SWING_DAMAGE"
   if not UnitExists("target") then return end
   srcGUID, srcName, srcFlags = UnitGUID("player"), UnitName("player"), 0x511
   dstGUID, dstName, dstFlags = UnitGUID("target"), UnitName("target"), 0x10a48
   local earg1,earg2,earg3,earg4,earg5,earg6,earg7,earg8,earg9= 158,0,1,0,0,0,nil,nil,nil
   for i=1,load do
      Recount:CombatLogEvent(_,timestamp, eventtype, false, srcGUID, srcName, srcFlags, 0, dstGUID, dstName, dstFlags, 0, earg1,earg2,earg3,earg4,earg5,earg6,earg7,earg8,earg9)
      Recount:CombatLogEvent(_,timestamp, eventtype, false, dstGUID, dstName, dstFlags, 0, srcGUID, srcName, srcFlags, 0, earg1,earg2,earg3,earg4,earg5,earg6,earg7,earg8,earg9)

   end
end
end
