local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local DTP = SNL.Datatexts

local function Build()
	if not SNL.initialized then return end

	local options = DTP:SocialOptions('friends', _G.FRIENDS or L['Friends'], 2)
	E.Options.args.snl.args.modules.args.datatext.args.slfriends = options

	local filters = ACH:Group(L['Filters'], nil, 3)
	filters.inline = true
	options.args.filters = filters
	local tooltip = options.args.tooltip.args
	tooltip.hideRealID = ACH:Toggle(L['SNL_SOCIAL_HIDE_REAL_ID'], nil, 4)
	tooltip.hideNotes = ACH:Toggle(L['SNL_FRIENDS_HIDE_NOTES'], nil, 5)
	tooltip.favorites = ACH:Toggle(L['SNL_FRIENDS_FAVORITES'], L['SNL_FRIENDS_FAVORITES_DESC'], 6)
	tooltip.groups = ACH:Toggle(L['SNL_FRIENDS_GROUPS'], L['SNL_FRIENDS_GROUPS_DESC'], 7)
	tooltip.nicknames = ACH:Toggle(L['SNL_FRIENDS_NICKNAMES'], L['SNL_FRIENDS_NICKNAMES_DESC'], 8)
	tooltip.contacts = ACH:Execute(L['SNL_FRIENDS_CONTACTS'], nil, 9, function()
		E.Libs.AceConfigDialog:SelectGroup('ElvUI', 'snl', 'modules', 'friendsList', 'contacts')
	end)
	filters.args.onePerAccount = ACH:Toggle(L['SNL_SOCIAL_ONE_ACCOUNT'], L['SNL_SOCIAL_ONE_ACCOUNT_DESC'], 1, nil, nil, 'full')
	filters.args.hideWoW = ACH:Toggle(L['SNL_SOCIAL_HIDE_WOW'], nil, 2)
	filters.args.hideWoWClassic = ACH:Toggle(L['SNL_SOCIAL_HIDE_CLASSIC'], nil, 3)
	filters.args.hideAFK = ACH:Toggle(L['Hide'] .. ' AFK', nil, 4)
	filters.args.hideDND = ACH:Toggle(L['Hide'] .. ' DND', nil, 5)

	options.args.clients = ACH:MultiSelect(L['SNL_SOCIAL_CLIENTS'], nil, 4, function()
		local values = {}
		for code, label in pairs(DTP.Social.clients) do
			if code ~= BNET_CLIENT_WOW then values[code] = label end
		end
		return values
	end, nil, nil, function(_, code)
		return E.db.snl.dt.friends['hide' .. code] == true
	end, function(_, code, value)
		if not DTP.Social.clients[code] then return end
		E.db.snl.dt.friends['hide' .. code] = value
		DTP.Social:Refresh('friends')
	end)
end

table.insert(SNL.Configs, Build)
