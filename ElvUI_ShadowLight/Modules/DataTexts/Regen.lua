local SNL, _, E = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts
local events = { 'UNIT_STATS', 'UNIT_AURA', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED', 'PLAYER_TALENT_UPDATE' }

local function OnEvent(self, event, unit)
	local publicUnit = DTP:IsPublic(unit)
	if publicUnit and unit ~= nil and unit ~= 'player' then
		return
	end

	local config = E.db.snl.dt.regen
	local prefix = DTP:LabelPrefix(config, config.short and 'Mp5' or MANA_REGEN)
	local amount = '?'
	if publicUnit and type(GetManaRegen) == 'function' then
		local rate, casting = GetManaRegen()
		if InCombatLockdown() then
			rate = casting
		end
		if DTP:PublicNumber(rate) and rate <= 1e100 then
			local value = rate * 5
			amount = config.short and E:ShortValue(value) or string.format('%.2f', value)
		end
	end
	self.text:SetText(prefix .. (self.snlRegenColor or '') .. amount .. '|r')
end

local function ApplySettings(self, hex)
	self.snlRegenColor = hex or ''
	OnEvent(self)
end

DT:RegisterDatatext('S&L Mana Regen', 'S&L', events, OnEvent, nil, nil, nil, nil, nil, nil, ApplySettings)
