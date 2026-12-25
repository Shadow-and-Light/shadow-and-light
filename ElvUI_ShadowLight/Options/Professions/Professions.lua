local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local Pr = SNL.Professions
local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local DoesItemExist = C_Item and C_Item.DoesItemExistByID

local function ItemID(value)
	if type(value) ~= 'string' then
		return
	end
	local digits = value:match('^%s*(%d+)%s*$')
	local id = digits and tonumber(digits)
	return id and id > 0 and id <= 2147483647 and id or nil
end

local function ExcludedItemID(value)
	if E:IsSecretValue(value) or type(value) ~= 'string' then
		return
	end
	local id = ItemID(value:match('|Hitem:(%d+)[:|]') or value)
	if id and DoesItemExist then
		local exists = DoesItemExist(id)
		if E:IsSecretValue(exists) or not exists then
			return
		end
	end
	return id
end

local function ExcludedItems()
	local values = {}
	for id in pairs(E.global.snl.professions.excludedItems) do
		local name = GetItemInfo and GetItemInfo(id)
		if not E:IsSecretValue(name) and type(name) == 'string' and name ~= '' then
			values[id] = name .. '  |cff888888' .. id .. '|r'
		else
			values[id] = tostring(id)
		end
	end
	return values
end

local function ExclusionOptions()
	local ACH = E.Libs.ACH
	local selected
	local group = ACH:Group(L['SNL_PROCESSING_EXCLUSIONS'], nil, 4)
	local args = group.args
	args.info = ACH:Description(L['SNL_PROCESSING_EXCLUSIONS_DESC'], 1)
	args.excludeSets = ACH:Toggle(
		L['SNL_PROCESSING_EXCLUDE_SETS'],
		nil,
		2,
		nil,
		nil,
		'full',
		function()
			return Pr:GetProcessingConfig().excludeSets
		end,
		function(_, value)
			Pr:GetProcessingConfig().excludeSets = value
			Pr:RefreshProcessingGlows()
		end,
		nil,
		function()
			return not SNL.BagInfo:IsSupported()
		end
	)
	args.useExclusions = ACH:Toggle(L['SNL_PROCESSING_USE_EXCLUSIONS'], nil, 3, nil, nil, 'full', function()
		return Pr:GetProcessingConfig().useExclusions
	end, function(_, value)
		Pr:GetProcessingConfig().useExclusions = value
		Pr:RefreshProcessingGlows()
	end)
	args.add = ACH:Input(
		L['SNL_PROCESSING_EXCLUDE_ADD'],
		nil,
		4,
		false,
		'full',
		function()
			return ''
		end,
		function(_, value)
			local id = ExcludedItemID(value)
			if id then
				selected = id
				E.global.snl.professions.excludedItems[id] = true
				Pr:RefreshProcessingGlows()
			end
		end,
		nil,
		nil,
		function(_, value)
			return ExcludedItemID(value) and true or L['SNL_PROCESSING_EXCLUDE_INVALID']
		end
	)
	args.items = ACH:Select(L['SNL_PROCESSING_EXCLUDE_LIST'], nil, 5, ExcludedItems, nil, 'double', function()
		return selected
	end, function(_, value)
		selected = value
	end, nil, nil, true)
	args.remove = ACH:Execute(
		REMOVE or L['SNL_PROCESSING_EXCLUDE_REMOVE'],
		nil,
		6,
		function()
			if selected then
				E.global.snl.professions.excludedItems[selected] = nil
				selected = nil
				Pr:RefreshProcessingGlows()
			end
		end,
		nil,
		L['SNL_PROCESSING_EXCLUDE_CONFIRM'],
		nil,
		nil,
		nil,
		function()
			return not selected or not E.global.snl.professions.excludedItems[selected]
		end
	)
	return group
end

