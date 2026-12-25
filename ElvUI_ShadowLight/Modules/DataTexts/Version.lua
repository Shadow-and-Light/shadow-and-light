local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts

local function OnEvent(self)
	local config = E.db.snl.dt.version
	local color = self.snlVersionColor or ''
	local elv, snl = tostring(E.version or '?'), tostring(SNL.version or '?')
	if config.noLabel or config.label ~= '' then
		self.text:SetFormattedText('%s%s%s|r / %s%s|r', DTP:LabelPrefix(config), color, elv, color, snl)
	else
		self.text:SetFormattedText('ElvUI v%s%s|r S&L v%s%s|r', color, elv, color, snl)
	end
end

local function OnClick()
	E:ToggleOptions('snl')
end

local function OnEnter(self)
	DT:SetupTooltip(self)
	DT.tooltip:AddDoubleLine('ElvUI ' .. (GAME_VERSION_LABEL or L['Version']), tostring(E.version or '?'))
	DT.tooltip:AddDoubleLine('S&L ' .. (GAME_VERSION_LABEL or L['Version']), tostring(SNL.version or '?'))
	DT.tooltip:AddLine(' ')
	DT.tooltip:AddLine(L['SLE_CONTACTS'])
	DT.tooltip:Show()
end

local function ApplySettings(self, hex)
	self.snlVersionColor = hex or ''
	OnEvent(self)
end

DT:RegisterDatatext('Version', 'S&L', nil, OnEvent, nil, OnClick, OnEnter, nil, L['Version'], nil, ApplySettings)
