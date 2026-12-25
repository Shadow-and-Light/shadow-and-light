local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local Armory, ACH = SNL.ArmoryOptions, E.Libs.ACH
local target, preset = 'character', 'modern'
local useGear = true
local pages = { character = L['Character Armory'], inspect = L['Inspect Armory'] }
local sections = {
	{ 'modelStyle', L["SNL_ARMORY_MODEL_STYLE_TITLE"] },
	{ 'identity', L["SNL_ARMORY_IDENTITY_TITLE"] },
	{ 'decoration', L["SNL_ARMORY_DECORATION_TITLE"] },
	{ 'ilvl', L['Item Level'] },
	{ 'enchant', L["SNL_ARMORY_ENCHANT_LABEL"] },
	{ 'gem', L["SNL_ARMORY_GEM_LABEL"] },
	{ 'quality', L["SNL_ARMORY_QUALITY_TITLE"] },
	{ 'warningIndicator', L["SNL_ARMORY_WARNING_INDICATOR_TITLE"] },
}
local selected = {}
for _, section in ipairs(sections) do selected[section[1]] = true end

local function Source()
	return target == 'character' and 'inspect' or 'character'
end

local function CopyAppearance()
	local config = E.db.snl.armory
	local from, to = config[Source()], config[target]
	for key in pairs(selected) do
		-- Only copy fields common to both pages. Character owns the stats panel.
		for field, value in pairs(from[key]) do
			if P.snl.armory[target][key][field] ~= nil then
				to[key][field] = type(value) == 'table' and CopyTable(value) or value
			end
		end
	end
	if selected.modelStyle then
		-- Keep automatic class artwork tied to the character on the destination page.
		local image = from.modelStyle.backgroundImage
		if target == 'character' and image == 'INSPECT_CLASS' then
			to.modelStyle.backgroundImage = 'CLASS'
		elseif target == 'inspect' and image == 'CLASS' then
			to.modelStyle.backgroundImage = 'INSPECT_CLASS'
		end
	end
	Armory.Refresh()
end

