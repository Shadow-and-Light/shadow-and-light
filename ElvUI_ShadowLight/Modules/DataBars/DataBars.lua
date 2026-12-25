local SNL, T, E = unpack(ElvUI_ShadowLight)
local DB = SNL.DataBars
local kinds = {
	experience = { bar = 'Experience', event = 'CHAT_MSG_COMBAT_XP_GAIN', icon = [[Interface\Icons\XP_ICON]] },
	reputation = { bar = 'Reputation', event = 'CHAT_MSG_COMBAT_FACTION_CHANGE', icon = [[Interface\Icons\Achievement_Reputation_08]] },
	honor = { bar = 'Honor', event = 'CHAT_MSG_COMBAT_HONOR_GAIN', icon = [[Interface\Icons\Achievement_PVP_A_01]] },
	azerite = { bar = 'Azerite' },
}
local regions, filters, activeFilters = {}, {}, {}
local listener, elapsed = nil, 0

local function Bar(key)
	local core = E.DataBars
	return core and core.StatusBars and core.StatusBars[kinds[key].bar]
end

local function Supported(bar)
	return bar and type(bar.IsShown) == 'function' and type(bar.GetValue) == 'function' and type(bar.GetMinMaxValues) == 'function' and type(bar.CreateFontString) == 'function' or false
end

function DB:IsBarSupported(key)
	return Supported(kinds[key] and Bar(key))
end

local function Hide(key)
	local record = regions[key]
	if record and record.label:IsShown() then
		record.label:Hide()
	end
end

-- Public ranges can be normalized in Lua. Secret quantities go directly to
-- Blizzard's formatter only when no offset arithmetic is needed.
local function Progress(current, minimum, maximum)
	if not T.IsPublicNumber(minimum, 0, 9007199254740991) or type(current) ~= 'number' or type(maximum) ~= 'number' then
		return
	end
	local hiddenValue, hiddenMax = E:IsSecretValue(current), E:IsSecretValue(maximum)
	if not hiddenValue and not (current >= minimum and current <= 9007199254740991) then
		return
	end
	if not hiddenMax and not (maximum > minimum and maximum <= 9007199254740991) then
		return
	end
	if hiddenValue or hiddenMax then
		if minimum == 0 then
			return current, maximum
		end
	elseif current <= maximum then
		return current - minimum, maximum - minimum
	end
end

function DB:IsChatSupported(key)
	local kind = kinds[key]
	if not kind or not kind.event then
		return false
	end
	local util = _G.ChatFrameUtil
	local add = util and util.AddMessageEventFilter or _G.ChatFrame_AddMessageEventFilter
	local remove = util and util.RemoveMessageEventFilter or _G.ChatFrame_RemoveMessageEventFilter
	if type(add) ~= 'function' or type(remove) ~= 'function' then
		return false
	end
	local events = _G.C_EventUtils
	if events and type(events.IsEventValid) == 'function' then
		return events.IsEventValid(kind.event) == true
	end
	return true
end

local function ReadProgress(bar)
	local shown = bar:IsShown()
	if not E:IsSecretValue(shown) and shown then
		return Progress(bar:GetValue(), bar:GetMinMaxValues())
	end
end

local function UpdateProgress(key)
	local bar, record = Bar(key), regions[key]
	if record and record.bar ~= bar then
		Hide(key)
		regions[key], record = nil, nil
	end
	if not E.db.snl.databars[key].longtext or not Supported(bar) then
		return Hide(key)
	end

	-- A borrowed bar can become unavailable during an ElvUI refresh.
	local ok, progress, total = pcall(ReadProgress, bar)
	if not ok or type(progress) ~= 'number' or type(total) ~= 'number' then
		return Hide(key)
	end

	if not record then
		if InCombatLockdown() then
			return
		end
		local label = bar:CreateFontString(nil, 'OVERLAY')
		label:SetFont(E.media.normFont or _G.STANDARD_TEXT_FONT, 10, 'OUTLINE')
		label:Point('TOP', bar, 'BOTTOM', 0, -2)
		record = { bar = bar, label = label }
		regions[key] = record
	end

	local label = record.label
	if not pcall(label.SetFormattedText, label, '%.0f / %.0f', progress, total) then
		Hide(key)
	elseif not label:IsShown() then
		label:Show()
	end
end

function DB:RefreshProgress()
	for key in pairs(kinds) do
		UpdateProgress(key)
	end
end

for key, kind in pairs(kinds) do
	if kind.event then
		local configKey, icon = key, kind.icon
		filters[key] = function(_, _, message, ...)
			local filter = E.db.snl.databars[configKey].chatfilter
			if not SNL.initialized or not filter.enable or E:IsSecretValue(message) or type(message) ~= 'string' then
				return false, message, ...
			end
			local size = filter.iconsize
			if E:IsSecretValue(size) or type(size) ~= 'number' or size ~= size then
				size = 12
			end
			size = math.floor(math.max(8, math.min(32, size)))
			local prefix = string.format('|T%s:%d:%d|t ', icon, size, size)
			if message:sub(1, #prefix) == prefix then
				return false, message, ...
			end
			return false, prefix .. message, ...
		end
	end
end

function DB:RegisterFilters()
	local util = _G.ChatFrameUtil
	local add = util and util.AddMessageEventFilter or _G.ChatFrame_AddMessageEventFilter
	local remove = util and util.RemoveMessageEventFilter or _G.ChatFrame_RemoveMessageEventFilter
	for key, callback in pairs(filters) do
		local db = E.db.snl.databars[key]
		local wanted = SNL.initialized and db.chatfilter.enable and self:IsChatSupported(key)
		local active = activeFilters[key]
		if active and (not wanted or active.add ~= add or active.remove ~= remove) then
			active.remove(kinds[key].event, callback)
			activeFilters[key] = nil
			active = nil
		end
		if wanted and not active and type(add) == 'function' and type(remove) == 'function' then
			add(kinds[key].event, callback)
			activeFilters[key] = { add = add, remove = remove }
		end
	end
end

local function OnUpdate(_, seconds)
	elapsed = elapsed + seconds
	if elapsed >= 0.2 then
		elapsed = 0
		DB:RefreshProgress()
	end
end

function DB:ForUpdateAll()
	self:RegisterFilters()
	local requested = false
	for key in pairs(kinds) do
		local db = E.db.snl.databars[key]
		if SNL.initialized and db.longtext and self:IsBarSupported(key) then
			requested = true
			break
		end
	end
	self:UnregisterAllEvents()
	if not requested then
		if listener then
			listener:SetScript('OnUpdate', nil)
		end
		for key in pairs(kinds) do
			Hide(key)
		end
		return
	end
	if not listener then
		listener = CreateFrame('Frame')
	end
	elapsed = 0
	listener:SetScript('OnUpdate', OnUpdate)
	self:RegisterEvent('PLAYER_REGEN_ENABLED', 'RefreshProgress')
	self:RegisterEvent('PLAYER_ENTERING_WORLD', 'RefreshProgress')
	self:RefreshProgress()
end

function DB:Initialize()
	self:ForUpdateAll()
end
SNL:RegisterModule(DB:GetName())
