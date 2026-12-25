local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local C = SNL.Chat

local function configTable()
	if not SNL.initialized then
		return
	end
	local function Set(key, value)
		E.db.snl.chat[key] = value
		C:ForUpdateAll()
	end
	local args = {}
	args.description = ACH:Description(L['SNL_CHAT_OWNERSHIP_DESC'], 1)
	args.guildmaster = ACH:Toggle(L['Guild Master Icon'], nil, 5, nil, nil, nil, function()
		return E.db.snl.chat.guildmaster
	end, function(_, value)
		Set('guildmaster', value)
	end, function()
		return type(GetGuildRosterInfo) ~= 'function' or type(E.Chat.AddPluginIcons) ~= 'function'
	end)
	args.dpsSpam = ACH:Toggle(L["Filter DPS meters' Spam"], L['SNL_CHAT_REPORT_DESC'], 8, nil, nil, nil, function()
		return E.db.snl.chat.dpsSpam
	end, function(_, value)
		Set('dpsSpam', value)
	end, function()
		return not C:LinksAvailable('snlreport')
	end)
	args.combathide = ACH:Select(L['Hide In Combat'], nil, 9, { NONE = NONE, BOTH = L['Both'], LEFT = L['Left'], RIGHT = L['Right'] }, nil, nil, function()
		return E.db.snl.chat.combathide
	end, function(_, value)
		Set('combathide', value)
	end)
	args.petbattlehide = ACH:Select(
		L['Hide In Pet Battle'],
		nil,
		10,
		{ NONE = NONE, BOTH = L['Both'], LEFT = L['Left'], RIGHT = L['Right'] },
		nil,
		nil,
		function()
			return E.db.snl.chat.petbattlehide
		end,
		function(_, value)
			Set('petbattlehide', value)
		end,
		function()
			return not C_PetBattles or type(C_PetBattles.IsInBattle) ~= 'function'
		end
	)
	args.textureAlpha = ACH:Group(L['Texture Alpha'], nil, 20)
	args.textureAlpha.inline = true
	args.textureAlpha.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, function()
		return E.db.snl.chat.textureAlpha.enable
	end, function(_, value)
		E.db.snl.chat.textureAlpha.enable = value
		C:ForUpdateAll()
	end)
	args.textureAlpha.args.alpha = ACH:Range(L['Alpha'], nil, 2, { min = 0, max = 1, step = 0.01, isPercent = true }, nil, function()
		return E.db.snl.chat.textureAlpha.alpha
	end, function(_, value)
		E.db.snl.chat.textureAlpha.alpha = value
		C:ForUpdateAll()
	end, function()
		return not E.db.snl.chat.textureAlpha.enable
	end)
	args.justify = ACH:Group(L['Chat Frame Justify'], nil, 30)
	args.justify.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, function()
		return E.db.snl.chat.justify.enable == true
	end, function(_, value)
		E.db.snl.chat.justify.enable = value
		C:ForUpdateAll()
	end)
	args.justify.args.identify = ACH:Execute(L['Identify'], nil, 20, function()
		C:IdentifyChatFrames()
	end)
	args.invite = ACH:Group(INVITE, nil, 15)
	args.invite.args.altInv = ACH:Toggle(L['Alt-Click Invite'], L['SNL_CHAT_ALTINV_DESC'], 1, nil, nil, nil, function()
		return E.db.snl.chat.invite.altInv
	end, function(_, value)
		E.db.snl.chat.invite.altInv = value
		C:ForUpdateAll()
	end, function()
		return not C_PartyInfo or type(C_PartyInfo.InviteUnit) ~= 'function'
	end)
	args.invite.args.invLinks = ACH:Toggle(L['Invite links'], L['SNL_CHAT_INVITE_DESC'], 2, nil, nil, nil, function()
		return E.db.snl.chat.invite.invLinks
	end, function(_, value)
		E.db.snl.chat.invite.invLinks = value
		C:ForUpdateAll()
	end, function()
		return not C:LinksAvailable('snlinvite') or not C_PartyInfo or type(C_PartyInfo.InviteUnit) ~= 'function'
	end)
	args.invite.args.keys = ACH:Input(L['Invite Keywords'], nil, 4, nil, 'full', function()
		return E.db.snl.chat.invite.keys
	end, function(_, value)
		E.db.snl.chat.invite.keys = value
		C:ForUpdateAll()
	end, function()
		return not E.db.snl.chat.invite.invLinks
	end)
	for index = 1, 10 do
		args.justify.args['frame' .. index] = ACH:Select(
			L['Frame %d']:format(index),
			nil,
			index + 1,
			{ LEFT = L['Left'], RIGHT = L['Right'], CENTER = L['Center'] },
			nil,
			nil,
			function()
				return E.db.snl.chat.justify['frame' .. index]
			end,
			function(_, value)
				E.db.snl.chat.justify['frame' .. index] = value
				C:ForUpdateAll()
			end,
			function()
				return not E.db.snl.chat.justify.enable
			end
		)
	end
	E.Options.args.snl.args.modules.args.chat = ACH:Group(L['Chat'], nil, 1, 'tab', nil, nil, function()
		return not E.private.chat.enable
	end)
	E.Options.args.snl.args.modules.args.chat.args = args
end

tinsert(SNL.Configs, configTable)
