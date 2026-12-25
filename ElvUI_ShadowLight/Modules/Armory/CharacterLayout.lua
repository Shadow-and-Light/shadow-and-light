local AddOnName = ...
local SNL, _, E = unpack(_G[AddOnName])
local Layout = {}
SNL.ArmoryCharacterLayout = Layout

local lease, pending, yielded, updating, reflowPending
local nativeView
local observed = setmetatable({}, { __mode = 'k' })
local refreshObserved = setmetatable({}, { __mode = 'k' })
local gearWidth, extraWidth, statsWidth = 180, 380, 180
Layout.GearWidth, Layout.ExtraWidth, Layout.StatsWidth = gearWidth, extraWidth, statsWidth
Layout.EquipmentHeight = 36
Layout.FooterPadding = 12
local artwork = setmetatable({}, { __mode = 'k' })
local State, Identity = SNL.ArmoryLayoutState, SNL.ArmoryIdentity
local Points, SamePoints = State.Points, State.SamePoints
Layout.GetIdentityCapabilities = Identity.GetIdentityCapabilities
local statFontFields = { 'enable', 'font', 'fontSize', 'fontStyle' }
local statSections = { 'labels', 'values' }
local colorFields = { 'r', 'g', 'b', 'a' }
local resistanceFields = { 'font', 'fontSize', 'fontStyle', 'iconSize', 'spacing' }
Layout.LegacyRows = {
	'CharacterStatFrame1',
	'CharacterStatFrame2',
	'CharacterStatFrame3',
	'CharacterStatFrame4',
	'CharacterStatFrame5',
	'CharacterArmorFrame',
	'CharacterAttackFrame',
	'CharacterAttackPowerFrame',
	'CharacterDamageFrame',
	'CharacterRangedAttackFrame',
	'CharacterRangedAttackPowerFrame',
	'CharacterRangedDamageFrame',
}

local function Config()
	local armory = E.db.snl.armory
	return armory.character.stats
end

local function Styling()
	return SNL:GetArmoryElementStatus('Character', 'stats') == true
end

local function Adapter()
	if E.TBC or E.Wrath then
		return 'dropdown'
	elseif E.Classic then
		return 'era'
	elseif E.Forever then
		return 'hosts'
	elseif E.Retail or E.Mists or E.Cata then
		return 'insets'
	end
end


local function Geometry(object)
	return object
		and type(object.GetNumPoints) == 'function'
		and type(object.GetPoint) == 'function'
		and type(object.ClearAllPoints) == 'function'
		and type(object.SetPoint) == 'function'
		and type(object.GetWidth) == 'function'
		and type(object.SetWidth) == 'function'
		and type(object.GetHeight) == 'function'
		and type(object.SetHeight) == 'function'
		and (not object.IsForbidden or not object:IsForbidden())
end

local function Skinned()
	local skins = E.private.skins.blizzard
	return skins.enable and skins.character or false
end

function Layout:GetStatsPanels()
	if not Skinned() then return end
	local frame = _G.CharacterFrame
	local host = frame and (frame.RightPaneHost or frame.InsetRight)
	local category = E.Mists and _G.CharacterStatsPaneCategory1
	return host and host.backdrop, category and category.template == 'Transparent' and category
end

-- Backdrop alpha is cosmetic. Keep it out of the geometry conflict checks.
local function HidePanelPart(part)
	lease.panelAlphas[part] = part:GetAlpha()
	part:SetAlpha(0)
end

local function LegacyArt(paper)
	paper = paper or _G.PaperDollFrame
	if not paper or type(paper.GetRegions) ~= 'function' or type(paper.CreateTexture) ~= 'function' then
		return
	end
	local paths = { 'L1', 'R1', 'BottomLeft', 'BottomRight' }
	local found = {}
	for _, region in ipairs({ paper:GetRegions() }) do
		local owned = false
		for _, texture in ipairs(artwork[paper] or {}) do
			if texture == region then
				owned = true
				break
			end
		end
		if not owned and Geometry(region) and type(region.GetTexture) == 'function' and region.GetParent and region:GetParent() == paper then
			local texture = region:GetTexture()
			for index, suffix in ipairs(paths) do
				local path = 'Interface\\PaperDollInfoFrame\\UI-Character-CharacterTab-' .. suffix
				local id = _G.GetFileIDFromPath and _G.GetFileIDFromPath(path)
				if (type(texture) == 'string' and texture:lower():gsub('/', '\\') == path:lower()) or (id and texture == id) then
					found[index] = region
				end
			end
		end
	end
	if found[1] and found[2] and found[3] and found[4] then
		return found
	end
