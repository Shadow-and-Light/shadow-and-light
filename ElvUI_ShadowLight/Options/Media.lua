local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local ACH = E.Libs.ACH
local M = SNL.Media

-- These are choices for a one-time copy, not persistent profile overrides.
local choices = {
	applyFont = true,
	applyOutline = false,
	applySize = false,
	fontOutline = 'OUTLINE',
	sizeMode = 'ADJUST',
	adjustment = 1,
	fontSize = 12,
}

local sections = {
	{ 'afk', 'AFK Mode' },
	{ 'character', 'Character Armory', 'SNL_MEDIA_STYLE_ARMORY_DESC' },
	{ 'inspect', 'Inspect Armory', 'SNL_MEDIA_STYLE_ARMORY_DESC' },
	{ 'friendsList', 'SNL_FRIENDS_LIST' },
	{ 'locationPanel', 'Location Panel' },
	{ 'merchant', 'Merchant Frame' },
	{ 'minimap', 'Minimap' },
	{ 'nameplates', 'Nameplates' },
	{ 'unitframe', 'SNL_UF_PVP_TEXT' },
}
local selected = {}

local function SelectAll()
	for _, section in ipairs(sections) do
		selected[section[1]] = true
	end
end

local function AllSelected()
	for _, section in ipairs(sections) do
		if not selected[section[1]] then return false end
	end
	return true
end

local function ApplyDisabled()
	if not M:CanApplyTextStyle() or not next(selected) then return true end
	return not choices.applyFont and not choices.applyOutline
		and (not choices.applySize or (choices.sizeMode == 'ADJUST' and choices.adjustment == 0))
end

local function Confirm()
	if ApplyDisabled() then return end

	local request = { profile = E.db, sections = {} }
	local changes, targets = {}, {}
	if choices.applyFont then
		request.font = choices.font
		changes[#changes + 1] = L['Font'] .. '  |cffffffff' .. choices.font .. '|r'
	end
	if choices.applyOutline then
		request.fontOutline = choices.fontOutline
		changes[#changes + 1] = L['Font Outline'] .. '  |cffffffff' .. ACH.FontValues[choices.fontOutline] .. '|r'
	end
	if choices.applySize then
		request.relative = choices.sizeMode == 'ADJUST'
		local size = request.relative and choices.adjustment or choices.fontSize
		if size ~= 0 then
			request.fontSize = size
			changes[#changes + 1] = L['Font Size'] .. '  |cffffffff' .. string.format(request.relative and '%+d' or '%d', size) .. '|r'
		end
	end
	for _, section in ipairs(sections) do
		local key = section[1]
		if selected[key] then
			request.sections[key] = true
			targets[#targets + 1] = L[section[2]]
		end
	end

	E:StaticPopup_Show('SLE_APPLY_FONT_WARNING', table.concat(changes, '\n'), table.concat(targets, ', '), request)
end

local function OutlineValues()
	local values = {}
	for flag in pairs(M.TextStyleOutlines) do
		if flag ~= '' then values[flag] = ACH.FontValues[flag] or flag end
	end
	return values
end

local function SizeDisabled()
	return not choices.applySize
end

local function configTable()
	if not SNL.initialized then return end

	local snl = E.Options.args.snl.args
	snl.media = snl.media or ACH:Group(L['Media'], nil, 20, 'tab')
	choices.font = E.db.general.font
	SelectAll()

	local fonts = ACH:Group(L['Fonts'], nil, 20, nil, function(info)
		return choices[info[#info]]
	end, function(info, value)
		choices[info[#info]] = value
	end, function()
		return not M:CanApplyTextStyle()
	end)
	snl.media.args.applyAll = fonts
	local args = fonts.args
	args.description = ACH:Description(L["SNL_MEDIA_STYLE_DESC"], 1)
	args.settings = ACH:Header(L["SNL_MEDIA_STYLE_LABEL"], 2)
	args.applyFont = ACH:Toggle(L['Font'], nil, 3)
	args.font = ACH:SharedMediaFont('', nil, 4, 1.25, nil, nil, function() return not choices.applyFont end)
	args.outlineRow = ACH:Spacer(5, 'full')
	args.applyOutline = ACH:Toggle(L['Font Outline'], nil, 6)
	args.fontOutline = ACH:Select('', L['Set the font outline.'], 7, OutlineValues, nil, 1.25, nil, nil, function() return not choices.applyOutline end)
	args.sizeRow = ACH:Spacer(8, 'full')
	args.applySize = ACH:Toggle(L['Font Size'], L["SNL_MEDIA_STYLE_SIZE_DESC"], 9)
	args.sizeMode = ACH:Select('', L["SNL_MEDIA_STYLE_SIZE_DESC"], 10, {
		ADJUST = L["SNL_MEDIA_STYLE_ADJUST"],
		SET = L["SNL_MEDIA_STYLE_SET"],
	}, nil, 1.25, nil, nil, SizeDisabled)
	args.adjustment = ACH:Range('', L["SNL_MEDIA_STYLE_SIZE_DESC"], 11, { min = -8, max = 8, step = 1 }, nil, nil, nil, SizeDisabled, function()
		return choices.sizeMode ~= 'ADJUST'
	end)
	args.fontSize = ACH:Range('', L["SNL_MEDIA_STYLE_SIZE_DESC"], 12, { min = 8, max = 24, step = 1 }, nil, nil, nil, SizeDisabled, function()
		return choices.sizeMode ~= 'SET'
	end)

	local targets = ACH:Group(L["SNL_MEDIA_STYLE_TARGETS"], nil, 20, nil, function(info)
		return selected[info[#info]] == true
	end, function(info, value)
		selected[info[#info]] = value or nil
	end)
	targets.inline = true
	args.targets = targets
	for index, section in ipairs(sections) do
		local toggle = ACH:Toggle(L[section[2]], section[3] and L[section[3]], index)
		toggle.width, toggle.relWidth = 'relative', 0.24
		targets.args[section[1]] = toggle
	end
	targets.args.breakLine = ACH:Spacer(20, 'full')
	targets.args.selectAll = ACH:Execute(L['Select All'], nil, 21, SelectAll, nil, nil, 0.75, nil, nil, AllSelected)
	targets.args.selectNone = ACH:Execute(L["SNL_MEDIA_STYLE_SELECT_NONE"], nil, 22, function() wipe(selected) end, nil, nil, 0.75, nil, nil, function()
		return not next(selected)
	end)
	args.apply = ACH:Execute(function()
		return AllSelected() and L['Apply To All'] or L["SNL_MEDIA_STYLE_APPLY"]
	end, nil, 30, Confirm, nil, nil, nil, nil, nil, ApplyDisabled)
end

tinsert(SNL.Configs, configTable)