-- Keep the visual choices together. Character and Inspect share the same artwork and gear.
local styles = {
	classic = {
		label = L["SNL_ARMORY_PRESET_CLASSIC"], description = L["SNL_ARMORY_CLASSIC_DESC"],
		image = 'CLASS', fill = { r = .04, g = .06, b = .08, a = 1 },
		border = 'CORNERS', borderColor = { r = .88, g = .66, b = .3, a = .48 },
		imageAlpha = .78, dim = .16, sides = .96, top = .94, bottom = .92, span = .4,
		nameFont = 'Friz Quadrata TT', nameSize = 23, trim = 'GILTEDGE',
		nameColor = { r = 1, g = .82, b = .48, a = 1 }, details = { r = 1, g = .93, b = .8, a = 1 },
		strip = 'GILDEDFADE', stripAlpha = .9, weapon = 'ROYALSILK', warningSize = 13, levels = { r = 1, g = .93, b = .8 },
		heading = 'ORNAMENTAL', spacing = 0, shading = .55, labels = { r = .92, g = .89, b = .83, a = 1 },
		decimals = 2, gradient = { r = 1, g = .76, b = .37, a = .15 }, gradientHeight = 38,
	},
	retuned = {
		label = L["SNL_ARMORY_PRESET_RETUNED"], description = L["SNL_ARMORY_RETUNED_DESC"],
		image = 'CLASS', fill = { r = .055, g = .07, b = .085, a = 1 },
		imageAlpha = .76, dim = .18, sides = .89, top = .82, bottom = .9, span = .34,
		nameSize = 20, details = { r = 1, g = .93, b = .8, a = 1 },
		strip = 'GRADIENT', stripAlpha = .82, tint = { r = .02, g = .025, b = .035 },
		weapon = 'ROYALSILK', levels = { r = 1, g = .93, b = .8 },
		heading = 'PLAIN', headingColor = { r = 1, g = .82, b = .48, a = 1 },
		spacing = 2, shading = .45, labels = { r = .92, g = .89, b = .83, a = 1 },
		decimals = 2, gradient = { r = 1, g = .76, b = .37, a = .09 }, gradientHeight = 30,
	},
	modern = {
		label = L["SNL_ARMORY_PRESET_MODERN"], description = L["SNL_ARMORY_MODERN_DESC"],
		image = 'CLASS', fill = { r = .06, g = .08, b = .11, a = 1 }, border = 'CLASS',
		imageAlpha = .48, dim = .24, sides = .92, top = .9, bottom = .86, span = .42,
		nameSize = 20, strip = 'GRADIENT', stripAlpha = .14, levels = { r = .8, g = .84, b = .9 },
		heading = 'LEFT_DIVIDER', spacing = 3, shading = .35,
		decimals = 1, gradient = { r = .65, g = .65, b = .87, a = .14 }, gradientHeight = 40,
	},
	minimal = {
		label = L["SNL_ARMORY_PRESET_MINIMAL"], description = L["SNL_ARMORY_MINIMAL_DESC"],
		image = 'NONE', fill = { r = .06, g = .09, b = .12, a = 1 },
		nameSize = 17, levels = { r = .8, g = .84, b = .9 },
		heading = 'UNDERLINE', spacing = 6, decimals = 0,
	},
	eclipse = {
		label = L["SNL_ARMORY_PRESET_ECLIPSE"], description = L["SNL_ARMORY_ECLIPSE_DESC"],
		image = 'Eclipse', fill = { r = .085, g = .043, b = .058, a = 1 },
		border = 'CORNERS', borderColor = { r = 1, g = .55, b = .24, a = .56 },
		imageAlpha = .84, dim = .16, sides = .97, top = .93, bottom = .89, span = .32,
		nameFont = 'Friz Quadrata TT', nameSize = 22, trim = 'SUNSPIRE',
		nameColor = { r = 1, g = .85, b = .58, a = 1 }, details = { r = 1, g = .84, b = .75, a = 1 },
		strip = 'GILDEDFADE', stripAlpha = .78, weapon = 'GILTEDGE', warningSize = 13, levels = { r = 1, g = .9, b = .74 },
		heading = 'DIVIDER', headingColor = { r = 1, g = .72, b = .43, a = 1 },
		spacing = 2, shading = .4, labels = { r = .96, g = .84, b = .78, a = 1 },
		decimals = 2, gradient = { r = 1, g = .37, b = .15, a = .19 }, gradientHeight = 38,
	},
	tidecaller = {
		label = L["SNL_ARMORY_PRESET_TIDECALLER"], description = L["SNL_ARMORY_TIDECALLER_DESC"],
		image = 'Tidecaller', fill = { r = .025, g = .085, b = .115, a = 1 },
		borderColor = { r = .41, g = .83, b = .89, a = .46 },
		imageAlpha = .8, dim = .18, sides = .98, top = .94, bottom = .87, span = .31,
		nameSize = 21, trim = 'MOONCREST', nameColor = { r = .8, g = .98, b = 1, a = 1 },
		details = { r = .76, g = .89, b = .95, a = 1 },
		strip = 'SILVERTHREAD', stripAlpha = .38, stripLength = 112, weapon = 'STARLIGHT', levels = { r = .69, g = .97, b = 1 },
		heading = 'LEFT_DIVIDER', headingColor = { r = .51, g = .94, b = .92, a = 1 },
		spacing = 3, shading = .35, labels = { r = .75, g = .87, b = .91, a = 1 },
		decimals = 1, gradient = { r = .24, g = .82, b = .89, a = .17 }, gradientHeight = 38,
	},
}
local presets = {}
for key, style in pairs(styles) do presets[key] = style.label end

local function PresetFont(name)
	return E.LSM:IsValid('font', name) and name or E.LSM:GetDefault('font')
end

