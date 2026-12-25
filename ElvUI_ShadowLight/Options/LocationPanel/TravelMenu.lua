local SNL, _, E, L, _, P = unpack(ElvUI_ShadowLight)
local LP, ACH = SNL.LocationPanel, E.Libs.ACH

local function Disabled(info)
	local db = E.db.snl.locationPanel
	local key = info[#info]
	if not db.enable then return true end
	if key == 'enable' or key == 'travel' then return false end
	if not db.travel.enable then return true end
	if key == 'customWidthValue' then return db.travel.widthMode ~= 'CUSTOM' end
	if key == 'customColor' then return db.travel.colorType ~= 'CUSTOM' end
	if key == 'cooldownColor' or key == 'cdFormat' then return db.travel.cooldownMode == 'HIDE' end
end

local function Color(name, order)
	return ACH:Color(name, nil, order, nil, nil, function(info)
		local key = info[#info]
		local c, d = E.db.snl.locationPanel.travel[key], P.snl.locationPanel.travel[key]
		return c.r, c.g, c.b, nil, d.r, d.g, d.b
	end, function(info, r, g, b)
		local c = E.db.snl.locationPanel.travel[info[#info]]
		c.r, c.g, c.b = r, g, b
		LP:ForUpdateAll()
	end, Disabled)
end

function LP:TravelOptions(get, set)
	local C = unpack(E.Config)
	local group = ACH:Group(L['SNL_LOCATION_MENU'], nil, 50, nil, get, set, Disabled)
	local args = group.args
	args.enable = ACH:Toggle(L['Enable'], L['SNL_LOCATION_MENU_DESC'], 1)
	if GetBindLocation then
		args.showBind = ACH:Toggle(L['Hearthstone Location'], nil, 2)
	end
	local providers = { NONE = NONE or L['None'], AUTO = L['SNL_LOCATION_AUTO'], TOMTOM = 'TomTom' }
	if LP.CanPinMap then providers.BLIZZARD = 'Blizzard' end
	args.waypointProvider = ACH:Select(L['SNL_LOCATION_WAYPOINT_PROVIDER'], L['SNL_LOCATION_WAYPOINT_DESC'], 3, providers)
	args.waypointHelp = ACH:Description(L['SNL_LOCATION_WAYPOINT_REQUIRES'], 4)
	args.waypointHelp.hidden = function()
		local travel = E.db.snl.locationPanel.travel
		return not travel.enable or travel.waypointProvider == 'NONE' or LP:HasWaypointProvider(travel.waypointProvider)
	end

	args.layout = ACH:Header(L['SNL_LOCATION_LAYOUT'], 10)
	args.widthMode = ACH:Select(L['Width'], nil, 11, {
		AUTO = L['SNL_LOCATION_FIT'], PANEL = L['SNL_LOCATION_MATCH'], CUSTOM = CUSTOM,
	})
	args.customWidthValue = ACH:Range(L['Custom Width'], nil, 12, { min = 100, max = math.ceil(E.screenWidth), step = 1 })
	args.direction = ACH:Select(L['SNL_LOCATION_DIRECTION'], nil, 13, {
		AUTO = L['SNL_LOCATION_AUTO'], UP = L['SNL_LOCATION_ABOVE'], DOWN = L['SNL_LOCATION_BELOW'],
	})
	args.justify = ACH:Select(L['Justify Text'], nil, 14, { LEFT = L['Left'], CENTER = L['Middle'], RIGHT = L['Right'] })
	args.nameMode = ACH:Select(L['SNL_LOCATION_NAMES'], L['SNL_LOCATION_NAMES_DESC'], 15, {
		AUTO = L['SNL_LOCATION_AUTO'], FULL = L['SNL_LOCATION_FULL'], DESTINATION = L['SNL_LOCATION_DESTINATION'],
	})
	args.iconSize = ACH:Range(L['Icon Size'], nil, 16, { min = 10, max = 32, step = 1 })
	args.cropIcons = ACH:Toggle(L['SNL_LOCATION_CROP'], nil, 17)

	args.entries = ACH:Header(L['SNL_LOCATION_ENTRIES'], 20)
	args.font = ACH:SharedMediaFont(L['Font'], nil, 21)
	args.fontSize = ACH:Range(L['Font Size'], nil, 22, C.Values.FontSize)
	args.fontOutline = ACH:FontFlags(L['Font Outline'], nil, 23)
	args.colorType = ACH:Select(L['Color Type'], nil, 24, {
		DEFAULT = L['SNL_LOCATION_WHITE'], QUALITY = L['SNL_LOCATION_QUALITY'],
		CLASS = CLASS, VALUE = L['SNL_LOCATION_VALUE_COLOR'], CUSTOM = CUSTOM,
	})
	args.customColor = Color(L['Custom Color'], 25)
	args.headers = ACH:Header(L['SNL_LOCATION_HEADERS'], 30)
	args.headerFont = ACH:SharedMediaFont(L['Font'], nil, 31)
	args.headerFontSize = ACH:Range(L['Font Size'], nil, 32, C.Values.FontSize)
	args.headerFontOutline = ACH:FontFlags(L['Font Outline'], nil, 33)
	args.headerColor = Color(L['Color'], 34)
	args.cooldowns = ACH:Header(L['SNL_LOCATION_COOLDOWNS'], 40)
	args.cooldownMode = ACH:Select(L['Display Mode'], nil, 41, {
		SHOW = L['SNL_LOCATION_SHOW'], DIM = L['SNL_LOCATION_DIM'], HIDE = L['SNL_LOCATION_HIDE'],
	})
	args.cdFormat = ACH:Select(L['Cooldown Format'], nil, 42, function()
		local dd = SNL.Dropdowns
		return {
			TIME = dd:FormatCooldown(600),
			ICON_FIRST = dd:FormatCooldown(600, 'ICON_FIRST'),
			ICON_LAST = dd:FormatCooldown(600, 'ICON_LAST'),
		}
	end)
	args.cooldownColor = Color(L['Color'], 43)
	return group
end
