local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local DT, Progress = E.DataTexts, SNL.Datatexts.raidProgress
local GetDifficultyInfo = GetDifficultyInfo
local EJ_GetInstanceInfo, EJ_GetEncounterInfo = EJ_GetInstanceInfo, EJ_GetEncounterInfo
local Text = T.PublicText

local mists = E.Mists
Progress.normal = mists and 3 or 14
Progress.compact = mists and {
	[3] = L['SNL_DT_RAID_10_NORMAL'], [4] = L['SNL_DT_RAID_25_NORMAL'],
	[5] = L['SNL_DT_RAID_10_HEROIC'], [6] = L['SNL_DT_RAID_25_HEROIC'],
} or {
	[250] = L['SNL_RAID_WORLD'], [17] = L['SNL_RAID_FINDER'],
	[14] = L['SNL_RAID_NORMAL'], [15] = L['SNL_RAID_HEROIC'], [16] = L['SNL_RAID_MYTHIC'],
}

Progress.difficulties = mists and { 3, 4, 5, 6 } or { 250, 17, 14, 15, 16 }
Progress.description = mists and L['SNL_DT_RAID_MISTS_DESC'] or L['SNL_DT_RAID_DESC']
Progress.shiftHint = L['SNL_DT_RAID_KILLS']
Progress.unavailable = L['SNL_DT_RAID_UNAVAILABLE']

function Progress:SupportsDifficulty(ids, mode)
	if ids then
		for _, id in ipairs(ids) do
			if self.raids[id][mode] then return true end
		end
	end
end

-- A new season can drop a difficulty, such as World, from the entire raid list.
function Progress:SelectedDifficulty(ids)
	local mode = E.db.snl.dt.raidprogress.difficulty
	return mode ~= 0 and self:SupportsDifficulty(ids, mode) and mode or 0
end

function Progress:RaidName(id)
	local title = EJ_GetInstanceInfo and EJ_GetInstanceInfo(id)
	return Text(title) or L['SNL_DT_RAID'] .. ' ' .. id
end

function Progress:DifficultyName(id)
	if id == 17 and _G.RAID_FINDER then return _G.RAID_FINDER end
	local title = GetDifficultyInfo(id)
	return Text(title) or L['SNL_DT_RAID_DIFFICULTY'] .. ' ' .. id
end

function Progress:BossName(id)
	if EJ_GetEncounterInfo then
		local title = Text(EJ_GetEncounterInfo(id))
		-- The other faction has a separate Galakras journal entry.
		if not title and mists and id == 868 then title = Text(EJ_GetEncounterInfo(881)) end
		if title then return title end
	end
	return L['SNL_DT_UNAVAILABLE']
end

function Progress:ReadDifficulty(ids, difficulty, details, statistic)
	local result = { killed = 0, total = 0 }
	for _, id in ipairs(ids) do
		local stats = self.raids[id][difficulty]
		if stats then
			local row = details and { killed = 0, total = #stats }
			result.total = result.total + #stats
			for i, stat in ipairs(stats) do
				local count = self:KillCount(stat, statistic)
				if row then row[i] = count end
				if not count then
					result.unknown = true
					if row then row.unknown = true end
				elseif count > 0 then
					result.killed = result.killed + 1
					if row then row.killed = row.killed + 1 end
				end
			end
			if row then result[id] = row end
		end
	end
	if result.total > 0 then return result end
end

function Progress:Read(ids, hover, bosses)
	local difficulty, results = self:SelectedDifficulty(ids), {}
	local all = hover and not bosses and E.db.snl.dt.raidprogress.allDifficulties
	-- Stop at the highest recorded kill unless the tooltip needs all modes.
	for i = #self.difficulties, 1, -1 do
		local mode = self.difficulties[i]
		if difficulty == 0 or mode == difficulty or all then
			local result = self:ReadDifficulty(ids, mode, hover)
			results[mode] = result
			if difficulty == 0 and result and result.killed > 0 then
				difficulty = mode
			end
		end
	end
	if difficulty == 0 then difficulty = self.normal end
	local selected = results[difficulty]
	if selected then
		selected.mode = difficulty
		selected.title = self:DifficultyName(difficulty)
		selected.label = mists and self.compact[difficulty]
	end
	return selected, results
end

function Progress:AddRows(ids, selected, results, bosses, color)
	local tooltip = DT.tooltip
	local all = E.db.snl.dt.raidprogress.allDifficulties
	for index, id in ipairs(ids) do
		local row = selected[id]
		if bosses and row then
			if index == 1 or not mists then tooltip:AddLine(' ') end
			self:AddProgress('|cffffcc00' .. self:RaidName(id) .. '|r', row)
			-- Ra-den is the last journal entry, but only Heroic has a counter.
			for i = 1, row.total do
				local boss = self.raids[id].bosses[i]
				local count = row[i]
				local shade = count and count > 0 and '|cff4dff4d' or '|cffaaaaaa'
				tooltip:AddDoubleLine(self:BossName(boss), shade .. (count or '?') .. '|r', 1, 1, 1, 1, 1, 1)
			end
		elseif not bosses and (row or all) then
			tooltip:AddLine(' ')
			tooltip:AddLine(self:RaidName(id))
			for _, mode in ipairs(self.difficulties) do
				local entry = results[mode] and results[mode][id]
				if entry and (mode == selected.mode or all) then
					local label = self:DifficultyName(mode)
					self:AddProgress(mode == selected.mode and color .. label .. '|r' or label, entry)
				end
			end
		end
	end
end
