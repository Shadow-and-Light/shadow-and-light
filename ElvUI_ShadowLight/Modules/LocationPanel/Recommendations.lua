local SNL, T, E = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel
local Integer, Number, Text = T.IsPublicInteger, T.IsPublicNumber, T.PublicText

local min, sort = math.min, table.sort
local GetTime, GetRelativeDifficultyColor, GetRealZoneText = GetTime, GetRelativeDifficultyColor, GetRealZoneText
local GetLFDChoiceOrder, GetLFGDungeonInfo, IsLFGDungeonJoinable = GetLFDChoiceOrder, GetLFGDungeonInfo, IsLFGDungeonJoinable
local GetAvailableActivities = C_LFGList and C_LFGList.GetAvailableActivities
local GetActivityInfo = C_LFGList and C_LFGList.GetActivityInfoTable
local GetEntrances = C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap
local GetJournalID = C_EncounterJournal and C_EncounterJournal.GetInstanceForGameMap
local GetMapChildren = C_Map and C_Map.GetMapChildrenInfo
local GetMapInfo = C_Map and C_Map.GetMapInfo
local GetMapLevels = C_Map and C_Map.GetMapLevels
local mapType = Enum and Enum.UIMapType
local empty, withEntrances, withoutEntrances = {}, {}, {}

local function PublicTable(value)
	return not E:IsSecretValue(value) and type(value) == 'table' and value
end

local function ZoneLevels(id)
	if not Integer(id, 1, 2147483647) then return end
	if GetMapLevels then
		local low, high = GetMapLevels(id)
		if Integer(low, 1, 255) and Integer(high, low, 255) then return low, high end
	end

	local entry = LP.ClassicZones and LP.ClassicZones[id]
	if entry then return entry[1], entry[2] end
end

local function LevelText(low, high)
	local level = E.mylevel
	local range = low == high and tostring(low) or (low .. '-' .. high)
	if GetRelativeDifficultyColor and Integer(level, 1, 255) then
		-- Match the world map, where a zone entirely below the player is easier.
		local target = level < low and low or level > high and high - 2 or level
		local color = GetRelativeDifficultyColor(level, target)
		if color then return E:RGBToHex(color.r, color.g, color.b) .. range .. '|r' end
	end
	return range
end

function LP:GetZoneLevelText(mapID)
	local low, high = ZoneLevels(mapID)
	if low then return LevelText(low, high) end
end

local function MapName(id)
	if GetMapInfo and Integer(id, 1, 2147483647) then
		local info = PublicTable(GetMapInfo(id))
		if info then return Text(info.name) end
	end
end

