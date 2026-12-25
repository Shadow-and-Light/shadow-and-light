local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local B = SNL.BlizzRaid

local function Get(info)
	return E.db.snl.media.roleIcons[info[#info]]
end

local function Set(info, value)
	local key = info[#info]
	local db = E.db.snl.media.roleIcons
	if key == 'style' and not SNL.rolePaths[value] then return end
	db[key] = value

	if key == 'unitframe' then
		SNL.UnitFrames:ForUpdateAll()
	else
		if key == 'style' and db.unitframe then SNL.UnitFrames:RefreshRoleIcons() end
		B:ForUpdateAll()
	end
end

local function configTable()
	if not SNL.initialized then return end
	local snl = E.Options.args.snl.args
	snl.media = snl.media or ACH:Group(L['Media'], nil, 20, 'tab')
	local options = ACH:Group(L['Role Icon'], nil, 10, nil, Get, Set)
	snl.media.args.roleIcons = options

	local values, order = {}, {}
	local roles = { 'TANK', 'HEALER', 'DAMAGER' }
	for name, paths in pairs(SNL.rolePaths) do
		local label = {}
		for _, role in ipairs(roles) do
			if paths[role] then
				label[#label + 1] = E:TextureString(paths[role], ':14:14')
			end
		end
		label[#label + 1] = name
		values[name] = table.concat(label, ' ')
		order[#order + 1] = name
	end
	table.sort(order)
	options.args.style = ACH:Select(L['Style'], nil, 1, values, nil, 1.25)
	options.args.style.sorting = order
	options.args.targets = ACH:Header(L['Show role icons'], 2)
	options.args.unitframe = ACH:Toggle(L['UnitFrames'], nil, 3, nil, nil, nil, nil, nil, function()
		return not E.private.unitframe.enable
	end)
	options.args.chat = ACH:Toggle(L['Chat'], nil, 4, nil, nil, nil, nil, nil, function()
		return not E.Chat or not E.Chat.RoleIcons or not E.private.chat.enable
	end)
	options.args.raidUtility = ACH:Toggle(L['Raid Utility'], nil, 5, nil, nil, nil, nil, nil, nil, function()
		return not B:SupportsUtilityIcons()
	end)
	options.args.raidRoster = ACH:Toggle(L['Raid'], L["SNL_RAID_MANAGER_DESC"], 6, nil, nil, nil, nil, nil, nil, function()
		return not B:IsSupported()
	end)
end

table.insert(SNL.Configs, configTable)
