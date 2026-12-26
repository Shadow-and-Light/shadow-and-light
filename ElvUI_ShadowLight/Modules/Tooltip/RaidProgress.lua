local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local Progress = SNL.Datatexts.raidProgress
local Compare = SNL:NewModule('RaidComparison', 'AceEvent-3.0')
SNL.RaidComparison = Compare

local TT, tooltip = E.Tooltip, _G.GameTooltip
local UnitGUID, UnitIsPlayer, UnitCanAttack = UnitGUID, UnitIsPlayer, UnitCanAttack
local CanInspect, CheckInteractDistance = CanInspect, CheckInteractDistance
local GetComparisonStatistic = GetComparisonStatistic
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local hoverDelay, requestInterval, requestTimeout = 0.35, 2, 5
local cacheLimit, cacheDuration, retryDelay = 40, 600, 5
local cache, order = {}, Progress:RaidOrder()
local hooked, changing, pending, waiting, displayed, selection
local nextRequest, otherRequest = 0, 0
local Request

function Compare:IsSupported()
	return GetComparisonStatistic and _G.SetAchievementComparisonUnit and _G.ClearAchievementComparisonUnit and true or false
end

local function SelectedRaids()
	local db = E.db.snl.tooltip.raidProgress
	if db.scope ~= 'CUSTOM' then return Progress:DefaultRaids() end

	local ids = {}
	for _, id in ipairs(order) do
		if db.raids[id] then ids[#ids + 1] = id end
	end
	if #ids > 0 then return ids end
end

local function Enabled()
	local db = E.db.snl.tooltip.raidProgress
	if not E.private.tooltip.enable or not db.enable then return false end
	local key = db.modifier
	return key == 'ALWAYS' or key == 'SHIFT' and IsShiftKeyDown() or key == 'CTRL' and IsControlKeyDown() or key == 'ALT' and IsAltKeyDown()
end

local function PlayerGUID(unit)
	if not T.PublicText(unit) then return end
	local player = UnitIsPlayer(unit)
	if E:IsSecretValue(player) or not player then return end
	local guid = T.PublicText(UnitGUID(unit))
	if guid and guid ~= E.myguid then return guid end
end

local function CurrentUnit(guid)
	if tooltip:IsForbidden() or not tooltip:IsShown() then return end
	local button = SNL.ArmoryInspectProgress.button
	if button and tooltip:IsOwned(button) then
		if button.guid == guid and button:IsVisible() and PlayerGUID(_G.InspectFrame.unit) == guid then
			return _G.InspectFrame.unit, button
		end
	elseif Enabled() then
		-- Retail's GetUnit resolves the primary GUID before returning a token.
		if tooltip.GetPrimaryTooltipData then
			local data = tooltip:GetPrimaryTooltipData()
			if not data or T.PublicText(data.guid) ~= guid then return end
		end
		local _, unit = tooltip:GetUnit()
		if PlayerGUID(unit) == guid then return unit end
	end
end

local function FormatCount(mode, row, boss)
	local count, total = row.killed, row.total
	if boss then
		count, total = row[boss], nil
	elseif row.unknown then
		count = nil
	end
	local color = '|cffaaaaaa'
	if count and count > 0 then
		color = (not total or count == total) and '|cff4dff4d' or '|cffffcc00'
	end
	local text = count or '?'
	if total then text = text .. '/' .. total end
	return color .. text .. ' ' .. Progress.compact[mode] .. '|r'
end

function Compare:Counts(data, id, boss, inspect)
	local db = E.db.snl.tooltip.raidProgress
	local values = {}
	local highest, unknown, fallback
	for _, mode in ipairs(Progress.difficulties) do
		local row = data[mode] and data[mode][id]
		if row and (not boss or boss <= row.total) then
			if inspect or db.allDifficulties then
				if inspect or not db.hideZero or row.unknown or row.killed > 0 then
					values[#values + 1] = FormatCount(mode, row, boss)
				end
			elseif row.unknown then
				unknown = mode
			elseif row.killed > 0 then
				highest = mode
			elseif not fallback or mode == Progress.normal then
				fallback = mode
			end
		end
	end
	if #values > 0 then return table.concat(values, '   ') end
	local mode = highest or unknown or (not db.hideZero and fallback)
	if mode then return FormatCount(mode, data[mode][id]) end
end

local function AddLines(guid, data)
	if displayed == guid then return end
	displayed = guid
	if not data.ids then
		if E.db.snl.tooltip.raidProgress.modifier == 'ALWAYS' then return end
		tooltip:AddDoubleLine(L['SNL_DT_RAID_PROGRESS'], L['SNL_DT_UNAVAILABLE'], 1, 0.82, 0, 0.65, 0.65, 0.65)
		return true
	end

	local header
	for _, id in ipairs(data.ids) do
		local counts = Compare:Counts(data, id)
		if counts then
			if not header then
				tooltip:AddLine(' ')
				tooltip:AddLine(L['SNL_DT_RAID_PROGRESS'])
				header = true
			end
			local title = Progress:RaidName(id)
			if E.db.snl.tooltip.raidProgress.shortNames and title:find(' ') then
				title = E:AbbreviateString(title)
			end
			tooltip:AddDoubleLine(title, counts, 1, 1, 1, 1, 1, 1)
		end
	end
	return header
end

local function Store(guid, data)
	local now = GetTime()
	local n, oldest = 0
	for id, entry in pairs(cache) do
		if entry.expires <= now then
			cache[id] = nil
		else
			n = n + 1
			if not oldest or entry.expires < cache[oldest].expires then oldest = id end
		end
	end
	if n >= cacheLimit then cache[oldest] = nil end
	data.expires = now + (data.ids and not data.unknown and cacheDuration or retryDelay)
	cache[guid] = data

	local unit, button = CurrentUnit(guid)
	if button then
		SNL.ArmoryInspectProgress:ShowData(data)
	elseif unit and AddLines(guid, data) then
		tooltip:Show()
	end
end

local function Comparing()
	local frame = _G.AchievementFrameComparison
	return frame and frame:IsShown()
end

local function Schedule()
	local delay = math.max(waiting.after, nextRequest) - GetTime()
	waiting.timer = C_Timer.NewTimer(math.max(0.01, delay), Request)
end

-- Blizzard has one comparison unit. Only clear a request that is still ours.
local function Release(clear)
	pending.timer:Cancel()
	pending = nil
	Compare:UnregisterEvent('INSPECT_ACHIEVEMENT_READY')
	if clear and not Comparing() then
		changing = true
		_G.ClearAchievementComparisonUnit()
		changing = nil
	end
	if waiting then Schedule() end
end

local function Finish(data, clear)
	local guid = pending.guid
	Release(clear)
	Store(guid, data)
end

function Compare:INSPECT_ACHIEVEMENT_READY(_, guid)
	if not pending or E:IsSecretValue(guid) or guid ~= pending.guid then return end
	if Comparing() then
		Finish({}, false)
		return
	end
	local data = { ids = pending.ids }
	for _, mode in ipairs(Progress.difficulties) do
		local result = Progress:ReadDifficulty(data.ids, mode, true, GetComparisonStatistic)
		data[mode] = result
		if result and result.unknown then data.unknown = true end
	end
	Finish(data, true)
end

local function OtherComparison(unit)
	if changing then return end
	otherRequest = GetTime() + ((E:IsSecretValue(unit) or unit) and requestTimeout or 0)
	if pending then Finish({}, false) end
end

local function Timeout()
	Finish({}, true)
end

Request = function()
	local guid = waiting.guid
	waiting = nil
	local unit = CurrentUnit(guid)
	if not unit then return end
	if InCombatLockdown() or Comparing() or GetTime() < otherRequest then
		Store(guid, {})
		return
	end
	local hostile = UnitCanAttack('player', unit)
	local inspectable = CanInspect(unit)
	local nearby = CheckInteractDistance(unit, 1)
	if E:IsSecretValue(hostile) or hostile or E:IsSecretValue(inspectable) or not inspectable or E:IsSecretValue(nearby) or not nearby then
		Store(guid, {})
		return
	end

	nextRequest = GetTime() + requestInterval
	pending = { guid = guid, ids = selection, timer = C_Timer.NewTimer(requestTimeout, Timeout) }
	Compare:RegisterEvent('INSPECT_ACHIEVEMENT_READY')
	changing = true
	local success = _G.SetAchievementComparisonUnit(unit)
	changing = nil
	if pending and (E:IsSecretValue(success) or not success) then Finish({}, false) end
end

local function ResetRequests()
	if waiting and waiting.timer then waiting.timer:Cancel() end
	waiting = nil
	if pending then Release(true) end
	wipe(cache)
end

function Compare:Lookup(guid)
	if E.db.snl.tooltip.raidProgress.scope ~= 'CUSTOM' then
		local raids = Progress:DefaultRaids()
		if selection ~= raids then
			ResetRequests()
			selection = raids
		end
	end
	if not selection then return {} end
	local data = cache[guid]
	if data and data.expires > GetTime() then return data end
	if pending and pending.guid == guid or waiting and waiting.guid == guid then return end
	-- Keep only the most recent hover. An outstanding request schedules it on release.
	if waiting and waiting.timer then waiting.timer:Cancel() end
	waiting = { guid = guid, after = GetTime() + hoverDelay }
	if not pending then Schedule() end
end

local function OnUnit(_, frame, unit, info)
	if E:IsSecretValue(frame) or frame ~= tooltip or frame:IsForbidden() or not Enabled() then return end
	local guid = PlayerGUID(unit)
	if not guid or displayed == guid then return end
	if info and T.PublicText(info.guid) ~= guid then return end
	local data = Compare:Lookup(guid)
	if data then AddLines(guid, data) end
end

local function OnClear()
	displayed = nil
end

function Compare:ForUpdateAll()
	if not self:IsSupported() then return end
	local db = E.db.snl
	local active = (E.private.tooltip.enable and db.tooltip.raidProgress.enable) or db.armory.inspect.raidProgress.enable
	local ids = active and SelectedRaids()
	if not ids or not selection or table.concat(ids, ',') ~= table.concat(selection, ',') then ResetRequests() end
	selection = ids
	if hooked or not active then return end

	hooksecurefunc('SetAchievementComparisonUnit', OtherComparison)
	hooksecurefunc('ClearAchievementComparisonUnit', OtherComparison)
	if TT and TT.SetUnitInfo then hooksecurefunc(TT, 'SetUnitInfo', OnUnit) end
	tooltip:HookScript('OnTooltipCleared', OnClear)
	tooltip:HookScript('OnHide', OnClear)
	hooked = true
end

Compare.Initialize = Compare.ForUpdateAll
SNL:RegisterModule(Compare:GetName())
