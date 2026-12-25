local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local RM = SNL.RaidMarkers

local function Disabled() return not E.db.snl.raidmarkers.enable end
local function Get(info) return E.db.snl.raidmarkers[info[#info]] end
local function Set(info, value)
	E.db.snl.raidmarkers[info[#info]] = value
	RM:ForUpdateAll()
end
local function configTable()
	if not SNL.initialized then return end
	local options = ACH:Group(L['Raid Markers'], nil, 1, nil, Get, Set, nil, function() return not RM:IsSupported() end)
	E.Options.args.snl.args.modules.args.raidmarkerbars = options
	local args = options.args
	args.desc = ACH:Description(L['SNL_RAIDMARKERS_DESC'], 1)
	args.enable = ACH:Toggle(L['Enable'], L['Show/Hide raid marks.'], 2, nil, nil, nil, Get, Set)
	args.reset = ACH:Execute(L['Restore Defaults'], nil, 3, function()
		if RM:CanUpdate() then SNL:Reset('marks') end
	end, nil, nil, nil, nil, nil, function() return not RM:CanUpdate() or Disabled() end)
	args.status = ACH:Description(function()
		local state = RM:GetStatus()
		if state == 'pending-combat' then return L['SNL_RAIDMARKERS_COMBAT'] end
		if state ~= 'active' and state ~= 'disabled' then return L['SNL_RAIDMARKERS_UNAVAILABLE'] end
		return ''
	end, 4)
	local appearance = ACH:Group(L['Appearance'], nil, 5, nil, Get, Set, Disabled)
	appearance.inline = true
	args.appearance = appearance
	appearance.args.backdrop = ACH:Toggle(L['Backdrop'], nil, 1)
	appearance.args.buttonSize = ACH:Range(L['Button Size'], nil, 2, { min = 16, max = 40, step = 1 })
	appearance.args.spacing = ACH:Range(L['Button Spacing'], nil, 3, { min = -4, max = 10, step = 1 })
	appearance.args.orientation = ACH:Select(L['Orientation'], nil, 4, { HORIZONTAL = L['Horizontal'], VERTICAL = L['Vertical'] })
	appearance.args.reverse = ACH:Toggle(L['Reverse'], nil, 5)
	local visibility = ACH:Group(L['Visibility'], nil, 6, nil, Get, Set, Disabled)
	visibility.inline = true
	args.display = visibility
	visibility.args.visibility = ACH:Select(L['Visibility'], nil, 1, { DEFAULT = DEFAULT, INPARTY = AGGRO_WARNING_IN_PARTY, ALWAYS = L['Always Display'], CUSTOM = CUSTOM })
	visibility.args.customVisibility = ACH:Input(L['Visibility State'], nil, 2, nil, 'full', nil, nil,
		function() return Disabled() or E.db.snl.raidmarkers.visibility ~= 'CUSTOM' end,
		function() return E.db.snl.raidmarkers.visibility ~= 'CUSTOM' end,
		function(_, value) return RM:ValidateVisibility(value) or L['SNL_RAIDMARKERS_UNAVAILABLE'] end)
	visibility.args.mouseover = ACH:Toggle(L['Mouseover'], nil, 3, nil, nil, nil, Get, Set)
	visibility.args.notooltip = ACH:Toggle(L['No tooltips'], nil, 4)
	args.modifier = ACH:Select(L['Modifier Key'], L['Set the modifier key for placing world markers.'], 7,
		{ [''] = L['None'], ['shift-'] = SHIFT_KEY, ['ctrl-'] = CTRL_KEY, ['alt-'] = ALT_KEY }, nil, nil, Get, Set, Disabled,
		function() return not RM:GetCapabilities().worldMarkers end)
end

table.insert(SNL.Configs, configTable)
