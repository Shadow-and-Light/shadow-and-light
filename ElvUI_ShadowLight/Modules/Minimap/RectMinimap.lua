local SNL, _, E = unpack(ElvUI_ShadowLight)
local R = SNL.RectangleMinimap
local texture = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\Minimap\RectangleMask]]
local crop = 42 / 256 -- verified opaque mask rows 42 through 213
local installed, applying, active, yielded = false, false, false, false
local lastMask, writes, border, hybrid = nil, 0, nil, nil
local hitRects = {}
local backdropLease = nil
local status, pending, restoreFailed = 'disabled', false, false
local reconciling, refreshAgain = false, false
local maskCache = setmetatable({}, { __mode = 'k' })

local function Finite(value)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value > -math.huge and value < math.huge
end

local function Requested()
	return E.private.general.minimap.enable and E.db.snl.minimap.rectangle == true
end

local function Capable()
	local m, map = E.Minimap, _G.Minimap
	return m
		and m.Initialized
		and m.db
		and type(m.SetMinimapMask) == 'function'
		and type(m.UpdateSettings) == 'function'
		and map
		and type(map.SetMaskTexture) == 'function'
		and type(map.GetHeight) == 'function'
		and type(map.GetHitRectInsets) == 'function'
		and type(map.SetHitRectInsets) == 'function'
end

local function Values(object)
	local values = { object:GetHitRectInsets() }
	for i = 1, 4 do
		if not Finite(values[i]) then
			return
		end
	end
	return values
end

local function Equal(a, b)
	if not a or not b then
		return false
	end
	for i = 1, 4 do
		if a[i] ~= b[i] then
			return false
		end
	end
	return true
end

local function HitRect(object, inset)
	if not object or type(object.GetHitRectInsets) ~= 'function' or type(object.SetHitRectInsets) ~= 'function' then
		return true
	end
	local current = Values(object)
	if not current then
		return false
	end
	local entry = hitRects[object]
	if entry and not Equal(current, entry.last) then
		return false
	end
	if not entry then
		entry = { before = current }
		hitRects[object] = entry
	end
	entry.last = { 0, 0, inset, inset }
	object:SetHitRectInsets(unpack(entry.last))
	return true
end

local function CoreMask()
	if not E.Minimap or not E.Minimap.db or type(E.Minimap.SetMinimapMask) ~= 'function' then
		return false
	end
	local before = writes
	applying = true
	local ok = pcall(E.Minimap.SetMinimapMask, E.Minimap, not E.Minimap.db.circle)
	applying = false
	return ok and writes == before + 1 and lastMask ~= nil
end

local function RestoreHybrid()
	if not hybrid then
		return true
	end
	local record = hybrid
	local mask, use = record.canvas:GetMaskTexture(), record.canvas:GetUseMaskTexture()
	if record.backgroundAdded and record.background.RemoveMaskTexture then
		record.background:RemoveMaskTexture(record.mask)
		record.backgroundAdded = nil
	end
	if E:IsSecretValue(mask) or E:IsSecretValue(use) then
		return false
	end
	if mask == record.mask then
		-- Native SetUseMaskTexture requires a non-nil mask: restore the flag first.
		if use == true then
			record.canvas:SetUseMaskTexture(record.beforeUse)
		end
		record.canvas:SetMaskTexture(record.beforeMask)
	end
	hybrid = nil
	return true
end

local function Release()
	if border then
		border:Hide()
	end
	if not active and not hybrid and not backdropLease and not next(hitRects) then
		return true
	end
	if InCombatLockdown() then
		return false, 'combat'
	end
	local wasActive = active
	active = false
	-- Minimap has no mask getter. Only reset while the last observed setter is ours,
	-- through ElvUI's verified current-settings mask owner, never a guessed asset.
	if wasActive and lastMask == texture then
		if not CoreMask() and lastMask == texture then
			active = true
		end -- retain mask lease for a later retry
	end
	local hybridReleased = RestoreHybrid()
	for object, entry in pairs(hitRects) do
		if Equal(Values(object), entry.last) then
			object:SetHitRectInsets(unpack(entry.before))
		end
		hitRects[object] = nil
	end
	if backdropLease then
		local record = backdropLease
		if record.object:IsShown() == false then
			local before = record.before
			if E.Minimap and E.Minimap.db and E.Minimap.db.circle then
				before = false
			end
			record.object:SetShown(before)
		end
		backdropLease = nil
	end
	if active or not hybridReleased then
		return false, 'unavailable'
	end
	return true
