local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local LP, ACH = SNL.LocationPanel, E.Libs.ACH

local function SetPanel(info, value)
	E.db.snl.locationPanel[info[#info]] = value
	LP:ForUpdateAll()
end

local function GetTravel(info)
	return E.db.snl.locationPanel.travel[info[#info]]
end

local function SetTravel(info, value)
	E.db.snl.locationPanel.travel[info[#info]] = value
	LP:ForUpdateAll()
end

local function configTable()
	if not SNL.initialized then
		return
	end

	local options = ACH:Group(L['Location Panel'], nil, 1, 'tab', function(info)
		return E.db.snl.locationPanel[info[#info]]
	end, SetPanel)
	E.Options.args.snl.args.modules.args.locPanel = options
	local args = options.args
	args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, SetPanel)
	LP:AppearanceOptions(args, SetPanel)
	args.tooltip = LP:TooltipOptions()
	args.travel = LP:TravelOptions(GetTravel, SetTravel)
	args.destinations = LP:DestinationOptions(GetTravel, SetTravel)
	args.custom = LP:CustomTravelOptions()
end

tinsert(SNL.Configs, configTable)
