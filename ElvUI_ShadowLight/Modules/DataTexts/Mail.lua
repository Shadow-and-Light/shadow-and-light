local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts
local icon = [[|TInterface\MINIMAP\TRACKING\Mailbox.blp:14:14|t]]

local function MailState()
	if type(HasNewMail) ~= 'function' then
		return
	end
	local value = HasNewMail()
	if DTP:IsPublic(value) then
		if value == nil then
			return false
		end -- legacy native truthy/nil convention
		if type(value) == 'boolean' then
			return value
		end
	end
end

local function OnEvent(self)
	local hasMail = MailState()
	local label = hasMail == nil and '?' or (hasMail and icon .. L['New Mail'] or L['No Mail'])
	self.text:SetFormattedText('%s%s|r', self.snlMailColor or '', label)
end

-- Kept for the existing minimap option caller. Native mail-frame ownership is
-- intentionally not acquired by a datatext or inferred from another addon.
function DTP:MailUp()
	DT:ForceUpdate_DataText('S&L Mail')
end

local function OnEnter(self)
	DT:SetupTooltip(self)
	local hasMail = MailState()
	DT.tooltip:AddLine(hasMail and HAVE_MAIL_FROM or MAIL_LABEL, 1, 1, 1)
	if hasMail and type(GetLatestThreeSenders) == 'function' then
		local one, two, three = GetLatestThreeSenders()
		for _, sender in pairs({ one, two, three }) do
			if DTP:IsPublic(sender) and type(sender) == 'string' then
				DT.tooltip:AddLine(sender)
			end
		end
	end
	DT.tooltip:Show()
end

local function ApplySettings(self, hex)
	self.snlMailColor = hex or ''
	OnEvent(self)
end

DT:RegisterDatatext(
	'S&L Mail',
	'S&L',
	{ 'MAIL_INBOX_UPDATE', 'UPDATE_PENDING_MAIL', 'MAIL_CLOSED', 'MAIL_SHOW' },
	OnEvent,
	nil,
	nil,
	OnEnter,
	nil,
	nil,
	nil,
	ApplySettings
)
