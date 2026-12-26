local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts
local Progress = DTP.raidProgress
local GetStatistic = GetStatistic
local GetSeason = C_SeasonInfo and C_SeasonInfo.GetCurrentDisplaySeasonID
local name = 'S&L Raid Progress'
local events = { 'PLAYER_ENTERING_WORLD', 'RECEIVED_ACHIEVEMENT_LIST', 'BOSS_KILL', 'MODIFIER_STATE_CHANGED' }

if Progress.category then
	events[#events + 1] = 'ACHIEVEMENT_EARNED'
	events[#events + 1] = 'CRITERIA_UPDATE'
end

function Progress:DefaultRaids()
	if self.order then return self.order end
	local season = GetSeason and GetSeason()
	if DTP:PublicNumber(season) then
		return self.seasons[season]
	end
end

function Progress:Selection()
	local id = E.db.snl.dt.raidprogress.raid
	if id == 0 then return self:DefaultRaids() end
	return self.raids[id] and { id }
end

function Progress:RaidOrder()
	local ids = {}
	if self.order then
		for i, id in ipairs(self.order) do ids[i] = id end
	else
		for id in pairs(self.raids) do ids[#ids + 1] = id end
		table.sort(ids, function(a, b) return a > b end)
	end
	return ids
end

function Progress:KillCount(id, statistic)
	local value = (statistic or GetStatistic)(id)
	if E:IsSecretValue(value) then return end
	if type(value) == 'string' then
		if value == '--' then return 0 end
		-- Statistics are display strings. Strip thousands separators, including nonbreaking spaces.
		value = value:gsub('[.,%s\194\160\226\128\175]', '')
		if not value:match('^%d+$') then return end
		value = tonumber(value)
	end
	if DTP:PublicNumber(value) then return value end
end

local function Fraction(row)
	return (row.unknown and '?' or row.killed) .. '/' .. row.total
end

function Progress:AddProgress(label, row)
	local value = Fraction(row)
	if row.unknown or row.killed == 0 then
		DT.tooltip:AddDoubleLine(label, value, 1, 1, 1, 0.65, 0.65, 0.65)
	elseif row.killed == row.total then
		DT.tooltip:AddDoubleLine(label, value, 1, 1, 1, 0.3, 1, 0.3)
	else
		DT.tooltip:AddDoubleLine(label, value, 1, 1, 1, 1, 0.82, 0)
	end
end

local function ShowTooltip(panel, ids, selected, results, bosses, color)
	DT:SetupTooltip(panel)
	local tooltip = DT.tooltip
	tooltip:ClearLines()
	if selected then
		tooltip:AddDoubleLine(L['SNL_DT_RAID_PROGRESS'], selected.title .. ' ' .. Fraction(selected), 1, 1, 1, 1, 1, 1)
		Progress:AddRows(ids, selected, results, bosses, color)
	else
		tooltip:AddLine(L['SNL_DT_RAID_PROGRESS'])
		tooltip:AddLine(Progress.unavailable, 1, 1, 1, true)
	end
	if not E.db.snl.dt.raidprogress.hideHints then
		tooltip:AddLine(' ')
		if selected and not bosses then
			tooltip:AddDoubleLine(color .. L['SNL_DT_RAID_SHIFT'] .. '|r', Progress.shiftHint, 1, 1, 1, 1, 1, 1)
		end
		tooltip:AddDoubleLine(color .. L['SNL_DT_CURRENCY_HINT_RIGHT'] .. '|r', L['SNL_DT_CURRENCY_HINT_OPTIONS'], 1, 1, 1, 1, 1, 1)
	end
	tooltip:Show()
end

local function Selected(panel)
	local data = DT.AssignedDatatexts[panel]
	return data and data.name == name
end

local function Update(panel, hover)
	local config = E.db.snl.dt.raidprogress
	local ids = Progress:Selection()
	local bosses = hover and IsShiftKeyDown()
	local selected, results
	if ids then selected, results = Progress:Read(ids, hover, bosses) end

	local label = selected and (selected.label or selected.title) or L['SNL_DT_RAID_PROGRESS']
	local color = panel.snlRaidColor or E.media.hexvaluecolor
	panel.text:SetText(DTP:LabelPrefix(config, label) .. color .. (selected and Fraction(selected) or '?') .. '|r')
	if hover then ShowTooltip(panel, ids, selected, results, bosses, color) end
end

local function OnEnter(panel)
	if Selected(panel) then Update(panel, true) end
end

local function OnEvent(panel, event, key)
	if not Selected(panel) then return end
	local hover = DT.SelectedDatatext == panel and DT.tooltip:IsOwned(panel) and DT.tooltip:IsShown()
	if event == 'MODIFIER_STATE_CHANGED' then
		if hover and (key == 'LSHIFT' or key == 'RSHIFT') then Update(panel, true) end
	elseif event == 'BOSS_KILL' or event == 'CRITERIA_UPDATE' then
		-- Coalesce criteria changes and give Blizzard time to record a kill.
		if panel.snlRaidPending then return end
		panel.snlRaidPending = true
		C_Timer.After(1, function()
			panel.snlRaidPending = nil
			OnEvent(panel, 'ELVUI_FORCE_UPDATE')
		end)
	else
		Update(panel, hover)
	end
end

local function OnClick(panel, button)
	if button == 'RightButton' and Selected(panel) and not InCombatLockdown() then
		E:ToggleOptions('snl,modules,datatext,raidprogress')
	end
end

local function ApplySettings(panel, hex)
	if Selected(panel) then panel.snlRaidColor = hex end
end

DT:RegisterDatatext(name, 'S&L', events, OnEvent, nil, OnClick, OnEnter, nil, 'S&L ' .. L['SNL_DT_RAID_PROGRESS'], nil, ApplySettings)
