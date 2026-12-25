local SNL, T, E = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel

local CanSetUserWaypointOnMap = C_Map and C_Map.CanSetUserWaypointOnMap
local GetUserWaypoint = C_Map and C_Map.GetUserWaypoint
local HasUserWaypoint = C_Map and C_Map.HasUserWaypoint
local SetUserWaypoint = C_Map and C_Map.SetUserWaypoint
local ClearUserWaypoint = C_Map and C_Map.ClearUserWaypoint
local CreateFromCoordinates = UiMapPoint and UiMapPoint.CreateFromCoordinates
local IsSuperTrackingUserWaypoint = C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint
local SetSuperTrackedUserWaypoint = C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint

if not (CanSetUserWaypointOnMap and GetUserWaypoint and SetUserWaypoint and ClearUserWaypoint and CreateFromCoordinates) then return end

function LP:CanPinMap(mapID)
	local allowed = CanSetUserWaypointOnMap(mapID)
	return not E:IsSecretValue(allowed) and allowed == true
end

-- nil means there is no pin. Never overwrite an unreadable one.
function LP:GetMapPin()
	local point = GetUserWaypoint()
	if E:IsSecretValue(point) then return false end
	if not point then
		local exists = HasUserWaypoint and HasUserWaypoint()
		if E:IsSecretValue(exists) or exists then return false end
		return
	end
	local pos = point.position
	if E:IsSecretValue(pos) or not pos or not T.IsPublicInteger(point.uiMapID, 1, 2147483647)
		or not T.IsPublicNumber(pos.x, 0, 1) or not T.IsPublicNumber(pos.y, 0, 1) then return false end
	return { mapID = point.uiMapID, x = pos.x, y = pos.y }
end

function LP:ApplyMapPin(target)
	if target then
		local placed = SetUserWaypoint(CreateFromCoordinates(target.mapID, target.x, target.y))
		if E:IsSecretValue(placed) or not placed then return false end
		if SetSuperTrackedUserWaypoint then SetSuperTrackedUserWaypoint(true) end
	else
		local tracked = IsSuperTrackingUserWaypoint and IsSuperTrackingUserWaypoint()
		ClearUserWaypoint()
		if SetSuperTrackedUserWaypoint and not E:IsSecretValue(tracked) and tracked then
			SetSuperTrackedUserWaypoint(false)
		end
	end
	return true
end
