local AddOnName = ...
local SNL, _, E, L = unpack(_G[AddOnName])
local View = {}
SNL.ArmoryStatsView = View
local Style = SNL.ArmoryStatsStyle
local AbbreviateNumbers, BreakUpLargeNumbers = AbbreviateNumbers, BreakUpLargeNumbers
local speed = { breakpoint = 0, abbreviation = '', abbreviationIsGlobal = false }
local speedFormat = { breakpointData = { speed } }

local function SetValue(text, fact, decimals)
	local value = fact.value
	if E:IsSecretValue(fact.displayValue) then
		value = fact.displayValue
		if fact.id == 'runSpeed' then
			-- Let the client convert yards per second to percent without reading the speed in Lua.
			speed.fractionDivisor = 10 ^ decimals
			speed.significandDivisor = (_G.BASE_MOVEMENT_SPEED * 0.01) / speed.fractionDivisor
			text:SetFormattedText('%s%%', AbbreviateNumbers(value, speedFormat))
			return
		end
	elseif fact.state ~= 'ready' then
		text:SetText('—')
		return
	end
	if fact.unit == 'points' or fact.unit == 'rating' then
		text:SetText(BreakUpLargeNumbers(value))
	elseif fact.unit == 'percent' then
		text:SetFormattedText('%.' .. decimals .. 'f%%', value)
	else
		text:SetFormattedText('%.' .. decimals .. 'f /s', value)
	end
end

function View:GetCapabilities()
	if self.GetPane and self:GetPane() then return { supported = true } end
	return { supported = false, reason = 'native-list-unavailable' }
end

function View:ShouldRead(which, frame)
	if which ~= 'Character' or frame ~= _G.CharacterFrame or not frame or not frame:IsShown() or frame.Expanded == false then return false end
	local pane = self.GetPane and self:GetPane()
	if not pane or pane:IsForbidden() or frame:GetStatsPane() ~= pane or not pane:IsVisible() then return false end
	local sidebar = _G.PaperDollFrame.currentSideBar
	return (not sidebar or sidebar == pane) and E.db.snl.armory.character.stats.enable and SNL:GetArmoryElementStatus('Character', 'stats')
end

function View:Observe()
	local pane = self.GetPane and self:GetPane()
	if not pane or pane == self.observed then return end
	self.observed = pane
	-- SetSidebar calls Show before assigning currentSideBar. Check selection at render time.
	pane:HookScript('OnShow', function()
		if E.db.snl.armory.character.stats.enable and SNL:GetArmoryElementStatus('Character', 'stats') then
			SNL.Armory:QueueStats()
		end
	end)
	pane:HookScript('OnHide', function()
		if View.pane == pane then View:Hide('Character') end
	end)
	self:HookNative(pane)
end

local function Section(content, title, skinned)
	local section = CreateFrame('Frame', nil, content)
	local header = CreateFrame('Frame', nil, section, 'CharacterStatFrameCategoryTemplate')
	header:Point('TOPLEFT')
	header:Point('TOPRIGHT')
	header.Title:SetText(title)
	if skinned then
		header.Background:SetAlpha(0)
		header:CreateBackdrop(E.Retail and 'Transparent' or 'Default')
		header.backdrop:ClearAllPoints()
		header.backdrop:Point('CENTER')
		header.backdrop:Size(150, 18)
	end
	section.header = header
	return section
end

local function CreateSections(layout, skinned)
	local level = Section(layout.content, _G.STAT_AVERAGE_ITEM_LEVEL, skinned)
	local row = CreateFrame('Frame', nil, level, 'SNL_AverageItemLevelTemplate')
	row.Label:SetText(_G.STAT_AVERAGE_ITEM_LEVEL)
	level.row = row
	layout.level = level
	layout.extra = Section(layout.content, L["SNL_STATS_TITLE"], skinned)
	layout.rows = {}
	layout.skinned = skinned
end

