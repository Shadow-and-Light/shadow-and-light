local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local N = SNL.Nameplates

local function LabelGroup(key, title, description, order)
	local group = ACH:Group(title, nil, order, nil, function(info)
		return E.db.snl.nameplates[key][info[#info]]
	end, function(info, value)
		E.db.snl.nameplates[key][info[#info]] = value
		N:ForUpdateAll()
	end)
	group.inline = true
	group.args.enable = ACH:Toggle(L['Enable'], description, 1)
	group.args.font = ACH:SharedMediaFont(L['Font'], nil, 4)
	group.args.size = ACH:Range(FONT_SIZE, nil, 5, { min = 4, max = 25, step = 1 })
	group.args.fontOutline = ACH:FontFlags(L['Font Outline'], L['Set the font outline.'], 6)
	group.args.xoffset = ACH:Range(L['X-Offset'], nil, 7, { min = -200, max = 200, step = 1 })
	group.args.yoffset = ACH:Range(L['Y-Offset'], nil, 8, { min = -50, max = 50, step = 1 })
	return group
end

local function configTable()
	if not SNL.initialized then
		return
	end

	local options = ACH:Group(L['Nameplates'], nil, 1, nil, nil, nil, function()
		return not E.private.nameplates.enable
	end)
	E.Options.args.snl.args.modules.args.nameplate = options
	options.args.header = ACH:Header(L['Nameplates'], 1)
	options.args.targetcount = LabelGroup('targetcount', L['Target Count'], L['Display the number of party / raid members targeting the nameplate unit.'], 2)
	if UnitDetailedThreatSituation then
		options.args.threat = LabelGroup('threat', L['Threat Text'], L['Display threat level as text on targeted, boss or mouseover nameplate.'], 3)
	end
end

tinsert(SNL.Configs, configTable)
