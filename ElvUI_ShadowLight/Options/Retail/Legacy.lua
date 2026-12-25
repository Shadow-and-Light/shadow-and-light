local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Orders = SNL.WorkOrders

local function Unsupported()
	return not Orders:IsSupported()
end

local function WorkOrders(context, order, title)
	local group = ACH:Group(title or L['Auto Work Orders'], nil, order, nil, function(info)
		return E.db.snl.legacy[context].autoOrder[info[#info]]
	end, function(info, value)
		E.db.snl.legacy[context].autoOrder[info[#info]] = value
		Orders:ForUpdateAll()
	end)
	group.args.info = ACH:Description(L['SNL_WORKORDER_DESC'], 0)
	group.args.enable = ACH:Toggle(title and L['Auto Work Orders'] or L['Enable'], nil, 1, nil, nil, nil, nil, nil, Unsupported)
	return group
end

local function ToolbarDisabled()
	return not E.db.snl.legacy.garrison.toolbar.enable
end

local function OrdersDisabled()
	return not E.db.snl.legacy.garrison.autoOrder.enable
end

local function configTable()
	if not SNL.initialized then
		return
	end

	local legacy = ACH:Group(SNL.Russian and ITEM_QUALITY7_DESC or LFG_LIST_LEGACY, L['Modules designed for older expantions'], 1, 'tab')
	E.Options.args.snl.args.modules.args.legacy = legacy

	local garrison = ACH:Group((_G.GARRISON_LOCATION_TOOLTIP or L['Garrison']) .. ' (' .. (_G.EXPANSION_NAME5 or 'Draenor') .. ')', nil, 2)
	legacy.args.garrison = garrison
	garrison.args.toolbar = ACH:Group(L['Toolbar'], nil, 1, nil, function(info)
		return E.db.snl.legacy.garrison.toolbar[info[#info]]
	end, function(info, value)
		E.db.snl.legacy.garrison.toolbar[info[#info]] = value
		SNL.GarrisonToolbar:ForUpdateAll()
	end)
	local bar = garrison.args.toolbar.args
	bar.info = ACH:Description(L['SNL_TOOLBAR_DESC'], 0)
	bar.enable = ACH:Toggle(L['Enable'], nil, 1)
	bar.active = ACH:Toggle(L['Only active buttons'], nil, 2, nil, nil, nil, nil, nil, ToolbarDisabled)
	bar.buttonsize = ACH:Range(L['Button Size'], nil, 3, { min = 15, max = 60, step = 1 }, nil, nil, nil, ToolbarDisabled)

	garrison.args.autoOrder = WorkOrders('garrison', 2)
	local orders = garrison.args.autoOrder.args
	orders.autoWar = ACH:Toggle(L['Auto Work Orders for Warmill'], nil, 2, nil, nil, nil, nil, nil, OrdersDisabled)
	orders.autoTrade = ACH:Toggle(L['Auto Work Orders for Trading Post'], nil, 3, nil, nil, nil, nil, nil, OrdersDisabled)
	orders.autoShip = ACH:Toggle(L['Auto Work Orders for Shipyard'], nil, 4, nil, nil, nil, nil, nil, OrdersDisabled)

	local hall = ACH:Group(L['Class Hall'] .. ' (' .. (_G.EXPANSION_NAME6 or 'Legion') .. ')', nil, 3)
	legacy.args.orderhall = hall
	hall.args.autoOrder = WorkOrders('orderhall', 1)
	hall.args.autoOrder.args.autoEquip = ACH:Toggle(L['Auto Work Orders for equipment'], nil, 2, nil, nil, nil, nil, nil, function()
		return not E.db.snl.legacy.orderhall.autoOrder.enable
	end)

	legacy.args.warcampaign = WorkOrders('warcampaign', 4, _G.WAR_CAMPAIGN or L['War Campaign'])
end

tinsert(SNL.Configs, configTable)
