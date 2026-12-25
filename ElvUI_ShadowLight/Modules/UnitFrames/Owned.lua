local SNL, _, E = unpack(ElvUI_ShadowLight)
local SUF = SNL.UnitFrames
local skull = [[Interface\LootFrame\LootPanel-Icon]]
local GetAtlasInfo = C_Texture and C_Texture.GetAtlasInfo
local fullCoords = { 0, 1, 0, 1 }

local function Crossbones()
	local info = GetAtlasInfo and GetAtlasInfo('skull_bones-icon')
	if not info or not (info.file or info.filename) then return end

	-- The artwork occupies the upper-left quarter of the atlas entry. Its position varies by client.
	local left, top = info.leftTexCoord, info.topTexCoord
	local width, height = info.rightTexCoord - left, info.bottomTexCoord - top
	return {
		texture = info.file or info.filename,
		coords = { left, left + width * 0.5, top, top + height * 0.5 },
		fileWidth = info.width / width,
		fileHeight = info.height / height,
	}
end

SUF.IndicatorTextures = {
	death = {
		SKULL = { texture = skull },
		SKULL1 = { texture = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\UnitFrames\DeathIcons\Skull01]] },
		SKULL2 = { texture = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\UnitFrames\DeathIcons\Skull02]] },
		SKULL3 = { texture = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\UnitFrames\DeathIcons\Skull03]] },
		SKULL4 = { texture = [[Interface\AddOns\ElvUI_ShadowLight\Media\Textures\UnitFrames\DeathIcons\Skull04]] },
		RAID = { texture = [[Interface\TargetingFrame\UI-RaidTargetingIcon_8]] },
		TARGET = { texture = [[Interface\TargetingFrame\UI-TargetingFrame-Skull]] },
		ARENA = { atlas = 'Icon-Death' },
		CROSSBONES = Crossbones(),
		DUNGEON = { atlas = 'DungeonSkull' },
		NAMEPLATE = { atlas = 'ui-hud-nameplates-levelindicator-skull' },
		TOMBSTONE = { atlas = 'deathrecap-icon-tombstone' },
	},
	offline = {
		ALERT = { texture = [[Interface\DialogFrame\UI-Dialog-Icon-AlertNew]] },
		ARTHAS = { texture = [[Interface\LFGFRAME\UI-LFR-PORTRAIT]] },
		SKULL = { texture = skull },
		PASS = { texture = [[Interface\PaperDollInfoFrame\UI-GearManager-LeaveItem-Transparent]] },
		NOTREADY = { texture = [[Interface\RAIDFRAME\ReadyCheck-NotReady]] },
	},
}

-- Atlas availability varies by client. Use the same choices for the menu and the frame.
for key, icon in pairs(SUF.IndicatorTextures.death) do
	if icon.atlas and not (GetAtlasInfo and GetAtlasInfo(icon.atlas)) then
		SUF.IndicatorTextures.death[key] = nil
	end
end

local points = { CENTER = true, TOP = true, BOTTOM = true, LEFT = true, RIGHT = true, TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }

function SUF:PublicValue(value)
	return not E:IsSecretValue(value)
end

function SUF:ReadPublic(api, ...)
	if type(api) ~= 'function' then
		return false
	end
	local ok, value = pcall(api, ...)
	return ok and self:PublicValue(value), value
end

local function Number(value, fallback, minimum, maximum)
	if SUF:PublicValue(value) and type(value) == 'number' and value == value and value >= minimum and value <= maximum then
		return value
	end
	return fallback
end

function SUF:FrameConfig(frame)
	if type(frame) ~= 'table' and type(frame) ~= 'userdata' then
		return
	end
	if not self:PublicValue(frame.isNameplate) or frame.isNameplate then
		return
	end
	if type(frame.IsForbidden) == 'function' then
		local ok, forbidden = self:ReadPublic(frame.IsForbidden, frame)
		if not ok or forbidden ~= false then
			return
		end
	end
	local group = frame.unitframeType
	if not self:PublicValue(group) or type(group) ~= 'string' then
		return
	end
	local snl = E.db.snl
	return snl.unitframe and snl.unitframe.units[group], group
