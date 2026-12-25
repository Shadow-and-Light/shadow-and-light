local SNL, T, E, L, V, P, G = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

-- GLOBALS: unpack, select
local tinsert = tinsert

local function configTable()
	if not SNL.initialized then return end

	E.Options.args.snl.args.advanced = ACH:Group(L['Advanced Options'], nil, 100, nil, function(info)
		return E.global.snl.advanced[info[#info]]
	end, function(info, value)
		E.global.snl.advanced[info[#info]] = value
	end)
	E.Options.args.snl.args.advanced.args.header = ACH:Header(L['Advanced Options'], 1)
	E.Options.args.snl.args.advanced.args.info = ACH:Description(L['SLE_Advanced_Desc'], 2)
	E.Options.args.snl.args.advanced.args.general = ACH:Toggle(L['Allow Advanced Options'], nil, 3)
	E.Options.args.snl.args.advanced.args.cyrillics = ACH:Group(L['Cyrillics Support'], nil, 20, nil,
		function(info)
			return E.private.snl.cyrillics[info[#info]]
		end,
		function(info, value)
			E.private.snl.cyrillics[info[#info]] = value
			E:StaticPopup_Show('PRIVATE_RL')
		end,
		nil, function() return not E.global.snl.advanced.general end
	)
	E.Options.args.snl.args.advanced.args.cyrillics.guiInline = true
	E.Options.args.snl.args.advanced.args.cyrillics.args.info = ACH:Description(L['SLE_CYR_DESC'], 1)
	E.Options.args.snl.args.advanced.args.cyrillics.args.commands = ACH:Toggle(L['Commands'], L['SNL_CYR_AVAILABLE_DESC'], 2, nil, nil, 'full')
	E.Options.args.snl.args.advanced.args.cyrillics.args.commands.descStyle = 'inline'
	E.Options.args.snl.args.advanced.args.cyrillics.args.devCommandsInfo = ACH:Description(L['SLE_CYR_DEV_DESC'], 3)
	E.Options.args.snl.args.advanced.args.cyrillics.args.devCommands = ACH:Toggle(L['Dev Commands'], L['SNL_CYR_AVAILABLE_DESC'], 4, nil, nil, 'full')
	E.Options.args.snl.args.advanced.args.cyrillics.args.devCommands.descStyle = 'inline'
end

tinsert(SNL.Configs, configTable)