local function AddDungeon(rows, seen, name, id, low, high)
	if not Text(name) or seen[name] or not Integer(low, 1, 255) or not Integer(high, low, 255) then return end
	id = Integer(id, 1, 2147483647) and id or nil
	-- A client-supplied range also supersedes a fallback when we're outside it.
	if id then seen[id] = true end
	if low > E.mylevel or high < E.mylevel then return end
	local entry = id and LP.ClassicDungeons and LP.ClassicDungeons[id]
	if entry and entry[6] and entry[6] ~= E.myfaction then return end
	local row = { name = name, low = low, levels = LevelText(low, high), id = id }
	if entry then
		row.area, row.mapID = MapName(entry[3]), entry[3]
		row.x, row.y = entry[4] / 100, entry[5] / 100
	end
	seen[name] = true
	rows[#rows + 1] = row
end

local function Dungeons()
	local rows, seen = {}, {}
	-- Queue ranges (returns 7 and 8) describe the intended levels better than
	-- the minimum level to enter the portal. Skip headers, random queues and raids.
	if GetLFDChoiceOrder and GetLFGDungeonInfo then
		for _, choice in ipairs(PublicTable(GetLFDChoiceOrder()) or empty) do
			if Integer(choice, 1, 2147483647) then
				local name, kind, subtype, minimum, maximum, _, low, high, _, _, _, _, _, _, _, _, _, _, _, _, _, id = GetLFGDungeonInfo(choice)
				if Integer(kind, 1, 1) and Integer(subtype, 1, 1) then
					if IsLFGDungeonJoinable and Integer(low, 0, 0) and Integer(high, 0, 0) then
						local _, available = IsLFGDungeonJoinable(choice)
						if not E:IsSecretValue(available) and available then low, high = minimum, maximum end
					end
					AddDungeon(rows, seen, name, id, low, high)
				end
			end
		end
	end

	-- Clients with the classic group finder publish suggestions on activities.
	if #rows == 0 and GetAvailableActivities and GetActivityInfo then
		for _, activity in ipairs(PublicTable(GetAvailableActivities(2)) or empty) do
			if Integer(activity, 1, 2147483647) then
				local info = PublicTable(GetActivityInfo(activity))
				if info then
					AddDungeon(rows, seen, info.fullName, info.mapID, info.minLevelSuggestion, info.maxLevelSuggestion)
				end
			end
		end
	end

	for id, entry in pairs(LP.ClassicDungeons or empty) do
		if not seen[id] and E.mylevel >= entry[1] and E.mylevel <= entry[2] then
			AddDungeon(rows, seen, GetRealZoneText(id), id, entry[1], entry[2])
		end
	end
	return rows
end

local function FindEntrances(mapID, zone, missing)
	for _, entry in ipairs(PublicTable(GetEntrances(mapID)) or empty) do
		if PublicTable(entry) then
			local journalID = entry.journalInstanceID
			local row = Integer(journalID, 1, 2147483647) and missing[journalID] or missing[Text(entry.name)]
			local position = PublicTable(entry.position)
			if row and not row.area and position and Number(position.x, 0, 1) and Number(position.y, 0, 1) then
				row.area, row.mapID = zone, mapID
				row.x, row.y = position.x, position.y
				missing[row.name] = nil
				if row.journalID then missing[row.journalID] = nil end
			end
		end
	end
end

local function AddZone(rows, seen, id, name, continent, current)
	local entry = LP.ClassicZones and LP.ClassicZones[id]
	if not name or seen[name] or (entry and entry[3] and entry[3] ~= E.myfaction) then return end
	local low, high = ZoneLevels(id)
	if low and low <= E.mylevel and E.mylevel <= high then
		seen[name] = true
		rows[#rows + 1] = { name = name, area = continent, nearby = current, low = low, levels = LevelText(low, high) }
	end
end

local function ByLevel(a, b)
	if a.nearby ~= b.nearby then return a.nearby end
	if a.low ~= b.low then return a.low > b.low end
	return a.name < b.name
end

local function ScanContinent(id, name, nearby, rows, seen, missing)
	local zones = PublicTable(GetMapChildren(id, mapType.Zone, true))
	for _, zone in ipairs(zones or empty) do
		if not rows and not next(missing) then break end
		if PublicTable(zone) and Integer(zone.mapID, 1, 2147483647) and Text(zone.name) and not seen[zone.mapID] then
			seen[zone.mapID] = true
			if rows then AddZone(rows, seen, zone.mapID, zone.name, name, nearby) end
			if next(missing) then FindEntrances(zone.mapID, zone.name, missing) end
		end
	end
end

local function BuildLists(current, continent, options)
	local rows, seen, missing = options.zones and {}, {}, {}
	local dungeons = options.dungeons and Dungeons() or {}
	sort(dungeons, ByLevel)
	if options.entrances and GetEntrances then
		for i = 1, min(#dungeons, options.limit) do
			local row = dungeons[i]
			if not row.area then
				missing[row.name] = row
				if row.id and GetJournalID then
					local journalID = GetJournalID(row.id)
					if Integer(journalID, 1, 2147483647) then
						row.journalID, missing[journalID] = journalID, row
					end
				end
			end
		end
	end

	if GetMapChildren and mapType and current and (rows or next(missing)) then
		ScanContinent(current, continent or MapName(current), true, rows, seen, missing)
	end
	-- Stop at the current continent if it already fills both sections.
	local otherZones = rows and #rows < options.limit and rows
	if GetMapChildren and mapType and (otherZones or next(missing)) then
		-- Classic Era starts its map hierarchy at Azeroth. Other clients include
		-- additional worlds, such as Outland, under the cosmic map.
		local continents = PublicTable(GetMapChildren(E.Classic and 947 or 946, mapType.Continent, true))
		if not E.Classic and (not continents or #continents == 0) then
			continents = PublicTable(GetMapChildren(947, mapType.Continent, true))
		end
		for _, area in ipairs(continents or empty) do
			if not otherZones and not next(missing) then break end
			if PublicTable(area) and Integer(area.mapID, 1, 2147483647) and area.mapID ~= current then
				ScanContinent(area.mapID, Text(area.name), false, otherZones, seen, missing)
			end
		end
	end

	if rows and #rows < options.limit and LP.ClassicZones and GetMapInfo then
		for id, levels in pairs(LP.ClassicZones) do
			if not seen[id] and levels[1] <= E.mylevel and E.mylevel <= levels[2] then
				local zone = PublicTable(GetMapInfo(id))
				if zone and Integer(zone.parentMapID, 1, 2147483647) then
					AddZone(rows, seen, id, Text(zone.name), MapName(zone.parentMapID), zone.parentMapID == current)
				end
			end
		end
	end
	if rows then sort(rows, ByLevel) end
	return rows, dungeons
end

-- Collect suggestions on hover or when opening Waypoints. Reuse them across the panels and
-- periodically recheck scaling, group finder data and map availability.
function LP:GetLocationRecommendations(map, options)
	if not Integer(E.mylevel, 1, 255) then return end
	-- The menu may need entrances even when the tooltip omits them.
	local cache = options.dungeons and options.entrances and withEntrances or withoutEntrances
	local current = Integer(map.continentMapID, 1, 2147483647) and map.continentMapID or nil
	local now = GetTime()
	if cache.level ~= E.mylevel or cache.continent ~= current or cache.limit ~= options.limit
		or cache.zones ~= options.zones or cache.dungeons ~= options.dungeons
		or cache.entrances ~= options.entrances or now >= cache.refresh then
		cache.zoneList, cache.dungeonList = BuildLists(current, Text(map.continentName), options)
		cache.level, cache.continent, cache.refresh = E.mylevel, current, now + 60
		cache.zones, cache.dungeons = options.zones, options.dungeons
		cache.limit, cache.entrances = options.limit, options.entrances
	end
	return cache.zoneList, cache.dungeonList
end
