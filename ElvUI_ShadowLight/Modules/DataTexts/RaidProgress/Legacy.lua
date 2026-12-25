local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local DT, Progress = E.DataTexts, SNL.Datatexts.raidProgress
local GetCategoryNumAchievements, GetAchievementInfo = GetCategoryNumAchievements, GetAchievementInfo
local GetAchievementNumCriteria, GetAchievementCriteriaInfo = GetAchievementNumCriteria, GetAchievementCriteriaInfo
local GetRealZoneText = GetRealZoneText

Progress.description = L['SNL_DT_RAID_FOREVER_DESC']
Progress.shiftHint = L['SNL_DT_RAID_CHECKLIST']
Progress.unavailable = L['SNL_DT_RAID_LEGACY_UNAVAILABLE']

function Progress:RaidName(id)
	return T.PublicText(GetRealZoneText(id)) or L['SNL_DT_RAID'] .. ' ' .. id
end

local function ReadChallenge(id, total, bosses)
	local count = GetAchievementNumCriteria(id)
	if E:IsSecretValue(count) or count ~= total then return end

	local row = { killed = 0, total = total }
	for i = 1, total do
		local title, _, completed = GetAchievementCriteriaInfo(id, i)
		if E:IsSecretValue(completed) or type(completed) ~= 'boolean' then
			completed = nil
			row.unknown = true
		elseif completed then
			row.killed = row.killed + 1
		end
		if bosses then row[i] = { title = T.PublicText(title), completed = completed } end
	end
	return row
end

function Progress:Read(ids, hover, bosses)
	-- Read the unfiltered Raids category without changing the player's Legacy filters.
	local count = GetCategoryNumAchievements(self.category)
	if not T.IsPublicInteger(count, 1, 10000) then return end
	local listed = {}
	for i = 1, count do
		local id = GetAchievementInfo(self.category, i)
		if T.IsPublicInteger(id, 1, 2147483647) then listed[id] = true end
	end

	local result = { title = L['SNL_DT_RAID_ACCOUNT'], killed = 0, total = 0 }
	for _, id in ipairs(ids) do
		local raid = self.raids[id]
		local best
		-- A client can expose two variants. Use one complete checklist, never combine their kills.
		for _, challenge in ipairs(raid.challenges) do
			if listed[challenge] then
				local row = ReadChallenge(challenge, raid.total, bosses)
				if row and (not best or not row.unknown and (best.unknown or row.killed > best.killed)) then
					best = row
				end
			end
		end

		result.total = result.total + raid.total
		if not best or best.unknown then
			result.unknown = true
		else
			result.killed = result.killed + best.killed
		end
		if hover then result[id] = best or { unknown = true, total = raid.total } end
	end
	return result
end

function Progress:AddRows(ids, selected, _, bosses)
	local tooltip = DT.tooltip
	tooltip:AddLine(' ')
	for _, id in ipairs(ids) do
		local row = selected[id]
		local name = self:RaidName(id)
		self:AddProgress(bosses and '|cffffcc00' .. name .. '|r' or name, row)
		if bosses then
			for _, objective in ipairs(row) do
				local status = '?'
				if objective.completed then
					status = '|cff4dff4d' .. L['SNL_DT_RAID_DEFEATED'] .. '|r'
				elseif objective.completed == false then
					status = '|cffaaaaaa' .. L['SNL_DT_RAID_REMAINING'] .. '|r'
				end
				tooltip:AddDoubleLine(objective.title or L['SNL_DT_UNAVAILABLE'], status, 1, 1, 1, 1, 1, 1)
			end
		end
	end

	tooltip:AddLine(' ')
	tooltip:AddLine(L['SNL_DT_RAID_PERSONAL'])
	for _, id in ipairs(ids) do
		local stat = self.raids[id].statistic
		local _, title = GetAchievementInfo(stat)
		local count = self:KillCount(stat)
		tooltip:AddDoubleLine(T.PublicText(title) or self:RaidName(id), tostring(count or '?'), 1, 1, 1, 1, 1, 1)
	end
end