end

local function Hybrid()
	local frame = _G.HybridMinimap
	if not frame then
		return true
	end
	local canvas = frame.MapCanvas
	if
		not canvas
		or type(frame.CreateMaskTexture) ~= 'function'
		or type(canvas.GetMaskTexture) ~= 'function'
		or type(canvas.GetUseMaskTexture) ~= 'function'
		or type(canvas.SetMaskTexture) ~= 'function'
		or type(canvas.SetUseMaskTexture) ~= 'function'
	then
		return false
	end
	if hybrid and hybrid.canvas ~= canvas and not RestoreHybrid() then
		return false
	end
	if hybrid then
		local mask, use = canvas:GetMaskTexture(), canvas:GetUseMaskTexture()
		return not E:IsSecretValue(mask) and not E:IsSecretValue(use) and mask == hybrid.mask and use == true
	end
	local beforeMask, beforeUse = canvas:GetMaskTexture(), canvas:GetUseMaskTexture()
	if E:IsSecretValue(beforeMask) or E:IsSecretValue(beforeUse) then
		return false
	end
	local mask = maskCache[frame]
	if not mask then
		mask = frame:CreateMaskTexture()
		maskCache[frame] = mask
	end
	mask:SetTexture(texture)
	mask:SetAllPoints(frame)
	hybrid = { canvas = canvas, mask = mask, beforeMask = beforeMask, beforeUse = beforeUse, background = frame.Background }
	canvas:SetMaskTexture(mask)
	canvas:SetUseMaskTexture(true)
	if frame.Background and type(frame.Background.AddMaskTexture) == 'function' then
		frame.Background:AddMaskTexture(mask)
		hybrid.backgroundAdded = true
	end
	return true
end

local function Border(inset)
	if not border then
		border = CreateFrame('Frame', nil, _G.Minimap)
		border:Hide()
		border:EnableMouse(false)
		if type(_G.Minimap.GetFrameLevel) == 'function' then
			border:SetFrameLevel(_G.Minimap:GetFrameLevel() + 111)
		end
		for _, edge in ipairs({ 'TOP', 'BOTTOM', 'LEFT', 'RIGHT' }) do
			local line = border:CreateTexture(nil, 'OVERLAY')
			line:SetColorTexture(0.15, 0.15, 0.15, 1)
			if edge == 'TOP' or edge == 'BOTTOM' then
				line:Height(1)
				line:Point(edge .. 'LEFT', border, edge .. 'LEFT')
				line:Point(edge .. 'RIGHT', border, edge .. 'RIGHT')
			else
				line:Width(1)
				line:Point('TOP' .. edge, border, 'TOP' .. edge)
				line:Point('BOTTOM' .. edge, border, 'BOTTOM' .. edge)
			end
		end
	end
	-- The crop inset comes from measured minimap geometry, not a configured offset.
	border:ClearAllPoints()
	border:SetPoint('TOPLEFT', _G.Minimap, 'TOPLEFT', 0, -inset)
	border:SetPoint('BOTTOMRIGHT', _G.Minimap, 'BOTTOMRIGHT', 0, inset)
	border:Show()
end

local function Yield()
	yielded = true
	status = 'yielded'
	R:ForUpdateAll()
end

