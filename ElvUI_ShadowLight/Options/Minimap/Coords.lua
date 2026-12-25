local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local MM = SNL.Minimap

local function configTable()
	if not SNL.initialized then
		return
	end
	local function Get(info)
		return E.db.snl.minimap.coords[info[#info]]
	end
	local function Set(info, value)
		E.db.snl.minimap.coords[info[#info]] = value
		MM:UpdateSettings()
	end
	local function Disabled()
		return not E.private.general.minimap.enable or not E.db.snl.minimap.coords.enable
	end
	local options = ACH:Group(L['Coordinates'], nil, 5, nil, Get, Set, function()
		return not E.private.general.minimap.enable
	end)
	E.Options.args.snl.args.modules.args.minimap.args.coords = options
	options.args.description = ACH:Description(L['SNL_MINIMAP_COORDS_DESC'], 0)
	options.args.enable = ACH:Toggle(L['Enable'], nil, 1)
	options.args.general = ACH:Group(L['General'], nil, 2, nil, Get, Set, Disabled)
	options.args.general.inline = true
	options.args.general.args.mouseover = ACH:Toggle(L['Mouseover'], nil, 1)
	options.args.general.args.xOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -200, max = 200, step = 1 })
	options.args.general.args.yOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -200, max = 200, step = 1 })
	options.args.general.args.format =
		ACH:Select(L['Format'], nil, 4, { ['%.0f'] = DEFAULT, ['%.1f'] = '45.3', ['%.2f'] = '45.34' })
	options.args.general.args.throttle =
		ACH:Range(L['Update Throttle'], nil, 5, { min = 0.1, max = 2, step = 0.1 })
	options.args.fontGroup = ACH:Group(L['Fonts'], nil, 10, nil, Get, Set, Disabled)
	options.args.fontGroup.inline = true
	options.args.fontGroup.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	options.args.fontGroup.args.fontSize = ACH:Range(L['Font Size'], nil, 2, { min = 6, max = 22, step = 1 })
	options.args.fontGroup.args.fontOutline = ACH:FontFlags(L['Font Outline'], L['Set the font outline.'], 3)
	options.args.fontGroup.args.color = ACH:Color(L['COLOR'], nil, 4, true, nil, function()
		local c, d = E.db.snl.minimap.coords.color, P.snl.minimap.coords.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local c = E.db.snl.minimap.coords.color
		c.r, c.g, c.b, c.a = r, g, b, a
		MM:UpdateSettings()
	end)
end

tinsert(SNL.Configs, configTable)
