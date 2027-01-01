local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local A, DVB = SNL.Actionbars, SNL.DedicatedVehicleBar

local function configTable()
	if not SNL.initialized then
		return
	end

	local function RefreshVehicle(info, value)
		E.db.snl.actionbar.vehicle[info[#info]] = value
		DVB:ForUpdateAll()
	end
	local function OpenCore(...)
		local dialog = E.Libs and E.Libs.AceConfigDialog
		if dialog and type(dialog.SelectGroup) == 'function' then
			dialog:SelectGroup('ElvUI', ...)
		end
	end
	local function CoreEnabled()
		return E.private.actionbar.enable == true
	end
	local function BorderDisabled()
		return not CoreEnabled() or not A:IsSupported()
	end
	local function VehicleDisabled()
		return not CoreEnabled() or not DVB:GetStatus().supported
	end
	local function StyleDisabled()
		return BorderDisabled() or not E.db.snl.actionbar.checkedtexture
	end
	local function StyleOptions(group, get, set, disabled)
		group.args.checkedWidth = ACH:Range(L['SNL_ACTIONBAR_BORDER_WIDTH'], nil, 10, { min = 1, max = 6, step = 1 }, nil, get, set, disabled)
		group.args.checkedInset = ACH:Range(L['SNL_ACTIONBAR_BORDER_INSET'], L['SNL_ACTIONBAR_BORDER_INSET_DESC'], 11, { min = 0, max = 8, step = 1 }, nil, get, set, disabled)
		group.args.checkedClassColor = ACH:Toggle(L['Class Color'], L['SNL_ACTIONBAR_BORDER_CLASS_DESC'], 12, nil, nil, nil, get, set, disabled)
	end
	local function PreviewDisabled()
		return BorderDisabled() or not (E.Libs.AceGUI and type(E.Libs.AceGUI.Create) == 'function') or InCombatLockdown()
	end

	local actionbars = ACH:Group(L['ActionBars'], nil, 1, 'tab')
	E.Options.args.snl.args.modules.args.actionbars = actionbars
	actionbars.args.coreDisabled = ACH:Description(L['SNL_ACTIONBAR_CORE_DISABLED'], 0, nil, nil, nil, nil, nil, nil, CoreEnabled)

	actionbars.args.elvuibars = ACH:Group(L['SNL_ACTIONBAR_CHECKED_BORDER'], nil, 1)
	actionbars.args.elvuibars.args.desc = ACH:Description(L['SNL_ACTIONBAR_CHECKED_DESC'], 0)
	actionbars.args.elvuibars.args.unavailable = ACH:Description(L['SNL_ACTIONBAR_CHECKED_UNAVAILABLE'], 0.1, nil, nil, nil, nil, nil, nil, function()
		return not CoreEnabled() or A:IsSupported()
	end)
	actionbars.args.elvuibars.args.checkedtexture = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, function()
		return E.db.snl.actionbar.checkedtexture
	end, function(_, value)
		E.db.snl.actionbar.checkedtexture = value
		A:ForUpdateAll()
	end, BorderDisabled)
	actionbars.args.elvuibars.args.checkedTargeting = ACH:Toggle(L['SNL_ACTIONBAR_BORDER_TARGETING'], L['SNL_ACTIONBAR_BORDER_TARGETING_DESC'], 1.5, nil, nil, nil, function()
		return E.db.snl.actionbar.checkedTargeting
	end, function(_, value)
		E.db.snl.actionbar.checkedTargeting = value
		A:ForUpdateAll()
	end, StyleDisabled)
	actionbars.args.elvuibars.args.checkedColor = ACH:Color(L['SNL_ACTIONBAR_BORDER_COLOR'], L['SNL_ACTIONBAR_BORDER_CLASS_DESC'], 2, true, nil, function()
		local c, d = E.db.snl.actionbar.checkedColor, P.snl.actionbar.checkedColor
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = E.db.snl.actionbar.checkedColor
		color.r, color.g, color.b, color.a = r, g, b, a
		A:ForUpdateAll()
	end, StyleDisabled)
	StyleOptions(actionbars.args.elvuibars, function(info)
		local db = E.db.snl.actionbar
		return db[info[#info]]
	end, function(info, value)
		E.db.snl.actionbar[info[#info]] = value
		A:ForUpdateAll()
	end, StyleDisabled)
	actionbars.args.elvuibars.args.preview = ACH:Execute(L['SNL_ACTIONBAR_BORDER_PREVIEW_SHARED'], L['SNL_ACTIONBAR_BORDER_PREVIEW_DESC'], 13, function()
		A:ShowPreview()
	end, nil, nil, nil, nil, nil, PreviewDisabled)

	local selectedBar
	local function SelectedBar()
		local names = A:GetBarNames()
		for _, name in ipairs(names) do
			if name == selectedBar then
				return name
			end
		end
		selectedBar = names[1]
		return selectedBar
	end
	local function BarConfig(create)
		local db, name = E.db.snl.actionbar, SelectedBar()
		if not name then
			return db
		end
		local custom = db.checkedBars[name]
		if not custom and create then
			local color = db.checkedColor
			custom = { override = false, checkedWidth = db.checkedWidth, checkedInset = db.checkedInset, checkedClassColor = db.checkedClassColor == true, checkedColor = { r = color.r, g = color.g, b = color.b, a = color.a } }
			db.checkedBars[name] = custom
		end
		return custom or db
	end
	local overrides = ACH:Group(L['SNL_ACTIONBAR_BORDER_PER_BAR'], nil, 20)
	actionbars.args.elvuibars.args.overrides = overrides
	overrides.inline = true
	overrides.args.desc = ACH:Description(L['SNL_ACTIONBAR_BORDER_OVERRIDE_DESC'], 0)
	overrides.args.bar = ACH:Select(
		L['SNL_ACTIONBAR_BORDER_BAR'],
		nil,
		1,
		function()
			local values = {}
			for _, name in ipairs(A:GetBarNames()) do
				values[name] = L['SNL_ACTIONBAR_BORDER_BAR'] .. ' ' .. name:match('%d+')
			end
			return values
		end,
		nil,
		nil,
		SelectedBar,
		function(_, name)
			selectedBar = name
			if A.previewBar and A.preview and A.preview:IsShown() then
				A:ShowPreview(name)
			end
		end,
		BorderDisabled
	)
	overrides.args.override = ACH:Toggle(L['Override'], nil, 2, nil, nil, nil, function()
		return BarConfig().override == true
	end, function(_, value)
		BarConfig(true).override = value
		A:ForUpdateAll()
	end, function()
		return StyleDisabled() or not SelectedBar()
	end)
	local function OverrideDisabled()
		return StyleDisabled() or not SelectedBar() or BarConfig().override ~= true
	end
	StyleOptions(overrides, function(info)
		return BarConfig()[info[#info]]
	end, function(info, value)
		BarConfig(true)[info[#info]] = value
		A:ForUpdateAll()
	end, OverrideDisabled)
	overrides.args.checkedColor = ACH:Color(L['SNL_ACTIONBAR_BORDER_COLOR'], L['SNL_ACTIONBAR_BORDER_CLASS_DESC'], 3, true, nil, function()
		local c, d = BarConfig().checkedColor, P.snl.actionbar.checkedColor
		return c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a
	end, function(_, r, g, b, a)
		local color = BarConfig(true).checkedColor
		color.r, color.g, color.b, color.a = r, g, b, a
		A:ForUpdateAll()
	end, OverrideDisabled)
	overrides.args.preview = ACH:Execute(
		L['SNL_ACTIONBAR_BORDER_PREVIEW_SELECTED'],
		L['SNL_ACTIONBAR_BORDER_PREVIEW_DESC'],
		13,
		function()
			A:ShowPreview(SelectedBar())
		end,
		nil,
		nil,
		nil,
		nil,
		nil,
		function()
			return PreviewDisabled() or not SelectedBar()
		end
	)
	actionbars.args.elvuibars.args.pending = ACH:Description(L['SNL_ACTIONBAR_CHECKED_PENDING'], 3, nil, nil, nil, nil, nil, nil, function()
		return not A:GetStatus().pending
	end)
	actionbars.args.elvuibars.args.scope = ACH:Description(L['SNL_ACTIONBAR_CHECKED_SCOPE'], 4)
	actionbars.args.vehicle = ACH:Group(L['Dedicated Vehicle Bar'], nil, 2, nil, function(info)
		return E.db.snl.actionbar.vehicle[info[#info]]
	end, RefreshVehicle)
	actionbars.args.vehicle.args.desc = ACH:Description(L['SNL_VEHICLE_DESC'], 0)
	actionbars.args.vehicle.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, nil, nil, VehicleDisabled)
	actionbars.args.vehicle.args.unavailable = ACH:Description(L['SNL_VEHICLE_UNAVAILABLE'], 2, nil, nil, nil, nil, nil, nil, function()
		return not CoreEnabled() or DVB:GetStatus().supported
	end)
	actionbars.args.vehicle.args.bindings = ACH:Description(L['SNL_VEHICLE_BINDINGS'], 3)
	local function VehicleSettingsDisabled()
		return VehicleDisabled() or not E.db.snl.actionbar.vehicle.enable
	end
	actionbars.args.vehicle.args.buttonGroup = ACH:Group(L['Button Settings'], nil, 4, nil, nil, nil, VehicleSettingsDisabled)
	actionbars.args.vehicle.args.buttonGroup.inline = true
	actionbars.args.vehicle.args.buttonGroup.args.buttonSize = ACH:Range(L['Button Size'], nil, 1, { min = 12, max = 128, step = 1 })
	actionbars.args.vehicle.args.buttonGroup.args.buttonSpacing = ACH:Range(L['Button Spacing'], nil, 2, { min = 0, max = 20, step = 1 })
	actionbars.args.vehicle.args.buttonGroup.args.buttonsPerRow = ACH:Range(L['Buttons Per Row'], L['SNL_VEHICLE_LAYOUT_DESC'], 3, { min = 1, max = 7, step = 1 })
	local C = unpack(E.Config)
	local function PositionDisabled()
		return E.Masque and E.private.actionbar.masque.actionbars
	end
	local hotkeys = ACH:Group(L['Keybind Text'], nil, 5, nil, nil, nil, VehicleSettingsDisabled)
	actionbars.args.vehicle.args.hotkeyTextGroup = hotkeys
	hotkeys.inline = true
	hotkeys.args.hotkeytext = ACH:Toggle(L['Enable'], nil, 1)
	hotkeys.args.useHotkeyColor = ACH:Toggle(L['Custom Color'], nil, 2)
	hotkeys.args.hotkeyColor = ACH:Color(L['COLOR'], nil, 3, nil, nil, function()
		local c, d = E.db.snl.actionbar.vehicle.hotkeyColor, P.snl.actionbar.vehicle.hotkeyColor
		return c.r, c.g, c.b, nil, d.r, d.g, d.b
	end, function(_, r, g, b)
		local c = E.db.snl.actionbar.vehicle.hotkeyColor
		c.r, c.g, c.b = r, g, b
		DVB:ForUpdateAll()
	end, nil, function()
		return not E.db.snl.actionbar.vehicle.useHotkeyColor
	end)
	hotkeys.args.spacer = ACH:Spacer(4, 'full')
	hotkeys.args.hotkeyFont = ACH:SharedMediaFont(L['Font'], nil, 5)
	hotkeys.args.hotkeyFontOutline = ACH:FontFlags(L['Font Outline'], nil, 6)
	hotkeys.args.hotkeyFontSize = ACH:Range(L['Font Size'], nil, 7, C.Values.FontSize)
	hotkeys.args.hotkeyTextPosition = ACH:Select(L['Position'], nil, 8, C.Values.TextPositions, nil, nil, nil, nil, PositionDisabled)
	hotkeys.args.hotkeyTextXOffset = ACH:Range(L['X-Offset'], nil, 9, { min = -24, max = 24, step = 1 }, nil, nil, nil, PositionDisabled)
	hotkeys.args.hotkeyTextYOffset = ACH:Range(L['Y-Offset'], nil, 10, { min = -24, max = 24, step = 1 }, nil, nil, nil, PositionDisabled)
	actionbars.args.vehicle.args.pending = ACH:Description(L['SNL_VEHICLE_COMBAT_PENDING'], 6, nil, nil, nil, nil, nil, nil, function()
		return not DVB:GetStatus().pending
	end)

	actionbars.args.core = ACH:Group(L['SNL_ACTIONBAR_ELVUI_SETTINGS'], nil, 3)
	actionbars.args.core.args.desc = ACH:Description(L['SNL_ACTIONBAR_CORE_EFFECTS'], 0)
	actionbars.args.core.args.coreGlow = ACH:Execute(L['Custom Glow'], nil, 1, function()
		OpenCore('general', 'cosmetic')
	end)
	actionbars.args.core.args.coreBars = ACH:Execute(L['ActionBars'], nil, 2, function()
		OpenCore('actionbar', 'general')
	end)
end

tinsert(SNL.Configs, configTable)
