local SNL, T, E, L = unpack(ElvUI_ShadowLight)
local LP = SNL.LocationPanel
local Text, Number = T.PublicText, T.IsPublicNumber

local format, min, floor = string.format, math.min, math.floor
local GetBindLocation, GetScreenHeight = GetBindLocation, GetScreenHeight
local GetZonePVPInfo = C_PvP and C_PvP.GetZonePVPInfo or GetZonePVPInfo

local territoryNames = {
	sanctuary = SANCTUARY_TERRITORY,
	arena = FREE_FOR_ALL_TERRITORY,
	friendly = FACTION_STANDING_LABEL5,
	hostile = FACTION_STANDING_LABEL2,
	contested = CONTESTED_TERRITORY,
	combat = COMBAT_ZONE,
}

local function AddLocation(tooltip, options, map, x, y)
	local zone, subzone = LP:GetLocationNames(map)
	local title = options.zone and zone
	if options.subzone and subzone then
		title = title and (title .. '  |cffffffff' .. subzone .. '|r') or subzone
	end
	local levels = options.levels and LP:GetZoneLevelText(map.mapID)
	if levels then
		tooltip:AddDoubleLine(title or L['SNL_LOCATION_LEVELS'], levels, 1, 0.82, 0, 1, 1, 1)
	elseif title then
		tooltip:AddLine(title, 1, 0.82, 0)
	end
	if options.continent and Text(map.continentName) then
		tooltip:AddDoubleLine(L['SNL_LOCATION_CONTINENT'], map.continentName, 1, 1, 1, 1, 0.6, 0.1)
	end
	if options.territory and GetZonePVPInfo then
		local status = Text(GetZonePVPInfo())
		local color = status and LP.ReactionColors[status]
		if color and territoryNames[status] then
			tooltip:AddDoubleLine(L['SNL_LOCATION_TERRITORY'], territoryNames[status], 1, 1, 1, color.r, color.g, color.b)
		end
	end
	if options.coordinates and x ~= '-' and y ~= '-' then
		tooltip:AddDoubleLine(L['Coordinates'], x .. ', ' .. y, 1, 1, 1, 1, 1, 1)
	end
	if options.hearthstone and GetBindLocation then
		local home = Text(GetBindLocation())
		if home then
			local remaining = SNL.Dropdowns:FormatCooldown(LP:GetHearthstoneCooldown())
			if remaining then
				home = home .. '  |cffffac40' .. remaining .. '|r'
			end
			tooltip:AddDoubleLine(L['Hearthstone Location'], home, 1, 1, 1, 1, 1, 1)
		end
	end
end

local function AddSection(tooltip, title, rows, limit, dungeons, entrances)
	if not rows or #rows == 0 then return end
	if tooltip:NumLines() > 0 then tooltip:AddLine(' ') end
	tooltip:AddLine(title, 1, 0.82, 0)
	for i = 1, min(#rows, limit) do
		local row = rows[i]
		local left, right = row.name, row.levels
		if row.area then
			if dungeons then
				left = format('%s |cffff9a1a(%s)|r', left, row.area)
				if entrances and row.x and row.y then
					left = format('%s (%d, %d)', left, floor(row.x * 100 + 0.5), floor(row.y * 100 + 0.5))
				end
			else
				right = format('|cffff9a1a%s|r  %s', row.area, right)
			end
		end
		tooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
	end
end

local function AddHints(tooltip, map, x, y)
	local separate = tooltip:NumLines() > 0
	local c = E.media.rgbvaluecolor
	for _, action in ipairs(LP.PanelActions) do
		local key = LP.db.bindings[action.key]
		if key ~= 'NONE' and LP.BindingNames[key] and LP:CanUsePanelAction(action.key, map, x, y) then
			if separate then
				tooltip:AddLine(' ')
				separate = false
			end
			tooltip:AddDoubleLine(LP.BindingNames[key], action.name, c.r, c.g, c.b, 1, 1, 1)
		end
	end
end

function LP:ShowLocationTooltip(owner)
	local options = LP.db.tooltip
	if not options.enable then return end
	local tooltip = _G.GameTooltip
	local _, yCenter = owner:GetCenter()
	local height = GetScreenHeight()
	local above = Number(yCenter, 0, height) and yCenter < height * 0.5
	tooltip:SetOwner(owner, above and 'ANCHOR_TOP' or 'ANCHOR_BOTTOM')
	tooltip:ClearLines()

	local map, x, y = LP:GetLocationSnapshot()
	AddLocation(tooltip, options, map, x, y)
	if options.zones or options.dungeons then
		local zones, dungeons = LP:GetLocationRecommendations(map, options)
		AddSection(tooltip, L['SNL_LOCATION_RECOMMENDED_ZONES'], zones, options.limit)
		AddSection(tooltip, L['SNL_LOCATION_RECOMMENDED_DUNGEONS'], dungeons, options.limit, true, options.entrances)
	end
	if not options.hideHints then AddHints(tooltip, map, x, y) end
	if tooltip:NumLines() > 0 then
		tooltip:Show()
	else
		tooltip:Hide()
	end
end

function LP.HideLocationTooltip(owner)
	if not LP.hovered or (owner and LP.hovered ~= owner) then return end
	if _G.GameTooltip and GameTooltip:IsOwned(LP.hovered) then
		GameTooltip:Hide()
	end
	LP.hovered = nil
end