end

function Layout:GetCapabilities()
	local adapter = Adapter()
	if not adapter then
		return { supported = false }
	end
	for _, name in ipairs({ 'CharacterFrame', 'PaperDollFrame', 'CharacterHandsSlot', 'CharacterMainHandSlot' }) do
		if not Geometry(_G[name]) then
			return { supported = false }
		end
	end
	local frame, nativeStats = _G.CharacterFrame, adapter == 'dropdown' or adapter == 'era'
	if nativeStats then
		for _, name in ipairs({ 'CharacterModelFrame', 'CharacterAttributesFrame', 'CharacterResistanceFrame' }) do
			if not Geometry(_G[name]) then
				return { supported = false }
			end
		end
		for index = 1, 5 do
			if not Geometry(_G['MagicResFrame' .. index]) then
				return { supported = false }
			end
		end
		if
			(Skinned() and not Geometry(_G.CharacterModelFrame.backdrop))
			or (not Skinned() and not LegacyArt())
			or type(_G.CharacterModelFrame.GetTop) ~= 'function'
			or type(_G.CharacterMainHandSlot.GetTop) ~= 'function'
		then
			return { supported = false }
		end
		if adapter == 'dropdown' then
			if not Geometry(_G.PlayerStatRightTop) then
				return { supported = false }
			end
			for _, side in ipairs({ 'Left', 'Right' }) do
				if not Geometry(_G['PlayerStatFrame' .. side .. 'Dropdown']) then
					return { supported = false }
				end
				for index = 1, 6 do
					if not Geometry(_G['PlayerStatFrame' .. side .. index]) then
						return { supported = false }
					end
				end
			end
		else
			for _, name in ipairs(Layout.LegacyRows) do
				if not Geometry(_G[name]) then
					return { supported = false }
				end
			end
		end
	elseif
		not Geometry(_G.CharacterModelScene)
		or type(frame.RefreshDisplay) ~= 'function'
		or type(frame.Expand) ~= 'function'
		or type(frame.Collapse) ~= 'function'
	then
		return { supported = false }
	elseif adapter == 'hosts' then
		if
			not Geometry(frame.LeftPaneHost)
			or not Geometry(frame.RightPaneHost)
			or type(frame.IsRightPaneCollapsed) ~= 'function'
			or type(frame.SetRightPaneCollapsed) ~= 'function'
		then
			return { supported = false }
		end
	elseif not Geometry(frame.Inset) or not Geometry(frame.InsetRight) then
		return { supported = false }
	end
	return {
		adapter = adapter,
		nativeStats = nativeStats,
		supported = type(frame.IsShown) == 'function' and type(frame.HookScript) == 'function' and type(_G.PaperDollFrame.IsShown) == 'function' and type(
			_G.PaperDollFrame.HookScript
		) == 'function' and type(frame.GetAttribute) == 'function' and _G.UIPanelWindows and _G.UIPanelWindows.CharacterFrame ~= nil and type(
			_G.SetUIPanelAttribute
		) == 'function' and type(_G.UpdateUIPanelPositions) == 'function' or false,
	}
end

-- Adapters share point capture and writes so restoration stays centralized.
Layout.Points = Points
function Layout:Shift(object, amount, record)
	local points = Points(object)
	for _, point in ipairs(points) do point[4] = point[4] + amount end
	record(object, 'points', points)
end

