local SNL, _, E = unpack(ElvUI_ShadowLight)
local DTP = SNL.Datatexts

-- Current ElvUI owns panel assignment, events, formatting and cleanup. These
-- helpers never replace its callbacks or unregister another provider's events.
function DTP:IsPublic(value)
	return not E:IsSecretValue(value)
end

function DTP:PublicNumber(value)
	return self:IsPublic(value) and type(value) == 'number' and value == value and value >= 0 and value < math.huge
end

function DTP:LabelPrefix(config, default, icon)
	if config.noLabel then
		return ''
	end

	local label = config.label
	if icon and config.useIcon then
		label = icon
	elseif label == '' then
		label = default
	end
	return label and label .. ': ' or ''
end

function DTP:ForUpdateAll()
	if self.Social and type(self.Social.UpdateAll) == 'function' then
		self.Social:UpdateAll()
	end
	if E.DataTexts and E.DataTexts.ForceUpdate_DataText then
		E.DataTexts:ForceUpdate_DataText('S&L Time')
	end
end

SNL:RegisterModule(DTP:GetName())
