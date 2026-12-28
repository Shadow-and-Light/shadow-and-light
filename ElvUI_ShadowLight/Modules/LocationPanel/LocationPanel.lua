local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel
local Number, Text = T.IsPublicNumber, T.PublicText

local format, max, min, ceil = format, math.max, math.min, math.ceil
local CreateFrame = CreateFrame
local IsInInstance, GetInstanceInfo, GetDifficultyInfo = IsInInstance, GetInstanceInfo, GetDifficultyInfo
local C_Garrison_IsPlayerInGarrison = C_Garrison and C_Garrison.IsPlayerInGarrison
local C_PvP_GetZonePVPInfo = C_PvP and C_PvP.GetZonePVPInfo or GetZonePVPInfo
local UNKNOWN = UNKNOWN

LP.classHall = E.Retail and C_Garrison_IsPlayerInGarrison and Enum and Enum.GarrisonType and Enum.GarrisonType.Type_7_0

local formats = { ['%.0f'] = true, ['%.1f'] = true, ['%.2f'] = true }
local emptyMap = {}

function LP:GetLocationSnapshot()
	local map = E.MapInfo
	if E:IsSecretValue(map) or type(map) ~= 'table' then
		return emptyMap, '-', '-'
	end
	local pattern = formats[LP.db.coords.format] and LP.db.coords.format or '%.0f'
	local x = Number(map.x, 0, 1) and format(pattern, map.x * 100) or '-'
	local y = Number(map.y, 0, 1) and format(pattern, map.y * 100) or '-'
	return map, x, y
end

function LP:GetLocationNames(map)
	local zone = Text(map.zoneText) or Text(map.realZoneText)
	local sub = Text(map.subZoneText)
	if sub and sub == zone then
		zone = Text(map.realZoneText) or zone
	end
	return zone, sub ~= zone and sub or nil
end

LP.ReactionColors = {
	['sanctuary'] = { r = 0.41, g = 0.8, b = 0.94 },
	['arena'] = { r = 1, g = 0.1, b = 0.1 },
	['friendly'] = { r = 0.1, g = 1, b = 0.1 },
	['hostile'] = { r = 1, g = 0.1, b = 0.1 },
	['contested'] = { r = 1, g = 0.7, b = 0.10 },
	['combat'] = { r = 1, g = 0.1, b = 0.1 },
}

local function Color(kind, custom, reaction)
	local color
	if kind == 'REACTION' then
		color = reaction
	elseif kind == 'CUSTOM' then
		color = custom
	elseif kind == 'CLASS' then
		color = E.myClassColor
	elseif kind == 'VALUE' then
		color = E.media.rgbvaluecolor
	end
	if color then
		return color.r, color.g, color.b
	end
	return 1, 1, 1
end

local function ColoredText(text, kind, custom, reaction)
	if not text then return end
	local r, g, b = Color(kind, custom, reaction)
	if r == 1 and g == 1 and b == 1 then return text end
	return E:RGBToHex(r, g, b) .. text .. '|r'
end

-- Instance information changes on transitions, not as the player moves.
function LP:UpdateInstance()
	LP.levelMap, LP.instanceName, LP.instanceDifficulty = nil, nil, nil
	local inside, kind = IsInInstance()
	LP.inInstance = not E:IsSecretValue(inside) and inside == true
	if not LP.inInstance or not LP.db.showInstance or E:IsSecretValue(kind) or (kind ~= 'party' and kind ~= 'raid') then
		return
	end
	local name, _, id, difficulty = GetInstanceInfo()
	LP.instanceName, LP.instanceDifficulty = Text(name), Text(difficulty)
	if not LP.instanceDifficulty and T.IsPublicInteger(id, 1, 2147483647) then
		LP.instanceDifficulty = Text(GetDifficultyInfo(id))
	end
end

