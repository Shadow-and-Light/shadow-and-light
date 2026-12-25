local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local DT, DTP = E.DataTexts, SNL.Datatexts
local provider = 'S&L Time'
local function Selected(panel)
	local assigned = DT.AssignedDatatexts and DT.AssignedDatatexts[panel]
	return assigned and assigned.name == provider
end

local function Clock()
	local config = E.db.snl.dt.time
	if config.localTime ~= false and type(_G.date) == 'function' then
		local text = date(config.hour24 == false and '%I:%M %p' or '%H:%M')
		if DTP:IsPublic(text) and type(text) == 'string' then
			return text
		end
	elseif type(_G.GetGameTime) == 'function' then
		local hour, minute = GetGameTime()
		if T.IsPublicInteger(hour, 0, 23) and T.IsPublicInteger(minute, 0, 59) then
			if config.hour24 ~= false then
				return string.format('%02d:%02d', hour, minute)
			end
			return string.format('%d:%02d %s', hour % 12 == 0 and 12 or hour % 12, minute, hour >= 12 and (_G.TIMEMANAGER_PM or 'PM') or (_G.TIMEMANAGER_AM or 'AM'))
		end
	end
	return L['N/A']
end

local function OnEvent(panel)
	if not Selected(panel) then
		return
	end
	panel.text:SetText(Clock())
end

local function OnUpdate(panel, elapsed)
	if not Selected(panel) then
		return
	end
	panel.snlClockElapsed = (panel.snlClockElapsed or 0) + elapsed
	if panel.snlClockElapsed >= 1 then
		panel.snlClockElapsed = 0
		panel.text:SetText(Clock())
	end
end

local function OnEnter(panel)
	if not Selected(panel) then
		return
	end
	DT:SetupTooltip(panel)
	local tooltip = DT.tooltip
	tooltip:AddDoubleLine(L['Time'], Clock())
	local config = E.db.snl.lfr
	if config.enabled then
		tooltip:AddLine(_G.RAID_FINDER or L['Raid Finder'])
		local data = DTP:GetRaidFinderLockouts()
		if data.state == 'unsupported' or data.state == 'unavailable' then
			tooltip:AddLine(L['SNL_DT_UNAVAILABLE'])
		else
			if #data.wings == 0 then
				tooltip:AddLine(L['SNL_LFR_EMPTY'])
			end
			for _, wing in ipairs(data.wings) do
				tooltip:AddDoubleLine(wing.name, wing.state == 'ready' and (wing.killed .. ' / ' .. wing.total) or L['SNL_DT_UNAVAILABLE'])
				if wing.bosses then
					for _, boss in ipairs(wing.bosses) do
						tooltip:AddDoubleLine('  ' .. boss.name, boss.killed and (_G.BOSS_DEAD or L['Dead']) or (_G.BOSS_ALIVE or L['Alive']))
					end
				end
			end
			if data.more > 0 then
				tooltip:AddLine(string.format(L['SNL_LFR_MORE'], data.more))
			end
			if data.state == 'partial' then
				tooltip:AddLine(L['SNL_DT_UNAVAILABLE'])
			end
		end
	end
	tooltip:Show()
end

local function OnClick(panel, button)
	if not Selected(panel) or InCombatLockdown() then
		return
	end
	local time = DT.RegisteredDataTexts and DT.RegisteredDataTexts.Time
	if time and type(time.onClick) == 'function' then
		time.onClick(panel, button)
	end
end

DT:RegisterDatatext(provider, 'S&L', { 'LOADING_SCREEN_DISABLED', 'UPDATE_INSTANCE_INFO', 'BOSS_KILL' }, OnEvent, OnUpdate, OnClick, OnEnter)