local function LayoutLevel(layout, settings)
	local level = layout.level
	level:SetShown(settings.enable)
	if not settings.enable then return 0 end
	-- The compact row already includes its own Item Level label.
	local large = settings.display == 'LARGE'
	if level.large ~= large then
		level.large = large
		level.header:SetShown(large)
		level.row:ClearAllPoints()
		if large then
			level.row:Point('TOPLEFT', level.header, 'BOTTOMLEFT')
			level.row:Point('TOPRIGHT', level.header, 'BOTTOMRIGHT')
		else
			level.row:Point('TOPLEFT')
			level.row:Point('TOPRIGHT')
		end
	end
	Style:Level(level.row)
	local height = (large and level.header:GetHeight() or 0) + level.row:GetHeight()
	level:SetHeight(height)
	return height
end

local function LayoutExtra(layout, count)
	local extra, rows = layout.extra, layout.rows
	extra:SetShown(count > 0)
	for i = count + 1, #rows do rows[i]:Hide() end
	if count == 0 then return 0 end
	local height = extra.header:GetHeight() + layout.firstRowGap
	for index = 1, count do
		local row = rows[index]
		if not row then
			row = View:CreateStatRow(layout, index, height)
			rows[index] = row
		end
		Style:Row(row)
		row:Show()
		height = height + row:GetHeight()
	end
	extra:SetHeight(height)
	return height
end

function View:Render(which, frame, snapshot, valuesOnly)
	if not self:ShouldRead(which, frame) or not snapshot or snapshot.scope ~= 'player' or not snapshot.guid then
		self:Hide(which)
		return false
	end
	local pane = frame:GetStatsPane()
	if InCombatLockdown() and pane:IsProtected() then return false end
	if not self.layout or self.layout.pane ~= pane then
		self:Hide(which)
		local skinned = SNL.ArmoryItemLevelView:GetTheme('Character') == 'elvui'
		self.layout = self:CreateLayout(pane, skinned)
		CreateSections(self.layout, skinned)
	end
	local layout = self.layout
	local config = E.db.snl.armory.character.stats
	local level = config.averageItemLevel
	local layoutChanged = not valuesOnly or not self.pane or layout.count ~= #snapshot.rows or layout.config ~= config
	self.pane, self.pending = pane, nil
	if layoutChanged then
		layout.config, layout.count = config, #snapshot.rows
		layout.top = LayoutLevel(layout, level)
		layout.bottom = LayoutExtra(layout, layout.count)
		local spacing = E:Scale(config.categorySpacing)
		if layout.top > 0 then layout.top = layout.top + spacing end
		layout.gap = layout.bottom > 0 and spacing or 0
	end
	if layoutChanged or layout.needsMeasure then
		self:LayoutNative(layout)
		-- Both adapters anchor these sections in LayoutNative. Trim needs the resulting width.
		if level.enable and layout.level.large then Style:Row(layout.level.header) end
		if layout.count > 0 then Style:Row(layout.extra.header) end
	end
	if level.enable then
		Style:LevelText(layout.level.row, snapshot.averageItemLevel, snapshot.overallItemLevel)
	end
	for index, fact in ipairs(snapshot.rows) do
		local row = layout.rows[index]
		row.Label:SetFormattedText(_G.STAT_FORMAT, fact.label)
		SetValue(row.Value, fact, config.decimals)
		row.tooltip, row.tooltip2 = fact.description and fact.label, fact.description
	end
	return true
end

function View:Hide(which)
	if which ~= 'Character' or not self.pane then return end
	if InCombatLockdown() and self.pane:IsProtected() then
		self.pending = true
		return
	end
	self.pane, self.pending = nil, nil
	local layout = self.layout
	layout.level:Hide()
	layout.extra:Hide()
	self:ReleaseNative(layout)
	Style:RestoreFonts()
end

function View:HasPending()
	return self.pending == true
end

function View:Flush()
	if self.pending then self:Hide('Character') end
end