local function SetArtwork(page, style)
	local art = page.modelStyle
	art.enable = true
	art.backgroundImage = style.image == 'CLASS' and target == 'inspect' and 'INSPECT_CLASS' or style.image
	art.coverage = style.image == 'NONE' and 'FRAME' or 'PAPERDOLL'
	art.hideModelBackdrop = true
	art.customColors = true
	art.border = true
	art.borderStyle = style.border or 'DEFAULT'
	art.borderColor = style.borderColor or { r = .15, g = .18, b = .23, a = .8 }
	art.fillColor = style.fill
	if style.image ~= 'NONE' then
		art.imageAlpha, art.imageDim = style.imageAlpha, style.dim
		art.edgeSides, art.edgeTop, art.edgeBottom = style.sides, style.top, style.bottom
		art.edgeWidth = style.span
	end

	local identity = page.identity
	identity.enable = true
	identity.name.anchor = 'EQUIPMENT'
	identity.details.anchor = 'EQUIPMENT'
	identity.name.font = PresetFont(style.nameFont or 'Expressway')
	identity.name.fontSize = style.nameSize
	identity.name.fontStyle = 'OUTLINE'
	identity.name.customColor = true
	if style.nameColor then identity.name.color = style.nameColor end
	identity.details.font = PresetFont('Expressway')
	identity.details.fontSize = 12
	identity.details.fontStyle = 'OUTLINE'
	identity.details.customColor = true
	identity.details.color = style.details or { r = .8, g = .85, b = .91, a = 1 }
	identity.trim.enable = style.trim ~= nil
	if style.trim then identity.trim.texture = style.trim end
end

local function SetGear(page, style)
	local detailed, modern = preset ~= 'minimal', preset == 'modern'
	local decor = page.decoration
	decor.enable = detailed
	decor.texture = style.strip or 'GRADIENT'
	if style.stripLength then decor.length = style.stripLength end
	decor.height = modern and .9 or 1
	decor.alpha = style.stripAlpha or .14
	decor.colorMode = modern and 'QUALITY' or 'ORIGINAL'
	if style.tint then
		decor.colorMode = 'CUSTOM'
		decor.color = style.tint
		decor.weaponOriginal = true
	end
	decor.weapons = style.weapon ~= nil
	if style.weapon then decor.weaponTexture = style.weapon end
	decor.weaponLength = 176
	decor.weaponAlpha = .95

	local level, enchant, gem = page.ilvl, page.enchant, page.gem
	level.font = page.identity.details.font
	level.colorType = modern and 'QUALITY' or 'NONE'
	level.color = style.levels
	-- The top line holds the item level and sockets. Reserve the lower line for enchants.
	level.sideSlots.fontSize = detailed and 14 or 12
	level.sideSlots.xOffset = 8
	level.sideSlots.yOffset = detailed and 1 or 0
	enchant.enable = detailed
	enchant.font = level.font
	enchant.anchor = 'CENTER'
	enchant.xOffset = 8
	enchant.yOffset = -11
	enchant.width = 112
	enchant.color = { r = .64, g = .92, b = .72 }
	gem.enable = detailed
	gem.sideSlots.anchor = 'CENTER'
	gem.sideSlots.xOffset = 46
	gem.sideSlots.yOffset = level.sideSlots.yOffset
	gem.sideSlots.size = 12

	local warning, quality = page.warningIndicator, page.quality
	warning.enable = detailed
	warning.texture = 'RUBY'
	warning.size = style.warningSize or 12
	warning.mirrorAnchor = true
	warning.mirrorX = true
	warning.xOffset = -1
	warning.yOffset = -1
	quality.enable = modern
	quality.sideSlots.anchor = 'BOTTOM'
	quality.sideSlots.gap = -1
	quality.sideSlots.thickness = 1

	for id = 16, 18 do
		local number, text, alert = level.weapons[id], enchant.weapons[id], warning.weapons[id]
		number.anchor = 'OUTER'
		number.fontSize = level.sideSlots.fontSize
		number.xOffset = level.sideSlots.xOffset
		number.yOffset = level.sideSlots.yOffset
		text.width = enchant.width
		if text.anchor ~= 'TOP' then
			text.xOffset = id == 16 and -8 or 8
			text.yOffset = enchant.yOffset
		end
		gem.weapons[id].size = gem.sideSlots.size
		alert.texture = warning.texture
		alert.size = warning.size
		alert.anchor = id == 16 and 'BOTTOMLEFT' or 'BOTTOMRIGHT'
		alert.xOffset = id == 16 and -1 or 1
		alert.yOffset = -1
		quality.weapons[id].gap = quality.sideSlots.gap
		quality.weapons[id].thickness = quality.sideSlots.thickness
	end
