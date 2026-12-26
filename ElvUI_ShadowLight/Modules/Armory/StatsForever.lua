local SNL = unpack(ElvUI_ShadowLight)
local View, Style = SNL.ArmoryStatsView, SNL.ArmoryStatsStyle

function View:GetPane()
	local pane = _G.CharacterStatsPaneScrollBox
	if pane and pane.ScrollBox then return pane end
end

local function StyleRow(row)
	Style:Row(row)
end

local function PositionSections(layout)
	local box = layout.content
	local offset = box:GetDerivedScrollOffset()
	local top = offset - layout.baseTop
	local bottom = offset - box:GetDerivedExtent() + box:GetBottomPadding() - layout.gap
	layout.level:SetPoint('TOPLEFT', box, 'TOPLEFT', 0, top)
	layout.level:SetPoint('TOPRIGHT', box, 'TOPRIGHT', 0, top)
	layout.extra:SetPoint('TOPLEFT', box, 'TOPLEFT', 0, bottom)
	layout.extra:SetPoint('TOPRIGHT', box, 'TOPRIGHT', 0, bottom)
	box:ForEachFrame(StyleRow)
end

function View:HookNative(pane)
	hooksecurefunc(pane.ScrollBox, 'Update', function()
		if View.pane == pane and not View.pending and not (InCombatLockdown() and pane:IsProtected()) then
			PositionSections(View.layout)
		end
	end)
end

function View:CreateLayout(pane)
	return { pane = pane, content = pane.ScrollBox, firstRowGap = 0 }
end

function View:CreateStatRow(layout, index, offset)
	local row = CreateFrame('Frame', nil, layout.extra, 'CharacterStatFrameScrollBoxLabelElementTemplate')
	row:SetPoint('TOPLEFT', layout.extra, 'TOPLEFT', 0, -offset)
	row:SetPoint('TOPRIGHT', layout.extra, 'TOPRIGHT', 0, -offset)
	row.Background:SetShown(index % 2 == 1)
	if layout.skinned then
		row.Background:SetColorTexture(1, 1, 1, 0.1)
		row.Background:SetAlpha(1)
		row.Background:ClearAllPoints()
		row.Background:SetAllPoints()
	end
	return row
end

local function SetFullList(layout, view)
	if layout.fullList and layout.fullList ~= view then
		layout.fullList:SetVirtualized(true)
		layout.fullList = nil
	end
	if view and view:IsVirtualized() then
		view:SetVirtualized(false)
		layout.fullList = view
	end
end

local function SetPadding(layout, top, bottom)
	local box, bar = layout.content, layout.pane.ScrollBar
	local padding = box:GetPadding()
	if padding:GetTop() == top and padding:GetBottom() == bottom then return end
	local view = box:GetView()
	local extent = math.max(0, box:GetDerivedExtent() - padding:GetTop() - padding:GetBottom())
	padding:SetTop(top)
	padding:SetBottom(bottom)
	-- Keep the existing row extents and range. Rebuilding the list here
	-- would invoke Blizzard's factory and stat initializers from addon code.
	view:SetExtent(extent + top + bottom)
	local before = view:GetExtentUntil(box, box:GetDataIndexBegin())
	box:SetScrollTargetOffset(box:GetDerivedScrollOffset() - before - top)
	local pan = box:CalculatePanExtentPercentage()
	box:SetPanExtentPercentage(pan)
	bar:SetPanExtentPercentage(pan)
	bar:SetVisibleExtentPercentage(box:GetVisibleExtentPercentage())
end

function View:LayoutNative(layout)
	local box = layout.content
	local padding = box:GetPadding()
	if layout.padding ~= padding then
		layout.padding = padding
		layout.baseTop, layout.baseBottom = padding:GetTop(), padding:GetBottom()
	end
	layout.lastTop = layout.baseTop + layout.top
	layout.lastBottom = layout.baseBottom + layout.bottom + layout.gap
	-- If only our extra rows fit in the viewport, Blizzard's virtualized
	-- range starts past its last row. Keep the small native list together then.
	SetFullList(layout, layout.lastBottom >= box:GetVisibleExtent() - 1 and box:GetView())
	SetPadding(layout, layout.lastTop, layout.lastBottom)
	PositionSections(layout)
end

function View:ReleaseNative(layout)
	local box, padding = layout.content, layout.padding
	SetFullList(layout, nil)
	if box:GetPadding() == padding then
		local top, bottom = padding:GetTop(), padding:GetBottom()
		SetPadding(layout, top == layout.lastTop and layout.baseTop or top, bottom == layout.lastBottom and layout.baseBottom or bottom)
	end
	layout.padding = nil
end