end

local function Owner(frame)
	local raised = frame.RaisedElementParent
	local parent = raised and raised.TextureParent
	return parent and parent.CreateTexture and parent or frame
end

local function Position(region, anchor, db)
	local point = SUF:PublicValue(db.anchorPoint) and points[db.anchorPoint] and db.anchorPoint or 'CENTER'
	region:ClearAllPoints()
	region:Point('CENTER', anchor, point, Number(db.xOffset, 0, -1000, 1000), Number(db.yOffset, 0, -1000, 1000))
end

local function Icon(frame, record, key, db, visible, layout)
	local region = record[key]
	if not db or db.enable ~= true then
		if region then
			region:Hide()
		end
		return false
	end
	if not region then
		if not layout then
			return true
		end
		region = Owner(frame):CreateTexture(nil, 'OVERLAY', nil, 7)
		record[key] = region
	end
	if layout then
		Position(region, frame, db)
		local width = Number(db.size, 36, 6, 256)
		region:Size(width, db.keepSizeRatio ~= false and width or Number(db.height, width, 6, 256))
		local textures = SUF.IndicatorTextures[key]
		local icon = textures[db.texture] or textures[key == 'death' and 'SKULL' or 'ALERT']
		if icon.atlas then
			region:SetAtlas(icon.atlas, false)
		else
			local custom = db.texture == 'CUSTOM' and db.custom
			region:SetTexture(type(custom) == 'string' and custom ~= '' and custom or icon.texture)
			region:SetTexCoord(unpack(icon.coords or fullCoords))
		end
	end
	if visible then
		region:Show()
	else
		region:Hide()
	end
	return false
end

local function Font(region, db)
	local media = E.LSM or E.Libs and E.Libs.LSM
	local font = media and media:Fetch('font', db.font)
	font = font or E.media and E.media.normFont or _G.STANDARD_TEXT_FONT
	if type(region.FontTemplate) == 'function' then
		region:FontTemplate(db.font, Number(db.fontSize, 12, 6, 64), db.fontOutline or 'OUTLINE')
	else
		local flags = db.fontOutline or ''
		flags = flags:gsub('SHADOW', '')
		if flags == 'NONE' or flags == 'none' then
			flags = ''
		end
		if flags == 'MONOCHROMEOUTLINE' then
			flags = 'MONOCHROME,OUTLINE'
		end
		if flags == 'MONOCHROMETHICKOUTLINE' then
			flags = 'MONOCHROME,THICKOUTLINE'
		end
		region:SetFont(font, Number(db.fontSize, 12, 6, 64), flags)
	end
end

local function PvPText(frame, record, key, db, value, layout)
	local region = record[key]
	local anchor = frame.PvPIndicator
	if not db or db.enable ~= true or not anchor then
		if region then
			region:Hide()
		end
		return false
	end
	if not region then
		if not layout then
			return true
		end
		region = Owner(frame):CreateFontString(nil, 'OVERLAY')
		record[key] = region
	end
	if layout then
		Position(region, anchor, db)
		Font(region, db)
	end
	region:SetText(value or '')
	if value then
		region:Show()
	else
		region:Hide()
	end
	return false
end

local function PvPVisible(frame)
	local icon = frame.PvPIndicator
	if not icon then
		return false
	end
	local ok, visible = SUF:ReadPublic(icon.IsShown, icon)
	return ok and visible == true
end

function SUF:GetHelperCapabilities(group)
	return {
		death = type(_G.UnitIsConnected) == 'function' and type(_G.UnitIsDeadOrGhost) == 'function',
		offline = type(_G.UnitIsConnected) == 'function',
		level = type(_G.UnitHonorLevel) == 'function' and type(_G.UnitIsPVP) == 'function',
		timer = group == 'player' and type(_G.GetPVPTimer) == 'function' and type(_G.IsPVPTimerRunning) == 'function',
	}
end

