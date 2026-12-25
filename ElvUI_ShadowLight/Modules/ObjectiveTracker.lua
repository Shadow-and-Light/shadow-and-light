local SNL, _, E = unpack(ElvUI_ShadowLight)
local Tracker = SNL.ObjectiveTracker
local records, events = {}, {}
local names = {
	'ObjectiveTrackerFrame',
	'AchievementObjectiveTracker',
	'AdventureObjectiveTracker',
	'BonusObjectiveTracker',
	'CampaignQuestObjectiveTracker',
	'MonthlyActivitiesObjectiveTracker',
	'ProfessionsRecipeTracker',
	'QuestObjectiveTracker',
	'ScenarioObjectiveTracker',
	'UIWidgetObjectiveTracker',
	'WorldQuestObjectiveTracker',
	'InitiativeTasksObjectiveTracker',
}

local function Config()
	local db = E.db.snl.objectiveTracker
	return db.accents
end

local function Valid(header)
	if E:IsSecretValue(header) or (type(header) ~= 'table' and type(header) ~= 'userdata') or type(header.CreateTexture) ~= 'function' then
		return false
	end
	if type(header.IsForbidden) == 'function' then
		local ok, forbidden = pcall(header.IsForbidden, header)
		if not ok or E:IsSecretValue(forbidden) or forbidden ~= false then
			return false
		end
	end
	return true
end

local function Headers()
	local list, seen = {}, {}
	local function Add(header)
		if Valid(header) and not seen[header] then
			list[#list + 1] = header
			seen[header] = true
		end
	end
	for _, name in ipairs(names) do
		local frame = _G[name]
		if not E:IsSecretValue(frame) and (type(frame) == 'table' or type(frame) == 'userdata') then
			Add(frame.Header)
		end
	end
	Add(_G.WatchFrameHeader)
	return list
end

local function Supported(available)
	return (available or E.Retail or E.Forever or E.Wrath or E.Mists or E.Cata) == true
end

function Tracker:GetStatus()
	local available = #Headers() > 0
	local supported = Supported(available)
	return {
		supported = supported == true,
		available = available,
		pending = self.pending == true,
		source = available and 'native-header' or 'header-unavailable',
	}
end

local function Listen(event, enabled)
	if enabled and not events[event] then
		Tracker:RegisterEvent(event, 'ForUpdateAll')
		events[event] = true
	elseif not enabled and events[event] then
		Tracker:UnregisterEvent(event)
		events[event] = nil
	end
end

local function Color(color)
	if E:IsSecretValue(color) or type(color) ~= 'table' then
		return 0.58, 0.51, 0.79, 1
	end
	for _, key in ipairs({ 'r', 'g', 'b', 'a' }) do
		local value = color[key]
		if E:IsSecretValue(value) or type(value) ~= 'number' or value ~= value or value < 0 or value > 1 then
			return 0.58, 0.51, 0.79, 1
		end
	end
	return color.r, color.g, color.b, color.a
end

function Tracker:ForUpdateAll()
	local db = Config()
	local requested = SNL.initialized and db and db.enable == true
	local headers = requested and Headers() or {}
	requested = requested and Supported(#headers > 0)
	Listen('ADDON_LOADED', requested)
	if InCombatLockdown() and (requested or next(records) ~= nil) then
		self.pending = true
		Listen('PLAYER_REGEN_ENABLED', true)
		return
	end
	self.pending = false
	Listen('PLAYER_REGEN_ENABLED', false)
	for _, accent in pairs(records) do
		accent:Hide()
	end
	if not requested then
		return
	end
	local height = db.height
	if E:IsSecretValue(height) or type(height) ~= 'number' or height ~= height or height < 1 or height > 4 then
		height = 1
	end
	local r, g, b, a = Color(db.color)
	for _, header in ipairs(headers) do
		local accent = records[header]
		if not accent then
			accent = header:CreateTexture(nil, 'OVERLAY')
			accent:Point('BOTTOMLEFT', header, 'BOTTOMLEFT', 0, 0)
			accent:Point('BOTTOMRIGHT', header, 'BOTTOMRIGHT', 0, 0)
			records[header] = accent
		end
		accent:Height(height)
		accent:SetColorTexture(r, g, b, a)
		accent:Show()
	end
end

function Tracker:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(Tracker:GetName())
