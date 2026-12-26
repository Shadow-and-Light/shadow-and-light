local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local GetAverageItemLevel, GetItemLevelColor = GetAverageItemLevel, GetItemLevelColor
local Style = {}
SNL.ArmoryStatsStyle = Style
local fonts = setmetatable({}, { __mode = 'k' })
local alphas = setmetatable({}, { __mode = 'k' })
local trims = setmetatable({}, { __mode = 'k' })
local diamond = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Armory\Decorations\Diamond]]
local shades = setmetatable({}, { __mode = 'k' })
local shadeEdge, shadeCenter, shadeOpacity

-- ElvUI paints a 25% gray gradient from the center of each striped row.
-- Apply the slider to the vertex colors and leave the skin's region alpha alone.
function Style:Shade(texture, side, opacity)
	local shade = shades[texture]
	if shade and shade.opacity == opacity then return end
	if not shade then
		shade = { side = side }
		shades[texture] = shade
	end
	if shadeOpacity ~= opacity then
		shadeEdge = shadeEdge or CreateColor(0.8, 0.8, 0.8, 0)
		shadeCenter = CreateColor(0.8, 0.8, 0.8, 0.25 * opacity)
		shadeOpacity = opacity
	end
	local left = side == 'RIGHT'
	texture:SetGradient('HORIZONTAL', left and shadeEdge or shadeCenter, left and shadeCenter or shadeEdge)
	shade.opacity = opacity
end

-- Era and Mists both put the native stat text on the background layer.
function Style:CreateRowShade(parent, anchor, side)
	local texture = parent:CreateTexture(nil, 'BACKGROUND', nil, -1)
	texture:Width(80)
	texture:Point(side, anchor, 'CENTER')
	texture:SetColorTexture(1, 1, 1)
	return texture
end

local function ColumnLabelSize(settings)
	if GetAverageItemLevel and settings.display == 'LARGE' and settings.mode == 'both' and settings.labeledColumns then
		return math.max(9, math.min(12, math.floor(settings.fontSize * 0.65 + 0.5)))
	end
end

function Style:Height(settings)
	local height = settings.fontSize + 4
	if settings.display == 'ROW' then return height, 0 end
	-- Keep the row stable when one number is unavailable or the two round to the same value.
	local caption = ColumnLabelSize(settings)
	if caption then height = height + caption + 2 end
	if settings.gradient then height = math.max(height, settings.gradientHeight) end
	return height + settings.paddingTop + settings.paddingBottom, (settings.paddingBottom - settings.paddingTop) / 2
end

local function PublicColor(label)
	local r, g, b, a = label:GetTextColor()
	if E:IsSecretValue(r) or E:IsSecretValue(g) or E:IsSecretValue(b) or E:IsSecretValue(a) then return end
	return r, g, b, a
end

local function SameFont(label, font)
	local path, size, flags = label:GetFont()
	return path == font[1] and size == font[2] and flags == font[3]
end

local function SameColor(color, r, g, b, a)
	return color and r and color[1] == r and color[2] == g and color[3] == b and color[4] == a
end

local function RestoreFont(label, record)
	if SameFont(label, record.last) then
		label:SetFont(unpack(record.before))
	end
	if SameColor(record.lastColor, PublicColor(label)) then
		label:SetTextColor(unpack(record.color))
	end
	fonts[label] = nil
end

local function Font(label, settings, tint)
	if not label then return end
	local record = fonts[label]
	if not settings.enable then
		if record then RestoreFont(label, record) end
		return
	end
	if not record then
		record = {}
		fonts[label] = record
	end
	-- Skip repeated media lookups and font writes when scrolling. Blizzard
	-- may also have recycled this FontString for a different stat.
	if not record.last or not SameFont(label, record.last) then
		record.before = { label:GetFont() }
		record.last = nil
	end
	if not record.last or record.font ~= settings.font or record.size ~= settings.fontSize or record.style ~= settings.fontStyle then
		SNL.ArmorySlotLayout:ApplyTextFont(label, settings, settings.fontSize)
		record.last = { label:GetFont() }
		record.font, record.size, record.style = settings.font, settings.fontSize, settings.fontStyle
	end
	local r, g, b, a = PublicColor(label)
	if not r then return end
	local c = tint or settings.color
	if not SameColor(record.lastColor, r, g, b, a) then
		record.color = { r, g, b, a }
	elseif SameColor(record.tint, c.r, c.g, c.b, settings.color.a) then
		return
	end
	label:SetTextColor(c.r, c.g, c.b, settings.color.a)
	record.tint = { c.r, c.g, c.b, settings.color.a }
	record.lastColor = { PublicColor(label) }
