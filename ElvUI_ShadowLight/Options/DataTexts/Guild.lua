local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local DTP = SNL.Datatexts

local function Build()
	if not SNL.initialized then return end

	local options = DTP:SocialOptions('guild', _G.GUILD or L['Guild'], 3)
	E.Options.args.snl.args.modules.args.datatext.args.slguild = options

	local sorts = {}
	for _, column in ipairs(DTP.Social.providers.guild.layouts.guildOfficer) do
		sorts[column.sort] = column.label
	end
	options.args.tooltip.args.sortGuild = ACH:Select(L['SNL_SOCIAL_DEFAULT_SORT'], L['SNL_SOCIAL_DEFAULT_SORT_DESC'], 4, sorts, nil, nil, nil, function(_, value)
		if not sorts[value] then return end
		E.db.snl.dt.guild.sortGuild = value
		wipe(DTP.Social.providers.guild.sorts)
		DTP.Social:Refresh('guild')
	end)

	local filters = ACH:Group(L['Filters'], nil, 3)
	filters.inline = true
	options.args.filters = filters
	filters.args.hide_guildname = ACH:Toggle(L['SNL_SOCIAL_HIDE_GUILD_NAME'], nil, 1)
	filters.args.hide_gmotd = ACH:Toggle(L['Hide MOTD'], nil, 2)
	filters.args.hide_guild_onotes = ACH:Toggle(L['SNL_SOCIAL_HIDE_OFFICER_NOTES'], nil, 3)
end

table.insert(SNL.Configs, Build)
