local SNL, _, E = unpack(ElvUI_ShadowLight)
local SUF, UF = SNL.UnitFrames, E.UnitFrames
local records, events, frameHooks, pvpHooks = {}, {}, {}, {}
local hooked, initHooked, roleTouched, timer
local previewFrame, previewTimer

local function Enabled()
	return SNL.initialized and E.private.unitframe.enable == true
end

local function IndicatorsRequested()
	if not Enabled() then
		return false
	end
	for group, unit in pairs(E.db.snl.unitframe.units) do
		if SUF:IndicatorsEnabled(group, unit) then
			return true
		end
	end
	return false
end

local function Listen(event, enabled)
	if enabled and not events[event] then
		local valid = _G.C_EventUtils and C_EventUtils.IsEventValid
		local ok, allowed = true, true
		if valid then
			ok, allowed = SUF:ReadPublic(valid, event)
		end
		if ok and allowed == true then
			SUF:RegisterEvent(event, 'OwnedEvent')
			events[event] = true
		end
	elseif not enabled and events[event] then
		SUF:UnregisterEvent(event)
		events[event] = nil
	end
end

local function ClearPreview()
	if not previewFrame then return end
	records[previewFrame].preview = nil
	SUF:CancelTimer(previewTimer)
	previewFrame, previewTimer = nil, nil
	Listen('PLAYER_REGEN_DISABLED', false)
end

local function EndPreview(frame)
	if not previewFrame or (frame and frame ~= previewFrame) then return end
	local owner = previewFrame
	ClearPreview()
	SUF:RefreshOwnedFrame(owner)
end

-- Target, focus and pet frames can change units without hiding first.
local function PreviewUnitChanged(event, unit)
	local group = previewFrame.unitframeType
	if event == 'PLAYER_TARGET_CHANGED' then
		return group:find('^target')
	elseif event == 'PLAYER_FOCUS_CHANGED' then
		return group:find('^focus')
	elseif event == 'UNIT_PET' then
		return group == 'pet' and SUF:PublicValue(unit) and unit == 'player'
	elseif event == 'UNIT_TARGET' and SUF:PublicValue(unit) and type(unit) == 'string' then
		return group:find(unit..'target', 1, true) == 1
	end
end

local function CanPreview(frame)
	if not SUF:FrameConfig(frame) then return false end
	-- IsVisible also checks parent visibility. A fader can still make the frame transparent.
	local visible = frame:IsVisible()
	if not SUF:PublicValue(visible) or not visible then return false end
	local alphaOK, alpha = SUF:ReadPublic(frame.GetEffectiveAlpha, frame)
	if not alphaOK or type(alpha) ~= 'number' or alpha <= 0 then return false end
	return SUF:GetIndicatorUnit(frame) ~= nil
end

function SUF:UpdateIndicator(group, kind)
	local frame = Enabled() and UF.units[group]
	if not kind or not frame or InCombatLockdown() then
		self:ForUpdateAll()
		return
	end

	-- Slider changes only need to redraw the frame being edited.
	if frame ~= previewFrame or records[frame].preview ~= kind then
		self:ForUpdateAll()
	end

	local record = records[frame]
	if not record or not record[kind] or not CanPreview(frame) then
		EndPreview(frame)
		return
	end
	if not record.previewHooked then
		frame:HookScript('OnHide', EndPreview)
		record.previewHooked = true
	end
	if previewTimer then
		self:CancelTimer(previewTimer)
	end
	previewFrame, record.preview = frame, kind
	previewTimer = self:ScheduleTimer(EndPreview, 10)
	Listen('PLAYER_REGEN_DISABLED', true)
	self:RefreshOwnedFrame(frame)
end

function SUF:DeferOwnedUpdate()
	self.ownedPending = true
	Listen('PLAYER_REGEN_ENABLED', true)
end

local function UpdateTimer()
	local useful = false
	for _, record in pairs(records) do
		if record.timerUseful then
			useful = true
			break
		end
	end
	if useful and not timer then
		timer = SUF:ScheduleRepeatingTimer('RefreshOwnedFacts', 1)
	elseif not useful and timer then
		SUF:CancelTimer(timer, true)
		timer = nil
	end
end