end

-- Preserve the original alpha on pooled rows, including skin-hidden textures.
local function Fade(region, factor)
	if not region then return end
	local record = alphas[region]
	if not record and factor == 1 then return end
	local alpha = region:GetAlpha()
	if E:IsSecretValue(alpha) then return end
	if factor == 1 then
		if alpha == record.last then region:SetAlpha(record.original) end
		alphas[region] = nil
	else
		if not record or alpha ~= record.last then
			record = { original = alpha }
			alphas[region] = record
		end
		local value = record.original * factor
		if alpha ~= value then region:SetAlpha(value) end
		record.last = region:GetAlpha()
	end
end

local function CreateTrim(row, title)
	local trim = {}
	for i = 1, 2 do
		local edge, anchor, x = 'RIGHT', 'LEFT', -8
		if i == 2 then edge, anchor, x = 'LEFT', 'RIGHT', 8 end
		local line = row:CreateTexture(nil, 'ARTWORK', nil, -1)
		line:Height(1)
		line:Point(edge, title, anchor, x, 0)
		line:SetColorTexture(1, 1, 1)
		local tip = row:CreateTexture(nil, 'ARTWORK')
		tip:Size(6, 6)
		tip:Point('CENTER', title, anchor, x, 0)
		tip:SetTexture(diamond)
		trim[i] = { line = line, tip = tip }
	end
	trims[title] = trim
	return trim
end

local function OwnsPosition(title, trim)
	if not trim or not trim.anchor then return false end
	local point, relative, edge, x, y = title:GetPoint()
	return point == trim.point and relative == trim.relative and edge == trim.edge and x == trim.x and y == trim.y
end

local function RestorePosition(title, trim)
	if not trim or not trim.anchor then return end
	if OwnsPosition(title, trim) then
		title:ClearAllPoints()
		if trim.anchor[1] then title:SetPoint(unpack(trim.anchor)) end
	end
	trim.anchor = nil
end

local function HideTrim(title, trim)
	RestorePosition(title, trim)
	if not trim or not trim.length then return end
	trim.length = nil
	for _, side in ipairs(trim) do
		side.line:Hide()
		side.tip:Hide()
	end
end

-- Retain the vertical anchor, including the Mists toolbar and item-level row.
local function AlignLeft(row, title, trim, inset)
	if OwnsPosition(title, trim) then
		if trim.inset == inset then return end
	else
		trim.anchor = { title:GetPoint() }
	end
	local original = trim.anchor
	local side = original[1] == 'TOP' and 'TOPLEFT' or 'LEFT'
	title:ClearAllPoints()
	title:SetPoint(side, original[2] or row, side, inset, original[5] or 0)
	-- GetPoint can round fractional offsets at the current UI scale.
	trim.inset = inset
	trim.point, trim.relative, trim.edge, trim.x, trim.y = title:GetPoint()
end

local accent = {}
local function ClassAccent(lightness)
	local color = E.myclass and E:ClassColor(E.myclass)
	if not color or not lightness or lightness == 0 then return color end
	local amount = 1 - lightness
	accent.r = lightness + color.r * amount
	accent.g = lightness + color.g * amount
	accent.b = lightness + color.b * amount
	return accent
end

