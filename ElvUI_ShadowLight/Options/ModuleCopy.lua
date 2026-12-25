local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local sourceName, targetName, section = nil, nil, 'all'
local pending
local labels = {
	actionbar = 'ActionBars',
	afk = 'AFK Mode',
	armory = 'Armory Mode',
	backgrounds = 'Backgrounds',
	bags = 'Bags',
	blizzard = 'Blizzard',
	chat = 'Chat',
	databars = 'DataBars',
	dt = 'DataTexts',
	equip = 'Equipment Manager',
	friendsList = 'SNL_FRIENDS_LIST',
	legacy = 'Legacy',
	lfr = 'LFR Lockout',
	locationPanel = 'Location Panel',
	loot = 'Loot',
	media = 'Media',
	minimap = 'Minimap',
	misc = 'Viewport',
	nameplates = 'NamePlates',
	objectiveTracker = 'Objective Tracker',
	professions = 'Professions',
	pvp = 'PvP',
	raidmarkers = 'Raid Markers',
	skins = 'Skins',
	tooltip = 'Tooltip',
	uibuttons = 'UI Buttons',
	unitframe = 'UnitFrames',
}
local function Sections()
	local choices = { all = L["SNL_COPY_ALL"] }
	for key, label in pairs(labels) do
		if P.snl and type(P.snl[key]) == 'table' then
			choices[key] = L[label]
		end
	end
	return choices
end
local function Current()
	local data = E.data
	if data and type(data.GetCurrentProfile) == 'function' then
		return data:GetCurrentProfile()
	end
end
local function Valid()
	return sourceName
		and targetName
		and sourceName ~= targetName
		and SNL:GetSettingsCopyProfiles(true)[sourceName]
		and SNL:GetSettingsCopyProfiles(false)[targetName]
		and Sections()[section]
end
local function configTable()
	if not SNL.initialized then
		return
	end
	sourceName = sourceName or Current()
	targetName = targetName or Current()
	E.Options.args.snl.args.profileCopy = ACH:Group(L["Profile"], nil, 90)
	E.Options.args.snl.args.profileCopy.args.description = ACH:Description(L["SNL_COPY_DESC"], 1)
	E.Options.args.snl.args.profileCopy.args.source = ACH:Select(
		L["Copy From"],
		nil,
		2,
		function()
			return SNL:GetSettingsCopyProfiles(true)
		end,
		nil,
		nil,
		function()
			return sourceName
		end,
		function(_, value)
			sourceName = value
		end
	)
	E.Options.args.snl.args.profileCopy.args.target = ACH:Select(
		L["Copy To"],
		nil,
		3,
		function()
			return SNL:GetSettingsCopyProfiles(false)
		end,
		nil,
		nil,
		function()
			return targetName
		end,
		function(_, value)
			targetName = value
		end
	)
	E.Options.args.snl.args.profileCopy.args.section = ACH:Select(L["SNL_COPY_MODULE"], nil, 4, Sections, nil, nil, function()
		return section
	end, function(_, value)
		section = value
	end)
	E.Options.args.snl.args.profileCopy.args.apply = ACH:Execute(
		L["SNL_COPY_APPLY"],
		nil,
		5,
		function()
			local confirmed = pending
			pending = nil
			if not confirmed then
				SNL:Print(L["SNL_COPY_FAILED"], 'warning')
				return
			end
			local ok, reason = SNL:CopyProfileSettings(confirmed.source, confirmed.target, confirmed.section)
			if not ok then
				SNL:Print(L["SNL_COPY_FAILED"], 'warning')
			elseif reason == 'refresh-failed' then
				SNL:Print(L["SNL_COPY_REFRESH_FAILED"], 'warning')
			end
		end,
		nil,
		function()
			pending = { source = sourceName, target = targetName, section = section }
			return string.format(L["SNL_COPY_CONFIRM"], Sections()[section] or '', sourceName or '', targetName or '')
		end,
		nil,
		nil,
		nil,
		function()
			return not Valid() or InCombatLockdown()
		end
	)
end
tinsert(SNL.Configs, configTable)
