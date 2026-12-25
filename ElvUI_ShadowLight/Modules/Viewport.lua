local SNL, _, E = unpack(ElvUI_ShadowLight)
local M = SNL.Viewport
local baseline, applied, yielded, cinematicEvent, cinematicSeen
local hooks, events = {}, {}
local state = 'disabled'
M.ViewportInitialized = false

local function Read(callback, ...)
	if type(callback) ~= 'function' then
		return false
	end
	local ok, value = pcall(callback, ...)
	if not ok or E:IsSecretValue(value) then
		return false
	end
	return true, value
end

local function Number(value)
	return type(value) == 'number' and value == value and value > -math.huge and value < math.huge
end

local function Requested()
	return SNL.initialized and E.db.snl.misc.viewport.enable == true
end

function M:IsViewportBlocked()
	local query = C_AddOns and C_AddOns.IsAddOnLoaded or _G.IsAddOnLoaded
	if query then
		local ok, loaded = Read(query, 'SunnArt')
		return not ok or loaded ~= false
	end
	return SNL._Compatibility and SNL._Compatibility.SunnArt == true or false
end

local function Listen(event, enabled)
	if enabled and not events[event] then
		M:RegisterEvent(event, 'ViewportEvent')
		events[event] = true
	elseif not enabled and events[event] then
		M:UnregisterEvent(event)
		events[event] = nil
	end
end

local watched = { 'LOADING_SCREEN_DISABLED', 'DISPLAY_SIZE_CHANGED', 'CINEMATIC_START', 'CINEMATIC_STOP', 'ADDON_LOADED' }
local function Watch(enabled)
	for _, event in ipairs(watched) do
		Listen(event, enabled)
	end
end

-- Opposite coefficients constrain a frame axis. LEFT+RIGHT constrain width,
-- but their equal vertical coefficients leave height explicitly owned by size.
local coefficients = {
	TOPLEFT = { 0, 1 },
	TOP = { 0.5, 1 },
	TOPRIGHT = { 1, 1 },
	LEFT = { 0, 0.5 },
	CENTER = { 0.5, 0.5 },
	RIGHT = { 1, 0.5 },
	BOTTOMLEFT = { 0, 0 },
	BOTTOM = { 0.5, 0 },
	BOTTOMRIGHT = { 1, 0 },
}

local function Capture()
	local world = _G.WorldFrame
	if not world or type(world.GetPoint) ~= 'function' then
		return
	end
	local ok, forbidden = Read(world.IsForbidden, world)
	if not ok or forbidden ~= false then
		return
	end
	local count
	ok, count = Read(world.GetNumPoints, world)
	if not ok or not Number(count) or count < 0 or count > 32 or count ~= math.floor(count) then
		return
	end
	local snapshot = { points = {} }
	local firstX, firstY, widthConstrained, heightConstrained
	for index = 1, count do
		local success, point, relative, relativePoint, x, y = pcall(world.GetPoint, world, index)
		if not success or E:IsSecretValue(point) or E:IsSecretValue(relative) or E:IsSecretValue(relativePoint) or E:IsSecretValue(x) or E:IsSecretValue(y) then
			return
		end
		if type(point) ~= 'string' or type(relativePoint) ~= 'string' or not Number(x) or not Number(y) then
			return
		end
		local coefficient = coefficients[point]
		if not coefficient then
			return
		end
		if firstX == nil then
			firstX, firstY = coefficient[1], coefficient[2]
		end
		if coefficient[1] ~= firstX then
			widthConstrained = true
		end
		if coefficient[2] ~= firstY then
			heightConstrained = true
		end
		snapshot.points[index] = { point, relative, relativePoint, x, y }
	end
	local widthOK, width = Read(world.GetWidth, world)
	local heightOK, height = Read(world.GetHeight, world)
	if not widthOK or not heightOK or not Number(width) or not Number(height) or width <= 0 or height <= 0 then
		return
	end
	snapshot.width, snapshot.height = width, height
	snapshot.freeWidth, snapshot.freeHeight = not widthConstrained, not heightConstrained
	return snapshot
end

local function SameAnchors(first, second)
	if not first or not second or #first.points ~= #second.points then
		return false
	end
	for index, point in ipairs(first.points) do
		for field = 1, 5 do
			if point[field] ~= second.points[index][field] then
				return false
			end
		end
	end
	return true
end

local function Put(snapshot)
	local world = _G.WorldFrame
	world:ClearAllPoints()
	for _, point in ipairs(snapshot.points) do
		world:SetPoint(unpack(point, 1, 5))
	end
	-- Restore dimensions only on axes not determined by distinct frame anchor
	-- coefficients. Native cinematics use LEFT+RIGHT plus explicit height (or
	-- TOP+BOTTOM plus explicit width); restoring anchors alone loses that size.
	if snapshot.freeWidth and snapshot.freeHeight then
		world:SetSize(snapshot.width, snapshot.height)
	elseif snapshot.freeWidth then
		world:SetWidth(snapshot.width)
	elseif snapshot.freeHeight then
		world:SetHeight(snapshot.height)
	end
end

local function Release(reason, skipRestore)
	if baseline and applied and not skipRestore and SameAnchors(Capture(), applied) then
		local ok = pcall(Put, baseline)
		if not ok then
			state = 'unavailable'
			return false
		end
	end
	baseline, applied = nil, nil
	M.ViewportInitialized = false
	state = reason
	return true
