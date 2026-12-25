local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel
local Integer, Number, Text = T.IsPublicInteger, T.IsPublicNumber, T.PublicText

local abs, format, min = math.abs, string.format, math.min
local GetMapInfo = C_Map and C_Map.GetMapInfo
local providers = { BLIZZARD = 'Blizzard', TOMTOM = 'TomTom' }
local tomtomPin, listening

local function GetTomTom()
	local addon = _G.TomTom
	if type(addon) == 'table' and addon.AddWaypoint and addon.RemoveWaypoint and addon.IsValidWaypoint and addon.WaypointExists then
		return addon
	end
end

function LP:HasWaypointProvider(mode)
	return ((mode == 'BLIZZARD' or mode == 'AUTO') and self.CanPinMap ~= nil)
		or ((mode == 'TOMTOM' or mode == 'AUTO') and GetTomTom() ~= nil)
end

function LP:GetWaypointProvider(mapID, x, y)
	if not Integer(mapID, 1, 2147483647) or not Number(x, 0, 1) or not Number(y, 0, 1) or (x == 0 and y == 0) then return end
	local mode = self.db.travel.waypointProvider
	if (mode == 'AUTO' or mode == 'BLIZZARD') and self.CanPinMap and self:CanPinMap(mapID) then
		return 'BLIZZARD'
	elseif (mode == 'AUTO' or mode == 'TOMTOM') and GetTomTom() then
		return 'TOMTOM'
	end
end

-- TomTom validates by map, coordinates and title. Forget the handle as soon
-- as it is removed, even if another addon later creates an identical pin.
local function WaypointRemoved(_, uid)
	if tomtomPin and tomtomPin.uid == uid then tomtomPin = nil end
end

local function CurrentPin(provider)
	if provider == 'BLIZZARD' then return LP:GetMapPin() end
	if not tomtomPin then return end
	local addon = GetTomTom()
	if not addon or addon ~= tomtomPin.owner then return false end
	local ok, valid = pcall(addon.IsValidWaypoint, addon, tomtomPin.uid)
	if not ok or E:IsSecretValue(valid) then return false end
	if not valid then tomtomPin = nil end
	return tomtomPin
end

-- Only keep the handle returned for our own session pin. TomTom can also
-- return an existing handle for an identical map, position and title.
local function ApplyTomTomPin(target)
	local addon = GetTomTom()
	if not addon then return false end
	local uid
	if target then
		local title = 'S&L - ' .. target.name
		local ok, exists = pcall(addon.WaypointExists, addon, target.mapID, target.x, target.y, title)
		if not ok or E:IsSecretValue(exists) or exists then return false end
		local options = { title = title, source = 'ElvUI_ShadowLight', persistent = false, silent = true }
		-- A pin at our feet would immediately count as reached. Entrances
		-- follow TomTom's own arrow and arrival settings.
		if target.here then options.crazy, options.cleardistance = false, 0 end
		ok, uid = pcall(addon.AddWaypoint, addon, target.mapID, target.x, target.y, options)
		if not ok or E:IsSecretValue(uid) or type(uid) ~= 'table' then return false end
	end
	if tomtomPin then
		local ok, removed = pcall(addon.RemoveWaypoint, addon, tomtomPin.uid)
		if not ok or E:IsSecretValue(removed) or removed == false then
			if uid then pcall(addon.RemoveWaypoint, addon, uid) end
			return false
		end
	end
	if target then
		target.owner, target.uid = addon, uid
		if addon.RegisterCallback and listening ~= addon and pcall(addon.RegisterCallback, LP, 'WaypointRemoved', WaypointRemoved) then
			listening = addon
		end
	end
	tomtomPin = target
	return true
end

local function SamePosition(a, b)
	return a.mapID == b.mapID and abs(a.x - b.x) < 0.000001 and abs(a.y - b.y) < 0.000001
end

local function PinLabel(pin)
	local info = not pin.name and GetMapInfo and GetMapInfo(pin.mapID)
	local name = pin.name or (not E:IsSecretValue(info) and info and Text(info.name)) or UNKNOWN
	return format('%s (%.1f, %.1f)', name, pin.x * 100, pin.y * 100)
end

local function ApplyPin(provider, target)
	local success
	if provider == 'BLIZZARD' then
		success = LP:ApplyMapPin(target)
	else
		success = ApplyTomTomPin(target)
	end
	if not success then
		SNL:Print(L['SNL_LOCATION_WAYPOINT_FAILED'], 'warning')
	elseif target then
		SNL:Print(format(L['SNL_LOCATION_WAYPOINT_SET'], providers[provider], PinLabel(target)), 'info')
	end
end

