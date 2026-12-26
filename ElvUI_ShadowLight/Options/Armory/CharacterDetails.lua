local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local Armory = SNL.ArmoryOptions
local GetAverageItemLevel, GetItemLevelColor = GetAverageItemLevel, GetItemLevelColor

local function ThemeFont(info)
	local media = E.LSM or E.Libs.LSM
	if not media then
		return
	end
	local theme = SNL.ArmoryItemLevelView and SNL.ArmoryItemLevelView:GetTheme(Armory.PageName(info))
	local path = E.media and E.media.normFont
	if theme ~= 'elvui' and _G.GameFontNormalSmall then
		path = _G.GameFontNormalSmall:GetFont()
	end
	if type(media.HashTable) == 'function' then
		for name, file in pairs(media:HashTable('font')) do
			if file == path then
				return name
			end
		end
	end
	if type(media.GetDefault) == 'function' then
		return media:GetDefault('font')
	end
end

-- Name & Details
local function GetIdentity(info)
	return Armory.Page(info).identity.enable
end

local function SetIdentity(info, value)
	Armory.Page(info).identity.enable = value
	Armory.Refresh()
end

local function IdentityCapabilities(info)
	local inspect = info[4] == 'inspect'
	-- Inspect loads on demand. Allow editing its profile before the first inspection.
	if inspect and not _G.InspectFrame then
		return { name = true, details = true, nameModel = true, detailsModel = true }
	end
	local layout = inspect and SNL.ArmoryInspectLayout or SNL.ArmoryCharacterLayout
	return layout and layout.GetIdentityCapabilities and layout:GetIdentityCapabilities() or {}
end