end

local function SetDurabilityVisibility(settings)
	settings.mouseover = true
	settings.bar.mouseover = true
	settings.bar.anchor = 'TOP'
	settings.bar.thickness = 2
	settings.bar.gap = -2
end

local function CharacterPreset(page, style)
	local detailed, modern = preset ~= 'minimal', preset == 'modern'
	local bars = modern or preset == 'tidecaller'
	page.modelStyle.hideStatsPanel = true
	page.modelStyle.statsPanelHeight = 'FULL'
	local durability = page.durability
	durability.enable = detailed
	durability.style = bars and 'BAR' or 'TEXT'
	durability.threshold = detailed and not bars and 25 or 35
	durability.colorText = detailed and not bars
	SetDurabilityVisibility(durability)
	for _, weapon in pairs(durability.weapons) do SetDurabilityVisibility(weapon) end
	-- On a three-weapon layout the middle slot already has its level at the top.
	durability.weapons[17].textOnly.anchor = 'BOTTOM'
	durability.weapons[17].textOnly.yOffset = 2

	local stats = page.stats
	stats.enable = true
	stats.font = page.identity.details.font
	stats.rowShading = style.shading ~= nil
	stats.shadingOpacity = style.shading or .35
	stats.headerStyle = style.heading
	stats.categorySpacing = style.spacing
	stats.headers.enable = true
	stats.headers.font = page.identity.name.font
	stats.headers.classColor = modern
	stats.headers.classLightness = modern and .55 or 0
	stats.headers.fontSize = detailed and 14 or 13
	stats.headers.color = style.headingColor or CopyTable(page.identity.name.color)
	stats.labels.enable = true
	stats.labels.font = stats.font
	stats.labels.color = style.labels or CopyTable(page.identity.details.color)
	stats.values.enable = true
	stats.values.font = stats.font
	if not detailed then
		for _, id in ipairs({ 'health', 'power', 'runSpeed', 'manaRegen' }) do
			stats.rows[id] = { hidden = true }
		end
	end

	local average = stats.averageItemLevel
	average.display = detailed and 'LARGE' or 'ROW'
	average.mode = detailed and 'both' or 'equipped'
	average.labeledColumns = detailed and preset ~= 'retuned'
	average.decimals = style.decimals
	average.font = stats.font
	average.fontSize = detailed and 18 or 12
	average.gradient = detailed
	average.overallColor = { r = .8, g = .85, b = .91 }
	if detailed then
		average.color = CopyTable(style.levels)
		average.gradientColor = style.gradient
		average.gradientHeight = style.gradientHeight
		if modern then
			average.equippedColorMode = 'CLASS'
			average.gradientWidth = 176
		end
	end
end

-- The three individual ElvUI gear toggles are shared. A preset owns only
-- its selected page, so use the page switch and leave those toggles alone.
local function DisplayOption()
	if E.Classic or E.TBC or Armory.ConflictUnavailable() then return end
	local which = target == 'character' and 'Character' or 'Inspect'
	if not SNL:GetArmoryElementStatus(which, 'layout') then return end
	local key = target == 'character' and 'displayCharacterInfo' or 'displayInspectInfo'
	local info = E.db.general.itemLevel
	if info and info[key] and (info.showItemLevel or info.showEnchants or info.showGems) then return key end
end

