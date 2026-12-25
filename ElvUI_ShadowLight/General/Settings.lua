local AddOnName = ...
local SNL, _, E, _, _, P = unpack(_G[AddOnName])

local backgroundMovers = {
	'SLE_BG_1_Mover',
	'SLE_BG_2_Mover',
	'SLE_BG_3_Mover',
	'SLE_BG_4_Mover',
}
local ownedMovers = {
	'SLE_BG_1_Mover',
	'SLE_BG_2_Mover',
	'SLE_BG_3_Mover',
	'SLE_BG_4_Mover',
	'SLE_UIButtonsMover',
	'SLE_Location_Mover',
	'SL_DedicatedVehicleBarMover',
	'SLE_GarrisonToolMover',
	'PetBattleStatusMover',
	'PetBattleABMover',
	'SNL_RaidMarkerBarMover',
	'SNL_FishingMover',
	'SNL_DedicatedVehicleBarMover',
	'SNL_ProfessionActionsMover',
	'SNL_GarrisonToolsMover',
	'SNL_UIButtonsMover',
	'SNL_PetBattleStatusMover',
	'SNL_PetBattleActionMover',
}
local groups = {
	backgrounds = { keys = { 'backgrounds' }, required = 'backgrounds', movers = backgroundMovers },
	unitframe = { keys = { 'unitframe' }, required = 'unitframe' },
	datatexts = { keys = { 'dt', 'datatexts', 'lfr' }, required = 'dt' },
	marks = { keys = { 'raidmarkers' }, required = 'raidmarkers', movers = { 'SNL_RaidMarkerBarMover' } },
	all = { movers = ownedMovers },
}

-- ElvUI's CopyTable merges defaults and retains obsolete keys. Reconcile each
-- existing table instead, preserving references cached by active modules.
local function ResetTable(current, defaults)
	if type(current) ~= 'table' then
		current = {}
	end
	for key in pairs(current) do
		if defaults[key] == nil then
			current[key] = nil
		end
	end
	for key, value in pairs(defaults) do
		if type(value) == 'table' then
			current[key] = ResetTable(current[key], value)
		else
			current[key] = value
		end
	end
	return current
end

-- Reset this addon's profile options and exclusively owned mover positions.
-- Private settings, setup completion, global/character data and other ElvUI
-- settings remain unchanged. UpdateAll applies movers and refreshes once.
-- RaidMarkerBarAnchor is deliberately excluded: ElvUI supplies its default.
function SNL:Reset(group)
	if InCombatLockdown() then
		return false, _G.ERR_NOT_IN_COMBAT or 'Settings cannot be reset during combat.'
	end
	local selected = groups[group]
	if not selected then
		return false, 'Unknown Shadow & Light reset group: ' .. tostring(group)
	end
	local defaults = P and P.snl
	if type(defaults) ~= 'table' or (selected.required and type(defaults[selected.required]) ~= 'table') then
		return false, 'Shadow & Light reset defaults are unavailable.'
	end
	if not E or type(E.db) ~= 'table' or type(E.UpdateAll) ~= 'function' then
		return false, 'ElvUI settings are not initialized.'
	end

	if group == 'all' then
		E.db.snl = ResetTable(E.db.snl, defaults)
	else
		if type(E.db.snl) ~= 'table' then
			E.db.snl = {}
		end
		for _, key in ipairs(selected.keys) do
			if type(defaults[key]) == 'table' then
				E.db.snl[key] = ResetTable(E.db.snl[key], defaults[key])
			else
				E.db.snl[key] = defaults[key]
			end
		end
	end
	if type(E.db.movers) == 'table' then
		for _, name in ipairs(selected.movers or {}) do
			E.db.movers[name] = nil
		end
	end
	if (group == 'all' or group == 'backgrounds') and E.db.movers and SNL.Backgrounds then
		for id = 1, SNL.Backgrounds.MAX_PANELS or 4 do
			E.db.movers['SLE_BG_' .. id .. '_Mover'] = nil
		end
	end
	E:UpdateAll()
	return true
end
