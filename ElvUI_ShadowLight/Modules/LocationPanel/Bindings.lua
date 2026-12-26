local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel
local Text = T.PublicText

local _G, format = _G, string.format
local OpenWorldMap, ToggleFrame = C_Map and C_Map.OpenWorldMap, ToggleFrame
local IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown = IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown
local ChooseBoxForSend = ChatFrameUtil and ChatFrameUtil.ChooseBoxForSend or ChatEdit_ChooseBoxForSend
local ActivateChat = ChatFrameUtil and ChatFrameUtil.ActivateChat or ChatEdit_ActivateChat

LP.PanelActions = {
	{ key = 'map', name = L['SNL_LOCATION_HINT_MAP'] },
	{ key = 'travel', name = L['SNL_LOCATION_HINT_TRAVEL'] },
	{ key = 'options', name = L['SNL_LOCATION_HINT_OPTIONS'] },
	{ key = 'link', name = L['SNL_LOCATION_HINT_LINK'] },
	{ key = 'waypoint', name = L['SNL_LOCATION_WAYPOINT_HERE'] },
}

local buttons = {
	LeftButton = L['SNL_DT_CURRENCY_HINT_LEFT'],
	RightButton = L['SNL_DT_CURRENCY_HINT_RIGHT'],
	MiddleButton = L['SNL_LOCATION_HINT_MIDDLE'],
	Button4 = KEY_BUTTON4 or L['SNL_LOCATION_BUTTON4'],
	Button5 = KEY_BUTTON5 or L['SNL_LOCATION_BUTTON5'],
}
local modifiers = {
	[''] = '',
	['SHIFT-'] = L['SNL_LOCATION_HINT_SHIFT'] .. ' + ',
	['CTRL-'] = L['SNL_LOCATION_HINT_CTRL'] .. ' + ',
	['ALT-'] = L['SNL_LOCATION_HINT_ALT'] .. ' + ',
}
LP.BindingNames, LP.BindingOrder = { NONE = NONE or L['None'] }, { 'NONE' }
for _, prefix in ipairs({ '', 'SHIFT-', 'CTRL-', 'ALT-' }) do
	for _, button in ipairs({ 'LeftButton', 'RightButton', 'MiddleButton', 'Button4', 'Button5' }) do
		local key = prefix .. button
		LP.BindingNames[key] = modifiers[prefix] .. buttons[button]
		LP.BindingOrder[#LP.BindingOrder + 1] = key
	end
end

local function BoundAction(button)
	if not buttons[button] then return end
	local shift, ctrl, alt = IsShiftKeyDown(), IsControlKeyDown(), IsAltKeyDown()
	if (shift and ctrl) or (shift and alt) or (ctrl and alt) then return end
	local prefix = shift and 'SHIFT-' or ctrl and 'CTRL-' or alt and 'ALT-' or ''
	local binding = prefix .. button
	for _, action in ipairs(LP.PanelActions) do
		if LP.db.bindings[action.key] == binding then return action.key end
	end
end

function LP:CanUsePanelAction(key, map, x, y)
	if key == 'map' then return true end
	if key == 'link' then
		return ChooseBoxForSend and ActivateChat and x ~= '-' and y ~= '-' and (Text(map.realZoneText) or Text(map.zoneText))
	end
	if InCombatLockdown() then return false end
	if key == 'options' then return true end
	if not self.db.travel.enable then return false end
	if key == 'waypoint' then return self:GetWaypointProvider(map.mapID, map.x, map.y) end
	return key == 'travel'
end

local function LinkPosition(map, x, y)
	local edit = ChooseBoxForSend()
	if E:IsSecretValue(edit) or not edit or type(edit.Insert) ~= 'function' then return end
	local zone = Text(map.realZoneText) or map.zoneText
	local sub = Text(map.subZoneText)
	local location = sub and sub ~= zone and zone .. ': ' .. sub or zone
	ActivateChat(edit)
	edit:Insert(format('%s (%s, %s)', location, x, y))
end

-- The zone and both coordinate frames share this OnMouseUp handler.
function LP:OnClick(button)
	if not LP.db or not LP.db.enable or LP.hidden then return end
	local key = BoundAction(button)
	if not key then return end
	local map, x, y = LP:GetLocationSnapshot()
	if not LP:CanUsePanelAction(key, map, x, y) then return end
	LP.HideLocationTooltip()
	if key == 'map' then
		if E.ToggleWorldMap then return E:ToggleWorldMap() end
		-- ElvUI 16.04 predates the map helper.
		if E:AlertCombat() then return end
		local frame = _G.WorldMapFrame
		if OpenWorldMap and (not frame or not frame:IsShown()) then
			OpenWorldMap()
		elseif frame then
			ToggleFrame(frame)
		end
	elseif key == 'travel' then
		LP:PopulateDropdown(true)
	elseif key == 'link' then
		LinkPosition(map, x, y)
	elseif key == 'options' then
		E:ToggleOptions('snl,modules,locPanel')
	elseif key == 'waypoint' then
		LP:MarkCurrentLocation()
	end
end
