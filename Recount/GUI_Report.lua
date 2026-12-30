local AceLocale = LibStub("AceLocale-3.0")
local L = AceLocale:GetLocale( "Recount" )
local me={}

local revision = tonumber(string.sub("$Revision: 1067 $", 12, -3))
local Recount = _G.Recount
if Recount.Version < revision then Recount.Version = revision end

local ReportLocations={
	{L["Say"],"SAY"},
	{L["Party"],"PARTY",function() return IsInGroup(LE_PARTY_CATEGORY_HOME) end},
	{L["Instance"],"INSTANCE_CHAT",function() return IsInGroup(LE_PARTY_CATEGORY_INSTANCE) end},
	{L["Raid"],"RAID",function() return IsInRaid(LE_PARTY_CATEGORY_HOME) end},
	{L["Guild"],"GUILD",IsInGuild},
	{L["Officer"],"OFFICER",IsInGuild},
	{L["Whisper"],"WHISPER"},
	{L["Whisper Target"],"WHISPER2"}
}

local ReportList

local function WhisperTarget()
	if not UnitExists("target") or not UnitIsPlayer("target") then return end
	local name, realm = UnitName("target")
	if not name or name == "" or name == UNKNOWNOBJECT then return end
	if realm and realm ~= "" and not name:find("-", 1, true) then name = name .. "-" .. realm end
	return UnitGUID("target"), name
end

function Recount:ReportDestination(loc, recipient, channel)
	loc = type(loc) == "string" and string.upper(loc)
	if loc == "CHANNEL" then
		local channels = {GetChannelList()}
		for i = 1, #channels, 2 do
			if channels[i] == recipient and channels[i+1] == channel and channel then
				return loc, recipient
			end
		end
	elseif loc == "WHISPER" then
		local name = type(recipient) == "string" and strtrim(recipient)
		if name and name ~= "" and not name:find("%c") then return loc, name end
	elseif loc ~= "WHISPER2" then
		for _, option in ipairs(ReportLocations) do
			if loc == option[2] and (not option[3] or option[3]()) then return loc end
		end
	end
	self:Print(L["Select a report destination again."])
end

local function DetailSelection()
	local window = Recount.DetailWindow
	if me.Title ~= "Detail" or not window or not window:IsVisible() then return end
	if window.SummaryEnabled then
		return window.SummaryTitle, window.SummaryMode.Selected
	elseif window.DeathMode:IsVisible() then
		local deaths = window.DeathMode
		return deaths.WhosDeaths, deaths.Data and deaths.Data[deaths.SelectedNum]
	elseif window.PieMode:IsVisible() then
		local pie = window.PieMode
		local entry = window.Locked and pie.UpperTable and pie.UpperTable[pie.Selected]
		return window.TitleText, entry and entry[1]
	end
end

function me:CreateReportList()
	ReportList={}

	for _,v in ipairs(ReportLocations) do
		if type(v[3])=="function" and v[3]() then
			table.insert(ReportList,{v[1],v[2]})
		elseif type(v[3])~="function" then
			table.insert(ReportList,{v[1],v[2]})
		end
	end

	local channels={GetChannelList()}

	for i=1,table.getn(channels)/2 do
		table.insert(ReportList,{channels[i*2-1]..". "..channels[i*2],"CHANNEL",channels[i*2-1],channels[i*2]})
	end
end

function me:UncheckAll()
	for _,v in ipairs(me.Rows) do
		v.Enabled:SetChecked(false)
	end
end

function me:AddRow()
	local CurRow=me.NumRows+1
	local Row=CreateFrame("Frame",nil,me.ReportWindow)

	Row:SetPoint("TOP",me.ReportWindow,"TOP",0,-34-36-18*CurRow)

	Row:SetHeight(16)
	Row:SetWidth(180)

	Row.Text=Row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
	Row.Text:SetPoint("LEFT",Row,"LEFT",0,0)
	Row.Text:SetText("")
	Recount:AddFontString(Row.Text)

	Row.Enabled=CreateFrame("CheckButton",nil,Row)
	Row.Enabled:SetPoint("RIGHT",Row,"RIGHT",-4,0)
	Row.Enabled:SetWidth(16)
	Row.Enabled:SetHeight(16)
	Row.Enabled.id=CurRow
	Row.Enabled:SetScript("OnClick",function(this)
		local selected = this:GetChecked()
		me:UncheckAll()
		me.Selected, me.targetGUID, me.targetName = nil, nil, nil
		if selected then
			this:SetChecked(true)
			local route = ReportList[this.id]
			if route[2] == "WHISPER2" then
				me.targetGUID, me.targetName = WhisperTarget()
			elseif route[2] ~= "WHISPER" then
				me.Selected = route[1]
			end
		end
	end)
	Row.Enabled:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
	Row.Enabled:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
	Row.Enabled:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
	Row.Enabled:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
	Row.Enabled:Show()

	table.insert(me.Rows,Row)

	me.NumRows=CurRow
end

function me:UpdateReportWindow()
	local Amount, Row
	me:CreateReportList()
	Amount=table.getn(ReportList)


	for i=me.NumRows+1,Amount do
		me:AddRow()
	end

	for i=1,Amount do
		Row=me.Rows[i]
		Row.Text:SetText(ReportList[i][1])
		if me.Selected~=nil and ReportList[i][1]==me.Selected then
			Row.Enabled:SetChecked(true)
		else
			Row.Enabled:SetChecked(false)
		end
		Row:Show()
	end

	for i=Amount+1,me.NumRows do
		me.Rows[i].Enabled:SetChecked(false)
		me.Rows[i]:Hide()
	end

	me.ReportWindow:SetHeight(118+20+18*Amount)

	if me.Title then
		me.ReportWindow.Title:SetText(L["Report Data"].." - "..L[me.Title])
	end