local function Install()
	if installed then
		return
	end
	installed = true
	hooksecurefunc(_G.Minimap, 'SetMaskTexture', function(_, mask)
		writes = writes + 1
		lastMask = not E:IsSecretValue(mask) and mask or nil
		if active and not applying then
			active = false -- even the same asset is now an explicitly observed foreign write
			Yield()
		end
	end)
	hooksecurefunc(E.Minimap, 'UpdateSettings', function()
		-- The verified core refresh shows its square backdrop. Rebase only that
		-- known property; hit rects and mask still require our observed ownership.
		if backdropLease and _G.Minimap.backdrop == backdropLease.object and E.Minimap.db.circle ~= true then
			backdropLease.before = backdropLease.object:IsShown()
			backdropLease.rebased = true
		end
		R:ForUpdateAll()
	end)
	if type(E.Minimap.SetupHybridMinimap) == 'function' then
		hooksecurefunc(E.Minimap, 'SetupHybridMinimap', function()
			R:ForUpdateAll()
		end)
	end
end

function R:GetStatus()
	if pending then
		return 'combat'
	end
	if restoreFailed then
		return 'unavailable', 'release-pending'
	end
	if not Requested() then
		return 'disabled'
	end
	if not Capable() then
		return 'unavailable'
	end
	if E.Minimap.db.circle then
		return 'circle'
	end
	if yielded then
		return 'yielded'
	end
	return status
end

local function Reconcile(self)
	local request = Requested()
	if not request then
		yielded = false
	end
	local capable = Capable()
	if request and not yielded and capable then
		if InCombatLockdown() then
			status, pending = 'combat', true
			self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
			return
		end
		Install() -- observe core Circle changes even while waiting for square mode
	end
	if not request or yielded or not capable or E.Minimap.db.circle then
		local released, reason = Release()
		pending = not released and reason == 'combat'
		restoreFailed = not released and reason ~= 'combat'
		if pending then
			self:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		else
			self:UnregisterEvent('PLAYER_REGEN_ENABLED')
		end
		if restoreFailed then
			status = 'unavailable'
		elseif not yielded then
			status = request and (capable and 'circle' or 'unavailable') or 'disabled'
		end
		return
	end
	pending, restoreFailed = false, false
	self:UnregisterEvent('PLAYER_REGEN_ENABLED')
	if not active then
		-- Establish an actual observed baseline from the current framework owner.
		if not CoreMask() then
			status = 'unavailable'
			return
		end
		local before = writes
		applying = true
		_G.Minimap:SetMaskTexture(texture)
		applying = false
		if writes ~= before + 1 or lastMask ~= texture then
			yielded = true
			status = 'yielded'
			return
		end
		active = true
	end
	local height = _G.Minimap:GetHeight()
	if not Finite(height) or height <= 0 or not Hybrid() then
		Yield()
		return
	end
	local inset = height * crop
	if not HitRect(_G.Minimap, inset) or not HitRect(E.Minimap.MinimapClickHandler, inset) then
		Yield()
		return
	end
	local backdrop = _G.Minimap.backdrop
	if backdropLease and backdropLease.object ~= backdrop then
		if backdropLease.object:IsShown() == false then
			backdropLease.object:SetShown(backdropLease.before)
		end
		backdropLease = nil
	end
	if backdrop and type(backdrop.IsShown) == 'function' and type(backdrop.SetShown) == 'function' then
		local shown = backdrop:IsShown()
		if E:IsSecretValue(shown) then
			Yield()
			return
		end
		if backdropLease and not backdropLease.rebased and shown ~= false then
			Yield()
			return
		end
		if not backdropLease then
			backdropLease = { object = backdrop, before = shown }
		end
		backdropLease.rebased = nil
		backdrop:SetShown(false)
	end
	Border(inset)
	status = 'active'
end

-- Native or addon posthooks may request another refresh during our setters.
-- Finish the current transaction, then coalesce one latest-state cleanup pass.
function R:ForUpdateAll()
	if reconciling then
		refreshAgain = true
		return
	end
	reconciling = true
	local ok, message = pcall(function()
		for pass = 1, 2 do
			refreshAgain = false
			Reconcile(self)
			if not refreshAgain then
				break
			end
		end
	end)
	reconciling, applying = false, false
	if not ok then
		error(message, 0)
	end
end

function R:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end

SNL:RegisterModule(R:GetName())