local function Frames()
	local frames, seen = {}, {}
	local function Add(frame)
		if (type(frame) == 'table' or type(frame) == 'userdata') and not seen[frame] then
			seen[frame] = true
			if SUF:FrameConfig(frame) then
				frames[#frames + 1] = frame
			end
		end
	end
	for _, frame in pairs(E.oUF and E.oUF.objects or {}) do
		Add(frame)
	end
	for _, frame in pairs(UF and UF.units or {}) do
		Add(frame)
	end
	for unit in pairs(UF and UF.groupunits or {}) do
		Add(UF[unit])
	end
	return frames
end

local function ObserveFrame(frame)
	if not frameHooks[frame] and type(frame.UpdateAllElements) == 'function' then
		hooksecurefunc(frame, 'UpdateAllElements', function(owner)
			SUF:RefreshOwnedFrame(owner)
		end)
		frameHooks[frame] = true
	end
	local config, group = SUF:FrameConfig(frame)
	local text = config and config.pvpicontext
	local requested = text and ((text.level and text.level.enable) or (group == 'player' and text.timer and text.timer.enable))
	local icon = requested and frame.PvPIndicator
	if icon and not pvpHooks[icon] then
		for _, method in ipairs({ 'Show', 'Hide', 'SetShown' }) do
			if type(icon[method]) == 'function' then
				hooksecurefunc(icon, method, function()
					if IndicatorsRequested() then
						SUF:RefreshOwnedFacts()
					end
				end)
			end
		end
		pvpHooks[icon] = true
	end
end

function SUF:RefreshOwnedFrame(frame)
	if not IndicatorsRequested() or not self:FrameConfig(frame) then
		return
	end
	local record = records[frame]
	if not record then
		record = {}
		records[frame] = record
	end
	local layout = not InCombatLockdown()
	if layout then
		ObserveFrame(frame)
	end
	if self:RenderOwnedIndicators(frame, record, layout) then
		self:DeferOwnedUpdate()
	end
	UpdateTimer()
end

local function InstallHooks()
	if not hooked and UF and type(UF.ConfigureFrame) == 'function' then
		hooksecurefunc(UF, 'ConfigureFrame', function(_, frame)
			SUF:RefreshOwnedFrame(frame)
		end)
		hooked = true
	end
	local ouf = E.oUF
	if not initHooked and ouf and type(ouf.RegisterInitCallback) == 'function' then
		ouf:RegisterInitCallback(function(frame)
			SUF:RefreshOwnedFrame(frame)
		end)
		initHooked = true
	end
end

function SUF:RefreshOwnedFacts()
	if not IndicatorsRequested() then
		self:ForUpdateAll()
		return
	end
	local pending = false
	for frame, record in pairs(records) do
		if self:FrameConfig(frame) then
			pending = self:RenderOwnedIndicators(frame, record, false) or pending
		else
			self:HideOwnedIndicators(record)
		end
	end
	UpdateTimer()
	if pending then
		if InCombatLockdown() then
			self:DeferOwnedUpdate()
		else
			self:ForUpdateAll()
		end
	end
end

function SUF:OwnedEvent(event, unit)
	if event == 'PLAYER_REGEN_DISABLED' then
		EndPreview()
	elseif event == 'PLAYER_REGEN_ENABLED' or event == 'GROUP_ROSTER_UPDATE' or event == 'PLAYER_ENTERING_WORLD' then
		self:ForUpdateAll()
	else
		if previewFrame and PreviewUnitChanged(event, unit) then
			ClearPreview()
		end
		self:RefreshOwnedFacts()
	end
end

function SUF:ForUpdateAll(reapplyTextures)
	ClearPreview()
	local roleActive = Enabled() and E.db.snl.media.roleIcons.unitframe
	if self.RefreshRoleIcons and (roleActive or roleTouched) then
		self:RefreshRoleIcons()
	end
	roleTouched = roleActive
	local facts, layout = IndicatorsRequested(), not InCombatLockdown()
	for _, event in ipairs({
		'UNIT_FLAGS',
		'UNIT_CONNECTION',
		'UNIT_TARGET',
		'UNIT_FACTION',
		'PLAYER_FLAGS_CHANGED',
		'PLAYER_ALIVE',
		'PLAYER_DEAD',
		'PLAYER_UNGHOST',
		'PLAYER_TARGET_CHANGED',
		'UNIT_PET',
		'GROUP_ROSTER_UPDATE',
		'PLAYER_ENTERING_WORLD',
	}) do
		Listen(event, facts)
	end
	Listen('PLAYER_FOCUS_CHANGED', facts and not (E.Classic or E.TBC))
	Listen('HONOR_LEVEL_UPDATE', facts and type(_G.UnitHonorLevel) == 'function')
	Listen('PVP_TIMER_UPDATE', facts and type(_G.GetPVPTimer) == 'function')
	self.ownedPending = false
	local seen = {}
	if facts then
		InstallHooks()
		for _, frame in ipairs(Frames()) do
			seen[frame] = true
			local record = records[frame]
			if not record then
				record = {}
				records[frame] = record
			end
			if layout then
				ObserveFrame(frame)
			end
			self.ownedPending = self:RenderOwnedIndicators(frame, record, layout) or self.ownedPending
		end
	end
	for frame, record in pairs(records) do
		if not seen[frame] then
			self:HideOwnedIndicators(record)
		end
	end
	if self.RefreshOwnedTextures then
		self.ownedPending = self:RefreshOwnedTextures(reapplyTextures == true) or self.ownedPending
	end
	Listen('PLAYER_REGEN_ENABLED', self.ownedPending)
	UpdateTimer()
end

function SUF:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(SUF:GetName())
