local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local DT, DTP = E.DataTexts, SNL.Datatexts
local GetManaRegen, MANA_REGEN = GetManaRegen, MANA_REGEN

local function RefreshRegen()
	DT:ForceUpdate_DataText('S&L Mana Regen')
end

local function RefreshItemLevel()
	DT:ForceUpdate_DataText('S&L Item Level')
end

local function configTable()
	if not SNL.initialized then
		return
	end

	local root = E.Options.args.snl.args.modules.args.datatext.args
	root.slregen = ACH:Group(MANA_REGEN, nil, 5, nil, nil, nil, nil, function()
		return type(GetManaRegen) ~= 'function'
	end)
	local regen = root.slregen.args
	DTP:LabelOptions(regen, 'regen', RefreshRegen)
	regen.short = ACH:Toggle(L['Short text'], L['Changes the text string to a shorter variant.'], 3, nil, nil, nil, function()
		return E.db.snl.dt.regen.short
	end, function(_, value)
		E.db.snl.dt.regen.short = value
		RefreshRegen()
	end)

	root.itemlevel = ACH:Group(L['Item Level'], nil, 4)
	local item = root.itemlevel.args
	DTP:LabelOptions(item, 'itemlevel', RefreshItemLevel)
	if GetAverageItemLevel then
		item.display = ACH:Select(
			L['Display Mode'],
			L['SNL_DT_ITEMLEVEL_DESC'],
			3,
			{
				equipped = L['SNL_DT_EQUIPPED'],
				overall = L['SNL_DT_OVERALL'],
				both = L['SNL_DT_EQUIPPED'] .. ' / ' .. L['SNL_DT_OVERALL'],
			},
			nil,
			nil,
			function()
				return E.db.snl.dt.itemlevel.display
			end,
			function(_, value)
				E.db.snl.dt.itemlevel.display = value
				RefreshItemLevel()
			end
		)
	else
		item.info = ACH:Description(L['SNL_DT_ITEMLEVEL_EQUIPPED_DESC'], 5)
	end
	item.decimals = ACH:Range(L['Decimal Length'], nil, 4, { min = 0, max = 2, step = 1 }, nil, function()
		return E.db.snl.dt.itemlevel.decimals
	end, function(_, value)
		E.db.snl.dt.itemlevel.decimals = value
		RefreshItemLevel()
	end)

	item.tooltip = ACH:Header(L['Tooltip'], 10)
	item.gearList = ACH:Toggle(L['SNL_DT_GEAR_LIST'], L['SNL_DT_GEAR_LIST_DESC'], 11, nil, nil, nil, function()
		return E.db.snl.dt.itemlevel.gearList
	end, function(_, value)
		E.db.snl.dt.itemlevel.gearList = value
	end)
	item.issuesOnly = ACH:Toggle(L["SNL_DT_GEAR_ISSUES"], L["SNL_DT_GEAR_ISSUES_DESC"], 12, nil, nil, nil, function()
		return E.db.snl.dt.itemlevel.issuesOnly
	end, function(_, value)
		E.db.snl.dt.itemlevel.issuesOnly = value
	end, function()
		return not E.db.snl.dt.itemlevel.gearList
	end)
	item.warningIcons = ACH:Toggle(L['SNL_DT_GEAR_WARNING_ICONS'], DTP.itemLevelWarningKey, 13, nil, nil, nil, function()
		return E.db.snl.dt.itemlevel.warningIcons
	end, function(_, value)
		E.db.snl.dt.itemlevel.warningIcons = value
	end, function()
		return not E.db.snl.dt.itemlevel.gearList
	end)
	item.gearSummary = ACH:Toggle(L['SNL_DT_GEAR_SUMMARY'], L['SNL_DT_GEAR_SUMMARY_DESC'], 14, nil, nil, nil, function()
		return E.db.snl.dt.itemlevel.gearSummary
	end, function(_, value)
		E.db.snl.dt.itemlevel.gearSummary = value
	end)

	root.version = ACH:Group(L['Version'], nil, 7)
	DTP:LabelOptions(root.version.args, 'version', function()
		DT:ForceUpdate_DataText('Version')
	end)
end

tinsert(SNL.Configs, configTable)
