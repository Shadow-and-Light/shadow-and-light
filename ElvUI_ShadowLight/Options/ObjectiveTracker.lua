local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Tracker = SNL.ObjectiveTracker

local function configTable()
	if not SNL.initialized then
		return
	end
	local function Open(...)
		local dialog = E.Libs and E.Libs.AceConfigDialog
		if dialog and type(dialog.SelectGroup) == 'function' then
			dialog:SelectGroup('ElvUI', ...)
		end
	end
	local options = ACH:Group(L['Objective Tracker'], nil, 1)
	E.Options.args.snl.args.modules.args.objectiveTracker = options
	local args = options.args
	args.desc = ACH:Description(L["SNL_OBJECTIVE_DESC"], 0)
	args.accents = ACH:Group(L['COLOR'], nil, 1, nil, function(info)
		return E.db.snl.objectiveTracker.accents[info[#info]]
	end, function(info, value)
		E.db.snl.objectiveTracker.accents[info[#info]] = value
		Tracker:ForUpdateAll()
	end)
	args.accents.inline = true
	args.accents.hidden = function() return not Tracker:GetStatus().supported end
	args.accents.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, nil, function()
		return not Tracker:GetStatus().supported
	end)
	args.accents.args.height = ACH:Range(
		L['Height'],
		nil,
		2,
		{ min = 1, max = 4, step = 1 },
		nil,
		nil,
		nil,
		function()
			return not E.db.snl.objectiveTracker.accents.enable
		end
	)
	args.accents.args.color = ACH:Color(L['COLOR'], nil, 3, true, nil, function()
		local c, d = E.db.snl.objectiveTracker.accents.color, P.snl.objectiveTracker.accents.color
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.objectiveTracker.accents.color
		color.r, color.g, color.b, color.a = r, g, b, a
		Tracker:ForUpdateAll()
	end, function()
		return not E.db.snl.objectiveTracker.accents.enable
	end)
	args.unavailable = ACH:Description(
		L["SNL_OBJECTIVE_UNAVAILABLE"],
		2,
		nil,
		nil,
		nil,
		nil,
		nil,
		nil,
		function()
			local status = Tracker:GetStatus()
			return not status.supported or status.available
		end
	)
	args.pending = ACH:Description(
		L["SNL_OBJECTIVE_COMBAT_PENDING"],
		3,
		nil,
		nil,
		nil,
		nil,
		nil,
		nil,
		function()
			return not Tracker:GetStatus().pending
		end
	)
	local core = ACH:Group('ElvUI', nil, 4)
	core.inline = true
	args.core = core
	core.args.desc = ACH:Description(L["SNL_OBJECTIVE_CORE_DESC"], 0)
	core.args.coreTracker = ACH:Execute(L['Objective Tracker'], nil, 5, function()
		Open('general', 'blizzardImprovements', (E.Classic or E.TBC) and 'quest' or 'objectiveFrameGroup')
	end)
	core.args.coreFonts = ACH:Execute(L['Fonts'], nil, 6, function()
		Open('general', 'fonts')
	end)
	core.args.coreSkins = ACH:Execute(
		L['Skins'],
		nil,
		7,
		function()
			Open('skins', 'blizzard')
		end,
		nil,
		nil,
		nil,
		nil,
		nil,
		nil,
		function()
			return not (E.Retail or E.Forever)
		end
	)
end

tinsert(SNL.Configs, configTable)
