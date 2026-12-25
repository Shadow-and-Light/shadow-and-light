local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH, Compare = E.Libs.ACH, SNL.RaidComparison
local Progress = SNL.Datatexts.raidProgress

local function Get(info)
	return E.db.snl.tooltip.raidProgress[info[#info]]
end

local function Set(info, value)
	E.db.snl.tooltip.raidProgress[info[#info]] = value
	Compare:ForUpdateAll()
end

local function TooltipDisabled()
	return not E.db.snl.tooltip.raidProgress.enable
end

local function RaidNames()
	local raids = {}
	for id in pairs(Progress.raids) do raids[id] = Progress:RaidName(id) end
	return raids
end

local function GetRaid(_, id)
	return E.db.snl.tooltip.raidProgress.raids[id] == true
end

local function SetRaid(_, id, enabled)
	E.db.snl.tooltip.raidProgress.raids[id] = enabled or nil
	Compare:ForUpdateAll()
end

local function DefaultRaids()
	return E.db.snl.tooltip.raidProgress.scope ~= 'CUSTOM'
end

local function AddSelection(args)
	local choices = {
		DEFAULT = E.Mists and L['SNL_DT_RAID_ALL'] or L['SNL_DT_RAID_CURRENT'],
		CUSTOM = L['Custom'],
	}
	args.raidHeader = ACH:Header(L['SNL_RAID_SELECTION'], 10)
	args.shared = ACH:Description(L['SNL_RAID_SHARED'], 11)
	args.scope = ACH:Select(L['SNL_RAID_CUSTOM'], nil, 12, choices, nil, nil, Get, Set)
	args.raids = ACH:MultiSelect(L['SNL_RAID_SELECTION'], nil, 13, RaidNames, nil, 'double', GetRaid, SetRaid, nil, DefaultRaids, true)
end

local function GetInspect()
	return E.db.snl.armory.inspect.raidProgress.enable
end

local function SetInspect(_, value)
	E.db.snl.armory.inspect.raidProgress.enable = value
	Compare:ForUpdateAll()
	SNL.ArmoryOptions.Refresh()
end

local function configTable()
	if not SNL.initialized or not Compare:IsSupported() then return end
	local modules = E.Options.args.snl.args.modules.args
	local group = ACH:Group(L['SNL_DT_RAID_PROGRESS'], nil, 2, nil, Get, Set)
	group.inline = true
	modules.tooltip.args.raidProgress = group
	local args = group.args
	args.description = ACH:Description(L['SNL_RAID_TOOLTIP_DESC'], 1)
	args.enable = ACH:Toggle(L['Enable'], nil, 2)
	args.modifier = ACH:Select(L['Modifier Key'], nil, 3, {
		ALWAYS = L['SNL_BG_ALWAYS'], SHIFT = L['SNL_LOCATION_HINT_SHIFT'],
		CTRL = L['SNL_LOCATION_HINT_CTRL'], ALT = L['SNL_LOCATION_HINT_ALT'],
	}, nil, nil, nil, nil, TooltipDisabled)
	args.row = ACH:Spacer(4, 'full')
	args.allDifficulties = ACH:Toggle(L['SNL_DT_RAID_ALL_DIFFICULTIES'], L['SNL_RAID_DIFFICULTY_DESC'], 5, nil, nil, nil, nil, nil, TooltipDisabled)
	args.hideZero = ACH:Toggle(L['SNL_RAID_HIDE_ZERO'], nil, 6, nil, nil, nil, nil, nil, TooltipDisabled)
	args.shortNames = ACH:Toggle(L['SNL_RAID_SHORT_NAMES'], nil, 7, nil, nil, nil, nil, nil, TooltipDisabled)
	AddSelection(args)

	local inspect = ACH:Group(L['SNL_DT_RAID_PROGRESS'], nil, 10, nil, nil, nil, SNL.ArmoryOptions.PageDisabled)
	modules.armory.args.inspect.args.raidProgress = inspect
	inspect.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, GetInspect, SetInspect)
	inspect.args.description = ACH:Description(L['SNL_RAID_INSPECT_DESC'], 2)
	AddSelection(inspect.args)
end

tinsert(SNL.Configs, configTable)