local function Header(row, config)
	local title = row.Title or row.NameText
	local style, settings = config.headerStyle, config.headers
	local tint = settings.enable and settings.classColor and ClassAccent(settings.classLightness)
	Font(title, settings, tint)
	-- Mists has a separate background for the whole category.
	if row.Title then Fade(row.backdrop or row.Background, style == 'DEFAULT' and 1 or 0) end
	local trim = trims[title]
	local ornate = style == 'ORNAMENTAL'
	local underline = style == 'UNDERLINE'
	local align = underline or style == 'LEFT_DIVIDER'
	if (not align and not ornate and style ~= 'DIVIDER') or not title:IsShown() then return HideTrim(title, trim) end

	local width, text = row:GetWidth(), title:GetStringWidth()
	if E:IsSecretValue(width) or E:IsSecretValue(text) or not width or not text or text <= 0 then return HideTrim(title, trim) end
	-- Blizzard's Mists headers are flush left beside the expand button. ElvUI centers them.
	local nativeLeft = row.NameText and title:GetPoint() == 'TOPLEFT' and not OwnsPosition(title, trim)
	local left = align or nativeLeft
	local inset = nativeLeft and E:Scale(15) or math.max(0, (width - E:Scale(168)) / 2)
	local length
	if align then
		length = width - inset * 2 - (underline and 0 or text + E:Scale(8))
	else
		length = left and width - text - E:Scale(38) or (math.min(width, E:Scale(174)) - text) / 2 - E:Scale(12)
	end
	if length < E:Scale(6) or (align and text > width - 2 * inset) then return HideTrim(title, trim) end
	local r, g, b, a = 0.75, 0.8, 0.85, 1
	if settings.enable then
		local c = tint or settings.color
		r, g, b, a = c.r, c.g, c.b, settings.color.a
	elseif ornate then
		r, g, b = 0.94, 0.77, 0.44
	end
	-- Forever can visit each visible pooled header on every scroll update.
	trim = trim or CreateTrim(row, title)
	if align and not nativeLeft then
		AlignLeft(row, title, trim, inset)
	else
		RestorePosition(title, trim)
	end
	if trim.length == length and trim.left == left and trim.style == style and SameColor(trim.tint, r, g, b, a) then return end
	local rule = trim[2].line
	if underline or trim.style == 'UNDERLINE' then
		rule:ClearAllPoints()
		if underline then
			rule:Point('TOPLEFT', title, 'BOTTOMLEFT', 0, -2)
		else
			rule:Point('LEFT', title, 'RIGHT', 8, 0)
		end
	end
	trim.length, trim.left, trim.style = length, left, style
	trim.tint = { r, g, b, a }
	local edge, center = CreateColor(r, g, b, 0), CreateColor(r, g, b, a * 0.6)
	if underline then
		center = CreateColor(r, g, b, a * 0.2)
		edge = center
	end
	for i, side in ipairs(trim) do
		local show = i == 2 or not left
		side.line:SetShown(show)
		side.tip:SetShown(show and ornate)
		side.line:SetWidth(length)
		side.line:SetGradient('HORIZONTAL', i == 1 and edge or center, i == 1 and center or edge)
		side.tip:SetVertexColor(r, g, b, a)
	end
end

function Style:RestoreFonts()
	for label, record in pairs(fonts) do RestoreFont(label, record) end
	for region in pairs(alphas) do Fade(region, 1) end
	for texture, shade in pairs(shades) do self:Shade(texture, shade.side, 1) end
	for title, trim in pairs(trims) do HideTrim(title, trim) end
end

function Style:Row(row)
	local config = E.db.snl.armory.character.stats
	if row.Title or row.NameText then
		Header(row, config)
	elseif row.Label then
		local alpha = config.rowShading and config.shadingOpacity or 0
		if row.leftGradient then self:Shade(row.leftGradient, 'LEFT', alpha) end
		if row.rightGradient then self:Shade(row.rightGradient, 'RIGHT', alpha) end
		Fade(row.shade or row.Background, alpha)
	end
	Font(row.Label, config.labels)
	Font(row.Value, config.values)
end