local function ConfirmPin(_, request)
	local db, provider, target = LP.db, request.provider, request.target
	if InCombatLockdown() or db ~= request.profile or not db.enable or not db.travel.enable
		or db.travel.waypointProvider ~= request.mode or not LP:HasWaypointProvider(provider) then return end
	if target and LP:GetWaypointProvider(target.mapID, target.x, target.y) ~= provider then return end
	-- A player or another addon may have changed the pin while the dialog was open.
	local previous, current = request.previous, CurrentPin(provider)
	if current and current.uid == previous.uid and SamePosition(current, previous) then
		ApplyPin(provider, target)
	else
		SNL:Print(L['SNL_LOCATION_WAYPOINT_CHANGED'], 'warning')
	end
end

local function RequestPin(provider, target)
	if InCombatLockdown() or not LP.db.enable or not LP.db.travel.enable or not provider then return end
	local previous = CurrentPin(provider)
	if previous == false then
		SNL:Print(L['SNL_LOCATION_WAYPOINT_FAILED'], 'warning')
	elseif not previous then
		if target then ApplyPin(provider, target) end
	elseif not target or not SamePosition(previous, target) or (previous.uid and previous.name ~= target.name) then
		E.PopupDialogs.SNL_LOCATION_WAYPOINT = E.PopupDialogs.SNL_LOCATION_WAYPOINT or {
			text = '%s', button1 = YES, button2 = NO, OnAccept = ConfirmPin,
			timeout = 0, whileDead = 1, hideOnEscape = true,
		}
		local message = target and format(L['SNL_LOCATION_WAYPOINT_REPLACE'], providers[provider], PinLabel(previous), PinLabel(target))
			or format(L['SNL_LOCATION_WAYPOINT_REMOVE'], providers[provider], PinLabel(previous))
		E:StaticPopup_Show('SNL_LOCATION_WAYPOINT', message, nil, {
			profile = LP.db, mode = LP.db.travel.waypointProvider, provider = provider, target = target, previous = previous,
		})
	end
end

function LP:MarkCurrentLocation()
	local map = self:GetLocationSnapshot()
	local name = Text(map.realZoneText) or Text(map.zoneText) or Text(map.name) or UNKNOWN
	RequestPin(self:GetWaypointProvider(map.mapID, map.x, map.y), { mapID = map.mapID, x = map.x, y = map.y, name = name, here = true })
end

local function AddEntrance(menu, row, provider)
	local coords = format('%.1f, %.1f', row.x * 100, row.y * 100)
	menu[#menu + 1] = {
		text = row.name, detail = coords,
		TooltipText = row.name .. '\n' .. (row.area or UNKNOWN) .. ' (' .. coords .. ')\n' .. providers[provider],
		func = function()
			RequestPin(LP:GetWaypointProvider(row.mapID, row.x, row.y), { mapID = row.mapID, x = row.x, y = row.y, name = row.name })
		end,
	}
end

local function AddClear(menu, provider)
	local pin = CurrentPin(provider)
	if pin then
		menu[#menu + 1] = {
			text = format(L['SNL_LOCATION_WAYPOINT_CLEAR'], providers[provider]), TooltipText = PinLabel(pin),
			func = function() RequestPin(provider) end,
		}
	end
end

function LP:AddWaypointRows(menu)
	local map, options = self:GetLocationSnapshot(), self.db.tooltip
	local provider = self:GetWaypointProvider(map.mapID, map.x, map.y)
	local start = #menu
	if provider then
		menu[#menu + 1] = {
			text = L['SNL_LOCATION_WAYPOINT_HERE'], detail = providers[provider],
			func = function() LP:MarkCurrentLocation() end,
		}
	end

	-- Tooltip visibility shouldn't prevent access to recommended entrances.
	if not options.enable or not options.dungeons or not options.entrances then
		options = { zones = false, dungeons = true, entrances = true, limit = options.limit }
	end
	local _, dungeons = self:GetLocationRecommendations(map, options)
	local header = false
	for i = 1, min(dungeons and #dungeons or 0, options.limit) do
		local row = dungeons[i]
		local destination = self:GetWaypointProvider(row.mapID, row.x, row.y)
		if destination then
			if not header then
				menu[#menu + 1] = { text = L['SNL_LOCATION_WAYPOINT_ENTRANCES'], title = true, nohighlight = true }
				header = true
			end
			AddEntrance(menu, row, destination)
		end
	end
	local mode = self.db.travel.waypointProvider
	if self.CanPinMap and (mode == 'AUTO' or mode == 'BLIZZARD') then AddClear(menu, 'BLIZZARD') end
	if tomtomPin and GetTomTom() then AddClear(menu, 'TOMTOM') end
	if #menu == start then
		menu[#menu + 1] = { text = L['SNL_LOCATION_WAYPOINT_EMPTY'], nohighlight = true }
	end
end