local function ConfirmPreset()
	local text = string.format(L["SNL_ARMORY_PRESET_CONFIRM"], presets[preset], pages[target])
	if useGear and DisplayOption() then
		local setting = target == 'character' and L["Display Character Info"] or L["Display Inspect Info"]
		text = text .. '\n\n' .. string.format(L["SNL_ARMORY_PRESET_SWITCH_CONFIRM"], setting)
	end
	return text
end

local function ApplyPreset()
	local armory = E.db.snl.armory
	local page = CopyTable(P.snl.armory[target])
	-- The profile owns its colors. Editing one should never change a future preset.
	local style = CopyTable(styles[preset])
	local option = useGear and DisplayOption()
	page.enable = armory[target].enable
	page.controls.enable = true
	page.controls.visibility = 'MODEL'
	SetArtwork(page, style)
	SetGear(page, style)
	if target == 'character' then CharacterPreset(page, style) end
	armory[target] = page
	if option then
		E.db.general.itemLevel[option] = false
		E.Misc:ToggleItemLevelInfo(nil, true)
	end
	Armory.Refresh()
end

local function OwnershipNotice()
	local which = target == 'character' and 'Character' or 'Inspect'
	for _, element in ipairs({ 'ilvl', 'enchant', 'gem' }) do
		local _, reason = SNL:GetArmoryElementStatus(which, element)
		if reason == 'elvui' then
			if useGear and DisplayOption() then return '' end
			return '|cffffd100' .. L["SNL_ARMORY_PRESET_ELVUI"] .. '|r'
		end
		if reason == 'reforgedarmory' then return '|cffffd100' .. L["SNL_ARMORY_OTHER_RA"] .. '|r' end
	end
	return ''
end

local function GetSection(info)
	return selected[info[#info]] == true
end

local function SetSection(info, value)
	selected[info[#info]] = value or nil
end

function Armory.Appearance()
	local group = ACH:Group(L["SNL_ARMORY_PRESETS_COPY"], nil, 6)
	local args = group.args
	args.target = ACH:Select(L["SNL_ARMORY_TARGET"], nil, 1, pages, nil, nil, function() return target end, function(_, value) target = value end)
	args.scope = ACH:Description(L["SNL_ARMORY_STYLE_SCOPE"], 2)
	local looks = ACH:Group(L["SNL_ARMORY_PRESETS"], nil, 3)
	looks.inline = true
	args.presets = looks
	looks.args.preset = ACH:Select(L['Style'], nil, 1, presets, nil, nil, function() return preset end, function(_, value) preset = value end)
	looks.args.gear = ACH:Toggle(L["SNL_ARMORY_PRESET_GEAR"], L["SNL_ARMORY_PRESET_GEAR_DESC"], 1.5, nil, nil, nil,
		function() return useGear end, function(_, value) useGear = value end, nil, function() return not DisplayOption() end)
	looks.args.apply = ACH:Execute(L["SNL_ARMORY_APPLY_PRESET"], nil, 2, ApplyPreset, nil, ConfirmPreset)
	looks.args.description = ACH:Description(function() return styles[preset].description end, 3)
	looks.args.notice = ACH:Description(OwnershipNotice, 4, nil, nil, nil, nil, nil, nil, function() return OwnershipNotice() == '' end)

	local copy = ACH:Group(function() return string.format(L["SNL_ARMORY_COPY_FROM"], pages[Source()]) end, nil, 4, nil, GetSection, SetSection)
	copy.inline = true
	args.copy = copy
	for order, section in ipairs(sections) do
		copy.args[section[1]] = ACH:Toggle(section[2], nil, order)
	end
	copy.args.spacer = ACH:Spacer(10, 'full')
	copy.args.apply = ACH:Execute(L["SNL_ARMORY_COPY_APPLY"], nil, 11, CopyAppearance, nil, function()
		return string.format(L["SNL_ARMORY_COPY_CONFIRM"], pages[Source()], pages[target])
	end, nil, nil, nil, function() return not next(selected) end)
	return group
end