local function LevelColor(mode, color, equipped, overall, r, g, b)
	if mode == 'CLASS' then
		local tint = ClassAccent(0.65) or color
		return tint.r, tint.g, tint.b
	elseif mode == 'GRADIENT' and equipped and overall and overall > 0 then
		-- oUF returns every color stop at zero. Pass only the first RGB triple.
		r, g, b = E:ColorGradient(math.min(1, equipped / overall), 1, 0, 0, 1, 1, 0, 0, 1, 0)
	elseif mode ~= 'BLIZZARD' or not r then
		return color.r, color.g, color.b
	end
	return r, g, b
end

local function FitLevelText(row, compact)
	local width = row:GetWidth()
	if E:IsSecretValue(width) or width <= 0 then return end
	local label, value = row.Label, row.Value
	value:SetTextScale(1)
	local needed = value:GetStringWidth()
	if compact then
		width = width - E:Scale((row.textInset or 11) + (row.textInset or 8) + 4)
		if width <= 0 then return end
		-- A long localized label should still leave room for both numbers.
		label:SetTextScale(1)
		local labelWidth = label:GetStringWidth()
		local available = math.max(width * 0.4, width - needed)
		if labelWidth > available then label:SetTextScale(available / labelWidth) end
		width = width - math.min(labelWidth, available)
	end
	if needed > width then value:SetTextScale(width / needed) end
end

local function CreateColumns(row)
	local columns = CreateFrame('Frame', nil, row)
	columns.equippedValue = columns:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightLarge')
	columns.overallValue = columns:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightLarge')
	columns.equippedLabel = columns:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	columns.overallLabel = columns:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
	columns.equippedLabel:Point('TOP', columns.equippedValue, 'BOTTOM', 0, -2)
	columns.overallLabel:Point('TOP', columns.overallValue, 'BOTTOM', 0, -2)
	local divider = columns:CreateTexture(nil, 'BACKGROUND')
	divider:Width(1)
	divider:Point('TOP', columns, 'TOP', 0, -2)
	divider:Point('BOTTOM', columns, 'BOTTOM', 0, 2)
	divider:SetColorTexture(1, 1, 1, 0.2)
	columns:Hide()
	row.snlColumns = columns
	return columns
end

local function LayoutColumns(row, settings, offset)
	local size = ColumnLabelSize(settings)
	local columns = row.snlColumns
	if not size or row:GetHeight() < E:Scale(settings.fontSize + size + 2) then
		if columns then columns.rise = nil end
		return
	end
	columns = columns or CreateColumns(row)
	columns:ClearAllPoints()
	columns:Point('LEFT', row, 'LEFT', 0, offset)
	columns:Point('RIGHT', row, 'RIGHT', 0, offset)
	columns:Height(settings.fontSize + size + 2)
	columns:SetAlpha(settings.alpha)
	columns.measuredWidth, columns.rise = nil, E:Scale(size + 2) / 2
	local layout = SNL.ArmorySlotLayout
	layout:ApplyTextFont(columns.equippedValue, settings, settings.fontSize)
	layout:ApplyTextFont(columns.overallValue, settings, settings.fontSize)
	layout:ApplyTextFont(columns.equippedLabel, settings, size)
	layout:ApplyTextFont(columns.overallLabel, settings, size)
	columns.equippedLabel:SetTextColor(0.75, 0.78, 0.82)
	columns.overallLabel:SetTextColor(0.75, 0.78, 0.82)
	columns.equippedLabel:SetText(L["SNL_DT_EQUIPPED"])
	columns.overallLabel:SetText(L["SNL_DT_OVERALL"])
end

local function FitPair(first, second, width)
	first:SetTextScale(1)
	second:SetTextScale(1)
	local needed = math.max(first:GetStringWidth(), second:GetStringWidth())
	if needed > width then
		first:SetTextScale(width / needed)
		second:SetTextScale(width / needed)
	end
end