local function GlowOptions(key, label, order, fill)
	local ACH = E.Libs.ACH
	local styles = { ['Pixel Glow'] = L['Pixel Glow'], ['Autocast Shine'] = L['Autocast Shine'], ['Button Glow'] = L['Button Glow'], ['Proc Glow'] = L['Proc Glow'] }
	if fill then
		styles.FILL = L['SNL_PROCESSING_FILL']
	end
	local disabled = function()
		return not E.db.snl.professions.processing.enable
	end
	local styleDisabled = function()
		return disabled() or not E.db.snl.professions.processing[key].enable
	end
	local group = ACH:Group(label, nil, order, nil, function(info)
		return E.db.snl.professions.processing[key][info[#info]]
	end, function(info, value)
		E.db.snl.professions.processing[key][info[#info]] = value
		Pr:RefreshProcessingGlows()
	end)
	local args = group.args
	args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, nil, disabled)
	args.enableSpacer = ACH:Spacer(1.5, 'full')
	args.style = ACH:Select(L['Style'], nil, 2, styles, nil, nil, nil, nil, styleDisabled)
	args.useActionColor = ACH:Toggle(L['SNL_PROCESSING_USE_ACTION_COLOR'], nil, 2.5, nil, nil, nil, nil, nil, styleDisabled)
	args.color = ACH:Color(L['Color'], nil, 3, true, nil, function()
		local c, d = E.db.snl.professions.processing[key].color, P.snl.professions.processing[key].color
		return c[1], c[2], c[3], c[4], d[1], d[2], d[3], d[4]
	end, function(_, r, g, b, a)
		E.db.snl.professions.processing[key].color = { r, g, b, a }
		Pr:RefreshProcessingGlows()
	end, function()
		return styleDisabled() or E.db.snl.professions.processing[key].useActionColor
	end)
	args.appearanceSpacer = ACH:Spacer(3.5, 'full')
	args.speed = ACH:Range(L['Speed'], nil, 4, { min = 0.05, max = 2, step = 0.05 }, nil, nil, nil, styleDisabled)
	args.lines = ACH:Range(L['SNL_PROCESSING_GLOW_PARTICLES'], nil, 5, { min = 1, max = 16, step = 1 }, nil, nil, nil, styleDisabled)
	args.size = ACH:Range(L['SNL_PROCESSING_GLOW_THICKNESS'], nil, 6, { min = 1, max = 8, step = 1 }, nil, nil, nil, styleDisabled)
	args.duration = ACH:Range(L['Duration'], nil, 7, { min = 0.1, max = 3, step = 0.1 }, nil, nil, nil, styleDisabled)
	args.startAnimation = ACH:Toggle(L['SNL_PROCESSING_GLOW_START'], nil, 8, nil, nil, nil, nil, nil, styleDisabled)
	args.speed.hidden = function()
		local style = E.db.snl.professions.processing[key].style
		return style == 'FILL' or style == 'Proc Glow'
	end
	args.lines.hidden = function()
		local style = E.db.snl.professions.processing[key].style
		return style ~= 'Pixel Glow' and style ~= 'Autocast Shine'
	end
	args.size.hidden = function()
		return E.db.snl.professions.processing[key].style ~= 'Pixel Glow'
	end
	args.duration.hidden = function()
		return E.db.snl.professions.processing[key].style ~= 'Proc Glow'
	end
	args.startAnimation.hidden = args.duration.hidden
	return group
end
local function ActionColorOptions()
	local ACH = E.Libs.ACH
	local group = ACH:Group(L['SNL_PROCESSING_ACTION_COLORS'], nil, 3)
	group.disabled = function()
		return not E.db.snl.professions.processing.enable
	end
	local labels = { disenchant = L['SNL_PROCESSING_DISENCHANT'], mill = L['SNL_PROCESSING_MILL'], prospect = L['SNL_PROCESSING_PROSPECT'], lockpick = L['SNL_PROCESSING_LOCKPICK'], key = L['SNL_PROCESSING_KEY_BUTTON'] }
	for order, action in ipairs({ 'disenchant', 'mill', 'prospect', 'lockpick', 'key' }) do
		local key = action
		group.args[key] = ACH:Color(labels[key], nil, order, true, nil, function()
			local c, d = E.db.snl.professions.processing.actionColors[key], P.snl.professions.processing.actionColors[key]
			return c[1], c[2], c[3], c[4], d[1], d[2], d[3], d[4]
		end, function(_, r, g, b, a)
			E.db.snl.professions.processing.actionColors[key] = { r, g, b, a }
			Pr:RefreshProcessingGlows()
		end)
	end
	return group
end
local function configTable()
	if not SNL.initialized then
		return
	end
	local ACH = E.Libs.ACH
	E.Options.args.snl.args.modules.args.professions = ACH:Group(L['Professions'], nil, 1, 'tab', nil, nil, nil, function()
		return not Pr:IsProcessingSupported() and not SNL.Fishing:IsSupported() and not SNL.Fishing:IsSupported('autoLoot')
	end)
	local groups = E.Options.args.snl.args.modules.args.professions.args
	groups.processing = ACH:Group(L['SNL_PROCESSING_ACTIONS'], nil, 1, nil, nil, nil, nil, function()
		return not Pr:IsProcessingSupported()
	end)
	local args = groups.processing.args
	args.info = ACH:Description(L['SNL_PROCESSING_DESC'], 0)
	args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, function()
		return E.db.snl.professions.processing.enable
	end, function(_, value)
		E.db.snl.professions.processing.enable = value
		Pr:ForUpdateAll()
	end)
	args.enableSpacer = ACH:Spacer(1.5, 'full')
	args.keyItemID = ACH:Input(
		L['SNL_PROCESSING_KEY_ID'],
		L['SNL_PROCESSING_KEY_DESC'],
		2,
		false,
		'full',
		function()
			local id = E.db.snl.professions.processing.keyItemID
			return type(id) == 'number' and tostring(id) or ''
		end,
		function(_, value)
			if not value:match('^%s*$') and not ItemID(value) then
				return
			end
			E.db.snl.professions.processing.keyItemID = ItemID(value)
			Pr:ForUpdateAll()
		end,
		function()
			return not E.db.snl.professions.processing.enable
		end,
		nil,
		function(_, value)
			if value:match('^%s*$') then
				return true
			end
			return ItemID(value) and true or L['SNL_PROCESSING_KEY_DESC']
		end
	)
	args.highlight = ACH:Select(L['SNL_PROCESSING_HIGHLIGHT'], L['SNL_PROCESSING_HIGHLIGHT_DESC'], 2.5, { HOVER = L['SNL_PROCESSING_HOVER'], ALL = L['SNL_PROCESSING_ALL'], NONE = L['None'] }, nil, nil, function()
		return E.db.snl.professions.processing.highlight
	end, function(_, value)
		E.db.snl.professions.processing.highlight = value
		Pr:ClearActionHover()
	end, function()
		return not E.db.snl.professions.processing.enable
	end)
	args.native = ACH:Description(L['SNL_PROCESSING_NATIVE_UI'], 3)
	args.pending = ACH:Description(L['SNL_PROCESSING_PENDING'], 4, nil, nil, nil, nil, nil, nil, function()
		return not Pr:GetProcessingStatus().pending
	end)
	args.glows = ACH:Group(L['Custom Glow'], nil, 5, 'tab')
	args.glows.args.slotGlow = GlowOptions('slotGlow', L['SNL_PROCESSING_SLOT_GLOW'], 1, true)
	args.glows.args.actionGlow = GlowOptions('actionGlow', L['SNL_PROCESSING_ACTION_GLOW'], 2, false)
	args.glows.args.actionColors = ActionColorOptions()
	args.glows.args.exclusions = ExclusionOptions()
	groups.fishing = SNL:CreateFishingOptions()
end
tinsert(SNL.Configs, configTable)