local function LocationText(map, reaction)
	local db = LP.db
	local zone, sub = LP:GetLocationNames(map)
	if LP.instanceName or (LP.instanceDifficulty and zone) then
		local name = LP.instanceName or zone
		local title = ColoredText(name, db.colorType, db.customColor, reaction)
		if LP.instanceDifficulty and LP.instanceDifficulty ~= name then
			title = title .. ' (' .. ColoredText(LP.instanceDifficulty, db.subzoneColorType, db.subzoneCustomColor, reaction) .. ')'
		end
		return title
	end

	zone = ColoredText(zone, db.colorType, db.customColor, reaction)
	sub = ColoredText(sub, db.subzoneColorType, db.subzoneCustomColor, reaction)
	local display
	if zone and sub and db.display ~= 'ZONE' and db.display ~= 'SUBZONE' then
		local separator = db.separator == 'CUSTOM' and db.customSeparator:gsub('|', '||') or db.separator
		display = db.display == 'SUBZONE_ZONE' and sub .. separator .. zone or zone .. separator .. sub
	else
		display = (db.display == 'SUBZONE' and sub) or zone or sub or UNKNOWN
	end

	if db.showLevels and not LP.inInstance and T.IsPublicInteger(map.mapID, 1, 2147483647) then
		local level = T.IsPublicInteger(E.mylevel, 1, 255) and E.mylevel or nil
		if LP.levelMap ~= map.mapID or LP.playerLevel ~= level then
			LP.levelMap, LP.playerLevel = map.mapID, level
			LP.levelText = LP:GetZoneLevelText(map.mapID)
		end
		if LP.levelText then
			display = display .. ' ' .. LP.levelText
		end
	end
	return display
end

-- Clicks can dismiss the tooltip while the cursor is still over the panel.
local mouseOwner

local function UpdateAlpha()
	local visible = not LP.hidden and (not LP.db.mouseover or mouseOwner)
	LP.frame:SetAlpha(visible and 1 or 0)
end

local function OnEnter(owner)
	mouseOwner = owner
	if LP.db.mouseover then UpdateAlpha() end
	if LP.hidden or not LP.db.enable or (LP.Menu1 and (LP.Menu1:IsShown() or LP.Menu2:IsShown())) then return end
	LP.hovered = owner
	LP:ShowLocationTooltip(owner)
end

local function OnLeave(owner)
	if mouseOwner == owner then
		mouseOwner = nil
		if LP.db.mouseover then UpdateAlpha() end
	end
	LP.HideLocationTooltip(owner)
end

local function CreatePanel(name, parent)
	local frame = CreateFrame('Frame', name, parent, 'BackdropTemplate')
	frame:EnableMouse(true)
	frame:SetScript('OnMouseUp', LP.OnClick)
	frame:SetScript('OnEnter', OnEnter)
	frame:SetScript('OnLeave', OnLeave)
	frame.Text = frame:CreateFontString(nil, 'BORDER')
	frame.Text:Point('CENTER')
	frame.Text:SetWordWrap(false)
	return frame
end

function LP:CreateLocationPanel()
	LP.frame = CreatePanel('SLE_LocationPanel', E.UIParent)
	LP.frame:Point('TOP', E.UIParent, 'TOP', 0, -E.mult - 22)
	LP.frame:SetFrameStrata('MEDIUM')
	LP.frame:SetFrameLevel(2)
	LP.frame.Xcoord = CreatePanel('SLE_LocationPanel_X', LP.frame)
	LP.frame.Ycoord = CreatePanel('SLE_LocationPanel_Y', LP.frame)
	E.FrameLocks[LP.frame] = true

	LP:Fonts()
	LP:Resize()
	-- Mover
	E:CreateMover(LP.frame, 'SLE_Location_Mover', L['Location Panel'], nil, nil, nil, 'ALL,S&L,S&L MISC')
end

