local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

local function configTable()
	if not SNL.initialized then
		return
	end

	local options = ACH:Group(
		L['Tooltip'],
		nil,
		1,
		nil,
		function(info)
			return E.db.snl.tooltip[info[#info]]
		end,
		nil,
		function()
			return not E.private.tooltip.enable
		end
	)
	E.Options.args.snl.args.modules.args.tooltip = options
	local args = options.args
	local general = ACH:Group(L['General'], nil, 1)
	general.inline = true
	args.general = general
	general.args.showFaction = ACH:Toggle(
		L['Faction Icon'],
		L["Show faction icon to the left of player's name on tooltip."],
		5,
		nil,
		nil,
		nil,
		nil,
		function(info, value)
			E.db.snl.tooltip[info[#info]] = value
			SNL.TooltipFaction:ForUpdateAll()
		end,
		function()
			return not E.private.tooltip.enable
		end
	)
	general.args.alwaysCompareItems = ACH:Toggle(
		L['Always Compare Items'],
		L["SNL_TOOLTIP_COMPARE_DESC"],
		6,
		nil,
		nil,
		nil,
		nil,
		function(info, value)
			E.db.snl.tooltip[info[#info]] = value
			SNL.TooltipComparison:ForUpdateAll()
		end,
		function()
			return not E.private.tooltip.enable
		end
	)
	general.args.showFaction.hidden = function()
		return not SNL.TooltipFaction or not SNL.TooltipFaction:IsSupported()
	end
	general.args.alwaysCompareItems.hidden = function()
		return not SNL.TooltipComparison or not SNL.TooltipComparison:IsSupported()
	end
	options.hidden = function()
		return not args.raidProgress and general.args.showFaction.hidden() and general.args.alwaysCompareItems.hidden()
	end
end

tinsert(SNL.Configs, configTable)