local function HideModelRegion(region, record, sidebarArt)
	if not region or not region.IsShown or not region.Show or not region.Hide then return end
	record(region, 'shown', false)
	if sidebarArt then sidebarArt[#sidebarArt + 1] = region end
end

-- Retail shows the model scenery and inner border again on every sidebar switch.
-- Re-hide only those textures, keeping the original visibility for restoration.
local function OnShowSidebar()
	if not lease or lease.frame ~= _G.CharacterFrame then return end
	for _, region in ipairs(lease.sidebarArt) do
		if region:IsShown() then region:Hide() end
	end
end

function Layout:HideModelArtwork(which, record, sidebarArt)
	local model = which == 'Character' and (_G.CharacterModelScene or _G.CharacterModelFrame) or _G.InspectModelFrame
	if not model then return end
	local prefix = which == 'Character' and 'CharacterModelFrame' or 'InspectModelFrame'
	for _, suffix in ipairs({
		'BackgroundOverlay', 'BackgroundTopLeft', 'BackgroundTopRight',
		'BackgroundBotLeft', 'BackgroundBotRight',
		'BorderTopLeft', 'BorderTopRight', 'BorderTop', 'BorderLeft', 'BorderRight',
		'BorderBottomLeft', 'BorderBottomRight', 'BorderBottom', 'BorderBottom2', 'backdrop',
	}) do
		local region = model[suffix] or _G[prefix .. suffix]
		if which == 'Character' and suffix:sub(1, 6) == 'Border' then
			HideModelRegion(_G['PaperDollInner' .. suffix], record, sidebarArt)
		end
		if region and (model[suffix] == region or not region.GetParent or region:GetParent() == model) then
			HideModelRegion(region, record, suffix:sub(1, 10) == 'Background' and sidebarArt)
		end
	end
end

function Layout:ExpandEquipmentHeight(which, record)
	local frame = _G[which .. 'Frame']
	local paper = _G[which == 'Character' and 'PaperDollFrame' or 'InspectPaperDollFrame']
	local amount = self.EquipmentHeight + self.FooterPadding
	local paperHeight = paper:GetHeight()
	record(frame, 'height', frame:GetHeight() + amount)
	-- Legacy Character uses a fixed-size paper doll; Inspect and modern pages
	-- normally follow their parent. Only resize a paper doll that did not grow.
	if math.abs(paper:GetHeight() - paperHeight - amount) > 0.01 then
		record(paper, 'height', paperHeight + amount)
	end
	local weapon = _G[which .. 'MainHandSlot']
	local points = Points(weapon)
	for _, point in ipairs(points) do
		local relative = point[3] or ''
		local follows = relative:find('BOTTOM', 1, true) and amount or (not relative:find('TOP', 1, true) and amount / 2 or 0)
		point[5] = point[5] - self.EquipmentHeight + follows
	end
	if not SamePoints(Points(weapon), points) then
		record(weapon, 'points', points)
	end
	-- Old portrait headers use a CENTER anchor with a fixed vertical offset.
	-- Compensate that anchor so the caption stays at the top when height grows.
	for _, name in ipairs({ which .. 'NameFrame', which .. 'NameText' }) do
		local header = _G[name]
		if header and type(header.GetNumPoints) == 'function' then
			local anchors = Points(header)
			for _, point in ipairs(anchors) do
				if point[2] == frame or point[2] == paper then
					local relative = point[3] or ''
					point[5] = point[5] + (relative:find('BOTTOM', 1, true) and amount or (not relative:find('TOP', 1, true) and amount / 2 or 0))
				end
			end
			if not SamePoints(Points(header), anchors) then
				record(header, 'points', anchors)
			end
		end
	end
end

local function StyleChanged()
	if lease.skinned and (lease.adapter == 'era' or lease.adapter == 'dropdown') and lease.ammoSlot ~= SNL.ArmorySlotLayout:AmmoSlot(_G.CharacterRangedSlot) then
		return true
	end
	local backdrop = E.db.snl.armory.character.modelStyle
	if lease.hideStatsPanel ~= backdrop.hideStatsPanel or lease.statsPanelHeight ~= backdrop.statsPanelHeight then return true end
	-- ElvUI can finish skinning the pane after the paper doll first opens.
	if lease.hideStatsPanel or lease.statsPanelHeight == 'FULL' then
		local panel, category = Layout:GetStatsPanels()
		if panel ~= lease.statsBackdrop or category ~= lease.statsCategory then return true end
	end
	local config = Config()
	if lease.averageEnabled ~= (config.averageItemLevel and config.averageItemLevel.enable) then return true end
	if lease.adapter == 'era' and lease.averageDisplay ~= config.averageItemLevel.display then return true end
	if lease.adapter == 'era' and lease.categorySpacing ~= config.categorySpacing then return true end
	if SNL.ArmoryStatsStyle and config.averageItemLevel and lease.averageHeight ~= SNL.ArmoryStatsStyle:Height(config.averageItemLevel) then return true end
	for _, section in ipairs(statSections) do
		local settings = config[section] or {}
		for _, field in ipairs(statFontFields) do
			if lease.statFonts[section][field] ~= settings[field] then return true end
		end
		for _, field in ipairs(colorFields) do
			if lease.statColors[section][field] ~= (settings.color or {})[field] then return true end
		end
	end
	local resistances = config.resistances or {}
	for _, field in ipairs(resistanceFields) do
		if lease.resistances[field] ~= resistances[field] then
			return true
		end
	end
	if Identity:Changed(lease, E.db.snl.armory.character.identity) then return true end
	return lease.skinned ~= Skinned()
		or lease.styleEnabled ~= Styling()
		or lease.font ~= config.font
		or lease.fontSize ~= config.fontSize
		or lease.fontStyle ~= config.fontStyle
end

local function Release()
	if not lease then
		return
	end
	local old = lease
	lease = nil
	Identity:Release(old)
	for _, texture in ipairs(old.artwork or {}) do
		texture:Hide()
	end
	if old.panelAlphas then
		for part, alpha in pairs(old.panelAlphas) do
			if part:GetAlpha() == 0 then part:SetAlpha(alpha) end
		end
	end
	State.Restore(old.records)
	reflowPending = true
end

-- Retail and Mists reset the details anchor on level and sidebar changes.
-- Keep the latest native position for release, even when displaying it elsewhere.
local function OnSetLevel()
	local anchor = lease and lease.detailsAnchor
	if not anchor or anchor.object ~= _G.CharacterLevelText then return end
	if InCombatLockdown() and (E.Mists or lease.frame:IsProtected()) then
		lease.levelPending, pending = true, true
		return
	end
	lease.levelPending = nil
	local current = Points(anchor.object)
	for _, point in ipairs(current) do
		if point[1] == (E.Mists and 'TOP' or 'CENTER') and point[2] == _G.PaperDollFrame and point[3] == 'TOP' then
			anchor.before = { point }
			if anchor.offsetX then
				anchor.value = { { point[1], point[2], 'TOP', point[4] + anchor.offsetX, point[5] + anchor.offsetY } }
			end
			if not SamePoints(current, anchor.value) then State.Write(anchor.object, 'points', anchor.value) end
			return
		end
	end
end

function Layout:GetLegacyArtwork(paper)
	return LegacyArt(paper)
end

function Layout:GetLegacyArtworkRegions(paper)
	artwork[paper] = artwork[paper] or {}
	return artwork[paper]
end

-- The legacy frame includes transparent margins and space below the tabs.
-- Only the active paper doll knows where its painted interior ends.
function Layout:GetLegacyPanel(frame)
	if frame and frame == _G.CharacterFrame and lease and lease.frame == frame and lease.artwork and lease.artwork == artwork[_G.PaperDollFrame] then
		return _G.PaperDollFrame, lease.artwork.panel
	elseif frame and frame == _G.InspectFrame then
		local inspect = SNL.ArmoryInspectLayout
		local paper = _G.InspectPaperDollFrame
		if artwork[paper] and inspect and inspect.HasLegacyArtwork and inspect:HasLegacyArtwork(paper) then
			return paper, artwork[paper].panel
		end
	end
end

function Layout:ApplyLegacyArtwork(paper, extra, gear, record, height)
	height = height or 0
	local art = LegacyArt(paper)
	if not art then
		error('Armory layout requires the native paper-doll artwork')
	end
	local fill = artwork[paper] or {}
	artwork[paper] = fill
	for _, texture in ipairs(art) do
		record(texture, 'shown', false)
	end
	-- Native panels contain painted equipment borders, not just frame trim.
	-- Separate their UV rectangles so trim follows the outer expansion while
	-- equipment decorations follow the 60-unit gear / 30-unit weapon shifts.
	-- Keep only the outer footer edge, dropping the stacked inner rails.
	local footerInset = 5
	-- Measured against CharacterTab textures: bottom trim y=430..440 and
	-- weapon trim x=112..250, y=378..428. Source: suffix, source width,
	-- left/right/top/bottom pixels, destination x/y,
	-- optional stretched width/height. Full source tiles are 256 pixels tall.
	local slices = {
		{ 'L1', 256, 0, 256, 0, 74, 0, 0 },
		{ 'R1', 128, 0, 128, 0, 74, 256 + extra, 0 },
		{ 'L1', 256, 0, 18, 74, 256, 0, -74 },
		{ 'BottomLeft', 256, 0, 18, 0, 146, 0, -256 },
		{ 'BottomLeft', 256, 0, 22, 146, 174, 0, -402 },
		{ 'R1', 128, 88, 96, 74, 256, 344 + extra, -74 },
		{ 'BottomRight', 128, 88, 96, 0, 174, 344 + extra, -256 },
		{ 'BottomLeft', 256, 0, 256, 174 + footerInset, 184, 0, -430 - height - footerInset },
		{ 'BottomLeft', 256, 64, 112, 174 + footerInset, 184, 256, -430 - height - footerInset, extra },
		{ 'BottomRight', 128, 0, 96, 174 + footerInset, 184, 256 + extra, -430 - height - footerInset },
		-- Mirror the same two-pixel slot surround on both columns. The native
		-- left panel's wider painted rail makes edge strips and fades asymmetric.
		{ 'R1', 128, 88, 48, 74, 256, 19, -74, 40 },
		{ 'BottomRight', 128, 88, 48, 0, 146, 19, -256, 40 },
		{ 'R1', 128, 48, 88, 74, 256, 304 + gear, -74 },
		{ 'BottomRight', 128, 48, 88, 0, 146, 304 + gear, -256 },
		{ 'BottomLeft', 256, 112, 250, 122, 172, 112 + gear / 2, -378 - math.max(0, height - self.FooterPadding) },
	}
	if height > 0 then
		-- Extend only plain outside trim. Painted side slots stay at their
		-- original height while the weapon trim and footer move together.
		slices[#slices + 1] = { 'BottomLeft', 256, 0, 22, 152, 170, 0, -430, 22, height + footerInset }
		slices[#slices + 1] = { 'BottomRight', 128, 88, 96, 140, 172, 344 + extra, -430, 8, height + footerInset }
	end
	-- Mirrored neighbors share the exact same sampled edge. Four full-size
	-- patches also join the original L1/R1 seam at both ends without smearing.
	local span = extra / 4
	for index = 0, 3 do
		local left, right = 256 - span, 256
		if index % 2 == 0 then
			left, right = right, left
		end
		slices[#slices + 1] = { 'L1', 256, left, right, 0, 74, 256 + index * span, 0, span }
	end
	-- Keep stone under the optional image (-7), shade (-6) and border (-5)
	-- on this same paper doll. Only releasing the layout removes the tiles.
	fill[1] = fill[1] or paper:CreateTexture(nil, 'BACKGROUND', nil, -8)
	for index, spec in ipairs(slices) do
		local suffix, sourceWidth, left, right, top, bottom, x, y, width, height = unpack(spec)
		local texture = fill[index + 1]
		if not texture then
			texture = paper:CreateTexture(nil, 'BORDER', nil, -1)
			fill[index + 1] = texture
		end
		texture:SetTexture('Interface\\PaperDollInfoFrame\\UI-Character-CharacterTab-' .. suffix)
		texture:SetTexCoord(left / sourceWidth, right / sourceWidth, top / 256, bottom / 256)
		texture:ClearAllPoints()
		texture:SetPoint('TOPLEFT', paper, 'TOPLEFT', x, y)
		texture:SetWidth(width or right - left)
		texture:SetHeight(height or bottom - top)
		texture:Show()
	end
	-- L1's plain interior has no painted slots or trim. Tile it at native pixel
	-- scale instead of using a flat fill or stretching stone across the frame.
	-- Alternating UV direction makes adjacent tiles share their sampled edge.
	local width, bodyHeight, tileIndex = 326 + extra, 356 + height + footerInset, 0
	local panel = { left = 18, top = 74, width = width, height = bodyHeight }
	for y = 0, bodyHeight - 1, 176 do
		for x = 0, width - 1, 188 do
			tileIndex = tileIndex + 1
			local index = tileIndex == 1 and 1 or #slices + tileIndex
			local texture = fill[index] or paper:CreateTexture(nil, 'BACKGROUND', nil, -8)
			fill[index] = texture
			local w, h = math.min(188, width - x), math.min(176, bodyHeight - y)
			local sx, sy = x / 188 % 2 == 0 and 68 or 256, y / 176 % 2 == 0 and 80 or 256
			local ex, ey = sx + (sx == 68 and w or -w), sy + (sy == 80 and h or -h)
			texture:SetTexture('Interface\\PaperDollInfoFrame\\UI-Character-CharacterTab-L1')
			texture:SetVertexColor(1, 1, 1, 1)
			texture:SetTexCoord(sx / 256, ex / 256, sy / 256, ey / 256)
			texture:ClearAllPoints()
			texture:SetPoint('TOPLEFT', paper, 'TOPLEFT', panel.left + x, -panel.top - y)
			texture:SetWidth(w)
			texture:SetHeight(h)
			texture:Show()
		end
	end
	for index = #slices + tileIndex + 1, #fill do
		fill[index]:Hide()
	end
	fill.panel = panel
	return fill
end

local function ExpandNative(adapter)
	if adapter ~= 'insets' and adapter ~= 'hosts' then
		return
	end
	local frame = _G.CharacterFrame
	if not nativeView then
		nativeView = { frame = frame, expanded = frame.Expanded, collapsed = adapter == 'hosts' and frame:IsRightPaneCollapsed() or false }
	end
	if adapter == 'hosts' and frame:IsRightPaneCollapsed() then
		frame:SetRightPaneCollapsed(false)
	end
	if frame.Expanded == false then
		frame:Expand()
	end
end

local function RestoreNative()
	local state = nativeView
	nativeView = nil
	if not state or yielded then
		return
	end
	local frame = state.frame
	if state.collapsed and frame:IsRightPaneCollapsed() == false then
		frame:SetRightPaneCollapsed(true)
	end
	if state.expanded == false and frame.Expanded == true then
		frame:Collapse()
	end
end

local function Apply(adapter)
	local frame = _G.CharacterFrame
	local width = frame:GetWidth()
	local panelWidth = State.PanelWidth(frame) or width
	-- Forever updates this attribute after RefreshDisplay returns. Its old
	-- value may describe another tab, not the equipment frame being resized.
	if adapter == 'hosts' then panelWidth = width + Layout.PaneHostPanelPadding end
	local config = Config()
	lease = {
		hideStatsPanel = E.db.snl.armory.character.modelStyle.hideStatsPanel,
		statsPanelHeight = E.db.snl.armory.character.modelStyle.statsPanelHeight,
		frame = frame,
		adapter = adapter,
		records = {},
		sidebarArt = E.Retail and {},
		font = config.font,
		fontSize = config.fontSize,
		fontStyle = config.fontStyle,
		resistances = {},
		statFonts = { labels = {}, values = {} },
		statColors = { labels = {}, values = {} },
		averageEnabled = config.averageItemLevel and config.averageItemLevel.enable,
		averageDisplay = adapter == 'era' and config.averageItemLevel.display,
		categorySpacing = config.categorySpacing,
		averageHeight = SNL.ArmoryStatsStyle and config.averageItemLevel and SNL.ArmoryStatsStyle:Height(config.averageItemLevel),
		styleEnabled = Styling(),
		skinned = Skinned(),
	}
	for _, section in ipairs(statSections) do
		local settings = config[section] or {}
		for _, field in ipairs(statFontFields) do lease.statFonts[section][field] = settings[field] end
		for _, field in ipairs(colorFields) do lease.statColors[section][field] = (settings.color or {})[field] end
	end
	local resistances = config.resistances or {}
	for _, field in ipairs(resistanceFields) do
		lease.resistances[field] = resistances[field]
	end
	local Set = State.Writer(lease.records, 'Character')
	local extra = (adapter == 'dropdown' or adapter == 'era') and extraWidth or gearWidth
	if adapter == 'hosts' then extra = Layout.PaneHostExtraWidth end
	Set(frame, 'width', width + extra)
	-- Blizzard reads this override, not the resized frame, when spacing panels.
	Set(frame, 'panelWidth', panelWidth + extra)
	Layout:ExpandEquipmentHeight('Character', Set)
	if adapter == 'hosts' then
		Layout:ApplyPaneHost(Set)
	elseif adapter == 'insets' then
		Layout:ApplyInset(gearWidth, Set)
	else
		Layout:ApplyLegacy(adapter, width, Set, lease)
	end
	Layout:HideModelArtwork('Character', Set, lease.sidebarArt)
	local backdrop, category = Layout:GetStatsPanels()
	lease.statsBackdrop, lease.statsCategory = backdrop, category
	if lease.hideStatsPanel and (backdrop or category) then
		lease.panelAlphas = {}
		if backdrop then HidePanelPart(backdrop) end
		if category then Layout:HideCategoryBackdrops(category, HidePanelPart) end
	elseif backdrop and lease.statsPanelHeight == 'FULL' then
		local host = frame.RightPaneHost or frame.InsetRight
		local points = Points(backdrop)
		for _, point in ipairs(points) do
			if point[1] == 'TOPLEFT' then point[5] = frame:GetTop() - host:GetTop()
			elseif point[1] == 'BOTTOMRIGHT' then point[5] = frame:GetBottom() - host:GetBottom() end
		end
		Set(backdrop, 'points', points)
	end
	Identity:Apply(Layout, lease, E.db.snl.armory.character.identity, Set)
	local collapse = adapter == 'hosts' and frame.RightPaneToggleButton or adapter == 'insets' and _G.CharacterFrameExpandButton
	if collapse and type(collapse.IsShown) == 'function' and type(collapse.Show) == 'function' and type(collapse.Hide) == 'function' then
		lease.collapseButton = Set(collapse, 'shown', false)
	end
	reflowPending = true
end

local cameraState
local cameraWriting
local cameraHooks = setmetatable({}, { __mode = 'k' })
local sceneHooks = setmetatable({}, { __mode = 'k' })

local function CameraLimit(camera, limit)
	local distance = camera:GetZoomDistance()
	cameraWriting = true
	camera:SetMaxZoomDistance(limit)
	camera:SetZoomDistance(math.min(distance, limit))
	cameraWriting = nil
end

function Layout:SyncModelCamera()
	local scene = _G.CharacterModelScene
	if scene and InCombatLockdown() and scene:IsProtected() then return end
	local camera = lease and scene and scene.GetActiveCamera and scene:GetActiveCamera()
	if cameraState and cameraState.camera ~= camera then
		local old = cameraState
		if old.camera:GetMaxZoomDistance() == old.applied then CameraLimit(old.camera, old.before) end
		cameraState = nil
	end
	if not camera or not camera.GetMaxZoomDistance or not camera.SetMaxZoomDistance
		or not camera.GetZoomDistance or not camera.SetZoomDistance then return end
	local limit = camera:GetMaxZoomDistance()
	if type(limit) ~= 'number' or limit <= 0 then return end
	if not cameraHooks[camera] then
		cameraHooks[camera] = true
		hooksecurefunc(camera, 'SetMaxZoomDistance', function()
			if not cameraWriting then
				-- Blizzard can reset limits when rebuilding a model scene.
				cameraState = nil
				Layout:SyncModelCamera()
			end
		end)
	end
	if scene.SetActiveCamera and not sceneHooks[scene] then
		sceneHooks[scene] = true
		hooksecurefunc(scene, 'SetActiveCamera', function() Layout:SyncModelCamera() end)
	end
	if not cameraState then
		cameraState = { camera = camera, before = limit, applied = limit * 2 }
		CameraLimit(camera, cameraState.applied)
	end
end

function Layout:HasPending() return pending == true or reflowPending == true end
function Layout:HasConflict() return yielded == true end

local function OnFrameShow(frame)
	-- Mists shows the expand button after Expand/Collapse has already sized
	-- the frame. Keep that native visibility for when Armory is disabled.
	local button = E.Mists and frame == _G.PaperDollFrame and lease and lease.collapseButton
	if button and button.object:IsShown() and not InCombatLockdown() then
		button.before = true
		button.object:Hide()
	end
	Layout:Update()
end

function Layout:Observe(frame)
	if observed[frame] then
		return
	end
	observed[frame] = true
	frame:HookScript('OnShow', OnFrameShow)
	frame:HookScript('OnHide', function() self:Update() end)
	if E.Retail and frame == _G.PaperDollFrame then
		hooksecurefunc('PaperDollFrame_ShowSidebar', OnShowSidebar)
	end
	if (E.Retail or E.Mists) and frame == _G.PaperDollFrame then
		hooksecurefunc('PaperDollFrame_SetLevel', OnSetLevel)
	end
	if frame == _G.CharacterFrame and type(frame.RefreshDisplay) == 'function' and not refreshObserved[frame] then
		refreshObserved[frame] = true
		for _, method in ipairs({ 'RefreshDisplay', 'UpdateSize' }) do
			if type(frame[method]) == 'function' then
				_G.hooksecurefunc(frame, method, function()
					if updating or frame ~= _G.CharacterFrame then return end
					-- Native sizing also runs outside the tab/display refresh.
					-- Rebase on its new geometry rather than treating it as a conflict.
					if lease and lease.frame == frame then lease.refreshPending = true end
					self:Update()
				end)
			end
		end
	end
end

function Layout:Update()
	if updating then
		return
	end
	local enabled = SNL:GetArmoryElementStatus('Character', 'layout')
	if not enabled then
		yielded = nil
		self.conflictReason = nil
	end
	local caps = enabled and self:GetCapabilities() or {}
	local supported = caps.supported
	if supported then
		self:Observe(_G.CharacterFrame)
		self:Observe(_G.PaperDollFrame)
	end
	local desired = supported and not yielded and _G.CharacterFrame:IsShown() and _G.PaperDollFrame:IsShown()
	if desired and (caps.adapter == 'insets' or caps.adapter == 'hosts') then
		desired = not _G.CharacterStatsPanePetScrollBox or _G.PaperDollFrame.currentSideBar ~= _G.CharacterStatsPanePetScrollBox
	end
	local combat = InCombatLockdown()
	if combat then
		-- Let Blizzard finish expanding the paper doll before sizing it.
		local frame = lease and lease.frame or nativeView and nativeView.frame or _G.CharacterFrame
		local collapsed = desired and (frame.Expanded == false or (caps.adapter == 'hosts' and frame:IsRightPaneCollapsed()))
		if not (E.Retail or E.Forever) or not frame or frame:IsProtected() or collapsed then
			pending = lease ~= nil or nativeView ~= nil or desired == true
			return
		end
	end
	pending = nil
	updating = true
	if lease and lease.levelPending then OnSetLevel() end
	if lease and lease.refreshPending then
		Release()
	end
	if lease then
		if lease.frame ~= _G.CharacterFrame then
			desired = false
		end
		local conflict = State.Conflict(lease.records)
		if conflict then
			self.conflictReason = {
				object = conflict.object.GetDebugName and conflict.object:GetDebugName() or tostring(conflict.object),
				property = conflict.property,
				expected = conflict.value,
				actual = State.Read(conflict.object, conflict.property),
			}
			yielded, desired = true, false
		end
		if not desired or StyleChanged() then
			Release()
		end
	end
	if not lease and desired then
		local ok, failure = pcall(function()
			ExpandNative(caps.adapter)
			Apply(caps.adapter)
		end)
		if not ok then
			self.conflictReason = failure
			yielded = true
			Release()
			-- Keep safe restoration, but report the cause instead of silently
			-- reverting to a small native window with only a conflict warning.
			geterrorhandler()(failure)
		end
	end
	if not desired or yielded then
		if combat and nativeView and (nativeView.collapsed or nativeView.expanded == false) then
			pending = true
		else
			RestoreNative()
		end
	end
	-- Repositioning other UI panels is separate from sizing Character itself.
	if reflowPending and not combat then
		reflowPending = nil
		_G.UpdateUIPanelPositions()
	end
	self:SyncModelCamera()
	updating = nil
end
