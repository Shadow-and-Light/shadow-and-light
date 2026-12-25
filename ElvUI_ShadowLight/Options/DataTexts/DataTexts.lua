local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local DTP = SNL.Datatexts

function DTP:LabelOptions(args, kind, refresh)
	args.label = ACH:Input(L['Label'], L['SNL_DT_LABEL_DESC'], 1, nil, nil, function()
		return (E.db.snl.dt[kind].label:gsub('|', '||'))
	end, function(_, value)
		E.db.snl.dt[kind].label = value:match('^%s*(.-)%s*$'):gsub('||', '|')
		refresh()
	end, function()
		local config = E.db.snl.dt[kind]
		return config.noLabel or config.useIcon == true
	end)
	args.noLabel = ACH:Toggle(L['No Label'], nil, 2, nil, nil, nil, function()
		return E.db.snl.dt[kind].noLabel
	end, function(_, value)
		E.db.snl.dt[kind].noLabel = value
		refresh()
	end)
end

function DTP:SocialOptions(kind, name, order)
	local options = ACH:Group(name, L['SNL_SOCIAL_DESC'], order, nil, function(info)
		return E.db.snl.dt[kind][info[#info]]
	end, function(info, value)
		E.db.snl.dt[kind][info[#info]] = value
		self.Social:Refresh(kind)
	end)

	local display = ACH:Group(L['Display'], nil, 1)
	display.inline = true
	options.args.display = display
	self:LabelOptions(display.args, kind, function()
		self.Social:Refresh(kind)
	end)
	display.args.useIcon = ACH:Toggle(L['SNL_DT_ICON_LABEL'], nil, 3, nil, nil, nil, nil, nil, function()
		return E.db.snl.dt[kind].noLabel
	end)
	display.args.totals = ACH:Toggle(L['Show Totals'], nil, 4)

	local tooltip = ACH:Group(L['Tooltip'], nil, 2)
	tooltip.inline = true
	options.args.tooltip = tooltip
	tooltip.args.combat = ACH:Toggle(L['Hide In Combat'], nil, 1)
	tooltip.args.hide_titleline = ACH:Toggle(L['Hide Title'], nil, 2)
	tooltip.args.hide_hintline = ACH:Toggle(L['Hide Hints'], nil, 3)
	return options
end

local function configTable()
	if not SNL.initialized then
		return
	end

	E.Options.args.snl.args.modules.args.datatext = ACH:Group(L['DataTexts'], nil, 1, 'tab')
end

tinsert(SNL.Configs, configTable)