function LP:UpdateCoords(elapsed)
	if not LP.db or not LP.db.enable or not LP.frame or LP.hidden or LP.UpdatePending then
		return
	end
	if not Number(elapsed, 0, 100000) then
		return
	end
	LP.elapsed = (LP.elapsed or 0) + elapsed
	if LP.elapsed < LP.db.throttle then
		return
	end
	LP.elapsed = 0
	local frame, db = LP.frame, LP.db
	local map, x, y = LP:GetLocationSnapshot()
	local reaction
	if db.colorType == 'REACTION' or db.subzoneColorType == 'REACTION' or (db.coords.enable and db.coords.colorType == 'REACTION') then
		local status = LP.inInstance and 'combat' or Text(C_PvP_GetZonePVPInfo and C_PvP_GetZonePVPInfo())
		reaction = LP.ReactionColors[status]
	end
	if db.coords.enable then
		if frame.lastX ~= x then
			frame.Xcoord.Text:SetText(db.coords.labels and 'X ' .. x or x)
			frame.lastX = x
		end
		if frame.lastY ~= y then
			frame.Ycoord.Text:SetText(db.coords.labels and 'Y ' .. y or y)
			frame.lastY = y
		end
		local r, g, b = Color(db.coords.colorType, db.coords.customColor, reaction)
		frame.Xcoord.Text:SetTextColor(r, g, b)
		frame.Ycoord.Text:SetTextColor(r, g, b)
	end
	local display = LocationText(map, reaction)
	if frame.lastLocation == display then return end
	frame.lastLocation = display
	frame.Text:SetText(display)
	if db.autowidth then
		frame.Text:Width(0)
		local width = frame.Text:GetStringWidth()
		if Number(width, 0, 100000) then
			local padding = E:Scale(10)
			local limit = max(1, E.screenWidth - frame.coordSpace - padding)
			if width > limit then frame.Text:SetWidth(limit) end
			local target = min(width, limit) + padding + (db.compact and frame.coordSpace or 0)
			if frame:GetWidth() ~= target then frame:SetWidth(target) end
		end
	end
end

function LP:Resize()
	if not LP.frame then
		return
	end
	local frame, db, coords = LP.frame, LP.db, LP.db.coords
	local x, y = frame.Xcoord, frame.Ycoord
	local height = E:Scale(max(db.height, db.fontSize + 4, coords.enable and coords.fontSize + 4 or 0))
	frame.lastLocation, frame.lastX, frame.lastY = nil, nil, nil
	frame.coordSpace = 0
	x:SetShown(coords.enable)
	y:SetShown(coords.enable)
	if coords.enable then
		-- Reserve equal space for both axes, including the widest precision and labels.
		local sample = format(formats[coords.format] and coords.format or '%.0f', 100)
		x.Text:SetText(coords.labels and 'X ' .. sample or sample)
		y.Text:SetText(coords.labels and 'Y ' .. sample or sample)
		local width = max(E:Scale(coords.fontSize * 3), ceil(max(x.Text:GetStringWidth(), y.Text:GetStringWidth())) + E:Scale(10))
		frame.coordSpace = width * 2
		x:SetSize(width, height)
		y:SetSize(width, height)
		x:ClearAllPoints()
		y:ClearAllPoints()
		if db.compact then
			x:Point('LEFT', frame, 'LEFT')
			y:Point('RIGHT', frame, 'RIGHT')
		else
			x:Point('RIGHT', frame, 'LEFT', 1, 0)
			y:Point('LEFT', frame, 'RIGHT', -1, 0)
		end
	end
	local inset = db.compact and frame.coordSpace or 0
	local width = max(E:Scale(db.width), inset + E:Scale(50))
	frame:SetSize(width, height)
	frame.Text:SetWidth(db.autowidth and 0 or width - inset - E:Scale(10))
end

function LP:Fonts()
	if not LP.frame then
		return
	end
	LP.frame.Text:FontTemplate(LP.db.font, LP.db.fontSize, LP.db.fontOutline)
	LP.frame.Text:SetTextColor(1, 1, 1)
	local coords = LP.db.coords
	LP.frame.Xcoord.Text:FontTemplate(coords.font, coords.fontSize, coords.fontOutline)
	LP.frame.Ycoord.Text:FontTemplate(coords.font, coords.fontSize, coords.fontOutline)
end

local function SetPanelTemplate(frame, template)
	frame:SetTemplate(template)
	-- Non-pixel mode can leave these extra ElvUI borders after switching to NoBackdrop.
	local borders = template ~= 'NoBackdrop' and not E.PixelMode
	if frame.iborder then frame.iborder:SetShown(borders) end
	if frame.oborder then frame.oborder:SetShown(borders) end
