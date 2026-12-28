local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local LP, ACH = SNL.LocationPanel, E.Libs.ACH

local function Disabled()
	return not E.db.snl.locationPanel.enable
end

local function SeparatorDisabled()
	local db = E.db.snl.locationPanel
	return not db.enable or db.display == 'ZONE' or db.display == 'SUBZONE'
end

local function ColorPicker(order, field, mode, coords)
	return ACH:Color(L['Custom Color'], nil, order, nil, nil, function()
		local db, defaults = E.db.snl.locationPanel, P.snl.locationPanel
		local c, d = (coords and db.coords or db)[field], (coords and defaults.coords or defaults)[field]
		return c.r, c.g, c.b, nil, d.r, d.g, d.b
	end, function(_, r, g, b)
		local db = E.db.snl.locationPanel
		local c = (coords and db.coords or db)[field]
		c.r, c.g, c.b = r, g, b
		LP:UpdateCoords(db.throttle)
	end, function()
		local db = E.db.snl.locationPanel
		return not db.enable or (coords and not db.coords.enable) or (coords and db.coords or db)[mode] ~= 'CUSTOM'
	end)
end

local function FontGroup(order)
	local C = unpack(E.Config)
	local group = ACH:Group(L['Font Group'], nil, order)
	group.inline = true
	group.args.font = ACH:SharedMediaFont(L['Font'], nil, 1)
	group.args.fontSize = ACH:Range(L['Font Size'], nil, 2, C.Values.FontSize)
	group.args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 3)
	return group
end

