local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH

local SUF = SNL.UnitFrames
local unitNames = {
	player = 'Player',
	target = 'Target',
	targettarget = 'TargetTarget',
	targettargettarget = 'TargetTargetTarget',
	focus = 'Focus',
	focustarget = 'FocusTarget',
	pet = 'Pet',
	party = 'Party',
	raid1 = 'Raid 1',
	raid2 = 'Raid 2',
	raid3 = 'Raid 3',
	tank = 'Tank',
	assist = 'Assist',
	arena = 'Arena',
}
local unitOrder = {
	individualUnits = { 'player', 'target', 'targettarget', 'targettargettarget', 'focus', 'focustarget', 'pet' },
	groupUnits = { 'party', 'raid1', 'raid2', 'raid3', 'tank', 'assist', 'arena' },
}
local textureChoices = {}

local function IndicatorChoices(kind)
	local values, order = {}, {}
	local function Add(key, label)
		local icon = SUF.IndicatorTextures[kind][key]
		if not icon then return end
		local preview
		if icon.coords then
			preview = CreateTextureMarkup(icon.texture, icon.fileWidth, icon.fileHeight, 14, 14, unpack(icon.coords))
		elseif icon.atlas then
			preview = CreateAtlasMarkup(icon.atlas, 14, 14)
		else
			preview = E:TextureString(icon.texture, ':14:14')
		end
		values[key] = preview..' '..label
		order[#order + 1] = key
	end

	local skull = _G.RAID_TARGET_8 or L['SNL_UF_ICON_SKULL']
	Add('SKULL', skull)
	if kind == 'death' then
		for i = 1, 4 do
			Add('SKULL'..i, skull..' '..i)
		end
		Add('RAID', L['SNL_UF_ICON_RAID_MARKER'])
		Add('TARGET', L['Target'])
		Add('ARENA', L['Arena'])
		Add('CROSSBONES', L['SNL_UF_ICON_CROSSBONES'])
		Add('DUNGEON', _G.LFG_TYPE_DUNGEON or L['Dungeons'])
		Add('NAMEPLATE', L['Nameplate'])
		Add('TOMBSTONE', L['SNL_UF_ICON_TOMBSTONE'])
	else
		Add('ALERT', L['SNL_UF_ICON_ALERT'])
		Add('ARTHAS', L['SNL_UF_ICON_ARTHAS'])
		Add('PASS', _G.PASS or L['SNL_UF_ICON_PASS'])
		Add('NOTREADY', _G.NOT_READY or L['SNL_UF_ICON_NOT_READY'])
	end
	values.CUSTOM = L['CUSTOM']
	order[#order + 1] = 'CUSTOM'
	return { values = values, order = order }
end

local function LayoutRow(first, second, third, hidden)
	for _, option in ipairs({ first, second, third }) do
		option.width, option.relWidth = 'relative', 0.33
		option.hidden = hidden
	end
end

local function AddPositionOptions(args, hidden)
	local C = unpack(E.Config)
	args.anchorPoint = ACH:Select(L['Anchor Point'], nil, 5, C.Values.AllPoints)
	args.xOffset = ACH:Range(L['X-Offset'], nil, 6, { min = -300, max = 300, step = 1 })
	args.yOffset = ACH:Range(L['Y-Offset'], nil, 7, { min = -300, max = 300, step = 1 })
	LayoutRow(args.anchorPoint, args.xOffset, args.yOffset, hidden)
end

local function IconOptions(group, key, kind)
	local choices = textureChoices[kind]
	local function Config()
		return E.db.snl.unitframe.units[group][key]
	end
	local options = ACH:Group(L[kind == 'death' and 'Death Indicator' or 'Offline Indicator'], nil, kind == 'death' and 1 or 2, nil, function(info)
		return Config()[info[#info]]
	end, function(info, value)
		local db = Config()
		db[info[#info]] = value
		SUF:UpdateIndicator(group, db.enable and kind)
	end)
	options.inline = true
	options.hidden = function() return not E.private.unitframe.enable or not SUF:GetHelperCapabilities(group)[kind] end
	local function Disabled()
		return not E.private.unitframe.enable or not Config().enable
	end
	options.disabled = function() return not E.private.unitframe.enable end
	local args = options.args
	args.enable = ACH:Toggle(L['Enable'], nil, 0)
	args.enable.disabled = options.hidden
	args.texture = ACH:Select(L['Texture'], nil, 1, function()
		local custom = Config().custom
		if type(custom) ~= 'string' or custom == '' or custom:find('[|:\r\n]') then return choices.values end
		local values = CopyTable(choices.values)
		values.CUSTOM = E:TextureString(custom, ':14:14')..' '..values.CUSTOM
		return values
	end)
	args.texture.sorting = choices.order
	args.texture.disabled = Disabled
	args.texture.get = function()
		local selected = Config().texture
		return choices.values[selected] and selected or (kind == 'death' and 'SKULL' or 'ALERT')
	end
	args.size = ACH:Range(L['Size'], nil, 2, { min = 6, max = 128, step = 1 })
	args.size.disabled = Disabled
	LayoutRow(args.enable, args.texture, args.size)
	args.custom = ACH:Input(L['Custom Texture'], nil, 3, nil, 'full')
	args.custom.hidden = function()
		return Disabled() or Config().texture ~= 'CUSTOM'
	end
	AddPositionOptions(args, Disabled)
	args.keepSizeRatio = ACH:Toggle(L['Keep Size Ratio'], nil, 8)
	args.keepSizeRatio.hidden = Disabled
	args.height = ACH:Range(L['Height'], nil, 9, { min = 6, max = 128, step = 1 })
	args.height.hidden = function()
		return Disabled() or Config().keepSizeRatio
	end
	return options
end

local function TextOptions(group, key)
	local C = unpack(E.Config)
	local function Config()
		return E.db.snl.unitframe.units[group].pvpicontext[key]
	end
	local options = ACH:Group('', nil, key == 'level' and 2 or 3, nil, function(info)
		return Config()[info[#info]]
	end, function(info, value)
		Config()[info[#info]] = value
		SUF:ForUpdateAll()
	end)
	options.inline = true
	options.hidden = function() return not E.private.unitframe.enable or not SUF:GetHelperCapabilities(group)[key] end
	local function Hidden() return not Config().enable end
	local args = options.args
	args.enable = ACH:Toggle(key == 'level' and L["SNL_UF_PVP_LEVEL"] or L["SNL_UF_PVP_TIMER"], nil, 0)
	args.enable.disabled = options.hidden
	args.enable.width = 'full'
	AddPositionOptions(args, Hidden)
	args.font = ACH:SharedMediaFont(L['Font'], nil, 8)
	args.fontSize = ACH:Range(L['Font Size'], nil, 9, { min = 6, max = 64, step = 1 })
	args.fontOutline = ACH:Select(L['Font Outline'], nil, 10, C.Values.FontFlags)
	LayoutRow(args.font, args.fontSize, args.fontOutline, Hidden)
	return options
end

local function UnitOptions(group, index)
	local options = ACH:Group(L[unitNames[group] or group], nil, index)
	local db = E.db.snl.unitframe.units[group]
	local caps = SUF:GetHelperCapabilities(group)
	if db.deathIndicator and caps.death then
		options.args.deathIndicator = IconOptions(group, 'deathIndicator', 'death')
	end
	if db.offlineIndicator and caps.offline then
		options.args.offlineIndicator = IconOptions(group, 'offlineIndicator', 'offline')
	end
	if (group == 'player' or group == 'target') and db.pvpicontext and (caps.level or caps.timer) then
		local pvp = ACH:Group(L["SNL_UF_PVP_TEXT"], nil, 3)
		pvp.inline = true
		pvp.hidden = function()
			local caps = SUF:GetHelperCapabilities(group)
			return not E.private.unitframe.enable or (not caps.level and not caps.timer)
		end
		pvp.args.desc = ACH:Description(function()
			return E.db.unitframe.units[group].pvpIcon.enable and L["SNL_UF_PVP_DESC"] or L["SNL_UF_PVP_OFF"]
		end, 0)
		pvp.args.iconSettings = ACH:Execute(L["SNL_UF_PVP_SETTINGS"], L['PvP & Prestige Icon'], 1, function()
			E.Libs.AceConfigDialog:SelectGroup('ElvUI', 'unitframe', 'individualUnits', group, 'pvpIcon')
		end)
		pvp.args.desc.width, pvp.args.desc.relWidth = 'relative', 0.66
		pvp.args.iconSettings.width, pvp.args.iconSettings.relWidth = 'relative', 0.33
		if db.pvpicontext.level and caps.level then
			pvp.args.level = TextOptions(group, 'level')
		end
		if db.pvpicontext.timer and caps.timer then
			pvp.args.timer = TextOptions(group, 'timer')
		end
		options.args.pvpicontext = pvp
	end
	if next(options.args) then
		return options
	end
end

local function TextureOptions(kind, name, index)
	local function Config()
		return E.db.snl.unitframe.statusbarTextures[kind]
	end
	local optionsGroup = ACH:Group('', nil, index, nil, function(info)
		return Config()[info[#info]]
	end, function(info, value)
		Config()[info[#info]] = value
		SUF:ReapplyTextureType(kind)
	end)
	optionsGroup.inline = true
	local args = optionsGroup.args
	args.enable = ACH:Toggle(L[name], nil, 1)
	args.texture = ACH:SharedMediaStatusbar(L['Texture'], nil, 2, nil, nil, nil, function()
		return not Config().enable
	end)
	args.reapply = ACH:Execute(L["SNL_UF_REAPPLY"], nil, 3, function()
		SUF:ReapplyTextureType(kind)
	end)
	args.reapply.disabled = args.texture.disabled
	LayoutRow(args.enable, args.texture, args.reapply)
	args.yielded = ACH:Description(L["SNL_UF_TEXTURE_YIELDED"], 4, nil, nil, nil, nil, nil, nil, function()
		return SUF:GetTextureLeaseStatus(kind).yielded == 0
	end)
	args.unavailable = ACH:Description(L["SNL_UF_TEXTURE_UNAVAILABLE"], 5, nil, nil, nil, nil, nil, nil, function()
		return SUF:GetTextureLeaseStatus(kind).unavailable == 0
	end)
	return optionsGroup
end

local function configTable()
	if not SNL.initialized then
		return
	end
	local options = ACH:Group(L['UnitFrames'], nil, 1, 'tab')
	E.Options.args.snl.args.modules.args.unitframe = options
	local general = ACH:Group(L['General'], nil, 1)
	options.args.general = general
	general.args.desc = ACH:Description(L["SNL_UF_OWNED_DESC"], 0)
	general.args.shortcuts = ACH:Header(L["SNL_UF_SHORTCUTS"], 1)
	general.args.core = ACH:Execute(L['UnitFrames'], L["SNL_UF_CORE_DESC"], 2, function()
		E.Libs.AceConfigDialog:SelectGroup('ElvUI', 'unitframe')
	end)
	general.args.fonts = ACH:Execute(L['Fonts'], nil, 3, function()
		E.Libs.AceConfigDialog:SelectGroup('ElvUI', 'unitframe', 'generalOptionsGroup', 'fontGroup')
	end)
	general.args.roleIcons = ACH:Execute(L['Role Icon'], nil, 4, function()
		E.Libs.AceConfigDialog:SelectGroup('ElvUI', 'snl', 'media', 'roleIcons')
	end)
	LayoutRow(general.args.core, general.args.fonts, general.args.roleIcons)
	general.args.pending = ACH:Description(L["SNL_UF_COMBAT_PENDING"], 5, nil, nil, nil, nil, nil, nil, function()
		return not SUF.ownedPending
	end)
	local textures = ACH:Group(L['StatusBar Texture'], nil, 6)
	textures.inline = true
	textures.args.desc = ACH:Description(L["SNL_UF_TEXTURE_DESC"], 0)
	general.args.statusTextures = textures
	textures.args.powerbar = TextureOptions('powerbar', 'Power', 1)
	textures.args.castbar = TextureOptions('castbar', 'Cast Bar', 2)
	textures.args.classbar = TextureOptions('classbar', 'Class Bar', 3)
	textures.args.aurabar = TextureOptions('aurabar', 'Aura Bars', 4)
	general.args.restore = ACH:Execute(L['Restore Defaults'], nil, 9, function()
		SNL:Reset('unitframe')
	end)
	local individual = ACH:Group(L['Individual Units'], nil, 2, 'tab', nil, nil, function()
		return not E.private.unitframe.enable
	end)
	local groups = ACH:Group(L['Group Units'], nil, 3, 'tab', nil, nil, individual.disabled)
	options.args.individualUnits, options.args.groupUnits = individual, groups
	textureChoices.death = IndicatorChoices('death')
	textureChoices.offline = IndicatorChoices('offline')
	for section, units in pairs(unitOrder) do
		local target = options.args[section]
		for index, group in ipairs(units) do
			if E.db.snl.unitframe.units[group] then
				target.args[group] = UnitOptions(group, index)
			end
		end
	end
end

tinsert(SNL.Configs, configTable)