end

local function Cinematic()
	if cinematicEvent then
		return true
	end
	for _, frame in pairs({ _G.CinematicFrame, _G.MovieFrame }) do
		local ok, shown = Read(frame.IsShown, frame)
		if not ok or shown ~= false then
			return true
		end
	end
	return false
end

local function InstallHooks()
	if not hooks.scale and type(E.PixelScaleChanged) == 'function' then
		hooksecurefunc(E, 'PixelScaleChanged', function()
			if Requested() then
				M:ForUpdateAll()
			end
		end)
		hooks.scale = true
	end
	for _, frame in pairs({ _G.CinematicFrame, _G.MovieFrame }) do
		if type(frame.HookScript) == 'function' and not hooks[frame] then
			frame:HookScript('OnShow', function()
				if Requested() then
					cinematicSeen = true
					M:ForUpdateAll()
				end
			end)
			frame:HookScript('OnHide', function()
				if Requested() then
					M:ForUpdateAll()
				end
			end)
			hooks[frame] = true
		end
	end
end

local function Geometry()
	local world, parent = _G.WorldFrame, _G.UIParent
	if not world or not parent then
		return
	end
	local uiOK, uiScale = Read(parent.GetEffectiveScale, parent)
	local worldOK, worldScale = Read(world.GetEffectiveScale, world)
	if not uiOK or not worldOK or not Number(uiScale) or not Number(worldScale) or uiScale <= 0 or worldScale <= 0 then
		return
	end
	local width, height = GetPhysicalScreenSize()
	if E:IsSecretValue(width) or E:IsSecretValue(height) or not Number(width) or not Number(height) or width <= 0 or height <= 0 then
		return
	end
	local options = E.db.snl.misc.viewport
	local ratio, offsets = uiScale / worldScale, {}
	for _, side in ipairs({ 'left', 'right', 'top', 'bottom' }) do
		local value = options[side]
		if E:IsSecretValue(value) or not Number(value) or value < 0 then
			return nil, 'invalid-offsets'
		end
		offsets[side] = value * ratio
	end
	-- Leave at least one world-coordinate unit of rendered content. Options are
	-- retained unchanged rather than silently clamped to a different layout.
	if offsets.left + offsets.right >= width / worldScale or offsets.top + offsets.bottom >= height / worldScale then
		return nil, 'invalid-offsets'
	end
	return {
		points = {
			{ 'TOPLEFT', nil, 'TOPLEFT', offsets.left, -offsets.top },
			{ 'BOTTOMRIGHT', nil, 'BOTTOMRIGHT', -offsets.right, offsets.bottom },
		},
	}
end

function M:GetViewportStatus()
	return state
end

function M:ViewportEvent(event, addon)
	if event == 'ADDON_LOADED' and addon ~= 'SunnArt' then
		return
	end
	if event == 'CINEMATIC_START' then
		cinematicEvent, cinematicSeen = true, true
	end
	if event == 'CINEMATIC_STOP' then
		cinematicEvent = false
	end
	self:ForUpdateAll()
end

function M:ForUpdateAll()
	local requested = Requested()
	-- Disabled modules stop watching CINEMATIC_STOP, so its event latch cannot
	-- survive a disable/re-enable cycle. Current native frame visibility is
	-- always queried again when enabling.
	if not requested then
		cinematicEvent, cinematicSeen = nil, nil
	end
	if InCombatLockdown() then
		if cinematicSeen and applied then
			local current = Capture()
			if current and not SameAnchors(current, applied) then
				-- A known native cinematic changed geometry while addon writes
				-- are deferred. Drop stale lease metadata without restoring it
				-- over the cinematic; acquire the post-film baseline on resume.
				Release('cinematic', true)
			end
		end
		if requested or applied then
			Listen('PLAYER_REGEN_ENABLED', true)
			state = 'combat'
		else
			Listen('PLAYER_REGEN_ENABLED', false)
			Watch(false)
			yielded = nil
			state = 'disabled'
		end
		return
	end
	Listen('PLAYER_REGEN_ENABLED', false)
	if not requested then
		if Release('disabled') then
			yielded = nil
		end
		Watch(false)
		return
	end
	if self:IsViewportBlocked() then
		-- SunnArt may already have written an identical-looking layout. Yield
		-- without even restoring our old baseline over its current choice.
		Release('sunnart', true)
		cinematicEvent, cinematicSeen = nil, nil
		Watch(false)
		return
	end
	InstallHooks()
	Watch(true)
	if Cinematic() then
		Release('cinematic')
		return
	end
	if yielded then
		state = 'external-owner'
		return
	end
	local current = Capture()
	if not current then
		state = 'unavailable'
		return
	end
	if applied and not SameAnchors(current, applied) then
		Release('external-owner', true)
		yielded = true
		return
	end
	local desired, reason = Geometry()
	if not desired then
		Release(reason or 'unavailable')
		return
	end
	local ok = pcall(Put, desired)
	if not ok then
		-- Only rollback the write attempted synchronously here, not a later
		-- unrelated layout. No native method or script is replaced.
		pcall(Put, current)
		state = 'unavailable'
		return
	end
	baseline = baseline or current
	applied = Capture()
	M.ViewportInitialized = applied ~= nil
	state = applied and 'active' or 'unavailable'
	cinematicSeen = nil
end

function M:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(M:GetName())