local function GetBinding(info)
	return E.db.snl.locationPanel.bindings[info[#info]]
end

local function SetBinding(info, value)
	local bindings, key = E.db.snl.locationPanel.bindings, info[#info]
	if value ~= 'NONE' then
		for _, action in ipairs(LP.PanelActions) do
			if bindings[action.key] == value then
				bindings[action.key] = bindings[key]
				break
			end
		end
	end
	bindings[key] = value
	LP:ForUpdateAll()
end

local function BindingOptions()
	local group = ACH:Group(L['SNL_LOCATION_BINDINGS'], nil, 11, nil, GetBinding, SetBinding, Disabled)
	group.inline = true
	group.args.help = ACH:Description(L['SNL_LOCATION_BINDINGS_DESC'], 1)
	for order, action in ipairs(LP.PanelActions) do
		local option = ACH:Select(action.name, nil, order + 1, LP.BindingNames)
		option.sorting = LP.BindingOrder
		group.args[action.key] = option
	end
	group.args.waypoint.disabled = function()
		local travel = E.db.snl.locationPanel.travel
		return Disabled() or not travel.enable or not LP:HasWaypointProvider(travel.waypointProvider)
	end
	return group
end

function LP:AppearanceOptions(args, setPanel)
	local general = ACH:Group(L['General'], nil, 10, nil, nil, setPanel, Disabled)
	args.general = general
	local panel = general.args
	panel.combathide = ACH:Toggle(L['Hide In Combat'], nil, 1)
	if LP.classHall then
		panel.orderhallhide = ACH:Toggle(L['Hide In Class Hall'], nil, 2)
	end
	panel.mouseover = ACH:Toggle(L['Mouseover'], nil, 3)
	panel.spacer = ACH:Spacer(3.5, 'full')
	panel.template = ACH:Select(L['Template'], nil, 4, { Default = DEFAULT, Transparent = L['Transparent'], NoBackdrop = L['NoBackdrop'] })
	panel.compact = ACH:Toggle(L['SNL_LOCATION_COMPACT'], L['SNL_LOCATION_COMPACT_DESC'], 5, nil, nil, nil, nil, nil, function()
		return Disabled() or not E.db.snl.locationPanel.coords.enable
	end)
	panel.autowidth = ACH:Toggle(L['Automatic Width'], L['Change width based on the zone name length.'], 6)
	panel.dimensions = ACH:Spacer(7, 'full')
	panel.width = ACH:Range(L['Width'], nil, 8, { min = 100, max = math.ceil(E.screenWidth / 2), step = 1 }, nil, nil, nil, function()
		return Disabled() or E.db.snl.locationPanel.autowidth
	end)
	panel.height = ACH:Range(L['Height'], nil, 9, { min = 10, max = 50, step = 1 })
	panel.throttle = ACH:Range(L['Update Throttle'], L['The frequency of coordinates and zonetext updates. Check will be done more often with lower values.'], 10, { min = 0.1, max = 2, step = 0.1 })
	panel.bindings = BindingOptions()

	local colors = { REACTION = L['Reaction'], DEFAULT = DEFAULT, CLASS = CLASS, VALUE = L['SNL_LOCATION_VALUE_COLOR'], CUSTOM = CUSTOM }
	local zone, sub = L['SNL_LOCATION_ZONE'], L['SNL_LOCATION_SUBZONE']
	local location = ACH:Group(L['Location'], nil, 20, nil, nil, setPanel, Disabled)
	args.location = location
	local text = location.args
	text.display = ACH:Select(L['Display Mode'], nil, 1, {
		ZONE = zone, SUBZONE = sub, ZONE_SUBZONE = zone .. ' + ' .. sub, SUBZONE_ZONE = sub .. ' + ' .. zone,
	})
	text.separator = ACH:Select(L['Separator'], nil, 2, {
		[': '] = ':', [' • '] = '•', [' - '] = '-', [' / '] = '/', CUSTOM = CUSTOM,
	}, nil, nil, nil, nil, SeparatorDisabled)
	text.customSeparator = ACH:Input(L['SNL_LOCATION_CUSTOM_SEPARATOR'], nil, 3, nil, nil, function()
		return (E.db.snl.locationPanel.customSeparator:gsub('|', '||'))
	end, function(info, value)
		setPanel(info, (value:gsub('||', '|'):gsub('%c', ' ')))
	end, SeparatorDisabled, function()
		return E.db.snl.locationPanel.separator ~= 'CUSTOM'
	end)
	text.spacer = ACH:Spacer(4, 'full')
	text.showLevels = ACH:Toggle(L['SNL_LOCATION_LEVELS'], nil, 5)
	text.showInstance = ACH:Toggle(L['SNL_LOCATION_INSTANCE'], L['SNL_LOCATION_INSTANCE_DESC'], 6)
	text.zone = ACH:Header(zone, 10)
	text.colorType = ACH:Select(L['Color Type'], nil, 11, colors)
	text.customColor = ColorPicker(12, 'customColor', 'colorType')
	text.subzone = ACH:Header(sub, 20)
	text.subzoneColorType = ACH:Select(L['Color Type'], nil, 21, colors)
	text.subzoneCustomColor = ColorPicker(22, 'subzoneCustomColor', 'subzoneColorType')
	text.fontGroup = FontGroup(30)

	local coords = ACH:Group(L['Coordinates'], nil, 30, nil, function(info)
		return E.db.snl.locationPanel.coords[info[#info]]
	end, function(info, value)
		E.db.snl.locationPanel.coords[info[#info]] = value
		LP:ForUpdateAll()
	end, function(info)
		local key = info[#info]
		return Disabled() or (key ~= 'coords' and key ~= 'enable' and not E.db.snl.locationPanel.coords.enable)
	end)
	args.coords = coords
	local axes = coords.args
	axes.enable = ACH:Toggle(L['Enable'], nil, 1)
	axes.labels = ACH:Toggle(L['SNL_LOCATION_LABELS'], nil, 2)
	axes.spacer = ACH:Spacer(4, 'full')
	axes.format = ACH:Select(L['Format'], nil, 5, { ['%.0f'] = '45', ['%.1f'] = '45.3', ['%.2f'] = '45.34' })
	axes.colorType = ACH:Select(L['Color Type'], nil, 6, colors)
	axes.customColor = ColorPicker(7, 'customColor', 'colorType', true)
	axes.fontGroup = FontGroup(10)
end
