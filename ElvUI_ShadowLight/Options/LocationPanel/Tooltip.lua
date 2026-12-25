local SNL, _, E, L = unpack(ElvUI_ShadowLight)
local LP, ACH = SNL.LocationPanel, E.Libs.ACH

local function Get(info)
	return E.db.snl.locationPanel.tooltip[info[#info]]
end

local function Set(info, value)
	E.db.snl.locationPanel.tooltip[info[#info]] = value
end

local function Disabled(info)
	local db, key = E.db.snl.locationPanel, info[#info]
	if not db.enable then return true end
	if key == 'enable' or key == 'tooltip' then return false end
	if not db.tooltip.enable then return true end
	if key == 'entrances' then return not db.tooltip.dungeons end
	if key == 'limit' then return not (db.tooltip.zones or db.tooltip.dungeons) end
end

function LP:TooltipOptions()
	local group = ACH:Group(L['Tooltip'], nil, 40, nil, Get, Set, Disabled)
	local args = group.args
	args.enable = ACH:Toggle(L['Enable'], nil, 1)
	args.hideHints = ACH:Toggle(L['Hide Hints'], nil, 2)
	args.current = ACH:Header(L['Location Panel'], 10)
	args.zone = ACH:Toggle(L['SNL_LOCATION_ZONE'], nil, 11)
	args.subzone = ACH:Toggle(L['SNL_LOCATION_SUBZONE'], nil, 12)
	args.continent = ACH:Toggle(L['SNL_LOCATION_CONTINENT'], nil, 13)
	args.levels = ACH:Toggle(L['SNL_LOCATION_LEVELS'], nil, 14)
	args.territory = ACH:Toggle(L['SNL_LOCATION_TERRITORY'], nil, 15)
	args.coordinates = ACH:Toggle(L['Coordinates'], nil, 16)
	args.hearthstone = ACH:Toggle(L['Hearthstone Location'], nil, 17)
	args.recommendations = ACH:Header(L['SNL_LOCATION_RECOMMENDATIONS'], 20)
	args.zones = ACH:Toggle(L['SNL_LOCATION_RECOMMENDED_ZONES'], nil, 21)
	args.dungeons = ACH:Toggle(L['SNL_LOCATION_RECOMMENDED_DUNGEONS'], nil, 22)
	args.entrances = ACH:Toggle(L['SNL_LOCATION_ENTRANCES'], nil, 23)
	args.limit = ACH:Range(L['SNL_LOCATION_LIMIT'], nil, 24, { min = 1, max = 10, step = 1 })
	return group
end
