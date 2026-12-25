local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local UB = SNL.UIButtons
local function ButtonList(name, order, addons)
	local items, layout
	return SNL:OrderList(name, order, function()
		local db = E.db.snl.uibuttons
		layout = db.layout[addons and 'addons' or db.style]
		items = addons and UB:GetActions('Addon', true) or UB:GetButtons(true)
		local labels = {}
		for i, item in ipairs(items) do
			labels[i] = layout.hidden[item.id] and string.format('|cff888888%s|r', item.label) or item.label
		end
		return labels
	end, function(from, to)
		if not items[from] or not items[to] then
			return
		end
		local orderIDs, positions = layout.order, {}
		for i, id in ipairs(orderIDs) do
			positions[id] = i
		end
		for _, item in ipairs(items) do
			if not positions[item.id] then
				orderIDs[#orderIDs + 1] = item.id
				positions[item.id] = #orderIDs
			end
		end
		table.insert(orderIDs, positions[items[to].id], table.remove(orderIDs, positions[items[from].id]))
		UB:ForUpdateAll()
	end, function(index, mouse)
		if mouse == 'RightButton' and items[index] then
			local id = items[index].id
			layout.hidden[id] = not layout.hidden[id] or nil
			UB:ForUpdateAll()
		end
	end)
end

local function ShortcutOptions()
	local group = ACH:Group(L['SNL_UIBUTTONS_SHORTCUTS'], nil, 10)
	local args = group.args
	local selected, label, icon
	local function Find()
		for i, entry in ipairs(E.global.snl.uibuttons.shortcuts) do
			if entry.action == selected then
				return i, entry
			end
		end
	end
	local function Targets()
		local values = {}
		for _, action in ipairs(UB:GetActions('Addon', true)) do
			values[action.id] = action.label
		end
		return values
	end
	local function Choose(_, id)
		selected = id
		local _, entry = Find()
		label = entry and entry.label or ''
		icon = entry and entry.icon
	end

	args.help = ACH:Description(L['SNL_UIBUTTONS_SHORTCUT_DESC'], 1)
	args.action = ACH:Select(
		L['SNL_UIBUTTONS_TARGET'],
		nil,
		2,
		function()
			local values = Targets()
			if selected and UB:GetAddonCommand(selected) then
				values[selected] = selected
			end
			for _, entry in ipairs(E.global.snl.uibuttons.shortcuts) do
				local id = entry.action
				values[id] = '|cff88dd66*|r ' .. (values[id] or entry.label or id)
			end
			return values
		end,
		nil,
		'double',
		function()
			return selected
		end,
		Choose,
		nil,
		nil,
		true
	)
	args.command = ACH:Input(
		L['SNL_UIBUTTONS_COMMAND'],
		L['SNL_UIBUTTONS_COMMAND_DESC'],
		3,
		false,
		nil,
		function()
			return selected and selected:match('^/.*') or ''
		end,
		function(_, value)
			if value == '' or UB:GetAddonCommand(value) then
				Choose(nil, value ~= '' and value:lower() or nil)
			end
		end,
		nil,
		nil,
		function(_, value)
			return value == '' or UB:GetAddonCommand(value) and true or L['SNL_UIBUTTONS_COMMAND_DESC']
		end
	)
	args.label = ACH:Input(
		L['SNL_UIBUTTONS_LABEL'],
		nil,
		4,
		false,
		nil,
		function()
			return label or ''
		end,
		function(_, value)
			label = value:match('^%s*(.-)%s*$')
		end,
		function()
			return not selected
		end,
		nil,
		function(_, value)
			return (#value <= 64 and not value:find('[%c|]')) or L['SNL_UIBUTTONS_LABEL_INVALID']
		end
	)
	args.icon = ACH:Input(
		L['SNL_UIBUTTONS_ICON'],
		L['SNL_UIBUTTONS_ICON_DESC'],
		4.5,
		false,
		'double',
		function()
			return icon and tostring(icon) or ''
		end,
		function(_, value)
			icon = UB:IconTexture(value)
		end,
		function()
			return not selected
		end,
		nil,
		function(_, value)
			return value:match('^%s*$') and true or UB:IconTexture(value) and true or L['SNL_UIBUTTONS_ICON_DESC']
		end
	)
	local function CannotSave()
		return not selected or not (UB:GetAddonCommand(selected) or Targets()[selected])
	end
	args.save = ACH:Execute(L['SNL_UIBUTTONS_PIN'], nil, 5, function()
		if CannotSave() then
			return
		end
		local entries = E.global.snl.uibuttons.shortcuts
		local index = Find()
		entries[index or #entries + 1] = { action = selected, label = label ~= '' and label or nil, icon = icon }
		UB:ForUpdateAll()
	end)
	args.save.disabled = CannotSave
	args.remove = ACH:Execute(L['SNL_UIBUTTONS_UNPIN'], nil, 6, function()
		local index = Find()
		if index then
			table.remove(E.global.snl.uibuttons.shortcuts, index)
			selected, label, icon = nil, nil, nil
			UB:ForUpdateAll()
		end
	end, nil, L['SNL_UIBUTTONS_UNPIN_CONFIRM'])
	args.remove.disabled = function()
		return not Find()
	end
	return group
end

local function configTable()
	if not SNL.initialized then
		return
	end
	local function Disabled()
		return not E.db.snl.uibuttons.enable
	end
	local function Get(info)
		return E.db.snl.uibuttons[info[#info]]
	end
	local function Set(info, value)
		E.db.snl.uibuttons[info[#info]] = value
		UB:ForUpdateAll()
	end
	local function Quick(category, order)
		local optionsGroup = ACH:Group(UB:GetCategoryLabel(category) .. ' ' .. L['Quick Action'], nil, order, nil, nil, nil, Disabled)
		optionsGroup.inline = true
		optionsGroup.args.enabled = ACH:Toggle(L['Enable'], L['Use quick access (on right click) for this button.'], 1, nil, nil, nil, function()
			return E.db.snl.uibuttons[category].enabled
		end, function(_, value)
			E.db.snl.uibuttons[category].enabled = value
			UB:ForUpdateAll()
		end)
		optionsGroup.args.called = ACH:Select(
			L['Function'],
			nil,
			2,
			function()
				local values = {}
				for _, action in ipairs(UB:GetActions(category)) do
					values[action.id] = action.label
				end
				return values
			end,
			nil,
			nil,
			function()
				return E.db.snl.uibuttons[category].called
			end,
			function(_, value)
				for _, action in ipairs(UB:GetActions(category)) do
					if action.id == value then
						E.db.snl.uibuttons[category].called = value
						UB:ForUpdateAll()
						return
					end
				end
			end
		)
		optionsGroup.hidden = function()
			return #UB:GetActions(category) == 0
		end
		optionsGroup.args.called.disabled = function()
			return Disabled() or not E.db.snl.uibuttons[category].enabled
		end
		return optionsGroup
	end
	local options = ACH:Group(L['UI Buttons'], L['SNL_UIBUTTONS_DESC'], 1, 'tab', Get, Set)
	E.Options.args.snl.args.modules.args.uibuttons = options
	local args = options.args
	args.pending = ACH:Description(function()
		local state = UB:GetStatus()
		return state == 'combat' and L['SNL_UIBUTTONS_COMBAT'] or (state == 'unavailable' and L['SNL_UIBUTTONS_UNAVAILABLE'] or '')
	end, 2)
	args.enable = ACH:Toggle(L['Enable'], nil, 3, nil, nil, nil, Get, Set)
	args.style = ACH:Select(L['UI Buttons Style'], nil, 4, { classic = L['Classic'], dropdown = L['Dropdown'] }, nil, nil, function()
		return E.db.snl.uibuttons.style
	end, function(_, value)
		if value == 'classic' or value == 'dropdown' then
			E.db.snl.uibuttons.style = value
			UB:ForUpdateAll()
		end
	end, Disabled)
	args.size = ACH:Range(L['Size'], nil, 5, { min = 12, max = 32, step = 1 }, nil, Get, Set, Disabled)
	args.spacing = ACH:Range(L['Button Spacing'], nil, 6, { min = 0, max = 10, step = 1 }, nil, Get, Set, Disabled)
	args.useIcons = ACH:Toggle(L['SNL_UIBUTTONS_USE_ICONS'], L['SNL_UIBUTTONS_USE_ICONS_DESC'], 6.5, nil, nil, nil, Get, Set, Disabled)
	args.mouse = ACH:Toggle(L['Mouseover'], nil, 7, nil, nil, nil, Get, Set, Disabled)
	args.menuBackdrop = ACH:Toggle(L['Backdrop'], nil, 8, nil, nil, nil, Get, Set, Disabled)
	args.dropdownBackdrop = ACH:Toggle(L['Dropdown Backdrop'], nil, 9, nil, nil, nil, Get, Set, Disabled)
	args.orientation = ACH:Select(L['Buttons position'], nil, 10, { horizontal = L['Horizontal'], vertical = L['Vertical'] }, nil, nil, Get, Set, Disabled)
	args.point = ACH:Select(L['Anchor Point'], nil, 11, {
		TOPLEFT = L['Top Left'],
		TOP = L['Top'],
		TOPRIGHT = L['Top Right'],
		LEFT = L['Left'],
		CENTER = L['Center'],
		RIGHT = L['Right'],
		BOTTOMLEFT = L['Bottom Left'],
		BOTTOM = L['Bottom'],
		BOTTOMRIGHT = L['Bottom Right'],
	}, nil, nil, Get, Set, Disabled)
	args.anchor = ACH:Select(L['Attach To'], nil, 12, {
		TOPLEFT = L['Top Left'],
		TOP = L['Top'],
		TOPRIGHT = L['Top Right'],
		LEFT = L['Left'],
		CENTER = L['Center'],
		RIGHT = L['Right'],
		BOTTOMLEFT = L['Bottom Left'],
		BOTTOM = L['Bottom'],
		BOTTOMRIGHT = L['Bottom Right'],
	}, nil, nil, Get, Set, Disabled)
	args.xoffset = ACH:Range(L['X-Offset'], nil, 13, { min = -100, max = 100, step = 1 }, nil, Get, Set, Disabled)
	args.yoffset = ACH:Range(L['Y-Offset'], nil, 14, { min = -100, max = 100, step = 1 }, nil, Get, Set, Disabled)
	args.advanced = ACH:Group(L['Advanced Options'], nil, 8, nil, nil, nil, Disabled)
	args.advanced.args.strata = ACH:Select(L['UI Buttons Strata'], nil, 1, {
		BACKGROUND = L['Background'],
		LOW = L['Low'],
		MEDIUM = L['Medium'],
		HIGH = L['High'],
		DIALOG = L['Dialog'],
		FULLSCREEN = L['Fullscreen'],
		FULLSCREEN_DIALOG = L['Fullscreen Dialog'],
		TOOLTIP = L['Tooltip'],
	}, nil, nil, Get, Set)
	args.advanced.args.level = ACH:Range(L['Frame Level'], nil, 2, { min = 1, max = 250, step = 1 }, nil, Get, Set)
	args.advanced.args.transparent = ACH:Select(L['Backdrop Template'], nil, 3, { NO = NONE, Default = DEFAULT, Transparent = L['Transparent'] }, nil, nil, Get, Set)
	args.rollDescription = ACH:Description(L['SNL_UIBUTTONS_ROLL_DESC'], 16)
	args.minroll = ACH:Input(
		L['Minimum Roll Value'],
		nil,
		17,
		nil,
		nil,
		function()
			return tostring(E.db.snl.uibuttons.customroll['min'])
		end,
		function(_, value)
			E.db.snl.uibuttons.customroll['min'] = value
		end,
		Disabled,
		nil,
		function(_, value)
			local number = tonumber(value)
			return number and number == number and number >= 0 and number <= 1000000 and number == math.floor(number) or L['SNL_UIBUTTONS_ROLL_INVALID']
		end
	)
	args.maxroll = ACH:Input(
		L['Maximum Roll Value'],
		nil,
		18,
		nil,
		nil,
		function()
			return tostring(E.db.snl.uibuttons.customroll['max'])
		end,
		function(_, value)
			E.db.snl.uibuttons.customroll['max'] = value
		end,
		Disabled,
		nil,
		function(_, value)
			local number = tonumber(value)
			return number and number == number and number >= 0 and number <= 1000000 and number == math.floor(number) or L['SNL_UIBUTTONS_ROLL_INVALID']
		end
	)
	args.layoutRow = ACH:Spacer(1, 'full')
	args.displayRow = ACH:Spacer(1, 'full')
	args.positionRow = ACH:Spacer(1, 'full')
	args.backdropRow = ACH:Spacer(1, 'full')
	args.style.width, args.orientation.width = 1.5, 1.5
	args.size.width, args.spacing.width = 1.5, 1.5
	args.mouse.width, args.menuBackdrop.width = 1.5, 1.5
	args.point.width, args.anchor.width = 1.5, 1.5
	args.xoffset.width, args.yoffset.width = 1.5, 1.5
	args.shortcuts = ShortcutOptions()
	args.shortcuts.disabled = Disabled
	args.buttons = ACH:Group(L['SNL_UIBUTTONS_BUTTONS'], nil, 9, nil, nil, nil, Disabled)
	local buttons = args.buttons.args
	buttons.help = ACH:Description(L['SNL_UIBUTTONS_ORDER_DESC'], 1)
	buttons.bar = ButtonList(L['UI Buttons'], 2)
	buttons.addons = ButtonList(L['SNL_UIBUTTONS_ADDONS'], 3, true)
	args.quickActions = ACH:Group(L['Quick Action'], nil, 6, nil, nil, nil, Disabled)
	args.quickActions.args.Config = Quick('Config', 1)
	args.quickActions.args.Addon = Quick('Addon', 2)
	args.quickActions.args.Status = Quick('Status', 3)
	args.quickActions.args.Roll = Quick('Roll', 4)
	local function Section(key, label, order, keys)
		local group = ACH:Group(label, nil, order, nil, Get, Set, Disabled)
		for index, name in ipairs(keys) do
			group.args[name] = args[name]
			group.args[name].order = index
			args[name] = nil
		end
		args[key] = group
	end
	Section('appearance', L['Appearance'], 4, { 'style', 'orientation', 'layoutRow', 'size', 'spacing', 'displayRow', 'mouse', 'menuBackdrop', 'useIcons' })
	Section('popup', L['Dropdown'], 5, { 'point', 'anchor', 'positionRow', 'xoffset', 'yoffset', 'backdropRow', 'dropdownBackdrop' })
	Section('rolls', L['SNL_UIBUTTONS_ROLL'], 7, { 'rollDescription', 'minroll', 'maxroll' })
end

tinsert(SNL.Configs, configTable)
