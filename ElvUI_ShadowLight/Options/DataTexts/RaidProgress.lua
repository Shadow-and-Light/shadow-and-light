local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH, DTP = E.Libs.ACH, SNL.Datatexts
local Progress = DTP.raidProgress

local function Refresh()
	E.DataTexts:ForceUpdate_DataText('S&L Raid Progress')
end

local function Raids()
	local raids = { [0] = Progress.order and L['SNL_DT_RAID_ALL'] or L['SNL_DT_RAID_CURRENT'] }
	for id in pairs(Progress.raids) do
		raids[id] = Progress:RaidName(id)
	end
	return raids
end

local function DifficultyOrder()
	local order = { 0 }
	local ids = Progress:Selection()
	for _, mode in ipairs(Progress.difficulties) do
		if Progress:SupportsDifficulty(ids, mode) then
			order[#order + 1] = mode
		end
	end
	return order
end

local function Difficulties()
	local modes = {}
	for _, mode in ipairs(DifficultyOrder()) do
		modes[mode] = mode == 0 and L['SNL_DT_RAID_AUTOMATIC'] or Progress:DifficultyName(mode)
	end
	return modes
end

local function Get(info)
	local key = info[#info]
	if key == 'difficulty' and Progress.difficulties then return Progress:SelectedDifficulty(Progress:Selection()) end
	return E.db.snl.dt.raidprogress[key]
end

local function Set(info, value)
	local key = info[#info]
	local config = E.db.snl.dt.raidprogress
	config[key] = value
	if key == 'raid' and Progress.difficulties then
		config.difficulty = Progress:SelectedDifficulty(Progress:Selection())
	end
	Refresh()
end

local function configTable()
	if not SNL.initialized then return end
	local group = ACH:Group(L['SNL_DT_RAID_PROGRESS'], nil, 5.5, nil, Get, Set)
	E.Options.args.snl.args.modules.args.datatext.args.raidprogress = group
	local args = group.args
	DTP:LabelOptions(args, 'raidprogress', Refresh)

	local order = Progress:RaidOrder()
	table.insert(order, 1, 0)
	args.description = ACH:Description(Progress.description, 3)
	args.raid = ACH:Select(L['SNL_DT_RAID'], nil, 4, Raids, nil, 'double')
	args.raid.sorting = order
	if Progress.difficulties then
		local desc = E.Mists and L['SNL_DT_RAID_MISTS_AUTOMATIC'] or L['SNL_DT_RAID_AUTOMATIC_DESC']
		args.difficulty = ACH:Select(L['SNL_DT_RAID_DIFFICULTY'], desc, 5, Difficulties)
		args.difficulty.sorting = DifficultyOrder
		args.allDifficulties = ACH:Toggle(L['SNL_DT_RAID_ALL_DIFFICULTIES'], nil, 7)
	end
	args.tooltip = ACH:Header(L['Tooltip'], 6)
	args.hideHints = ACH:Toggle(L['Hide Hints'], nil, 8)
end

tinsert(SNL.Configs, configTable)
