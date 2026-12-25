local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local S = SNL.Screensaver
local updater
local frames = {}
local textKeys = { 'clock', 'timer', 'reminders' }
local sessionStart, sessionCore
local hooked, frameHooks = setmetatable({}, { __mode = 'k' }), setmetatable({}, { __mode = 'k' })
local elapsed, tipAt, tipIndex = 0, nil, 1
local anchorPoints =
	{ TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local tipKeys = { 'SNL_AFK_TIP_1', 'SNL_AFK_TIP_2', 'SNL_AFK_TIP_3' }

local function Number(value)
	return not E:IsSecretValue(value) and type(value) == 'number' and value == value and value >= 0 and value < math.huge
end

local function Bound(value, fallback, minimum, maximum)
	if E:IsSecretValue(value) or type(value) ~= 'number' or value ~= value then
		return fallback
	end
	return math.max(minimum, math.min(maximum, value))
end

local function Text(value)
	return not E:IsSecretValue(value) and type(value) == 'string' and value or ''
end

local function Requested(db)
	return db and db.enable
end

local function Core()
	local afk = E.AFK
	return afk and afk.AFKMode and type(afk.SetAFK) == 'function' and afk or nil
end

local function Active()
	local db, core = E.db.snl.afk, Core()
	if not Requested(db) or not E.db.general.afk or not core then
		return
	end
	if InCombatLockdown() or E:IsSecretValue(core.isAFK) or core.isAFK ~= true then
		return
	end
	local shown = core.AFKMode:IsShown()
	if E:IsSecretValue(shown) or shown ~= true then
		return
	end
	return db, core
end

function S:Hide()
	self:UnregisterEvent('PLAYER_EQUIPMENT_CHANGED')
	self:HideAFKDetails()
	self:HideArtwork()
	for _, frame in pairs(frames) do
		frame:Hide()
	end
	if updater then
		updater:Hide()
		updater:SetScript('OnUpdate', nil)
	end
	elapsed, tipAt, tipIndex = 0, nil, 1
	sessionStart, sessionCore = nil, nil
end

local function Duration(core, now)
	if not now then
		return
	end
	if sessionCore ~= core then
		sessionStart, sessionCore = nil, core
	end
	if not sessionStart then
		local start = core.startTime
		if Number(start) and start <= now then
			sessionStart = start
		end
	end
	if sessionStart and sessionStart <= now then
		return now - sessionStart
	end
end

local function Update()
	local db, core = Active()
	if not db then
		S:Hide()
		return
	end
	local now = GetTime()
	local duration = Duration(core, now)
	local clock = db.text.clock
	local format = clock.showTime and (clock.hour24 and '%H:%M:%S' or '%I:%M:%S %p') or ''
	if clock.showDate then
		format = '%x' .. (format ~= '' and ' ' .. format or '')
	end
	local clockText = ''
	if clock.enable and format ~= '' and type(_G.date) == 'function' then
		local ok, value = pcall(_G.date, format)
		if ok then
			clockText = Text(value)
		end
	end
	frames.clock.label:SetText(clockText)
	local timerText = ''
	if db.text.timer.enable then
		timerText = duration and string.format('%s %02d:%02d', L['AFK'], math.floor(duration / 60), math.floor(duration) % 60) or L['AFK'] .. ' ?'
	end
	frames.timer.label:SetText(timerText)
	local reminders = db.text.reminders
	if reminders.enable and now then
		local interval = Bound(reminders.interval, 15, 5, 120)
		if tipAt and now - tipAt >= interval then
			tipIndex, tipAt = tipIndex % #tipKeys + 1, now
		end
		tipAt = tipAt or now
	end
	frames.reminders.label:SetText(reminders.enable and Text(L[tipKeys[tipIndex]]) or '')
	S:UpdateAFKIdentity(db)
end

local function StyleText(parent, db)
	for _, key in ipairs(textKeys) do
		local config, frame = db.text[key], frames[key]
		if not frame then
			frame = CreateFrame('Frame', nil, parent, 'BackdropTemplate')
			frame:EnableMouse(false)
			frame:SetFrameStrata('DIALOG')
			frame.label = frame:CreateFontString(nil, 'OVERLAY')
			frame.label:SetPoint('TOPLEFT', frame, 'TOPLEFT', 6, -6)
			frame.label:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -6, 6)
			frame.label:SetWordWrap(key == 'reminders')
			if key == 'reminders' and type(frame.label.SetMaxLines) == 'function' then
				frame.label:SetMaxLines(2)
			end
			frames[key] = frame
		end
		frame:SetParent(S:GetAFKParent(config.parent))
		frame:ClearAllPoints()
		frame:SetPoint(
			anchorPoints[config.point] and config.point or 'TOP',
			frame:GetParent(),
			anchorPoints[config.relativePoint] and config.relativePoint or 'TOP',
			Bound(config.xOffset, 0, -2000, 2000),
			Bound(config.yOffset, 0, -2000, 2000)
		)
		local size = Bound(config.fontSize, 20, 8, 64)
		frame:SetSize(Bound(config.width, 400, 20, 1600), math.max(Bound(config.height, 40, 16, 240), size + 12))
		S:StyleAFKFrame(frame, config.backdrop, config.backdrop.alpha)
		frame.label:FontTemplate(config.font, size, config.fontOutline)
		frame.label:SetJustifyH(config.align)
		local color = config.color
		frame.label:SetTextColor(color.r, color.g, color.b, color.a)
		frame:SetShown(config.enable and (key ~= 'clock' or config.showDate or config.showTime))
	end