local function PositionColumns(row, columns)
	local width = row:GetWidth()
	if E:IsSecretValue(width) or not width or width < E:Scale(80) then return end
	local half = width / 2 - E:Scale(8)
	if columns.measuredWidth ~= width then
		columns.measuredWidth = width
		columns.equippedValue:SetPoint('CENTER', columns, 'CENTER', -width / 4, columns.rise)
		columns.overallValue:SetPoint('CENTER', columns, 'CENTER', width / 4, columns.rise)
		FitPair(columns.equippedLabel, columns.overallLabel, half)
	end
	return half
end

function Style:LevelText(row, equipped, overall)
	local settings = E.db.snl.armory.character.stats.averageItemLevel
	local mode = GetAverageItemLevel and settings.mode or 'equipped'
	local format = '%.' .. settings.decimals .. 'f'
	local left = mode ~= 'overall' and equipped and string.format(format, equipped)
	local right = mode ~= 'equipped' and overall and string.format(format, overall)
	if settings.hideDuplicates and left == right then right = nil end

	local r, g, b
	if GetItemLevelColor and ((left and settings.equippedColorMode == 'BLIZZARD') or (right and settings.overallColorMode == 'BLIZZARD')) then
		r, g, b = GetItemLevelColor()
		if E:IsSecretValue(r) or E:IsSecretValue(g) or E:IsSecretValue(b) or not g or not b then r = nil end
	end
	local text, columns = row.Value, row.snlColumns
	local half = left and right and columns and columns.rise and PositionColumns(row, columns)
	if half then
		columns.equippedValue:SetTextColor(LevelColor(settings.equippedColorMode, settings.color, equipped, overall, r, g, b))
		columns.overallValue:SetTextColor(LevelColor(settings.overallColorMode, settings.overallColor, equipped, overall, r, g, b))
		columns.equippedValue:SetText(left)
		columns.overallValue:SetText(right)
		FitPair(columns.equippedValue, columns.overallValue, half)
		if not columns:IsShown() then
			text:Hide()
			columns:Show()
		end
		return
	end
	if columns and columns:IsShown() then
		columns:Hide()
		text:Show()
	end
	if left and right then
		local first = E:RGBToHex(LevelColor(settings.equippedColorMode, settings.color, equipped, overall, r, g, b))
		local second = E:RGBToHex(LevelColor(settings.overallColorMode, settings.overallColor, equipped, overall, r, g, b))
		text:SetTextColor(1, 1, 1)
		text:SetText(first .. left .. '|r / ' .. second .. right .. '|r')
	else
		local colorMode = right and settings.overallColorMode or settings.equippedColorMode
		local color = right and settings.overallColor or settings.color
		text:SetTextColor(LevelColor(colorMode, color, equipped, overall, r, g, b))
		text:SetText(left or right or '—')
	end
	FitLevelText(row, settings.display == 'ROW')
end

