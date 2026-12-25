local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

local function configTable()
	if not SNL.initialized then
		return
	end
	local group = ACH:Group(L['Time'], nil, 6, nil, function(info)
		return E.db.snl.dt.time[info[#info]]
	end, function(info, value)
		E.db.snl.dt.time[info[#info]] = value
		E.DataTexts:ForceUpdate_DataText('S&L Time')
	end)
	E.Options.args.snl.args.modules.args.datatext.args.timedt = group
	group.args.localTime = ACH:Toggle(L['Local Time'], nil, 1)
	group.args.hour24 = ACH:Toggle(L['24-Hour Time'], nil, 2)
	local lfr = ACH:Group(
		L['LFR Lockout'],
		nil,
		3,
		nil,
		function(info)
			return E.db.snl.lfr[info[#info]]
		end,
		function(info, value)
			E.db.snl.lfr[info[#info]] = value
			E.DataTexts:ForceUpdate_DataText('S&L Time')
		end,
		nil,
		function()
			return not SNL.Datatexts:IsRaidFinderSupported()
		end
	)
	lfr.inline = true
	group.args.lfr = lfr
	lfr.args.description = ACH:Description(L['SNL_TIME_LFR_DESC'], 1)
	lfr.args.enabled = ACH:Toggle(L['Enable'], nil, 2)
	local function Disabled()
		return not E.db.snl.lfr.enabled
	end
	lfr.args.showBosses = ACH:Toggle(L['SNL_TIME_BOSSES'], nil, 3, nil, nil, nil, nil, nil, Disabled)
	lfr.args.maxRows = ACH:Range(L['SNL_TIME_ROWS'], nil, 4, { min = 3, max = 30, step = 1 }, nil, nil, nil, Disabled)
end

table.insert(SNL.Configs, configTable)
