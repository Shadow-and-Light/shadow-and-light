local SNL, _, E = unpack(ElvUI_ShadowLight)
local N, NP = SNL.Nameplates, E.NamePlates

-- These records own only added FontStrings. Native/ElvUI plate fields, including
-- guid, health bars, role data and styles, are never rewritten by this module.
local records = setmetatable({}, { __mode = 'k' })
local units, events, hooks = {}, {}, {}
local active, queued, generation, status = false, nil, 0, 'disabled'
local styleVersion = 0

local function Token(value)
	if not E:IsSecretValue(value) and type(value) == 'string' and value ~= '' then
		return value
	end
end

local function Enabled(kind)
	return active and SNL.initialized and E.private.nameplates.enable and E.db.snl.nameplates[kind].enable and (kind ~= 'threat' or UnitDetailedThreatSituation ~= nil)
end

local function Compatible(plate)
	if E:IsSecretValue(plate) or (type(plate) ~= 'table' and type(plate) ~= 'userdata') then
		return false
	end
	return not E:IsSecretValue(plate.isNameplate) and plate.isNameplate == true and plate.Health and type(plate.Health.CreateFontString) == 'function' and type(plate.UpdateAllElements) == 'function'
end

local function Hide(record, kind, reason)
	record[kind .. 'State'] = reason
	local label = record[kind]
	if label then
		label:SetText('')
		label:Hide()
	end
end

local function Clear(record, reason)
	Hide(record, 'threat', reason)
	Hide(record, 'targetcount', reason)
end

local function Label(plate, record, kind)
	local label = record[kind]
	local styleKey = kind .. 'Style'
	if label and record[styleKey] == styleVersion then
		return label
	end
	if not label then
		label = plate.Health:CreateFontString(nil, 'OVERLAY')
		label:Hide()
		record[kind] = label
	end
	local options = E.db.snl.nameplates[kind]
	local point = kind == 'threat' and 'BOTTOMLEFT' or 'BOTTOMRIGHT'
	label:ClearAllPoints()
	label:Point(point, plate.Health, point, options.xoffset, options.yoffset)
	label:SetJustifyH(kind == 'threat' and 'LEFT' or 'RIGHT')
	local outline = options.fontOutline
	if outline == 'NONE' then
		outline = ''
	end
	label:FontTemplate(options.font, options.size, outline)
	label:SetTextColor(1, 1, 1)
	record[styleKey] = styleVersion
	return label
end

local function GUID(unit)
	local value = UnitGUID(unit)
	if E:IsSecretValue(value) then
		return nil, 'restricted'
	end
	if type(value) ~= 'string' or value == '' then
		return nil, 'unavailable'
	end
	return value
end

local function Targets()
	local raid, grouped = IsInRaid(), IsInGroup()
	if E:IsSecretValue(raid) or E:IsSecretValue(grouped) then
		return nil, 'restricted'
	end
	if type(raid) ~= 'boolean' or type(grouped) ~= 'boolean' then
		return nil, 'unavailable'
	end
	if not raid and not grouped then
		return nil, 'solo'
	end

	local size
	if raid then
		size = GetNumGroupMembers()
	else
		size = GetNumSubgroupMembers()
	end
	if E:IsSecretValue(size) then
		return nil, 'restricted'
	end
	if type(size) ~= 'number' or not (size >= 1 and size <= 40) or size ~= math.floor(size) then
		return nil, 'unavailable'
	end

	local targets = {}
	local prefix = raid and 'raid' or 'party'
	for index = 1, size do
		local member = prefix .. index
		local isPlayer = raid and UnitIsUnit(member, 'player')
		if E:IsSecretValue(isPlayer) then
			return nil, 'restricted'
		end
		if type(isPlayer) ~= 'boolean' then
			return nil, 'unavailable'
		end
		if not isPlayer then
			local target = member .. 'target'
			local exists, hasTarget = UnitExists(member), UnitExists(target)
			if E:IsSecretValue(exists) or E:IsSecretValue(hasTarget) then
				return nil, 'restricted'
			end
			if exists ~= true or type(hasTarget) ~= 'boolean' then
				return nil, 'unavailable'
			end
			if hasTarget then
				local guid, reason = GUID(target)
				if not guid then
					return nil, reason
				end
				targets[guid] = (targets[guid] or 0) + 1
			end
		end
	end
	return targets, 'active'
end

