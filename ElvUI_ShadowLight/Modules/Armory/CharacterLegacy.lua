local SNL, _, E = unpack(ElvUI_ShadowLight)
local Layout = SNL.ArmoryCharacterLayout

local gearWidth, extraWidth, statsWidth = Layout.GearWidth, Layout.ExtraWidth, Layout.StatsWidth
local outlines = { NONE = '', OUTLINE = 'OUTLINE', THICKOUTLINE = 'THICKOUTLINE', MONOCHROME = 'MONOCHROME', MONOCHROMEOUTLINE = 'MONOCHROME,OUTLINE' }

local function RowHeight(state)
	local settings = E.db.snl.armory.character.stats
	local size = settings.fontSize
	for _, section in ipairs({ 'labels', 'values' }) do
		local style = settings[section]
		if style and style.enable and type(style.fontSize) == 'number' then size = math.max(size or 12, style.fontSize) end
	end
	return state.styleEnabled and type(size) == 'number' and math.max(13, math.min(16, math.max(8, size)) + 2) or 13
end

local function Anchor(object, relative, x, y, record)
	record(object, 'points', { { 'TOPLEFT', relative, 'TOPLEFT', x, y } })
end

local function StyleFont(label, config, record, state)
	if not state.styleEnabled or not label or type(label.GetFont) ~= 'function' or type(label.SetFont) ~= 'function' then
		return
	end
	config = config or E.db.snl.armory.character.stats
	local media = E.LSM or (E.Libs and E.Libs.LSM)
	local font = label:GetFont()
	if media and type(media.Fetch) == 'function' then
		font = media:Fetch('font', SNL.ArmorySlotLayout:TextFont(config), true) or font
	end
	if font then
		local size = SNL.ArmorySlotLayout:Number(config.fontSize, 12, 8, 16)
		record(label, 'font', { font, size, outlines[config.fontStyle] or 'OUTLINE' })
		if config.color and label.GetTextColor and label.SetTextColor then
			local c = config.color
			record(label, 'color', { c.r, c.g, c.b, c.a })
		end
	end
end

local function StyleRow(name, inset, height, record, state)
	local row = _G[name]
	record(row, 'width', statsWidth - inset)
	record(row, 'height', height)
	local settings = E.db.snl.armory.character.stats
	StyleFont(row.Label or _G[name .. 'Label'], settings.labels and settings.labels.enable and settings.labels or nil, record, state)
	StyleFont(_G[name .. 'StatText'], settings.values and settings.values.enable and settings.values or nil, record, state)
end

local function ApplyResistances(paper, x, record, state)
	local resistance = _G.CharacterResistanceFrame
	local settings = state.resistances
	local width, height = _G.MagicResFrame1:GetWidth(), _G.MagicResFrame1:GetHeight()
	local size = state.styleEnabled and SNL.ArmorySlotLayout:Number(settings.iconSize, width, 16, 36) or width
	local spacing = state.styleEnabled and SNL.ArmorySlotLayout:Number(settings.spacing, 1, 0, 1) or 1
	-- Blizzard's icons are slightly wider than tall. ElvUI's are square.
	if size ~= width and width > 0 then
		height = math.floor(height * size / width + 0.5)
	end
	-- Split the available space between the four gaps and the two outer margins.
	local free = math.max(0, statsWidth - 5 * size)
	local start = free * (1 - spacing) / 2
	local step = size + free * spacing / 4
	Anchor(resistance, paper, x, -74, record)
	record(resistance, 'width', statsWidth)
	record(resistance, 'height', height)
	for index = 1, 5 do
		local icon = _G['MagicResFrame' .. index]
		if size ~= width then
			record(icon, 'width', size)
			record(icon, 'height', height)
		end
		Anchor(icon, resistance, start + (index - 1) * step, 0, record)
		StyleFont(_G['MagicResText' .. index], settings, record, state)
	end
end

