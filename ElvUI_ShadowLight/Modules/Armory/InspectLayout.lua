local SNL, _, E = unpack(ElvUI_ShadowLight)
local Layout = {}
SNL.ArmoryInspectLayout = Layout
local lease, pending, yielded, updating, reflowPending
local observed = setmetatable({}, { __mode = 'k' })
local footers = setmetatable({}, { __mode = 'k' })
local State, Identity = SNL.ArmoryLayoutState, SNL.ArmoryIdentity
local Points = State.Points
Layout.GetIdentityCapabilities = Identity.GetIdentityCapabilities
local extra = 180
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
		and type(object.IsShown) == 'function'
		and (not object.IsForbidden or not object:IsForbidden())
end
local function Skinned()
	local skins = E.private.skins.blizzard
	return skins.enable and skins.inspect or false
end
function Layout:GetCapabilities()
	local frame, paper, model = _G.InspectFrame, _G.InspectPaperDollFrame, _G.InspectModelFrame
	-- BC PTR can use the inset-based Inspect template too. Client flavor does
	-- not identify the live frame shape; inspect the actual inset instead.
	local inset = frame and (frame.Inset or _G.InspectFrameInset)
	local modern = Geometry(inset)
	local art = SNL.ArmoryCharacterLayout
	local supported = Geometry(frame)
		and Geometry(paper)
		and Geometry(model)
		and Geometry(_G.InspectHandsSlot)
		and Geometry(_G.InspectMainHandSlot)
		and type(frame.HookScript) == 'function'
		and type(paper.HookScript) == 'function'
		and type(frame.GetAttribute) == 'function'
		and (_G.UIPanelWindows and _G.UIPanelWindows.InspectFrame or frame:GetAttribute('UIPanelLayout-defined'))
		and type(_G.SetUIPanelAttribute) == 'function'
		and type(_G.UpdateUIPanelPositions) == 'function'
		and (Skinned() or modern or art and art.GetLegacyArtwork and art:GetLegacyArtwork(paper))
	return { supported = not not supported, modern = not not modern }
end
local function ThinFooter(frame, inset, Set)
	-- Classic ButtonFrameTemplate adds a separate button-bar border and corner
	-- caps. Moving the inset does not hide them; mirror the native HideButtonBar
	-- helper through our reversible lease instead of leaving that layer visible.
	local bar = _G.InspectFrameButtonBottomBorder
	local classic = Geometry(bar) and bar.GetParent and bar:GetParent() == frame
	if classic then
		for _, suffix in ipairs({ 'ButtonBottomBorder', 'BtnCornerLeft', 'BtnCornerRight' }) do
			local piece = _G['InspectFrame' .. suffix]
			if Geometry(piece) and piece.GetParent and piece:GetParent() == frame then
				Set(piece, 'shown', false)
			end
		end
	end
	-- Some Classic templates have only the inner bottom edge. Clean it up even
	-- when no outer BottomEdge exists to replace (confirmed on BC PTR 2.5.6).
	local inner = inset.NineSlice and inset.NineSlice.BottomEdge
	local nativeInner = inner and inner.GetAtlas and inner:GetAtlas() == '_UI-Frame-InnerBotTile'
	local classicInner = classic and inner and inner.GetParent and inner:GetParent() == inset.NineSlice
	if Geometry(inner) and (nativeInner or classicInner) then
		Set(inner, 'shown', false)
	end
	local nine = frame.NineSlice
	local edge = nine and nine.BottomEdge
	local metal = edge and edge.GetAtlas and edge:GetAtlas() == '_UI-Frame-Metal-EdgeBottom'
	local classicEdge = classic and edge and edge.GetParent and edge:GetParent() == nine
	-- Classic can supply file-based pieces rather than Mainline's atlas names.
	if not Geometry(edge) or not (metal or classicEdge) or type(nine.CreateTexture) ~= 'function' then
		return
	end
	local texture = footers[frame]
	if not texture then
		texture = nine:CreateTexture(nil, 'OVERLAY', nil, 7)
		footers[frame] = texture
	end
	texture:SetTexture('Interface\\PaperDollInfoFrame\\UI-Character-CharacterTab-BottomLeft')
	texture:SetTexCoord(64 / 256, 112 / 256, 179 / 256, 184 / 256)
	texture:ClearAllPoints()
	for _, point in ipairs(Points(edge)) do
		texture:SetPoint(unpack(point))
	end
	texture:SetWidth(edge:GetWidth())
	texture:Height(5)
	texture:Show()
	lease.artwork = { texture }
	Set(edge, 'shown', false)
end
local function Release()
	if not lease then
		return
	end
	local old = lease
	lease = nil
	for _, texture in ipairs(old.artwork or {}) do
		texture:Hide()
	end
	Identity:Release(old)
	State.Restore(old.records)
	reflowPending = true
