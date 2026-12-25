local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local FL, ACH = SNL.FriendsList, E.Libs.ACH

local function Get(info)
	return E.db.snl.friendsList[info[#info]]
end

local function Set(info, value)
	E.db.snl.friendsList[info[#info]] = value
	if info[#info] == 'enable' then FL:ForUpdateAll() else FL:Refresh() end
end

local function Disabled()
	return not E.db.snl.friendsList.enable
end

local function Color(label, order, disabled)
	return ACH:Color(label, nil, order, nil, nil, function(info)
		local key = info[#info]
		local color, default = E.db.snl.friendsList[key], P.snl.friendsList[key]
		return color.r, color.g, color.b, nil, default.r, default.g, default.b
	end, function(info, r, g, b)
		local color = E.db.snl.friendsList[info[#info]]
		color.r, color.g, color.b = r, g, b
		FL:Refresh()
	end, disabled)
end

local function FontOptions(label, order, key, maximum)
	local group = ACH:Group(label, nil, order, nil, function(info)
		return E.db.snl.friendsList[key][info[#info]]
	end, function(info, value)
		E.db.snl.friendsList[key][info[#info]] = value
		FL:UpdateFonts()
		FL:Refresh()
	end)
	group.inline = true
	group.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	group.args.fontSize = ACH:Range(L['Font Size'], nil, 2, { min = 8, max = maximum, step = 1 })
	group.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 3)
	return group
end

local function FactionStyles()
	local styles = { blizzard = 'Blizzard', ['releaf-flat'] = 'Releaf', sltheme = 'S&L' }
	for key, label in pairs(styles) do
		styles[key] = FL:FactionIcon(key, 'Alliance', 16) .. ' ' .. FL:FactionIcon(key, 'Horde', 16) .. '  ' .. label
	end
	styles.NONE = L['None']
	return styles
end

local function StatusDisabled()
	return Disabled() or E.db.snl.friendsList.statusStyle == 'BLIZZARD'
end

local function Build()
	if not SNL.initialized then return end
	local options = ACH:Group(L['SNL_FRIENDS_LIST'], nil, 1, 'tab')
	E.Options.args.snl.args.modules.args.friendsList = options
	local args = options.args
	args.enable = ACH:Toggle(L['Enable'], L['SNL_FRIENDS_ENABLE_DESC'], 1, nil, nil, nil, Get, Set)
	args.dataText = ACH:Execute(L['SNL_FRIENDS_DATATEXT'], nil, 2, function()
		E.Libs.AceConfigDialog:SelectGroup('ElvUI', 'snl', 'modules', 'datatext', 'slfriends')
	end)

	args.display = ACH:Group(L['Display'], nil, 10, nil, Get, Set, Disabled)
	local display = args.display.args
	display.nameMode = ACH:Select(L['SNL_FRIENDS_NAME_MODE'], L['SNL_FRIENDS_NAME_DESC'], 1, {
		CHARACTER_FIRST = L['SNL_FRIENDS_CHARACTER_FIRST'],
		BATTLETAG_FIRST = L['SNL_FRIENDS_BTAG_FIRST'],
		CHARACTER_ONLY = L['SNL_FRIENDS_CHARACTER_ONLY'],
	})
	display.hideRealID = ACH:Toggle(L['SNL_SOCIAL_HIDE_REAL_ID'], L['SNL_FRIENDS_PRIVACY_DESC'], 2)
	display.showLastOnline = ACH:Toggle(L['SNL_FRIENDS_LAST_ONLINE'], nil, 3)
	display.notes = ACH:Select(L['SNL_FRIENDS_NOTES'], nil, 4, {
		HIDDEN = L['Hide'], TOOLTIP = L['SNL_FRIENDS_TOOLTIP_ONLY'], INLINE = L['SNL_FRIENDS_INLINE'],
	})
	display.wow = ACH:Header(L['SNL_FRIENDS_WOW'], 10)
	display.showProject = ACH:Toggle(L['SNL_FRIENDS_PROJECT'], nil, 11)
	display.showRealm = ACH:Toggle(L['SNL_FRIENDS_REALM'], nil, 12)
	display.classColor = ACH:Toggle(L['SNL_FRIENDS_CLASS_COLOR'], nil, 13)
	display.levelColor = ACH:Toggle(L['SNL_FRIENDS_LEVEL_COLOR'], nil, 14)
	display.zoneColor = ACH:Toggle(L['SNL_FRIENDS_ZONE_COLOR'], L['SNL_FRIENDS_ZONE_DESC'], 15)
	display.highlightZone = ACH:Toggle(L['SNL_FRIENDS_SAME_ZONE'], nil, 16)
	display.highlightGroup = ACH:Toggle(L['SNL_FRIENDS_PARTY'], nil, 17)

	args.appearance = ACH:Group(L['SNL_FRIENDS_APPEARANCE'], nil, 20, nil, Get, Set, Disabled)
	local appearance = args.appearance.args
	appearance.gameIcon = ACH:Select(L['SNL_FRIENDS_GAME_ICON'], nil, 1, {
		BLIZZARD = 'Blizzard', MONOCHROME = L['SNL_FRIENDS_MONOCHROME'], HIDDEN = L['Hide'],
	})
	appearance.factionIcon = ACH:Select(L['Faction Icon'], nil, 2, FactionStyles)
	appearance.noteColor = Color(L['SNL_FRIENDS_NOTE_COLOR'], 3, function()
		return Disabled() or E.db.snl.friendsList.notes == 'HIDDEN'
	end)
	appearance.name = FontOptions(L['SNL_FRIENDS_NAME_FONT'], 10, 'name', 18)
	appearance.info = FontOptions(L['SNL_FRIENDS_INFO_FONT'], 11, 'info', 16)
	appearance.status = ACH:Header(L['SNL_FRIENDS_STATUS'], 20)
	appearance.statusStyle = ACH:Select(L['Style'], nil, 21, {
		BLIZZARD = 'Blizzard', STRIPE = L['SNL_FRIENDS_STRIPE'], TINT = L['SNL_FRIENDS_TINT'],
	})
	appearance.online = Color(_G.FRIENDS_LIST_ONLINE or L['SNL_FRIENDS_ONLINE'], 22, StatusDisabled)
	appearance.away = Color(_G.FRIENDS_LIST_AWAY or L['SNL_FRIENDS_AWAY'], 23, StatusDisabled)
	appearance.busy = Color(_G.FRIENDS_LIST_BUSY or L['SNL_FRIENDS_BUSY'], 24, StatusDisabled)
	appearance.offline = Color(_G.FRIENDS_LIST_OFFLINE or L['Offline'], 25, StatusDisabled)
	args.contacts = FL:ContactOptions()
end

table.insert(SNL.Configs, Build)