end

function me:CreateReportWindow()
	me.ReportWindow=Recount:CreateFrame("Recount_ReportWindow",L["Report Data"],116,200)

	local theFrame=me.ReportWindow
	theFrame:HookScript("OnHide", function()
		me.profile, me.owner, me.combatants = nil, nil, nil
		me.subject, me.selection, me.targetGUID, me.targetName = nil, nil, nil, nil
	end)

	if me.Title then
		theFrame.Title:SetText(L["Report Data"].." - "..L[me.Title])
	end

	theFrame.Whisper=CreateFrame("EditBox",nil,theFrame, "InputBoxTemplate")
	theFrame.Whisper:SetWidth(120)
	theFrame.Whisper:SetHeight(13)
	theFrame.Whisper:SetPoint("BOTTOMLEFT",theFrame,"BOTTOM",-32,34)
	theFrame.Whisper:SetAutoFocus(false)

	theFrame.WhisperText=theFrame:CreateFontString(nil,"OVERLAY","GameFontNormal")
	theFrame.WhisperText:SetText(L["Whisper"]..":")
	theFrame.WhisperText:SetPoint("RIGHT",theFrame.Whisper,"LEFT",-8,0)
	Recount:AddFontString(theFrame.WhisperText)



	theFrame.ReportTitle=theFrame:CreateFontString(nil,"OVERLAY","GameFontNormal")
	theFrame.ReportTitle:SetPoint("TOPLEFT",theFrame,"TOPLEFT",6,-34-40)
	theFrame.ReportTitle:SetText(L["Report To"])
	Recount:AddFontString(theFrame.ReportTitle)

	theFrame.ReportButton=CreateFrame("Button",nil,theFrame,"OptionsButtonTemplate")
	theFrame.ReportButton:SetWidth(90)
	theFrame.ReportButton:SetHeight(24)
	theFrame.ReportButton:SetPoint("BOTTOM",theFrame,"BOTTOM",0,4)
	theFrame.ReportButton:SetScript("OnClick",function() if me:SendReport() then theFrame:Hide() end end)
	theFrame.ReportButton:SetText(L["Report"])

	local slider = CreateFrame("Slider", "Recount_ReportWindow_Slider", theFrame,"OptionsSliderTemplate")
	theFrame.slider=slider
	slider:SetOrientation("HORIZONTAL")
	slider:SetMinMaxValues(1, 25)
	slider:SetValueStep(1)
	slider:SetValue(Recount.db.profile.ReportLines or 10)
	slider:SetWidth(180)
	slider:SetHeight(16)
	slider:SetPoint("TOP", theFrame, "TOP", 0, -46)
	slider:SetScript("OnValueChanged",function(this) Recount.db.profile.ReportLines=this:GetValue(); getglobal(this:GetName().."Text"):SetText(L["Report Top"]..": "..this:GetValue()) end)
	getglobal(slider:GetName().."High"):SetText("25");
	getglobal(slider:GetName().."Low"):SetText("1");
	getglobal(slider:GetName().."Text"):SetText(L["Report Top"]..": "..slider:GetValue())

	theFrame:Hide()

	me.Rows={}
	me.NumRows=0

	--Need to add it to our window ordering system
	Recount:AddWindow(theFrame)
end

function me:SendReport()
	local profile = Recount.db.profile
	local subject, selection = DetailSelection()
	if profile ~= me.profile or profile.CurDataSet ~= me.dataset or profile.MainWindowMode ~= me.mode
		or Recount.db2.FightNum ~= me.fight or Recount.db2.combatants ~= me.combatants
		or subject ~= me.subject or selection ~= me.selection
		or me.Title == "Detail" and (not subject or me.owner ~= me.combatants[Recount.MainWindow.Selected]) then
		Recount:Print(L["The report selection has changed. Open the report again."])
		return
	end

	local destination
	for index, row in ipairs(me.Rows) do
		if row.Enabled:GetChecked() then
			if destination or not ReportList[index] then return end
			destination = ReportList[index]
		end
	end
	if not destination then
		Recount:Print(L["Select a report destination again."])
		return
	end

	local loc, recipient, channel = destination[2], destination[3], destination[4]
	if loc == "WHISPER" then
		recipient = me.ReportWindow.Whisper:GetText()
	elseif loc == "WHISPER2" then
		local guid, name = WhisperTarget()
		if not guid or guid ~= me.targetGUID or name ~= me.targetName then
			Recount:Print(L["Select a report destination again."])
			return
		end
		loc, recipient = "WHISPER", name
	end
	loc, recipient = Recount:ReportDestination(loc, recipient, channel)
	if not loc then return end
	return Recount:ReportFunc(me.ReportWindow.slider:GetValue(), loc, recipient, channel) ~= false
end

function Recount:ShowReport(Title,ReportFunc)
	me.Title=Title
	if me.ReportWindow==nil then
		me:CreateReportWindow()
	end

	
	me.profile = Recount.db.profile
	me.dataset, me.mode = me.profile.CurDataSet, me.profile.MainWindowMode
	me.fight, me.combatants = Recount.db2.FightNum, Recount.db2.combatants
	me.owner = Title == "Detail" and me.combatants[Recount.MainWindow.Selected]
	me.subject, me.selection = DetailSelection()
	me.targetGUID, me.targetName = nil, nil
	me:UpdateReportWindow()
	me.ReportWindow:Show()
	Recount.ReportFunc=ReportFunc
end