end

function LP:Template()
	if not LP.frame then
		return
	end
	local coords = LP.db.compact and 'NoBackdrop' or LP.db.template
	SetPanelTemplate(LP.frame, LP.db.template)
	SetPanelTemplate(LP.frame.Xcoord, coords)
	SetPanelTemplate(LP.frame.Ycoord, coords)
end

function LP:PLAYER_REGEN_DISABLED()
	LP:CancelMenuUpdate()
	if not LP.frame or not LP.db.enable then
		return
	end
	if LP.db.combathide then
		LP.HideLocationTooltip()
		LP.hidden = true
		UpdateAlpha()
	elseif LP.inInstance then
		LP:UpdateInstance()
	end
end

function LP:UNIT_AURA(_, unit)
	if not LP.frame or E:IsSecretValue(unit) or unit ~= 'player' then
		return
	end
	if LP.db.enable and LP.classHall and LP.db.orderhallhide then
		local inOrderHall = C_Garrison_IsPlayerInGarrison(LP.classHall)
		if (not E:IsSecretValue(inOrderHall) and inOrderHall == true) or (LP.db.combathide and InCombatLockdown()) then
			LP.HideLocationTooltip()
			LP.hidden = true
		else
			LP.hidden = false
		end
		UpdateAlpha()
	end
end

function LP:ForUpdateAll()
	LP.db = E.db.snl.locationPanel
	if not SNL.initialized then
		return
	end
	LP.HideLocationTooltip()
	if not LP.db.enable or not LP.db.travel.enable then
		LP:CancelMenuUpdate()
	end
	if InCombatLockdown() then
		-- The visibility driver closes the menus. Apply profile changes to
		-- their secure buttons and the mover once combat ends.
		if LP.db.enable or LP.frame then
			LP.UpdatePending = true
			LP:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
		else
			LP.UpdatePending = false
			LP:UnregisterEvent('PLAYER_REGEN_ENABLED')
		end
		return
	end
	LP.UpdatePending = false
	if LP.Menu1 then
		LP.Menu1:Hide()
		LP.Menu2:Hide()
	end
	if not LP.db.enable then
		for _, event in ipairs({ 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED', 'UNIT_AURA', 'LOADING_SCREEN_DISABLED', 'ZONE_CHANGED_NEW_AREA', 'PLAYER_DIFFICULTY_CHANGED' }) do
			LP:UnregisterEvent(event)
		end
		if LP.frame then
			mouseOwner = nil
			LP.frame:SetScript('OnUpdate', nil)
			LP.frame:Hide()
			E:DisableMover(LP.frame.mover:GetName())
		end
		return
	end
	LP.elapsed, LP.hidden = 0, false
	if not LP.frame then
		LP:CreateLocationPanel()
	else
		LP:Fonts()
		LP:Resize()
	end
	LP:Template()
	LP:UpdateInstance()
	LP:UpdateCoords(LP.db.throttle)
	UpdateAlpha()
	LP.frame:Show()
	E:EnableMover(LP.frame.mover:GetName())
	LP.frame:SetScript('OnUpdate', LP.UpdateCoords)
	LP:RegisterEvent('PLAYER_REGEN_DISABLED')
	LP:RegisterEvent('PLAYER_REGEN_ENABLED', 'ForUpdateAll')
	LP:RegisterEvent('LOADING_SCREEN_DISABLED', 'UpdateInstance')
	LP:RegisterEvent('ZONE_CHANGED_NEW_AREA', 'UpdateInstance')
	LP:RegisterEvent('PLAYER_DIFFICULTY_CHANGED', 'UpdateInstance')
	if LP.classHall and LP.db.orderhallhide then
		LP:UNIT_AURA(nil, 'player')
		LP:RegisterEvent('UNIT_AURA')
	else
		LP:UnregisterEvent('UNIT_AURA')
	end
end

function LP:Initialize()
	self:ForUpdateAll()
end

SNL:RegisterModule(LP:GetName())