end
local function Apply(caps)
	local frame, paper, model = _G.InspectFrame, _G.InspectPaperDollFrame, _G.InspectModelFrame
	lease = { frame = frame, paper = paper, model = model, skinned = Skinned(), records = {} }
	local Set = State.Writer(lease.records, 'Inspect')
	local width = frame:GetWidth()
	local panelWidth = State.PanelWidth(frame) or width
	Set(frame, 'width', width + extra)
	Set(frame, 'panelWidth', panelWidth + extra)
	SNL.ArmoryCharacterLayout:ExpandEquipmentHeight('Inspect', Set)
	local hands = _G.InspectHandsSlot
	local followsRight = false
	for _, point in ipairs(Points(hands)) do
		if point[3] and point[3]:find('RIGHT', 1, true) then
			followsRight = true
		end
	end
	if not followsRight then
		SNL.ArmoryCharacterLayout:Shift(hands, extra, Set)
	end
	local _, _, relative = _G.InspectMainHandSlot:GetPoint(1)
	if relative and relative:find('LEFT', 1, true) then
		SNL.ArmoryCharacterLayout:Shift(_G.InspectMainHandSlot, extra / 2, Set)
	elseif relative and relative:find('RIGHT', 1, true) then
		SNL.ArmoryCharacterLayout:Shift(_G.InspectMainHandSlot, -extra / 2, Set)
	end
	-- Keep native camera framing while centering in the wider equipment area.
	SNL.ArmoryCharacterLayout:Shift(model, extra / 2, Set)
	Set(model, 'height', model:GetHeight() + SNL.ArmoryCharacterLayout.EquipmentHeight + SNL.ArmoryCharacterLayout.FooterPadding)
	SNL.ArmoryCharacterLayout:HideModelArtwork('Inspect', Set)
	if caps.modern and not Skinned() then
		local inset = frame.Inset or _G.InspectFrameInset
		local points = Points(inset)
		for _, point in ipairs(points) do
			if point[2] == frame and point[3] and point[3]:find('BOTTOM', 1, true) then
				point[5] = 4
			end
		end
		-- Extend the inset over the thick stone footer, preserving outside trim.
		-- Compensate weapons if their anchor follows the inset rather than root.
		local weapons = _G.InspectMainHandSlot
		local before = weapons.GetTop and weapons:GetTop()
		Set(inset, 'points', points)
		local after = weapons.GetTop and weapons:GetTop()
		if type(before) == 'number' and type(after) == 'number' and math.abs(before - after) > 0.01 then
			local anchors = Points(weapons)
			for _, point in ipairs(anchors) do
				point[5] = point[5] + before - after
			end
			Set(weapons, 'points', anchors)
		end
		ThinFooter(frame, inset, Set)
	end
	if not Skinned() and not caps.modern then
		local art = SNL.ArmoryCharacterLayout
		lease.artwork = art:GetLegacyArtworkRegions(paper)
		lease.legacyArt = true
		art:ApplyLegacyArtwork(paper, extra, extra, Set, art.EquipmentHeight + art.FooterPadding)
	end
	Identity:Apply(Layout, lease, E.db.snl.armory.inspect.identity, Set)
	reflowPending = true
end
function Layout:Update()
	if updating then
		return
	end
	local enabled = SNL:GetArmoryElementStatus('Inspect', 'layout')
	if not enabled then
		yielded = nil
	end
	local caps = enabled and self:GetCapabilities() or {}
	if caps.supported then
		for _, frame in ipairs({ _G.InspectFrame, _G.InspectPaperDollFrame }) do
			if not observed[frame] then
				observed[frame] = true
				frame:HookScript('OnShow', function()
					Layout:Update()
				end)
				frame:HookScript('OnHide', function()
					Layout:Update()
				end)
			end
		end
	end
	local desired = caps.supported and not yielded and _G.InspectFrame:IsShown() and _G.InspectPaperDollFrame:IsShown()
	local combat = InCombatLockdown()
	local frame = lease and lease.frame or _G.InspectFrame
	if combat and (lease or desired) and (not (E.Retail or E.Forever) or frame:IsProtected()) then
		pending = true
		return
	end
	pending = nil
	updating = true
	if lease then
		if lease.frame ~= _G.InspectFrame or lease.paper ~= _G.InspectPaperDollFrame or lease.model ~= _G.InspectModelFrame then
			desired = false
		end
		if desired and State.Conflict(lease.records) then
			yielded, desired = true, false
		end
		if not desired or lease.skinned ~= Skinned() or Identity:Changed(lease, E.db.snl.armory.inspect.identity) then
			Release()
		end
	end
	if desired and not lease then
		local ok, failure = pcall(Apply, caps)
		if not ok then
			yielded = true
			Release()
			geterrorhandler()(failure)
		end
	end
	-- Only the global panel manager needs to wait for lockdown to end.
	if reflowPending and not combat then
		reflowPending = nil
		_G.UpdateUIPanelPositions()
	end
	updating = nil
end
function Layout:HasPending()
	return pending == true or reflowPending == true
end
function Layout:HasLegacyArtwork(paper)
	return lease ~= nil and lease.paper == paper and lease.legacyArt == true
end
function Layout:HasConflict()
	return yielded == true
end