local function ThreatAt(unit)
	local player = UnitIsPlayer(unit)
	if E:IsSecretValue(player) then
		return nil, 'restricted'
	end
	if type(player) ~= 'boolean' then
		return nil, 'unavailable'
	end
	if player then
		return nil, 'not-enemy-npc'
	end
	local attackable = UnitCanAttack('player', unit)
	if E:IsSecretValue(attackable) then
		return nil, 'restricted'
	end
	if attackable ~= true then
		return nil, 'not-enemy-npc'
	end

	local _, threatStatus, percent = UnitDetailedThreatSituation('player', unit)
	if E:IsSecretValue(threatStatus) or E:IsSecretValue(percent) then
		return nil, 'restricted'
	end
	if type(threatStatus) ~= 'number' or type(percent) ~= 'number' or not (percent >= 0 and percent < math.huge) then
		return nil, 'unavailable'
	end
	return string.format('%.0f%%', percent), 'active'
end

local threatAliases = { 'target', 'mouseover', 'boss1', 'boss2', 'boss3', 'boss4', 'boss5' }
local function Threat(plate, unit, suppliedStatus)
	-- A public callback status does not make the API's percentage public.
	if E:IsSecretValue(suppliedStatus) or E:IsSecretValue(plate.frameType) then
		return nil, 'restricted'
	end
	if plate.frameType ~= 'ENEMY_NPC' then
		return nil, 'not-enemy-npc'
	end
	local text, reason = ThreatAt(unit)
	if text then
		return text, reason
	end
	-- Target, mouseover and boss tokens can expose permitted threat information
	-- when a nameplate token cannot. Match only a public UnitIsUnit result and
	-- read that alias's own public values; never match protected GUIDs.
	for _, alias in ipairs(threatAliases) do
		local same = UnitIsUnit(unit, alias)
		if not E:IsSecretValue(same) and same == true then
			local candidate, state = ThreatAt(alias)
			if candidate then
				return candidate, state
			end
			reason = state
		end
	end
	return nil, reason
end

local function PlateRecord(plate, suppliedUnit)
	if not Compatible(plate) then
		return
	end
	local unit = Token(suppliedUnit) or Token(plate.__unit) or Token(plate.unit)
	local record = records[plate]
	if record and (record.unit ~= unit or record.health ~= plate.Health) then
		if record.unit and units[record.unit] == plate then
			units[record.unit] = nil
		end
		Clear(record, 'recycled')
	end
	if not record or record.health ~= plate.Health then
		record = { health = plate.Health }
		records[plate] = record
	end
	record.unit = unit
	if unit then
		units[unit] = plate
	end
	return record, unit
end

local function UpdateThreat(plate, record, unit, suppliedStatus)
	if not unit then
		Hide(record, 'threat', 'unavailable')
		return
	end
	local text, reason = Threat(plate, unit, suppliedStatus)
	if not text then
		Hide(record, 'threat', reason)
		return
	end
	local label = Label(plate, record, 'threat')
	label:SetText(text)
	label:Show()
	record.threatState = 'active'
end

function N:RefreshThreat(plate, suppliedUnit, suppliedStatus)
	if not Enabled('threat') then
		return
	end
	local record, unit = PlateRecord(plate, suppliedUnit)
	if record then
		UpdateThreat(plate, record, unit, suppliedStatus)
	end
end

local function Count(plate, record, unit, targets, reason)
	if not Enabled('targetcount') then
		Hide(record, 'targetcount', 'disabled')
		return
	end
	if not targets then
		Hide(record, 'targetcount', reason)
		return
	end
	if not unit then
		Hide(record, 'targetcount', 'unavailable')
		return
	end
	local guid, unavailable = GUID(unit)
	if not guid then
		Hide(record, 'targetcount', unavailable)
		return
	end
	local count = targets[guid]
	if not count then
		Hide(record, 'targetcount', 'empty')
		return
	end
	local label = Label(plate, record, 'targetcount')
	label:SetText(string.format('[%d]', count))
	label:Show()
	record.targetcountState = 'active'
end

function N:RefreshAll()
	if not active then
		return
	end
	local targets, targetState
	if Enabled('targetcount') then
		-- A failed roster scan must never publish partial counts.
		local ok
		ok, targets, targetState = pcall(Targets)
		if not ok then
			targets, targetState = nil, 'unavailable'
		end
	end
	local frames = C_NamePlate.GetNamePlates()
	if E:IsSecretValue(frames) or type(frames) ~= 'table' then
		for _, record in pairs(records) do
			Clear(record, 'unavailable')
		end
		return
	end
	local seen = {}
	for _, frame in pairs(frames) do
		local plate = not E:IsSecretValue(frame) and frame.unitFrame
		local record, unit = PlateRecord(plate)
		if record then
			seen[plate] = true
			local visible = plate.IsShown and plate:IsShown()
			if not E:IsSecretValue(visible) and visible == true then
				if Enabled('threat') then
					UpdateThreat(plate, record, unit)
				else
					Hide(record, 'threat', 'disabled')
				end
				Count(plate, record, unit, targets, targetState)
			else
				Clear(record, 'hidden')
			end
		end
	end
	for plate, record in pairs(records) do
		if not seen[plate] then
			Clear(record, 'removed')
			if record.unit and units[record.unit] == plate then
				units[record.unit] = nil
			end
			record.unit = nil
		end
	end
