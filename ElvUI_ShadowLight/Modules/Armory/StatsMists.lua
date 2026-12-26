local SNL, _, E = unpack(ElvUI_ShadowLight)
local View, Style = {}, SNL.ArmoryStatsStyle
SNL.ArmoryStatsView = View
local heights = {}
local shades, nativeStripes, headers = {}, {}, {}
local itemLabel, level, native

function View:GetCapabilities()
	return { supported = _G.CharacterStatsPaneCategory1 ~= nil and _G.PaperDollFrame_UpdateStatCategory ~= nil }
end

function View:ShouldRead(which, frame)
	local pane = _G.CharacterStatsPane
	return which == 'Character' and frame == _G.CharacterFrame and pane and not pane:IsForbidden()
		and pane.unit == 'player' and pane:IsVisible() and SNL:GetArmoryElementStatus('Character', 'stats')
end

local function ReleaseLevel(restoreRow)
	if not native then return end
	if level then level:Hide() end
	if native.label then native.row.Label:Show() end
	if native.value then native.row.Value:Show() end
	-- A reused category may have fewer rows. Only undo our own Hide on release.
	if restoreRow and native.hidden and not native.row:GetParent().collapsed then native.row:Show() end
	native = nil
end

-- Keep Blizzard's frame, tooltip scripts and data intact. Its position changes
-- when the General category gains or loses the alternate mana row.
local function LayoutLevel(row, settings, refresh)
	if not native or native.row ~= row then
		ReleaseLevel()
		native = { row = row, label = row.Label:IsShown(), value = row.Value:IsShown() }
	end
	if not settings.enable then
		native.hidden = true
		row:Hide()
		return E:Scale(1)
	end
	if native.height and not native.hidden and not refresh then return native.height end
	if native.hidden then
		native.hidden = nil
		row:Show()
	end
	row.Label:Hide()
	row.Value:Hide()
	local large = settings.display == 'LARGE'
	if not level then
		level = CreateFrame('Frame', nil, row, 'SNL_AverageItemLevelTemplate')
		level.textInset = 0
		level.Title = level:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
		level.Title:SetText(_G.STAT_AVERAGE_ITEM_LEVEL)
	elseif level:GetParent() ~= row then
		level:SetParent(row)
	end
	level.Title:SetShown(large)
	level.Title:ClearAllPoints()
	level.Title:Point('TOP', row, 'TOP', 0, -2)
	-- Resolve the native width before fitting the title and any divider artwork.
	level:ClearAllPoints()
	level:Point('TOPLEFT', row, 'TOPLEFT')
	level:Point('TOPRIGHT', row, 'TOPRIGHT')
	Style:Level(level, nil, itemLabel)
	local offset = large and level.Title:GetStringHeight() + E:Scale(4) or 0
	level:SetPoint('TOPLEFT', row, 'TOPLEFT', 0, -offset)
	level:SetPoint('TOPRIGHT', row, 'TOPRIGHT', 0, -offset)
	level:Show()
	Style:LevelText(level, View.equipped, View.overall)
	native.height = offset + level:GetHeight()
	return native.height
end

local function SetRowHeight(row, height)
	local before = row:GetHeight()
	local saved = heights[row]
	if saved and saved.applied ~= before then
		heights[row], saved = nil, nil
	end
	if height then
		saved = saved or { original = before }
		if row:IsShown() then height = math.max(height, saved.original) end
		if before ~= height then row:SetHeight(height) end
		saved.applied = row:GetHeight()
		heights[row] = saved
	elseif saved then
		row:SetHeight(saved.original)
		heights[row] = nil
	end
end

local function ShadeRow(row, active, shaded, opacity)
	-- Blizzard stripes fixed row indices, even when S&L hides the item level.
	local bg = row.Bg
	if active and bg and bg:IsShown() then
		nativeStripes[bg] = true
		bg:Hide()
	elseif not active and bg and nativeStripes[bg] then
		bg:Show()
		nativeStripes[bg] = nil
	end

	local parts = shades[row]
	if shaded and not parts then
		-- Center on the category because the label and value have unequal insets.
		local category = row:GetParent()
		parts = { Style:CreateRowShade(row, category, 'RIGHT'), Style:CreateRowShade(row, category, 'LEFT') }
		for _, texture in ipairs(parts) do
			texture:Point('TOP')
			texture:Point('BOTTOM')
		end
		shades[row] = parts
	end
	if parts then
		for i, texture in ipairs(parts) do
			if texture:IsShown() ~= shaded then texture:SetShown(shaded) end
			if shaded then Style:Shade(texture, i == 1 and 'RIGHT' or 'LEFT', opacity) end
		end
	end
end