local function LineAvailable(info)
	local line = info[#info - 1]
	return IdentityCapabilities(info)[line == 'trim' and 'name' or line] == true
end

local function LineDisabled(info)
	return Armory.PageDisabled(info) or not GetIdentity(info) or not LineAvailable(info)
end

local function Anchors(info)
	local values = { DEFAULT = L["SNL_ARMORY_IDENTITY_HEADER"] }
	if IdentityCapabilities(info)[info[#info - 1] .. 'Model'] then
		values.EQUIPMENT = L["SNL_ARMORY_IDENTITY_EQUIPMENT"]
		values.MODEL = L["SNL_ARMORY_IDENTITY_MODEL"]
	end
	return values
end

local function GetLine(info)
	return Armory.Page(info).identity[info[#info - 1]][info[#info]]
end

local function SetLine(info, value)
	Armory.Page(info).identity[info[#info - 1]][info[#info]] = value
	Armory.Refresh()
end

local function LineTheme(info)
	return Armory.Page(info).identity[info[#info - 1]].font == 'THEME'
end

local function SetLineTheme(info, value)
	Armory.Page(info).identity[info[#info - 1]].font = value and 'THEME' or ThemeFont(info)
	Armory.Refresh()
end

local function LineFont(info)
	if LineTheme(info) then
		return ThemeFont(info) or 'THEME'
	end
	return GetLine(info)
end

local function LineFontDisabled(info)
	return LineDisabled(info) or LineTheme(info)
end

local function GetLineColor(info)
	local color, default = GetLine(info), P.snl.armory[info[4]].identity[info[#info - 1]].color
	return color.r, color.g, color.b, color.a, default.r, default.g, default.b, default.a
end

local function SetLineColor(info, r, g, b, a)
	local color = GetLine(info)
	color.r, color.g, color.b, color.a = r, g, b, a
	Armory.Refresh()
end

local function ColorDisabled(info)
	return LineDisabled(info) or not Armory.Page(info).identity[info[#info - 1]].customColor
end

local function TrimDisabled(info)
	return LineDisabled(info) or not Armory.Page(info).identity.trim.enable
end

local styles = {
	THEME = L['Default'],
	NONE = L['None'],
	OUTLINE = L['OUTLINE'],
	THICKOUTLINE = L['THICKOUTLINE'],
	MONOCHROME = L['MONOCHROME'],
	MONOCHROMEOUTLINE = L['MONOCHROMEOUTLINE'],
}

local function LineOptions(label, order)
	local tab = ACH:Group(label, nil, order, nil, GetLine, SetLine)
	tab.args.unavailable = ACH:Description(L["SNL_ARMORY_IDENTITY_UNAVAILABLE"], 0, nil, nil, nil, nil, nil, nil, LineAvailable)
	tab.args.anchor = ACH:Select(L['Anchor Point'], L["SNL_ARMORY_IDENTITY_ANCHOR_DESC"], 1, Anchors, nil, nil, nil, nil, LineDisabled)
	tab.args.x = ACH:Range(L['X-Offset'], nil, 2, { min = -300, max = 300, step = 1 }, nil, nil, nil, LineDisabled)
	tab.args.y = ACH:Range(L['Y-Offset'], nil, 3, { min = -300, max = 300, step = 1 }, nil, nil, nil, LineDisabled)
	tab.args.themeFont = ACH:Toggle(L["SNL_DURABILITY_THEME_FONT"], nil, 4, nil, nil, nil, LineTheme, SetLineTheme, LineDisabled)
	tab.args.font = ACH:SharedMediaFont(L['Font'], nil, 5, nil, LineFont, nil, LineFontDisabled)
	tab.args.fontSize = ACH:Range(L['Font Size'], nil, 6, { min = 8, max = 32, step = 1 }, nil, nil, nil, LineDisabled)
	tab.args.fontStyle = ACH:Select(L['Font Outline'], nil, 7, styles, nil, nil, nil, nil, LineDisabled)
	tab.args.customColor = ACH:Toggle(L['Custom Color'], L["SNL_ARMORY_IDENTITY_COLOR_DESC"], 8, nil, nil, nil, nil, nil, LineDisabled)
	tab.args.color = ACH:Color(L['Color'], nil, 9, true, nil, GetLineColor, SetLineColor, ColorDisabled)
	return tab
end

function Armory.NameAndDetails()
	local group = ACH:Group(L["SNL_ARMORY_IDENTITY_TITLE"], nil, 10, 'tab')
	group.args.enable = ACH:Toggle(L['Enable'], nil, 1, nil, nil, nil, GetIdentity, SetIdentity, Armory.PageDisabled)
	group.args.description = ACH:Description(L["SNL_ARMORY_IDENTITY_DESC"], 2)
	group.args.name = LineOptions(L['Name'], 3)
	group.args.details = LineOptions(L["SNL_ARMORY_IDENTITY_DETAILS"], 4)
	local trim = ACH:Group(L["SNL_ARMORY_IDENTITY_TRIM"], nil, 5, nil, GetLine, SetLine)
	group.args.trim = trim
	trim.args.description = ACH:Description(L["SNL_ARMORY_IDENTITY_TRIM_DESC"], 1)
	trim.args.enable = ACH:Toggle(L['Enable'], nil, 2, nil, nil, 'full', nil, nil, LineDisabled)
	trim.args.texture = ACH:Select(L['Texture'], nil, 3, Armory.DecorationTextures, nil, 1.25, nil, nil, TrimDisabled)
	trim.args.length = ACH:Range(L['Length'], nil, 4, { min = 20, max = 180, step = 1 }, nil, nil, nil, TrimDisabled)
	trim.args.alpha = ACH:Range(L['Alpha'], nil, 5, { min = 0, max = 1, step = 0.01, isPercent = true }, nil, nil, nil, TrimDisabled)
	return group
end

-- Character stats
local statOutlines = {
	NONE = styles.NONE,
	OUTLINE = styles.OUTLINE,
	THICKOUTLINE = styles.THICKOUTLINE,
	MONOCHROME = styles.MONOCHROME,
	MONOCHROMEOUTLINE = styles.MONOCHROMEOUTLINE,
}
local statRows = {}
local statSections = { resistances = true, headers = true, labels = true, values = true, averageItemLevel = true }

local function ResistanceIconSize()
	local settings = E.db.snl.armory.character.stats.resistances
	if settings.iconSize then
		return settings.iconSize
	end
	local icon = _G.MagicResFrame1
	if icon and icon.GetWidth and (not icon.IsForbidden or not icon:IsForbidden()) then
		return math.floor(icon:GetWidth() + 0.5)
	end
	return 24
end

local function GetStats(info)
	local key = info[#info]
	local settings = E.db.snl.armory.character.stats
	if statSections[info[#info - 1]] then
		settings = settings[info[#info - 1]]
	end
	if key == 'equippedColorMode' and not GetAverageItemLevel and settings[key] ~= 'CLASS' then return 'CUSTOM' end
	return settings[key]
end

local function SetStats(info, value)
	local settings = E.db.snl.armory.character.stats
	if statSections[info[#info - 1]] then
		local section = info[#info - 1]
		settings = settings[section]
	end
	settings[info[#info]] = value
	Armory.Refresh()
end

local function StatsDisabled(info)
	return Armory.PageDisabled(info) or not E.db.snl.armory.character.stats.enable
end

local function ClassicGroups()
	return E.Classic or E.TBC or E.Wrath
end

local function LayoutSupported()
	local layout = SNL.ArmoryCharacterLayout
	return layout and layout:GetCapabilities().supported == true
end

local function Supported()
	if ClassicGroups() then
		return LayoutSupported()
	end
	local view = SNL.ArmoryStatsView
	return view and type(view.GetCapabilities) == 'function' and view:GetCapabilities().supported == true
end

local function EnableDisabled(info)
	return Armory.PageDisabled(info) or not Supported()
end

local function StylingDisabled(info)
	return StatsDisabled(info) or not LayoutSupported()
end

local function SpacingDisabled(info)
	return StylingDisabled(info) or ResistanceIconSize() >= 36
end

local function HideNative()
	return not ClassicGroups()
end

local function HideRows()
	return ClassicGroups() or not Supported() or next(statRows) == nil
end

local function Available()
	return Supported() and (ClassicGroups() or E.Mists or next(statRows) ~= nil)
end

local function AddStatFonts(tab, order, disabled, maxSize)
	tab.args.font = ACH:SharedMediaFont(L['Font'], nil, order, nil, nil, nil, disabled)
	tab.args.fontStyle = ACH:Select(L['Font Outline'], nil, order + 1, statOutlines, nil, nil, nil, nil, disabled)
	tab.args.fontSize = ACH:Range(L['Font Size'], nil, order + 2, { min = 8, max = maxSize or 16, step = 1 }, nil, nil, nil, disabled)
end

local function RowShown(info)
	local id = info[#info - 1]
	local rows = E.db.snl.armory.character.stats.rows
	local hidden = rows[id] and rows[id].hidden
	if type(hidden) == 'boolean' then
		return not hidden
	end
	return statRows[id].defaultVisible ~= false
end

local function RowOrder(info)
	local id = info[#info - 1]
	local rows = E.db.snl.armory.character.stats.rows
	return rows[id] and rows[id].order or statRows[id].order
end

local function SetRow(info, value)
	local id = info[#info - 1]
	local stats = E.db.snl.armory.character.stats
	stats.rows[id] = stats.rows[id] or {}
	if info[#info] == 'show' then
		stats.rows[id].hidden = not value
	else
		stats.rows[id].order = value
	end
	Armory.Refresh()
end

local function OrderDisabled(info)
	return StatsDisabled(info) or not RowShown(info)
end

local function GetStatColor(info)
	local section = E.db.snl.armory.character.stats[info[#info - 1]]
	local color = section[info[#info]]
	local defaults = P.snl.armory.character.stats[info[#info - 1]][info[#info]]
	return color.r, color.g, color.b, color.a, defaults.r, defaults.g, defaults.b, defaults.a
end
local function SetStatColor(info, r, g, b, a)
	local settings = E.db.snl.armory.character.stats
	local section = info[#info - 1]
	settings[section][info[#info]] = { r = r, g = g, b = b, a = a }
	Armory.Refresh()
end
local function AppearanceDisabled(info)
	local settings = E.db.snl.armory.character.stats[info[#info - 1]]
	return StatsDisabled(info) or settings.enable ~= true
end
local function LargeAverageHidden()
	local settings = E.db.snl.armory.character.stats.averageItemLevel
	return settings.display == 'ROW'
end
local function SingleAverage()
	return E.db.snl.armory.character.stats.averageItemLevel.mode ~= 'both'
end
local function StatAppearance(label, order)
	local tab = ACH:Group(label, nil, order, nil, GetStats, SetStats)
	tab.args.enable = ACH:Toggle(L['Enable'], nil, 0, nil, nil, nil, nil, nil, StatsDisabled)
	tab.args.enableSpacer = ACH:Spacer(0.5, 'full')
	AddStatFonts(tab, 1, AppearanceDisabled)
	tab.args.color = ACH:Color(L['Color'], nil, 4, true, nil, GetStatColor, SetStatColor, AppearanceDisabled)
	return tab
end

local function AverageColorHidden(info)
	local settings = E.db.snl.armory.character.stats.averageItemLevel
	local key = info[#info]
	if key == 'overallColor' or key == 'overallColorMode' then
		if settings.mode == 'equipped' then return true end
		return key == 'overallColor' and GetItemLevelColor ~= nil and settings.overallColorMode == 'BLIZZARD'
	end
	if not GetAverageItemLevel then return key == 'color' and settings.equippedColorMode == 'CLASS' end
	if settings.mode == 'overall' then return true end
	return key == 'color' and settings.equippedColorMode ~= 'CUSTOM'
end

local function AverageItemLevel()
	local tab = ACH:Group(L["SNL_STATS_AVERAGE_TITLE"], nil, 5.5, nil, GetStats, SetStats)
	local args = tab.args
	args.enable = ACH:Toggle(L['Enable'], nil, 0, nil, nil, nil, nil, nil, StatsDisabled)
	args.enableSpacer = ACH:Spacer(0.5, 'full')
	args.display = ACH:Select(L["Layout"], nil, 1, { LARGE = L["SNL_STATS_AVERAGE_LARGE"], ROW = L["SNL_STATS_AVERAGE_ROW"] }, nil, nil, nil, nil, AppearanceDisabled)
	if GetAverageItemLevel then
		args.mode = ACH:Select(L["Display Mode"], L["SNL_STATS_AVERAGE_MODE_DESC"], 2, {
			equipped = L["SNL_DT_EQUIPPED"],
			overall = L["SNL_DT_OVERALL"],
			both = L["SNL_DT_EQUIPPED"] .. ' / ' .. L["SNL_DT_OVERALL"],
		}, nil, nil, nil, nil, AppearanceDisabled)
		args.bothSpacer = ACH:Spacer(3.5, 'full', SingleAverage)
		args.hideDuplicates = ACH:Toggle(L["SNL_STATS_AVERAGE_HIDE_DUPLICATES"], nil, 4, nil, nil, nil, nil, nil, AppearanceDisabled, SingleAverage)
		args.labeledColumns = ACH:Toggle(L["SNL_STATS_COLUMNS"], L["SNL_STATS_COLUMNS_DESC"], 4.1, nil, nil, nil, nil, nil, AppearanceDisabled, function()
			return SingleAverage() or LargeAverageHidden()
		end)
	end
	args.decimals = ACH:Range(L['Decimal Length'], nil, 3, { min = 0, max = 2, step = 1 }, nil, nil, nil, AppearanceDisabled)
	args.displaySpacer = ACH:Spacer(4.5, 'full')
	AddStatFonts(tab, 5, AppearanceDisabled, 40)
	args.alpha = ACH:Range(L["Alpha"], nil, 8, { min = 0, max = 1, step = 0.01, isPercent = true }, nil, nil, nil, AppearanceDisabled)
	args.textSpacer = ACH:Spacer(8.5, 'full')

	local equipped = { CUSTOM = L["Custom"], CLASS = L["SNL_STATS_LIGHT_CLASS"] }
	if GetAverageItemLevel then
		equipped.GRADIENT = L["Color Gradient"]
		if GetItemLevelColor then
			equipped.BLIZZARD = L["Blizzard"]
			args.overallColorMode = ACH:Select(L["SNL_STATS_AVERAGE_OVERALL_COLOR"], nil, 11, { CUSTOM = L["Custom"], BLIZZARD = L["Blizzard"] }, nil, nil, nil, nil, AppearanceDisabled, AverageColorHidden)
		end
		args.overallColor = ACH:Color(GetItemLevelColor and L["Custom Color"] or L["SNL_STATS_AVERAGE_OVERALL_COLOR"], nil, 12, false, nil, GetStatColor, SetStatColor, AppearanceDisabled, AverageColorHidden)
	end
	args.equippedColorMode = ACH:Select(L["SNL_STATS_AVERAGE_EQUIPPED_COLOR"], GetAverageItemLevel and L["SNL_STATS_AVERAGE_COLOR_DESC"], 9, equipped, nil, nil, nil, nil, AppearanceDisabled, AverageColorHidden)
	args.color = ACH:Color(L["Custom Color"], nil, 10, false, nil, GetStatColor, SetStatColor, AppearanceDisabled, AverageColorHidden)

	args.gradientSpacer = ACH:Spacer(12.5, 'full', LargeAverageHidden)
	args.gradient = ACH:Toggle(L["SNL_STATS_AVERAGE_GRADIENT"], nil, 13, nil, nil, nil, nil, nil, AppearanceDisabled, LargeAverageHidden)
	args.gradientColor = ACH:Color(L["SNL_STATS_AVERAGE_GRADIENT_COLOR"], nil, 14, true, nil, GetStatColor, SetStatColor, AppearanceDisabled, LargeAverageHidden)
	args.gradientWidth = ACH:Range(L["SNL_STATS_AVERAGE_GRADIENT_WIDTH"], nil, 15, { min = 40, max = 400, step = 1 }, nil, nil, nil, AppearanceDisabled, LargeAverageHidden)
	args.gradientHeight = ACH:Range(L["SNL_STATS_AVERAGE_GRADIENT_HEIGHT"], nil, 16, { min = 4, max = 80, step = 1 }, nil, nil, nil, AppearanceDisabled, LargeAverageHidden)
	args.spacingSpacer = ACH:Spacer(16.5, 'full', LargeAverageHidden)
	args.paddingTop = ACH:Range(L["SNL_STATS_AVERAGE_PADDING_TOP"], nil, 17, { min = 0, max = 40, step = 1 }, nil, nil, nil, AppearanceDisabled, LargeAverageHidden)
	args.paddingBottom = ACH:Range(L["SNL_STATS_AVERAGE_PADDING_BOTTOM"], nil, 18, { min = 0, max = 40, step = 1 }, nil, nil, nil, AppearanceDisabled, LargeAverageHidden)
	return tab
end

function Armory.Stats()
	local group = ACH:Group(L["SNL_STATS_TITLE"], L["SNL_ARMORY_STATS_DESC"], 10, 'tab', GetStats, SetStats)
	group.args.enable = ACH:Toggle(L['Enable'], L["SNL_ARMORY_STATS_DESC"], 2, nil, nil, nil, nil, nil, EnableDisabled)
	group.args.enableSpacer = ACH:Spacer(2.5, 'full')
	Armory.AddConflicts(group, 3)
	group.args.capability = ACH:Description(L["SNL_ARMORY_STATS_UNAVAILABLE"], 4, nil, nil, nil, nil, nil, nil, Available)
	group.args.decimals = ACH:Range(L["SNL_ARMORY_DECIMALS"], nil, 5, { min = 0, max = 2, step = 1 }, nil, nil, nil, StatsDisabled, HideRows)

	group.args.averageItemLevel = AverageItemLevel()

	local appearance = ACH:Group(L["SNL_ARMORY_STYLING"], nil, 5.7, nil, GetStats, SetStats, StatsDisabled)
	group.args.styling = appearance
	appearance.args.headerStyle = ACH:Select(L["SNL_STATS_HEADER_STYLE"], nil, 4, {
		DEFAULT = L['Default'],
		PLAIN = L["SNL_STATS_HEADER_PLAIN"],
		DIVIDER = L["SNL_STATS_HEADER_DIVIDER"],
		LEFT_DIVIDER = L["SNL_STATS_HEADER_LEFT_DIVIDER"],
		UNDERLINE = L["SNL_STATS_HEADER_UNDERLINE"],
		ORNAMENTAL = L["SNL_STATS_HEADER_ORNAMENTAL"],
	})
	if not (E.TBC or E.Wrath) then
		appearance.args.rowShading = ACH:Toggle(L["SNL_STATS_ROW_SHADING"], nil, 1)
		appearance.args.shadingOpacity = ACH:Range(L["SNL_STATS_SHADE_OPACITY"], nil, 2, { min = 0, max = 1, step = 0.05, isPercent = true }, nil, nil, nil, function(info)
			return StatsDisabled(info) or not E.db.snl.armory.character.stats.rowShading
		end)
		appearance.args.secondRow = ACH:Spacer(3, 'full')
		appearance.args.categorySpacing = ACH:Range(L["SNL_STATS_CATEGORY_SPACING"], L["SNL_STATS_CATEGORY_SPACING_DESC"], 5, { min = 0, max = 16, step = 1 })
	end

	local resistances = ACH:Group(L["SNL_ARMORY_RESISTANCES"], nil, 6, nil, nil, nil, nil, HideNative)
	group.args.resistances = resistances
	AddStatFonts(resistances, 1, StylingDisabled)
	resistances.args.iconRow = ACH:Spacer(3.5, 'full')
	resistances.args.iconSize = ACH:Range(L['Icon Size'], nil, 4, { min = 16, max = 36, step = 1 }, nil, ResistanceIconSize, nil, StylingDisabled)
	resistances.args.spacing = ACH:Range(
		L["SNL_ARMORY_RESISTANCE_SPACING"],
		L["SNL_ARMORY_RESISTANCE_SPACING_DESC"],
		5,
		{ min = 0, max = 1, step = 0.01, isPercent = true },
		nil,
		nil,
		nil,
		SpacingDisabled
	)

	group.args.native = ACH:Group(L["SNL_ARMORY_LAYOUT_STATS_STYLE"], L["SNL_ARMORY_LAYOUT_STATS_STYLE_DESC"], 7, nil, nil, nil, nil, HideNative)
	AddStatFonts(group.args.native, 1, StylingDisabled)

	group.args.headers = StatAppearance(L["SNL_STATS_HEADERS"], 8)
	group.args.headers.args.colorSpacer = ACH:Spacer(3.5, 'full')
	group.args.headers.args.classColor = ACH:Toggle(L['Class Color'], nil, 5, nil, nil, nil, nil, nil, AppearanceDisabled)
	group.args.headers.args.classLightness = ACH:Range(L["SNL_STATS_CLASS_LIGHTNESS"], nil, 6, { min = 0, max = 1, step = 0.05, isPercent = true }, nil, nil, nil, AppearanceDisabled, function()
		return not E.db.snl.armory.character.stats.headers.classColor
	end)
	group.args.headers.args.color.disabled = function(info)
		return AppearanceDisabled(info) or E.db.snl.armory.character.stats.headers.classColor
	end
	group.args.labels = StatAppearance(L["SNL_STATS_LABELS"], 9)
	group.args.values = StatAppearance(L["SNL_STATS_VALUES"], 10)

	local rows = ACH:Group(L["SNL_ARMORY_STATS_ROWS"], nil, 11, 'select', nil, SetRow, nil, HideRows)
	group.args.rows = rows
	local model = SNL.ArmoryStatsModel
	local catalog = model and type(model.GetCatalog) == 'function' and model:GetCatalog() or {}
	statRows = {}
	for _, descriptor in ipairs(catalog) do
		if descriptor.supported == true then
			statRows[descriptor.id] = descriptor
			local row = ACH:Group(descriptor.label, descriptor.description, descriptor.order)
			rows.args[descriptor.id] = row
			row.args.show = ACH:Toggle(L["SNL_ARMORY_STATS_SHOW_ROW"], nil, 1, nil, nil, nil, RowShown, nil, StatsDisabled)
			row.args.showSpacer = ACH:Spacer(1.5, 'full')
			row.args.order = ACH:Range(L["SNL_ARMORY_STATS_ORDER"], nil, 2, { min = 1, max = 1000, step = 1 }, nil, RowOrder, nil, OrderDisabled)
		end
	end
	return group
end
