local SNL, _, E = unpack(ElvUI_ShadowLight)
local M = SNL.Media

local flags = { NONE = true, [''] = true, OUTLINE = true, THICKOUTLINE = true, MONOCHROME = true, MONOCHROMEOUTLINE = true, MONOCHROMETHICKOUTLINE = true }
M.TextStyleOutlines = flags

function M:CanApplyTextStyle()
	return not InCombatLockdown()
end

local function ValidSize(size, relative)
	if type(size) ~= 'number' or size ~= math.floor(size) then return false end
	if relative then return size >= -8 and size <= 8 and size ~= 0 end
	return size >= 8 and size <= 24
end

local function SetSize(style, target, minimum, maximum, key)
	if not style.size or E:IsSecretValue(target) or type(target) ~= 'table' then return end
	key = key or 'fontSize'
	local size = style.size
	if style.relative then
		local current = target[key]
		if E:IsSecretValue(current) or type(current) ~= 'number' then return end
		size = current + size
	end
	target[key] = math.max(minimum, math.min(maximum, size))
	style.count = style.count + 1
end

local function SetFont(style, target, fontKey, outlineKey)
	if not (style.font or style.outline) or E:IsSecretValue(target) or type(target) ~= 'table' then return end
	if style.font then target[fontKey] = style.font end
	if style.outline then target[outlineKey] = style.outline end
	style.count = style.count + 1
end

local function SetText(style, target, minimum, maximum, sizeKey)
	SetFont(style, target, 'font', 'fontOutline')
	SetSize(style, target, minimum, maximum, sizeKey)
end

-- Gear text shares a font and outline, but weapon slots have independent sizes.
local function SetGearText(style, config, minimum, maximum)
	SetFont(style, config, 'font', 'fontStyle')
	if not style.size then return end

	SetSize(style, config.sideSlots or config, minimum, maximum)
	for slot = 16, 18 do
		SetSize(style, config.weapons[slot], minimum, maximum)
	end
end

-- Unselected fields are nil. Validate the complete request before writing any
-- settings, including when the profile changes while confirmation is open.
function M:ApplyTextStyle(profile, font, size, outline, sections, relative)
	if profile ~= E.db or type(profile) ~= 'table' or type(profile.snl) ~= 'table' then
		return false, 'profile-changed'
	end
	if not self:CanApplyTextStyle() then return false, 'combat' end
	if E:IsSecretValue(font) or E:IsSecretValue(size) or E:IsSecretValue(outline)
		or (sections ~= nil and type(sections) ~= 'table')
		or (font == nil and size == nil and outline == nil)
		or (font ~= nil and type(font) ~= 'string')
		or (size ~= nil and not ValidSize(size, relative))
		or (outline ~= nil and not flags[outline])
	then
		return false, 'invalid-style'
	end

	if font then
		local library = E.LSM or (E.Libs and E.Libs.LSM)
		if not library or type(library.Fetch) ~= 'function' then return false, 'font-unavailable' end
		local ok, file = pcall(library.Fetch, library, 'font', font, true)
		if not ok or E:IsSecretValue(file) or type(file) ~= 'string' or file == '' then
			return false, 'font-unavailable'
		end
	end

	local style = { font = font, size = size, outline = outline, relative = relative, count = 0 }
	local db = profile.snl
	if not sections or sections.afk then
		for _, key in ipairs({ 'clock', 'timer', 'reminders' }) do
			SetText(style, db.afk.text[key], 8, 64)
		end
		for _, key in ipairs({ 'name', 'realm', 'guild', 'rank', 'title' }) do
			SetText(style, db.afk.identity[key], 8, 48)
		end
	end
	for _, key in ipairs({ 'character', 'inspect' }) do
		if not sections or sections[key] then
			local page = db.armory[key]
			SetGearText(style, page.ilvl, 8, 24)
			SetGearText(style, page.enchant, 8, 24)
			if key == 'character' then SetGearText(style, page.durability, 6, 32) end
			-- Socket placeholders use the icon size, which this action must preserve.
			SetFont(style, page.gem, 'font', 'fontStyle')
		end
	end
	if not sections or sections.friendsList then
		SetText(style, db.friendsList.name, 8, 18)
		SetText(style, db.friendsList.info, 8, 16)
	end
	if not sections or sections.locationPanel then
		local panel = db.locationPanel
		SetText(style, panel, 4, 80)
		SetText(style, panel.coords, 4, 80)
		SetText(style, panel.travel, 4, 80)
		SetFont(style, panel.travel, 'headerFont', 'headerFontOutline')
		SetSize(style, panel.travel, 4, 80, 'headerFontSize')
	end
	if not sections or sections.merchant then
		local list = db.skins.merchant.list
		SetFont(style, list, 'nameFont', 'nameOutline')
		SetSize(style, list, 8, 24, 'nameSize')
		SetFont(style, list, 'subFont', 'subOutline')
		SetSize(style, list, 8, 24, 'subSize')
	end
	if not sections or sections.minimap then
		SetText(style, db.minimap.coords, 6, 22)
		SetText(style, db.minimap.instance, 6, 22)
	end
	if not sections or sections.nameplates then
		SetText(style, db.nameplates.threat, 4, 25, 'size')
		SetText(style, db.nameplates.targetcount, 4, 25, 'size')
	end
	if not sections or sections.unitframe then
		local units = db.unitframe.units
		SetText(style, units.player.pvpicontext.level, 6, 64)
		SetText(style, units.player.pvpicontext.timer, 6, 64)
		SetText(style, units.target.pvpicontext.level, 6, 64)
	end

	if style.count == 0 then return false, 'no-targets' end
	local refreshed = pcall(SNL.UpdateAll, SNL)
	return true, refreshed and 'applied' or 'refresh-failed', style.count
end

SNL:RegisterModule(M:GetName())