local function LayoutCategory(category, active, refresh)
	if active then Style:Row(category) end
	local settings = E.db.snl.armory.character.stats
	-- Mists only supplies a backdrop for the entire category. Keep the
	-- heading independent of that panel and its clickable sort toolbar.
	local header = headers[category]
	local show = active and settings.headerStyle == 'DEFAULT' and not category.collapsed
	if show and not header then
		-- NameText is also on BACKGROUND. A higher sublevel would tint it.
		header = category:CreateTexture(nil, 'BACKGROUND')
		header:Point('TOPLEFT', category, 'TOPLEFT', 1, -1)
		header:Point('TOPRIGHT', category, 'TOPRIGHT', -1, -1)
		header:SetColorTexture(0, 0, 0, 0.35)
		headers[category] = header
	end
	if show then header:SetHeight(category.NameText:GetHeight() + E:Scale(4)) end
	if header then header:SetShown(show) end
	local fontSize = math.max(settings.labels.enable and settings.labels.fontSize or 0, settings.values.enable and settings.values.fontSize or 0)
	local rowHeight = fontSize > 0 and E:Scale(fontSize + 3) or nil
	local prefix = category:GetName() .. 'Stat'
	local index, row = 1, _G[prefix .. 1]
	local visible = 0
	-- Match PaperDollFrame_UpdateStatCategory's header and padding.
	local height = category.NameText:GetHeight() + 10
	if active then height = height + E:Scale(settings.categorySpacing) end
	while row do
		local size
		local shown = row:IsShown()
		local owned = native and native.row == row
		local isLevel = active and not category.collapsed and category.Category == 'GENERAL' and row.Label:GetText() == itemLabel
		if isLevel and (shown or owned and native.hidden) then
			size = LayoutLevel(row, settings.averageItemLevel, refresh)
		else
			if owned then ReleaseLevel() end
			if active and shown then
				Style:Row(row)
				size = rowHeight
			end
		end
		SetRowHeight(row, size)
		local stripe = false
		if row:IsShown() then
			height = height + row:GetHeight()
			if active and settings.rowShading and not (isLevel and settings.averageItemLevel.display == 'LARGE') then
				visible = visible + 1
				stripe = visible % 2 == 0
			end
		end
		ShadeRow(row, active, stripe, settings.shadingOpacity)
		index = index + 1
		row = _G[prefix .. index]
	end
	if not category.collapsed and category:IsShown() and category:GetHeight() ~= height then
		category:SetHeight(height)
		return true
	end
end

local function LayoutCategories(active)
	local index, category = 1, _G.CharacterStatsPaneCategory1
	local changed
	while category do
		if LayoutCategory(category, active, true) then changed = true end
		index = index + 1
		category = _G['CharacterStatsPaneCategory' .. index]
	end
	if changed then _G.PaperDollFrame_UpdateStatScrollChildHeight() end
end

local function UpdateCategory(category)
	if not View.pane or View.pending then return end
	if not View:ShouldRead('Character', _G.CharacterFrame) then
		View:Hide('Character')
	elseif not InCombatLockdown() or not View.pane:IsProtected() then
		-- Blizzard refreshes the scroll child after updating the categories.
		LayoutCategory(category, true)
	end
end

function View:Observe()
	local pane = _G.CharacterStatsPane
	if not pane or self.observed or not self:GetCapabilities().supported then return end
	self.observed = true
	itemLabel = string.format(_G.STAT_FORMAT, _G.STAT_AVERAGE_ITEM_LEVEL)
	hooksecurefunc('PaperDollFrame_UpdateStatCategory', UpdateCategory)
	pane:HookScript('OnShow', function()
		if SNL:GetArmoryElementStatus('Character', 'stats') then SNL.Armory:QueueStats() end
	end)
	pane:HookScript('OnHide', function() View:Hide('Character') end)
end

function View:Render(which, frame, snapshot, valuesOnly)
	if not self.observed or not self:ShouldRead(which, frame) then self:Hide(which); return false end
	local pane = _G.CharacterStatsPane
	if InCombatLockdown() and pane:IsProtected() then return false end
	local refresh = not self.pane or not valuesOnly
	self.pane, self.pending = pane, nil
	self.equipped, self.overall = snapshot and snapshot.averageItemLevel, snapshot and snapshot.overallItemLevel
	if refresh then
		LayoutCategories(true)
	elseif native and not native.hidden then
		Style:LevelText(level, self.equipped, self.overall)
	end
	return true
end

function View:Hide(which)
	if which ~= 'Character' or not self.pane then return end
	if InCombatLockdown() and self.pane:IsProtected() then
		self.pending = true
		return
	end
	self.pane, self.pending, self.equipped, self.overall = nil, nil, nil, nil
	ReleaseLevel(true)
	Style:RestoreFonts()
	LayoutCategories(false)
end

function View:HasPending()
	return self.pending == true
end

function View:Flush()
	if self.pending then self:Hide('Character') end
end