end

function S:Refresh()
	local db, core = Active()
	if not db then
		self:Hide()
		return
	end
	if not updater then
		updater = CreateFrame('Frame', nil, core.AFKMode)
		updater:EnableMouse(false)
	end
	self:StyleArtwork(core.AFKMode, db)
	self:StyleAFKDetails(core.AFKMode, db)
	if db.model.enable then
		self:RegisterEvent('PLAYER_EQUIPMENT_CHANGED', 'RefreshAFKModelUnit')
	else
		self:UnregisterEvent('PLAYER_EQUIPMENT_CHANGED')
	end
	StyleText(core.AFKMode, db)
	Update()
	updater:Show()
	updater:SetScript('OnUpdate', function(_, delta)
		if not Number(delta) then
			S:Hide()
			return
		end
		elapsed = elapsed + delta
		if elapsed < 1 then
			return
		end
		elapsed = 0
		Update()
	end)
end

function S:ForUpdateAll()
	local db, core = E.db.snl.afk, Core()
	if not Requested(db) or not core then
		self:Hide()
		self:UnregisterEvent('PLAYER_REGEN_DISABLED')
		self:UnregisterEvent('PLAYER_REGEN_ENABLED')
		return
	end
	if not hooked[core] then
		hooked[core] = true
		hooksecurefunc(core, 'SetAFK', function()
			S:Refresh()
		end)
		if type(core.Toggle) == 'function' then
			hooksecurefunc(core, 'Toggle', function()
				S:ForUpdateAll()
			end)
		end
	end
	if not frameHooks[core.AFKMode] then
		frameHooks[core.AFKMode] = true
		core.AFKMode:HookScript('OnShow', function()
			S:Refresh()
		end)
		core.AFKMode:HookScript('OnHide', function()
			S:Hide()
		end)
	end
	if not E.db.general.afk then
		self:Hide()
		self:UnregisterEvent('PLAYER_REGEN_DISABLED')
		self:UnregisterEvent('PLAYER_REGEN_ENABLED')
		return
	end
	self:RegisterEvent('PLAYER_REGEN_DISABLED', 'Hide')
	self:RegisterEvent('PLAYER_REGEN_ENABLED', 'Refresh')
	self:Refresh()
end

function S:Initialize()
	if not SNL.initialized then
		return
	end
	self:ForUpdateAll()
end

SNL:RegisterModule(S:GetName())
