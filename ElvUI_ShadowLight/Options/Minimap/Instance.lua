local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local I = SNL.InstDif

local function Disabled()
	return not E.private.general.minimap.enable or not E.db.snl.minimap.instance.enable
end

local function configTable()
	if not SNL.initialized then
		return
	end
	local options = ACH:Group(L['Instance indication'], nil, 7, nil, function(info)
		return E.db.snl.minimap.instance[info[#info]]
	end, function(info, value)
		E.db.snl.minimap.instance[info[#info]] = value
		I:ForUpdateAll()
	end, nil, function() return not I:IsSupported() end)
	E.Options.args.snl.args.modules.args.minimap.args.instance = options
	options.args.description = ACH:Description(L['SNL_INSTANCE_ADDITIVE'], 0)
	options.args.enable = ACH:Toggle(
		L['Enable'],
		L['Show instance difficulty info as text.'],
		1,
		nil,
		nil,
		nil,
		nil,
		nil,
		function()
			return not E.private.general.minimap.enable
		end
	)
	options.args.xoffset =
		ACH:Range(L['X-Offset'], nil, 2, { min = -300, max = 300, step = 1 }, nil, nil, nil, Disabled)
	options.args.yoffset =
		ACH:Range(L['Y-Offset'], nil, 3, { min = -300, max = 300, step = 1 }, nil, nil, nil, Disabled)
	options.args.onlyNumber = ACH:Toggle(L['Only Number'], nil, 4, nil, nil, nil, nil, nil, Disabled)
	options.args.font = ACH:SharedMediaFont(L['Font'], nil, 5, nil, nil, nil, Disabled)
	options.args.fontSize =
		ACH:Range(L['Font Size'], nil, 6, { min = 6, max = 22, step = 1 }, nil, nil, nil, Disabled)
	options.args.fontOutline = ACH:Select(
		L['Font Outline'],
		nil,
		7,
		{ NONE = L['None'], OUTLINE = 'OUTLINE', MONOCHROMEOUTLINE = 'MONOCHROME,OUTLINE', THICKOUTLINE = 'THICKOUTLINE' },
		nil,
		nil,
		nil,
		nil,
		Disabled
	)
end

tinsert(SNL.Configs, configTable)