function Style:Level(row, maxHeight, defaultLabel)
	local config = E.db.snl.armory.character.stats
	local settings = config.averageItemLevel
	local height, offset = self:Height(settings)
	local limited = maxHeight and E:Scale(height) > maxHeight
	if limited then
		-- A fixed-height paper doll can run out of room for the requested padding.
		local padding = settings.paddingTop + settings.paddingBottom
		local remaining = math.max(0, maxHeight - E:Scale(height - padding))
		offset = padding > 0 and offset * remaining / padding or 0
		row:SetHeight(maxHeight)
	else
		row:Height(height)
	end
	if row.Title then Header(row, config) end
	Font(row.Label, config.labels)
	SNL.ArmorySlotLayout:ApplyTextFont(row.Value, settings, settings.fontSize)
	row.Value:SetAlpha(settings.alpha)
	row.Value:ClearAllPoints()
	LayoutColumns(row, settings, offset)
	if settings.display == 'ROW' then
		local label = defaultLabel or _G.STAT_AVERAGE_ITEM_LEVEL or 'Item Level'
		if settings.mode == 'equipped' then
			label = L["SNL_STATS_EQUIPPED_LEVEL"]
		elseif settings.mode == 'overall' and GetAverageItemLevel then
			label = L["SNL_STATS_OVERALL_LEVEL"]
		end
		row.Label:SetText(label)
		row.Label:Show()
		row.Label:ClearAllPoints()
		row.Label:Point('LEFT', row, 'LEFT', row.textInset or 11, 0)
		row.Value:Point('RIGHT', row, 'RIGHT', -(row.textInset or 8), 0)
		if row.snlGradient then
			for _, texture in ipairs(row.snlGradient) do texture:Hide() end
		end
		return
	end
	row.Label:Hide()
	row.Value:Point('CENTER', row, 'CENTER', 0, offset)
	if not row.snlGradient then
		row.snlGradient = {}
		for index = 1, 2 do
			local texture = row:CreateTexture(nil, 'BACKGROUND')
			texture:SetColorTexture(1, 1, 1)
			row.snlGradient[index] = texture
		end
	end
	for index, texture in ipairs(row.snlGradient) do
		texture:ClearAllPoints()
		texture:Size(settings.gradientWidth / 2, settings.gradientHeight)
		if limited and texture:GetHeight() > maxHeight then texture:SetHeight(maxHeight) end
		texture:Point(index == 1 and 'RIGHT' or 'LEFT', row, 'CENTER', 0, offset)
	end
	local color = settings.gradientColor
	local clear = CreateColor(color.r, color.g, color.b, 0)
	local fill = CreateColor(color.r, color.g, color.b, color.a)
	row.snlGradient[1]:SetGradient('HORIZONTAL', clear, fill)
	row.snlGradient[2]:SetGradient('HORIZONTAL', fill, clear)
	for _, texture in ipairs(row.snlGradient) do texture:SetShown(settings.gradient) end
end

function Style:HideLegacy()
	if self.legacy then self.legacy:Hide() end
end

function Style:Legacy(snapshot)
	local config = E.db.snl.armory.character.stats
	local settings = config.averageItemLevel
	if not (E.Classic or E.TBC or E.Wrath) or not config.enable
		or not SNL:GetArmoryElementStatus('Character', 'stats') or InCombatLockdown() then
		self:HideLegacy()
		return
	end
	local equipped, overall
	if settings.enable then equipped, overall = SNL.ArmoryModel:AverageItemLevel(snapshot) end
	if E.Classic then
		self:RenderEraStats(equipped, overall)
		return
	end
	local attributes = _G.CharacterAttributesFrame
	if not (equipped or overall) or not attributes then self:HideLegacy(); return end
	if not self.legacy then
		local panel = CreateFrame('Frame', nil, attributes)
		panel:Size(180, 60)
		panel:Point('BOTTOM', attributes, 'TOP', 0, 6)
		panel.Title = panel:CreateFontString(nil, 'OVERLAY')
		SNL.ArmorySlotLayout:ApplyTextFont(panel.Title, config.headers, 12)
		panel.Title:Point('TOP', panel, 'TOP')
		panel.Title:SetText(_G.STAT_AVERAGE_ITEM_LEVEL or 'Item Level')
		local row = CreateFrame('Frame', nil, panel)
		row.textInset = 0
		row:Point('TOPLEFT', panel, 'TOPLEFT', 0, -16)
		row:Point('BOTTOMRIGHT', panel, 'BOTTOMRIGHT')
		row.Label = row:CreateFontString(nil, 'OVERLAY')
		SNL.ArmorySlotLayout:ApplyTextFont(row.Label, settings, 12)
		row.Label:Point('LEFT', row, 'LEFT')
		row.Label:SetText(_G.STAT_AVERAGE_ITEM_LEVEL or 'Item Level')
		row.Value = row:CreateFontString(nil, 'OVERLAY')
		SNL.ArmorySlotLayout:ApplyTextFont(row.Value, settings, 20)
		panel.Row = row
		self.legacy = panel
	end
	local panel, row = self.legacy, self.legacy.Row
	panel:Height(16 + self:Height(settings))
	panel.Title:SetShown(settings.display == 'LARGE')
	self:Row(panel)
	self:Level(row)
	self:LevelText(row, equipped, overall)
	panel:Show()
end