local function PositionWeapons(record, state)
	local shift = gearWidth / 2
	local ranged = _G.CharacterRangedSlot
	-- The native artwork includes a connector for the smaller ammo button.
	-- With the skin on, match the weapon spacing and center all four slots.
	local ammo = state.skinned and SNL.ArmorySlotLayout:AmmoSlot(ranged)
	state.ammoSlot = ammo
	if ammo then
		local point, relative, edge, gap = ranged:GetPoint()
		if point == 'TOPLEFT' and relative == _G.CharacterSecondaryHandSlot and edge == 'TOPRIGHT' and type(gap) == 'number' then
			local width = ranged:GetWidth()
			record(ammo, 'width', width)
			record(ammo, 'height', ranged:GetHeight())
			record(ammo, 'points', { { 'LEFT', ranged, 'RIGHT', gap, 0 } })
			shift = shift - (width + gap) / 2
		end
	end
	Layout:Shift(_G.CharacterMainHandSlot, shift, record)
end

function Layout:ApplyLegacy(adapter, width, record, state)
	local paper, model = _G.PaperDollFrame, _G.CharacterModelFrame
	local attributes = _G.CharacterAttributesFrame
	ApplyResistances(paper, width + gearWidth - 30, record, state)
	record(attributes, 'width', statsWidth)
	local rowHeight = RowHeight(state)
	local rowGap = state.skinned and 4 or math.max(0, math.min(4, 18 - rowHeight))
	if adapter == 'era' and state.styleEnabled then
		self:ApplyEraStats(record, rowHeight)
	else
		local average = E.db.snl.armory.character.stats.averageItemLevel
		local averageSpace = SNL.ArmoryStatsStyle and math.max(46, SNL.ArmoryStatsStyle:Height(average) + 2) or 46
		Anchor(attributes, paper, width + gearWidth - 30, -143 - (state.styleEnabled and average.enable and averageSpace or 0), record)
		record(attributes, 'height', 260)
	end
	if adapter == 'dropdown' then
		Anchor(_G.PlayerStatRightTop, attributes, 0, -154, record)
		for _, side in ipairs({ 'Left', 'Right' }) do
			local dropdown = _G['PlayerStatFrame' .. side .. 'Dropdown']
			record(dropdown, 'width', statsWidth)
			StyleFont(dropdown.Text or dropdown.text, nil, record, state)
			for index = 1, 6 do
				local name = 'PlayerStatFrame' .. side .. index
				StyleRow(name, state.skinned and 12 or 20, rowHeight, record, state)
				if index > 1 then
					record(_G[name], 'points', { { 'TOPLEFT', _G['PlayerStatFrame' .. side .. (index - 1)], 'BOTTOMLEFT', 0, -rowGap } })
				elseif not state.skinned then
					Anchor(_G[name], _G['PlayerStat' .. side .. 'Top'] or attributes, 10, -8, record)
				end
			end
		end
	else
		local rowStep = rowHeight + 4
		for index, name in ipairs(Layout.LegacyRows) do
			StyleRow(name, 12, rowHeight, record, state)
			if not state.styleEnabled then
				local y = index <= 6 and -(index - 1) * rowStep or -154 - (index - 7) * rowStep
				Anchor(_G[name], attributes, 6, y, record)
			end
		end
	end
	Layout:Shift(_G.CharacterHandsSlot, gearWidth, record)
	PositionWeapons(record, state)
	Layout:Shift(model, gearWidth / 2, record)
	local height = model:GetTop() - _G.CharacterMainHandSlot:GetTop() - 12
	record(model, 'height', math.max(model:GetHeight(), height))
	if state.skinned then
		record(model.backdrop, 'points', {
			{ 'TOPLEFT', model, 'TOPLEFT', -2, 4 },
			{ 'BOTTOMRIGHT', model, 'BOTTOMRIGHT', 2, -4 },
		})
	else
		Layout:ApplyLegacyArtwork(paper, extraWidth, gearWidth, record, Layout.EquipmentHeight + Layout.FooterPadding)
		state.artwork = Layout:GetLegacyArtworkRegions(paper)
		for _, side in ipairs({ 'Left', 'Right' }) do
			for _, part in ipairs({ 'Top', 'Middle', 'Bottom' }) do
				local texture = _G['PlayerStat' .. side .. part]
				if texture and texture.GetWidth and texture.SetWidth then
					record(texture, 'width', statsWidth)
					if part == 'Middle' then record(texture, 'height', 6 * rowHeight + 5 * rowGap - 16) end
				end
			end
		end
	end
end
