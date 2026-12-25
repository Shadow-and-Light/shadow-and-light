local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

--GLOBALS: unpack, select, tinsert, format
local tinsert, format = tinsert, format

local function configTable()
	if not SNL.initialized then
		return
	end

	--Main options group
	E.Options.args.snl = ACH:Group(SNL.Title, L['Plugin for |cff1784d1ElvUI|r by\nDarth Predator and Repooc.'], 6, 'tab')
	E.Options.args.snl.args.header = ACH:Header(format('|cff99ff33%s|r', SNL.version), 1)
	E.Options.args.snl.args.logo = ACH:Description('', 2, nil, function()
		return 'Interface\\AddOns\\ElvUI_ShadowLight\\Media\\Textures\\Shared\\Logos\\ShadowLight\\Banner', 200, 50
	end)
	E.Options.args.snl.args.Install = ACH:Execute(L['Install'], L['Run the installation process.'], 4, function()
		E.PluginInstaller:Queue(SNL.installTable)
		E:ToggleOptions()
	end)
	E.Options.args.snl.args.Reset = ACH:Execute(
		L['Reset'],
		L['SNL_RESET_PROFILE_CONFIRM'],
		6,
		function()
			E:StaticPopup_Show('SLE_RESET_ALL')
		end,
		nil,
		nil,
		nil,
		nil,
		nil,
		function()
			return InCombatLockdown()
		end
	)
	E.Options.args.snl.args.modules = ACH:Group(L['Modules'], nil, 10)
end

tinsert(SNL.Configs, configTable)
