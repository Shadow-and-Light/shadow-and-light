local SNL, _, E, _, _, P = unpack(ElvUI_ShadowLight)
local Layout, Style = SNL.ArmoryCharacterLayout, SNL.ArmoryStatsStyle
local defaults = P.snl.armory.character.stats
local itemLevelTitle = _G.STAT_AVERAGE_ITEM_LEVEL or 'Item Level'
local sections = {
	{ title = _G.STAT_CATEGORY_ATTRIBUTES or 'Attributes', count = 6, background = 'PlayerStatBackground' },
	{ title = _G.MELEE or 'Melee', count = 3, background = 'MeleeAttackBackground' },
	{ title = _G.RANGED or 'Ranged', count = 3, background = 'RangedAttackBackground' },
}
local layer

local function Header(parent, title)
	local header = CreateFrame('Frame', nil, parent)
	header:Size(150, 18)
	header:CreateBackdrop('Transparent')
	header.backdrop:ClearAllPoints()
	header.backdrop:SetAllPoints()
	header.Title = header:CreateFontString(nil, 'OVERLAY')
	SNL.ArmorySlotLayout:ApplyTextFont(header.Title, defaults.headers, defaults.headers.fontSize)
	header.Title:Point('CENTER')
	header.Title:SetTextColor(1, 1, 1)
	header.Title:SetText(title)
	return header
end

local function CreateLayer(attributes)
	-- Era's labels are on the BACKGROUND layer of the native mouseover frames.
	-- Keep the stripes below them without replacing the native tooltip handlers.
	local frame = CreateFrame('Frame', nil, attributes)
	frame:Hide()
	frame:SetAllPoints()
	frame:SetFrameLevel(attributes:GetFrameLevel())
	frame.shades = {}
	local index = 0
	for _, section in ipairs(sections) do
		section.header = Header(frame, section.title)
		for i = 2, section.count, 2 do
			local row = _G[Layout.LegacyRows[index + i]]
			frame.shades[#frame.shades + 1] = Style:CreateRowShade(frame, row, 'RIGHT')
			frame.shades[#frame.shades + 1] = Style:CreateRowShade(frame, row, 'LEFT')
		end
		index = index + section.count
	end

	local level = CreateFrame('Frame', nil, frame)
	level:Hide()
	level:SetAllPoints()
	level.header = Header(level, itemLevelTitle)
	level.header:Point('TOP')
	local row = CreateFrame('Frame', nil, level)
	row:Width(Layout.StatsWidth)
	row.textInset = 6
	row.Label = row:CreateFontString(nil, 'OVERLAY')
	row.Value = row:CreateFontString(nil, 'OVERLAY')
	SNL.ArmorySlotLayout:ApplyTextFont(row.Label, defaults, defaults.fontSize)
	SNL.ArmorySlotLayout:ApplyTextFont(row.Value, defaults.averageItemLevel, defaults.averageItemLevel.fontSize)
	local color = defaults.labels.color
	row.Label:SetTextColor(color.r, color.g, color.b, color.a)
	row.Label:SetText(itemLevelTitle)
	level.Row = row
	Style.legacy = level
	return frame
end

function Layout:ApplyEraStats(record, rowHeight)
	local attributes, resistance = _G.CharacterAttributesFrame, _G.CharacterResistanceFrame
	layer = layer or CreateLayer(attributes)
	local level = Style.legacy
	local config = E.db.snl.armory.character.stats
	local settings = config.averageItemLevel
	local large = settings.enable and settings.display == 'LARGE'
	local groups = #sections + (settings.enable and 1 or 0)
	local headings = #sections + (large and 1 or 0)
	local headerHeight = level.header:GetHeight()
	-- The paper doll's painted area ends 82 units above the bottom of its frame.
	-- Compress gaps first when the player chooses larger fonts or extra padding.
	local _, _, _, _, resistanceY = resistance:GetPoint()
	local available = _G.PaperDollFrame:GetHeight() - 82 + resistanceY - resistance:GetHeight()
	local free = available - headings * headerHeight - #self.LegacyRows * rowHeight
	local sectionGap, headerGap = E:Scale(10 + config.categorySpacing), E:Scale(4)
	local rowGap = math.min(headerGap, 18 - rowHeight)
	local gaps = groups * sectionGap + headings * headerGap + (#self.LegacyRows - #sections) * rowGap
	level.maxHeight = free - groups * E:Scale(3)
	local levelHeight = settings.enable and math.min(level.maxHeight, E:Scale(Style:Height(settings))) or 0
	local spacing = math.min(1, (free - levelHeight) / gaps)
	sectionGap, headerGap, rowGap = sectionGap * spacing, headerGap * spacing, rowGap * spacing
	record(attributes, 'points', { { 'TOP', resistance, 'BOTTOM', 0, -sectionGap } })
	record(attributes, 'height', available - sectionGap)
	for _, texture in ipairs(layer.shades) do texture:SetHeight(rowHeight + rowGap) end

	local offset = large and headerHeight + headerGap or 0
	level.header:SetShown(large)
	level.Row:ClearAllPoints()
	level.Row:SetPoint('TOP', level, 'TOP', 0, -offset)
	if settings.enable then offset = offset + levelHeight + sectionGap end
	local index = 0
	for _, section in ipairs(sections) do
		-- Blizzard's three background slices per group still use its two-column layout.
		for _, part in ipairs({ 'Top', 'Middle', 'Bottom' }) do
			local texture = _G[section.background .. part]
			if texture and texture:IsShown() then record(texture, 'shown', false) end
		end
		section.header:ClearAllPoints()
		section.header:SetPoint('TOP', attributes, 'TOP', 0, -offset)
		offset = offset + headerHeight + headerGap
		for i = 1, section.count do
			index = index + 1
			local row = _G[self.LegacyRows[index]]
			record(row, 'points', { { 'TOPLEFT', attributes, 'TOPLEFT', 6, -offset } })
			offset = offset + rowHeight + (i == section.count and sectionGap or rowGap)
		end
	end
	record(layer, 'shown', true)
end

function Style:RenderEraStats(equipped, overall)
	if not layer or not layer:IsShown() then return end
	local config = E.db.snl.armory.character.stats
	for i, texture in ipairs(layer.shades) do
		texture:SetShown(config.rowShading)
		if config.rowShading then self:Shade(texture, i % 2 == 1 and 'RIGHT' or 'LEFT', config.shadingOpacity) end
	end
	for _, section in ipairs(sections) do self:Row(section.header) end
	local level = self.legacy
	if not equipped and not overall then level:Hide(); return end
	self:Row(level.header)
	self:Level(level.Row, level.maxHeight)
	self:LevelText(level.Row, equipped, overall)
	level:Show()
end
