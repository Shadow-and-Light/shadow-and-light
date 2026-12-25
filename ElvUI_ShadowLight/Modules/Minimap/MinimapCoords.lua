local SNL, _, E = unpack(ElvUI_ShadowLight)
local MM = SNL.Minimap
local holder, hooked = nil, false
local elapsed = 0
local formats = { ['%.0f'] = true, ['%.1f'] = true, ['%.2f'] = true }
local fontFlags = {
	NONE = '',
	OUTLINE = 'OUTLINE',
	THICKOUTLINE = 'THICKOUTLINE',
	SHADOW = '',
	SHADOWOUTLINE = 'OUTLINE',
	SHADOWTHICKOUTLINE = 'THICKOUTLINE',
	MONOCHROME = 'MONOCHROME',
	MONOCHROMEOUTLINE = 'MONOCHROME,OUTLINE',
	MONOCHROMETHICKOUTLINE = 'MONOCHROME,THICKOUTLINE',
}

function MM:CoordPublic(value)
	return not E:IsSecretValue(value)
end

local function Bound(value, fallback, minimum, maximum)
	if not MM:CoordPublic(value) or type(value) ~= 'number' or value ~= value then
		return fallback
	end
	return math.max(minimum, math.min(maximum, value))
end

local function Config()
	local db = E.db.snl.minimap.coords
	return E.private.general.minimap.enable and db.enable and _G.Minimap and db or nil
end

function MM:HandleEvent()
	if not holder or not Config() then
		return
	end
	local data = E.MapInfo
	local x, y = data and data.x, data and data.y
	if
		self:CoordPublic(x)
		and self:CoordPublic(y)
		and type(x) == 'number'
		and type(y) == 'number'
		and x == x
		and y == y
		and x >= 0
		and x <= 1
		and y >= 0
		and y <= 1
	then
		local format = E.db.snl.minimap.coords.format
		if not self:CoordPublic(format) or not formats[format] then
			format = '%.0f'
		end
		holder.playerCoords:SetFormattedText(format .. ', ' .. format, x * 100, y * 100)
	else
		holder.playerCoords:SetText('N/A')
	end
end

function MM:UpdateCoords(delta)
	if not holder or not Config() then
		return
	end
	elapsed = elapsed + Bound(delta, 0, 0, 10)
	if elapsed < Bound(E.db.snl.minimap.coords.throttle, 0.2, 0.1, 2) then
		return
	end
	elapsed = 0
	self:HandleEvent()
end

function MM:CoordFont()
	if not holder or not Config() then
		return
	end
	local db = E.db.snl.minimap.coords
	local font = E.media and E.media.normFont or _G.STANDARD_TEXT_FONT
	if E.LSM and type(E.LSM.Fetch) == 'function' and type(db.font) == 'string' then
		font = E.LSM:Fetch('font', db.font) or font
	end
	local size = Bound(db.fontSize, 12, 6, 22)
	local flags = db.fontOutline
	if not self:CoordPublic(flags) or (flags ~= '' and not fontFlags[flags]) then
		flags = 'OUTLINE'
	end
	if type(holder.playerCoords.FontTemplate) == 'function' then
		holder.playerCoords:FontTemplate(db.font, size, flags)
	elseif font then
		holder.playerCoords:SetFont(font, size, fontFlags[flags] or '')
	end
end

function MM:UpdateCoordinatesPosition()
	if not holder or not Config() then
		return
	end
	local db = E.db.snl.minimap.coords
	holder.playerCoords:ClearAllPoints()
	holder.playerCoords:Point('CENTER', _G.Minimap, 'CENTER', Bound(db.xOffset, 0, -200, 200), Bound(db.yOffset, 0, -200, 200))
end

function MM:SetCoordsColor()
	if not holder or not Config() then
		return
	end
	local color = E.db.snl.minimap.coords.color or {}
	holder.playerCoords:SetTextColor(Bound(color.r, 1, 0, 1), Bound(color.g, 1, 0, 1), Bound(color.b, 1, 0, 1), Bound(color.a, 1, 0, 1))
end

local function Presentation()
	local db = Config()
	local map = _G.Minimap
	local shown = map and type(map.IsShown) == 'function' and map:IsShown()
	local over = map and type(map.IsMouseOver) == 'function' and map:IsMouseOver()
	if not db or not MM:CoordPublic(shown) or shown ~= true or (db.mouseover and (not MM:CoordPublic(over) or over ~= true)) then
		if holder then
			holder:Hide()
			holder:SetScript('OnUpdate', nil)
		end
		return
	end
	holder:Show()
	holder:SetScript('OnUpdate', function(_, delta)
		MM:UpdateCoords(delta)
	end)
	MM:HandleEvent()
end

function MM:CreateCoordsFrame()
	if holder or not Config() then
		return
	end
	holder = CreateFrame('Frame', 'SLECoordsHolder', _G.Minimap)
	holder:Hide()
	holder:EnableMouse(false)
	holder:SetAllPoints(_G.Minimap)
	if type(_G.Minimap.GetFrameLevel) == 'function' then
		local ok, level = pcall(_G.Minimap.GetFrameLevel, _G.Minimap)
		if ok and self:CoordPublic(level) and type(level) == 'number' and level >= 0 and level <= 1000000 then
			holder:SetFrameLevel(level + 110)
		end
	end
	holder.playerCoords = holder:CreateFontString(nil, 'OVERLAY')
	if type(holder.playerCoords.EnableMouse) == 'function' then
		holder.playerCoords:EnableMouse(false)
	end
	holder:SetScript('OnHide', function(self)
		self:SetScript('OnUpdate', nil)
	end)
	_G.Minimap:HookScript('OnEnter', Presentation)
	_G.Minimap:HookScript('OnLeave', Presentation)
	_G.Minimap:HookScript('OnShow', Presentation)
	_G.Minimap:HookScript('OnHide', function()
		if holder then
			holder:Hide()
			holder:SetScript('OnUpdate', nil)
		end
	end)
end

function MM:UpdateSettings()
	if not Config() then
		if holder then
			holder:Hide()
			holder:SetScript('OnUpdate', nil)
		end
		elapsed = 0
		return
	end
	if not holder then
		self:CreateCoordsFrame()
	end
	self:CoordFont()
	self:SetCoordsColor()
	self:UpdateCoordinatesPosition()
	if not hooked and E.Minimap and type(E.Minimap.UpdateSettings) == 'function' then
		hooked = true
		hooksecurefunc(E.Minimap, 'UpdateSettings', function()
			MM:UpdateSettings()
		end)
	end
	Presentation()
end

function MM:ForUpdateAll()
	self:UpdateSettings()
end
function MM:Initialize()
	if SNL.initialized then
		self:ForUpdateAll()
	end
end

SNL:RegisterModule(MM:GetName())
