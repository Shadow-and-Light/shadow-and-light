local SNL, _, E = unpack(ElvUI_ShadowLight)
local View, Style = SNL.ArmoryStatsView, SNL.ArmoryStatsStyle

function View:GetPane()
	local pane = _G.CharacterStatsPane
	if pane and pane.statsFramePool then return pane end
end

function View:HookNative(pane)
	-- Blizzard rebuilds the pool and resets the first category's anchor.
	-- Only style the finished rows. Calling the calculators here taints stat tooltips.
	hooksecurefunc('PaperDollFrame_UpdateStats', function()
		if View.pane == pane and not View.pending and not (InCombatLockdown() and pane:IsProtected()) then
			View:LayoutNative(View.layout, true)
		end
	end)
end

function View:CreateLayout(pane, skinned)
	-- Scroll one content frame. Blizzard retains its pool, sidebar and mouse handlers.
	local box = CreateFrame('Frame', nil, pane, 'WowScrollBox')
	box:Point('TOPLEFT')
	box:Point('BOTTOMRIGHT', pane, 'BOTTOMRIGHT', -23, 0)
	local bar = CreateFrame('EventFrame', nil, pane, 'WowTrimScrollBar')
	bar:Point('TOPLEFT', box, 'TOPRIGHT')
	bar:Point('BOTTOMLEFT', box, 'BOTTOMRIGHT')
	local content = CreateFrame('Frame', nil, box)
	content.scrollable = true
	content:Height(1)
	local view = CreateScrollBoxLinearView()
	view:SetPanExtent(E:Scale(17))
	ScrollUtil.InitScrollBoxWithScrollBar(box, bar, view)
	local layout = { pane = pane, box = box, bar = bar, content = content, firstRowGap = 2 }
	if skinned then
		E:GetModule('Skins'):HandleTrimScrollBar(bar)
		local thumb = bar:GetThumb()
		if thumb.backdrop then
			thumb.backdrop:ClearAllPoints()
			thumb.backdrop:Point('TOP')
			thumb.backdrop:Point('BOTTOM')
			thumb.backdrop:Width(8)
		end
	end
	return layout
end

local function AddGradient(row, point)
	local texture = row:CreateTexture(nil, 'BORDER')
	texture:Size(80, row:GetHeight())
	texture:Point(point, row, 'CENTER')
	texture:SetTexture(E.Media.Textures.White8x8)
	return texture
end

function View:CreateStatRow(layout, index, offset)
	-- Keep the template width so both text columns line up with Blizzard's centered rows.
	local row = CreateFrame('Frame', nil, layout.extra, 'CharacterStatFrameTemplate')
	row:SetPoint('TOP', layout.extra, 'TOP', 0, -offset)
	local shaded = index % 2 == 0
	row.Background:SetShown(shaded and not layout.skinned)
	if shaded and layout.skinned then
		-- ElvUI only adds the two gradient halves to rows in Blizzard's pool.
		row.rightGradient = AddGradient(row, 'RIGHT')
		row.leftGradient = AddGradient(row, 'LEFT')
	end
	return row
end

function View:LayoutNative(layout, refreshed)
	local pane, content = layout.pane, layout.content
	local first = pane.AttributesCategory
	if not layout.anchor then
		layout.clipped = pane:DoesClipChildren()
		pane:SetClipsChildren(true)
		layout.box:Show()
		layout.bar:Show()
		layout.level:Point('TOPLEFT')
		layout.level:Point('TOPRIGHT')
	end
	if not layout.anchor or refreshed and select(2, first:GetPoint()) ~= content then
		layout.anchor = { first:GetPoint() }
		layout.titleShown = pane.ItemLevelCategory:IsShown()
		layout.levelShown = pane.ItemLevelFrame:IsShown()
		pane.ItemLevelCategory:Hide()
		pane.ItemLevelFrame:Hide()
	end
	if refreshed or layout.offset ~= layout.top then
		first:ClearAllPoints()
		first:SetPoint('TOP', content, 'TOP', 0, -layout.top)
		layout.offset = layout.top
	end

	Style:Row(first)
	Style:Row(pane.EnhancementsCategory)
	-- Keep the last good bounds until the whole pool can be measured.
	layout.needsMeasure = true
	local top, bottom = first:GetTop(), first:GetBottom()
	if E:IsSecretValue(top) or E:IsSecretValue(bottom) or not top or not bottom then return end
	for row in pane.statsFramePool:EnumerateActive() do
		Style:Row(row)
		local edge = row:GetBottom()
		if E:IsSecretValue(edge) or not edge then return end
		bottom = math.min(bottom, edge)
	end
	layout.needsMeasure = nil
	local offset = layout.top + top - bottom + layout.gap
	layout.extra:SetPoint('TOPLEFT', content, 'TOPLEFT', 0, -offset)
	layout.extra:SetPoint('TOPRIGHT', content, 'TOPRIGHT', 0, -offset)
	local height = offset + layout.bottom + E:Scale(8)
	if math.abs(content:GetHeight() - height) > 0.01 then
		content:SetHeight(height)
		layout.box:FullUpdate(ScrollBoxConstants.UpdateImmediately)
	end
end

function View:ReleaseNative(layout)
	local pane = layout.pane
	local first = pane.AttributesCategory
	if select(2, first:GetPoint()) == layout.content then
		first:ClearAllPoints()
		first:SetPoint(unpack(layout.anchor))
	end
	if layout.titleShown then pane.ItemLevelCategory:Show() end
	if layout.levelShown then pane.ItemLevelFrame:Show() end
	if not layout.clipped then pane:SetClipsChildren(false) end
	layout.anchor, layout.offset = nil, nil
	layout.box:Hide()
	layout.bar:Hide()
end
