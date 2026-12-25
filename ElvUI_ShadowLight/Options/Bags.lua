local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local BI = SNL.BagInfo

local function BagsDisabled()
	return not BI:IsSupported()
end
local function IndicatorDisabled()
	return BagsDisabled() or not E.db.snl.bags.equipmentmanager.enable
end
local function Get(info)
	return E.db.snl.bags.equipmentmanager[info[#info]]
end
local function Set(info, value)
	E.db.snl.bags.equipmentmanager[info[#info]] = value
	BI:ForUpdateAll()
end

local function configTable()
	if not SNL.initialized then return end
	local C = unpack(E.Config)
	local group = ACH:Group(L['Bags'], nil, 1, nil, Get, Set, nil, function() return not BI:IsSupported() end)
	E.Options.args.snl.args.modules.args.bags = group
	local indicator = ACH:Group(L["SNL_BAG_SET_INDICATOR"], nil, 1)
	indicator.inline = true
	group.args.equipmentmanager = indicator
	indicator.args.enable = ACH:Toggle(L['Enable'], L['Enables an indicator on equipment icons located in your bags to show if they are part of an equipment set.'], 1, nil, nil, nil, nil, nil, BagsDisabled)

	indicator.args.enableSpacer = ACH:Spacer(1.5, 'full')
	local appearance = ACH:Group(L['Appearance'], nil, 2, nil, nil, nil, IndicatorDisabled)
	appearance.inline = true
	indicator.args.appearance = appearance
	appearance.args.size = ACH:Range(L['Size'], nil, 1, { min = 8, max = 64, step = 1 })
	appearance.args.icon = ACH:Select(L['Icon'], nil, 2, function() return BI:IndicatorChoices() end)
	appearance.args.customTexture = ACH:Input(
		L['Custom Texture'],
		L['You can use a file id or path.\nFile id as an example.\niconFileID: 3547163\n\nAlready an option but showing as a path example.\nPath: Interface\\AddOns\\ElvUI_ShadowLight\\Media\\Textures\\Bags\\EquipmentLock'],
		7,
		nil,
		'double',
		nil,
		nil,
		nil,
		function()
			return E.db.snl.bags.equipmentmanager.icon ~= 'CUSTOM'
		end
	)
	appearance.args.color = ACH:Color(COLOR, nil, 8, true, nil, function(info)
		local t = E.db.snl.bags.equipmentmanager[info[#info]]
		local d = P.snl.bags.equipmentmanager[info[#info]]
		return t.r, t.g, t.b, t.a, d.r, d.g, d.b, d.a
	end, function(info, r, g, b, a)
		local t = E.db.snl.bags.equipmentmanager[info[#info]]
		t.r, t.g, t.b, t.a = r, g, b, a
		BI:UpdateItemDisplay()
	end)

	local position = ACH:Group(L['Position'], nil, 3, nil, nil, nil, IndicatorDisabled)
	position.inline = true
	indicator.args.position = position
	position.args.point = ACH:Select(L['Anchor Point'], nil, 1, C.Values.AllPoints)
	position.args.xOffset = ACH:Range(L['X-Offset'], nil, 2, { min = -64, max = 64, step = 1 })
	position.args.yOffset = ACH:Range(L['Y-Offset'], nil, 3, { min = -64, max = 64, step = 1 })
end

table.insert(SNL.Configs, configTable)