end

function N:QueueRefresh()
	if not active or not (Enabled('threat') or Enabled('targetcount')) or queued then
		return
	end
	local expected = generation
	queued = self:ScheduleTimer(function()
		if expected ~= generation then
			return
		end
		queued = nil -- clear before refreshing, allowing later roster events
		N:RefreshAll()
	end, 0.05)
end

function N:NameplateEvent(event, unit)
	if not active then
		return
	end
	unit = Token(unit)
	if event == 'NAME_PLATE_UNIT_REMOVED' then
		local plate = unit and units[unit]
		local record = plate and records[plate]
		if record then
			Clear(record, 'removed')
			record.unit = nil
		end
		if unit then
			units[unit] = nil
		end
	elseif unit then
		local frame = C_NamePlate.GetNamePlateForUnit(unit)
		local plate = not E:IsSecretValue(frame) and frame and frame.unitFrame
		if Compatible(plate) then
			local record = PlateRecord(plate, unit)
			Clear(record, 'recycled')
		end
	end
	self:QueueRefresh()
end

local function PlateUpdated()
	N:QueueRefresh()
end

-- ElvUI assigns this callback to the threat element.
local function ThreatUpdated(element, unit, value)
	if not E:IsSecretValue(element) and element then
		N:RefreshThreat(element.__owner, unit, value)
	end
end

local function Hook(name, callback)
	if hooks[name] or not NP or type(NP[name]) ~= 'function' then
		return
	end
	hooksecurefunc(NP, name, callback)
	hooks[name] = true
end

local function Listen(event, enabled, method)
	if enabled and not events[event] then
		N:RegisterEvent(event, method)
		events[event] = true
	elseif not enabled and events[event] then
		N:UnregisterEvent(event)
		events[event] = nil
	end
end

function N:GetStatus()
	return status
end

function N:GetPlateStatus(plate, kind)
	local record = records[plate]
	return record and record[kind .. 'State'] or 'unavailable'
end

function N:ForUpdateAll()
	-- Apply profile changes when each label is next used, including hidden plates.
	styleVersion = styleVersion + 1
	local db = E.db.snl.nameplates
	local requested = db.threat.enable or db.targetcount.enable
	local available = SNL.initialized and NP and E.private.nameplates.enable and C_NamePlate and type(C_NamePlate.GetNamePlates) == 'function' and type(C_NamePlate.GetNamePlateForUnit) == 'function'
	active = available and (db.targetcount.enable or (db.threat.enable and UnitDetailedThreatSituation ~= nil)) or false
	status = not requested and 'disabled' or active and 'active' or 'unavailable'
	if not active then
		generation = generation + 1
		if queued then
			self:CancelTimer(queued, true)
			queued = nil
		end
		for _, record in pairs(records) do
			Clear(record, 'disabled')
		end
		units = {}
	else
		Hook('StylePlate', PlateUpdated)
		Hook('UpdatePlate', PlateUpdated)
		if Enabled('threat') then
			Hook('ThreatIndicator_PostUpdate', ThreatUpdated)
		end
	end
	Listen('NAME_PLATE_UNIT_ADDED', active, 'NameplateEvent')
	Listen('NAME_PLATE_UNIT_REMOVED', active, 'NameplateEvent')
	Listen('PLAYER_ENTERING_WORLD', active, 'QueueRefresh')
	for _, event in ipairs({ 'UNIT_THREAT_LIST_UPDATE', 'UNIT_THREAT_SITUATION_UPDATE', 'PLAYER_TARGET_CHANGED', 'UPDATE_MOUSEOVER_UNIT' }) do
		Listen(event, Enabled('threat'), 'QueueRefresh')
	end
	for _, event in ipairs({ 'GROUP_ROSTER_UPDATE', 'UNIT_TARGET', 'UNIT_CONNECTION' }) do
		Listen(event, Enabled('targetcount'), 'QueueRefresh')
	end
	if active then
		self:RefreshAll()
	end
end

function N:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(N:GetName())
