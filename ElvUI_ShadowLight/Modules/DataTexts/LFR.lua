local SNL, T, E, _, _, P = unpack(ElvUI_ShadowLight)
local DTP = SNL.Datatexts

local Integer = T.IsPublicInteger

function DTP:IsRaidFinderSupported()
	return type(_G.GetNumRFDungeons) == 'function' and type(_G.GetRFDungeonInfo) == 'function' and type(_G.GetLFGDungeonNumEncounters) == 'function' and type(_G.GetLFGDungeonEncounterInfo) == 'function'
end

local function ReadWing(id, name, showBosses)
	local row = { name = name, state = 'unknown' }
	local total = GetLFGDungeonNumEncounters(id)
	if not Integer(total, 1, 32) then
		return row
	end

	local killed, complete = 0, true
	if showBosses then
		row.bosses = {}
	end
	for index = 1, total do
		local bossName, _, dead = GetLFGDungeonEncounterInfo(id, index)
		if DTP:IsPublic(bossName) and type(bossName) == 'string' and bossName ~= '' and DTP:IsPublic(dead) and type(dead) == 'boolean' then
			if showBosses then
				row.bosses[#row.bosses + 1] = { name = bossName, killed = dead }
			end
			if dead then
				killed = killed + 1
			end
		else
			complete = false
		end
	end
	if complete then
		row.state, row.killed, row.total = 'ready', killed, total
	end
	return row
end

function DTP:GetRaidFinderLockouts()
	local config = E.db.snl.lfr
	local result = { state = 'disabled', wings = {}, more = 0 }
	if not config.enabled then
		return result
	end
	if not self:IsRaidFinderSupported() then
		result.state = 'unsupported'
		return result
	end

	local count = GetNumRFDungeons()
	if not Integer(count, 0, 512) then
		result.state = 'unavailable'
		return result
	end

	local limit = config.maxRows
	if type(limit) ~= 'number' or limit ~= limit then
		limit = P.snl.lfr.maxRows
	end
	limit = math.floor(math.max(3, math.min(30, limit)))
	result.state = 'ready'
	local seen = {}
	for index = 1, count do
		local id, name = GetRFDungeonInfo(index)
		if not Integer(id, 1, 2147483647) or not self:IsPublic(name) or type(name) ~= 'string' or name == '' then
			result.state = 'partial'
		elseif not seen[id] then
			seen[id] = true
			if #result.wings < limit then
				result.wings[#result.wings + 1] = ReadWing(id, name, config.showBosses)
			else
				result.more = result.more + 1
			end
		end
	end
	return result
end