function SUF:IndicatorsEnabled(group, db)
	local pvp = db.pvpicontext
	return (db.deathIndicator and db.deathIndicator.enable) or (db.offlineIndicator and db.offlineIndicator.enable) or (pvp and pvp.level and pvp.level.enable) or (group == 'player' and pvp and pvp.timer and pvp.timer.enable)
end

function SUF:GetIndicatorUnit(frame)
	local unit = frame.__unit
	if not self:PublicValue(unit) or type(unit) ~= 'string' then return end

	local exists = UnitExists(unit)
	if self:PublicValue(exists) and exists then
		return unit
	end
end

function SUF:RenderOwnedIndicators(frame, record, layout)
	local db, group = self:FrameConfig(frame)
	if not db then
		return false
	end
	local text = db.pvpicontext
	if not self:IndicatorsEnabled(group, db) then
		self:HideOwnedIndicators(record)
		return false
	end
	local forced = self:PublicValue(frame.isForced) and frame.isForced == true and not E.UnitFrames.units[group]
	local unit = not forced and self:GetIndicatorUnit(frame)
	local caps = self:GetHelperCapabilities(group)
	local death = caps.death and db.deathIndicator
	local offline = caps.offline and db.offlineIndicator
	local showDeath, showOffline
	if forced then
		-- ElvUI numbers test frames from 1. Separate the samples even when their anchors match.
		local index = frame:GetID()
		if self:PublicValue(index) then
			showDeath = index == 1
			showOffline = index == (death and death.enable and 2 or 1)
		end
	elseif unit and record.preview and not InCombatLockdown() then
		showDeath = record.preview == 'death'
		showOffline = record.preview == 'offline'
	elseif unit and ((death and death.enable) or (offline and offline.enable)) then
		local connectedOK, connected = self:ReadPublic(_G.UnitIsConnected, unit)
		showOffline = connectedOK and connected == false
		if connectedOK and connected == true and death and death.enable then
			local deadOK, dead = self:ReadPublic(_G.UnitIsDeadOrGhost, unit)
			showDeath = deadOK and dead == true
		end
	end
	local level, timer
	local pending = Icon(frame, record, 'death', death, showDeath, layout)
	pending = Icon(frame, record, 'offline', offline, showOffline, layout) or pending
	if text and unit and PvPVisible(frame) then
		if text and text.level and text.level.enable and caps.level then
			local flagOK, flag = self:ReadPublic(_G.UnitIsPVP, unit)
			local freeOK, free = true, false
			if _G.UnitIsPVPFreeForAll then
				freeOK, free = self:ReadPublic(UnitIsPVPFreeForAll, unit)
			end
			local levelOK, value = self:ReadPublic(_G.UnitHonorLevel, unit)
			if flagOK and freeOK and (flag == true or free == true) and levelOK and type(value) == 'number' and value > 0 and value < math.huge and value == math.floor(value) then
				level = tostring(value)
			end
		end
		if text and text.timer and text.timer.enable and caps.timer then
			local runningOK, running = self:ReadPublic(_G.IsPVPTimerRunning)
			local valueOK, value = self:ReadPublic(_G.GetPVPTimer)
			if runningOK and running == true and valueOK and type(value) == 'number' and value > 0 and value <= 86400000 and value ~= 301000 then
				local seconds = math.ceil(value / 1000)
				timer = string.format('%d:%02d', math.floor(seconds / 60), seconds % 60)
			end
		end
	end
	pending = PvPText(frame, record, 'pvpLevel', caps.level and text and text.level, level, layout) or pending
	-- A player-global timer is never labelled as another unit's timer.
	pending = PvPText(frame, record, 'pvpTimer', caps.timer and text and text.timer, timer, layout) or pending
	record.timerUseful = timer ~= nil
	return pending
end

function SUF:HideOwnedIndicators(record)
	for _, key in ipairs({ 'death', 'offline', 'pvpLevel', 'pvpTimer' }) do
		if record[key] then
			record[key]:Hide()
		end
	end
	record.timerUseful = false
end
